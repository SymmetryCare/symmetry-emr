import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_type_change.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// The server's warnings in a discharge answer (guide §13, plan 3.5: only
/// MSW / RD / HHA left on the case), none when it sends none.
List<String> dischargeWarningsOf(dynamic body) {
  final w = body is Map ? body['warnings'] : null;
  return w is List ? w.map((e) => '$e').where((e) => e.trim().isNotEmpty).toList() : const [];
}

/// Discharges the patient on [date] (YYYY-MM-DD). [error] is null when done,
/// else the message to show (a 409 says why, e.g. the agency blocks leaving
/// only MSW / RD / HHA on the case); [warnings] are what to tell the
/// clinician after it is done; [changes] the visits whose type it changed.
Future<({String? error, List<String> warnings, List<VisitTypeChange> changes})>
    dischargePatientOnDate(
  BuildContext context, {
  required int patientId,
  required String date,
  int? visitId,
}) async {
  try {
    final res = await Api(context).post(
      path: '/patient-visits/patient/$patientId/discharge',
      // [visitId]: the Recert/DC Decisions row's visit, so only its
      // discipline is discharged and the others can still recert.
      data: {'date': date, if (visitId != null) 'visitId': visitId},
    );
    final code = res.statusCode ?? 0;
    if (code >= 200 && code < 300) {
      return (
        error: null,
        warnings: dischargeWarningsOf(res.data),
        changes: VisitTypeChange.listFrom(res.data),
      );
    }
    final data = res.data;
    return (
      error: data is Map && data['message'] is String
          ? data['message'] as String
          : 'Could not discharge the patient. Please try again.',
      warnings: const <String>[],
      changes: const <VisitTypeChange>[],
    );
  } on DioException catch (e) {
    final data = e.response?.data;
    final m = data is Map ? data['message'] : null;
    if (m is String && m.trim().isNotEmpty) return (error: m, warnings: const <String>[], changes: const <VisitTypeChange>[]);
    if (m is List && m.isNotEmpty) return (error: m.join('\n'), warnings: const <String>[], changes: const <VisitTypeChange>[]);
    return (error: 'Could not discharge the patient. Please try again.', warnings: const <String>[], changes: const <VisitTypeChange>[]);
  } catch (_) {
    return (error: 'Could not discharge the patient. Please try again.', warnings: const <String>[], changes: const <VisitTypeChange>[]);
  }
}

/// What Mark As Recert closes with: the skilled need, whether it was saved,
/// the backend's answer about the Recert OASIS (null until the backend sends
/// it), and the visits whose type the save changed.
class RecertSaved {
  const RecertSaved(this.skilledNeed, {this.saved = true, this.oasis, this.changes = const []});

  final String skilledNeed;

  /// False when [RecertPopup.beforeSave] stopped the save (no visit in the
  /// recert window): nothing was sent and the patient stays on the list.
  final bool saved;
  final RecertOasisInfo? oasis;
  final List<VisitTypeChange> changes;
}

/// What Schedule Discharge closes with: the discharge date, and the visits
/// whose type it changed.
class DischargeSaved {
  const DischargeSaved(this.date, {this.changes = const []});

  final DateTime date;
  final List<VisitTypeChange> changes;
}

/// Marks the recert [visitId] as decided: the patient is recertified for
/// [skilledNeed]. [error] is null when saved, else the message to show;
/// [oasis] is the backend's answer about the Recert OASIS, when it sends one;
/// [changes] the visits whose type the save changed.
Future<({String? error, RecertOasisInfo? oasis, List<VisitTypeChange> changes})>
    markVisitAsRecert(
  BuildContext context, {
  required int visitId,
  required String skilledNeed,
}) async {
  const failed = 'Could not save the skilled need. Please try again.';
  try {
    final res = await Api(context).post(
      path: '/patient-visits/$visitId/recert',
      data: {'skilledNeed': skilledNeed},
    );
    final code = res.statusCode ?? 0;
    final data = res.data;
    if (code >= 200 && code < 300) {
      return (
        error: null,
        oasis: RecertOasisInfo.fromResponse(data),
        changes: VisitTypeChange.listFrom(data),
      );
    }
    return (
      error: data is Map && data['message'] is String
          ? data['message'] as String
          : failed,
      oasis: null,
      changes: const <VisitTypeChange>[],
    );
  } on DioException catch (e) {
    final data = e.response?.data;
    final m = data is Map ? data['message'] : null;
    if (m is String && m.trim().isNotEmpty) return (error: m, oasis: null, changes: const <VisitTypeChange>[]);
    if (m is List && m.isNotEmpty) return (error: m.join('\n'), oasis: null, changes: const <VisitTypeChange>[]);
    return (error: failed, oasis: null, changes: const <VisitTypeChange>[]);
  } catch (_) {
    return (error: failed, oasis: null, changes: const <VisitTypeChange>[]);
  }
}

const _ink = Color(0xFF686464);
const _header = Color(0xFF2EA3D4);
const _blue = Color(0xFF50B5E5);
const _labelStyle = TextStyle(
  color: _ink,
  fontSize: 13,
  height: 1.25,
  fontWeight: FontWeight.w600,
);
const _inputStyle = TextStyle(color: _ink, fontSize: 13, height: 1.25);

double _fieldHeight(BuildContext context) =>
    (MediaQuery.textScalerOf(context).scale(_inputStyle.fontSize!) * 1.25 + 14)
        .ceilToDouble();

/// Mark As Recert: the skilled need for recertification, saved on the
/// recert visit. Closes with [RecertSaved].
class RecertPopup extends StatefulWidget {
  const RecertPopup({
    super.key,
    required this.visitId,
    this.initialNeed = '',
    this.beforeSave,
  });

  final int visitId;

  /// The skilled need typed last time Save was stopped, to start from.
  final String initialNeed;

  /// Runs on Save before anything is sent (the recert window check). False
  /// stops the save: the popup closes with `saved: false`.
  final Future<bool> Function(String skilledNeed)? beforeSave;

  @override
  State<RecertPopup> createState() => _RecertPopupState();
}

class _RecertPopupState extends State<RecertPopup> {
  late final _reason = TextEditingController(text: widget.initialNeed);
  String? _message;
  bool _saving = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final need = _reason.text.trim();
    if (need.isEmpty) {
      setState(() => _message = 'Enter the skilled need for recertification.');
      return;
    }
    if (widget.visitId <= 0) {
      setState(() => _message = 'This recert has no visit to save it on.');
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    final check = widget.beforeSave;
    if (check != null && !await check(need)) {
      if (mounted) Navigator.of(context).pop(RecertSaved(need, saved: false));
      return;
    }
    if (!mounted) return;
    final result = await markVisitAsRecert(context, visitId: widget.visitId, skilledNeed: need);
    if (!mounted) return;
    if (result.error == null) {
      Navigator.of(context).pop(RecertSaved(need, oasis: result.oasis, changes: result.changes));
      return;
    }
    setState(() {
      _saving = false;
      _message = result.error;
    });
  }

  @override
  Widget build(BuildContext context) => _DecisionDialog(
        title: 'Mark As Recert',
        actionLabel: 'Save',
        onSubmit: _saving ? null : _save,
        message: _message,
        bodyTopPadding: 22,
        actionGap: 18,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The app's popup label and text box (as Visit Delayed, Reject).
            Text('Skilled Need for Recertification', style: EmrAppText.label),
            const SizedBox(height: 6),
            TextField(
              key: const ValueKey('recert-skilled-need'),
              controller: _reason,
              autofocus: true,
              maxLength: 2000,
              style: EmrAppText.value,
              textInputAction: TextInputAction.done,
              decoration: emrFieldDecoration(
                  'e.g. Wound care and medication teaching continue'),
              onChanged: (_) {
                if (_message != null) setState(() => _message = null);
              },
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
      );
}

class DischargePopup extends StatefulWidget {
  const DischargePopup({
    super.key,
    required this.patientId,
    this.visitDate,
    this.visitId,
    this.episodeEnd,
  });

  final int patientId;
  final DateTime? visitDate;

  /// The Recert/DC Decisions row's visit: only its discipline is discharged.
  final int? visitId;

  /// The last day that can be picked: the patient either recerts or is
  /// discharged by the end of the episode. Null: no limit.
  final DateTime? episodeEnd;

  @override
  State<DischargePopup> createState() => _DischargePopupState();
}

class _DischargePopupState extends State<DischargePopup> {
  final _calendarDate = DateFormat('MM/dd/yyyy');
  DateTime? _pickedDate;
  String? _message;
  bool _loading = false;

  /// Picking a date is the whole choice: no visit list to pick from.
  Future<void> _pickDate() async {
    final date = await CalendarDialogHelper.show(
      context: context,
      selectedDate: _pickedDate ?? widget.visitDate ?? ClinicTime.today(),
      lastDate: widget.episodeEnd == null ? null : DateUtils.dateOnly(widget.episodeEnd!),
    );
    if (date == null || !mounted) return;
    setState(() {
      _pickedDate = date;
      _message = null;
    });
  }

  Future<void> _confirm() async {
    final date = _pickedDate;
    if (date == null) {
      setState(() => _message = 'Select a discharge date.');
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
    });
    final (:error, :warnings, :changes) = await dischargePatientOnDate(
      context,
      patientId: widget.patientId,
      date: ClinicTime.ymd(date),
      visitId: widget.visitId,
    );
    if (!mounted) return;
    if (error == null) {
      // Discharged; only MSW / RD / HHA left on the case (plan 3.5): say so.
      if (warnings.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (_) => StatusPopup(
            kind: StatusKind.warning,
            title: 'Agency discharge needed',
            message: 'The discipline is discharged.',
            items: warnings,
            autoClose: Duration.zero,
          ),
        );
        if (!mounted) return;
      }
      Navigator.of(context).pop(DischargeSaved(date, changes: changes));
      return;
    }
    setState(() {
      _loading = false;
      _message = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final picked = _pickedDate;
    return _DecisionDialog(
      title: 'Schedule Discharge',
      actionLabel: 'Confirm',
      onSubmit: _loading ? null : _confirm,
      message: _message,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'The patient will be discharged on the date you select.',
            textAlign: TextAlign.center,
            style: _labelStyle,
          ),
          const SizedBox(height: 12),
          const Text('Select Discharge Date', style: _labelStyle),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: _loading ? null : _pickDate,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
              minimumSize: Size(0, _fieldHeight(context)),
              visualDensity: VisualDensity.standard,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: _fieldBorder.borderRadius,
              ),
              side: _fieldBorder.borderSide,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    picked == null ? 'MM/DD/YYYY' : _calendarDate.format(picked),
                    style: _inputStyle,
                  ),
                ),
                const SizedBox(width: 6),
                if (_loading)
                  const SizedBox.square(
                    dimension: 12,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  )
                else
                  const Icon(Icons.date_range_outlined, color: _blue, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _fieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(7)),
  borderSide: BorderSide(color: Color(0xFFB1B1B1), width: .8),
);

class _DecisionDialog extends StatelessWidget {
  const _DecisionDialog({
    required this.title,
    required this.actionLabel,
    required this.body,
    required this.onSubmit,
    this.message,
    this.bodyTopPadding = 16,
    this.actionGap = 14,
  });

  final String title;
  final String actionLabel;
  final Widget body;
  final VoidCallback? onSubmit;
  final String? message;
  final double bodyTopPadding;
  final double actionGap;

  static const _actionLabelStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );

  static const _actionStyle = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(71, 30)),
    visualDensity: VisualDensity.standard,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(11))),
    ),
  );

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        elevation: 2,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        child: SizedBox(
          width: 396,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ColoredBox(
                color: _header,
                child: SizedBox(
                  height: 34,
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            maxLines: 1,
                            style: _labelStyle.copyWith(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: FractionallySizedBox(
                    widthFactor: .775,
                    child: Padding(
                      padding: EdgeInsets.only(top: bodyTopPadding, bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          body,
                          if (message case final text?) ...[
                            const SizedBox(height: 6),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                text,
                                style: _inputStyle.copyWith(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: actionGap),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                style: _actionStyle.copyWith(
                                  foregroundColor:
                                      const WidgetStatePropertyAll(_blue),
                                  side: const WidgetStatePropertyAll(
                                    BorderSide(color: _blue, width: .8),
                                  ),
                                ),
                                child: const Text('Cancel',
                                    style: _actionLabelStyle),
                              ),
                              FilledButton(
                                onPressed: onSubmit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _blue,
                                  foregroundColor: Colors.white,
                                ).merge(_actionStyle),
                                child: Text(
                                  actionLabel,
                                  style: _actionLabelStyle,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
