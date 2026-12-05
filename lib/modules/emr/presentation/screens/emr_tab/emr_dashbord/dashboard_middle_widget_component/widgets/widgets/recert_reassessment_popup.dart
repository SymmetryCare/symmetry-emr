import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_schedule_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';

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

class RecertPopup extends StatefulWidget {
  const RecertPopup({super.key});

  @override
  State<RecertPopup> createState() => _RecertPopupState();
}

class _RecertPopupState extends State<RecertPopup> {
  final _reason = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _save() => setState(() {
        _message = _reason.text.trim().isEmpty
            ? 'Enter the skilled need for recertification.'
            : 'Saving the skilled need from this popup is unavailable.';
      });

  @override
  Widget build(BuildContext context) => _DecisionDialog(
        title: 'Mark As Recert',
        actionLabel: 'Save',
        onSubmit: _save,
        message: _message,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Skilled Need for Recertification', style: _labelStyle),
            const SizedBox(height: 6),
            SizedBox(
              height: _fieldHeight(context),
              child: TextField(
                controller: _reason,
                style: _inputStyle,
                textAlignVertical: TextAlignVertical.center,
                decoration: _inputDecoration('Type here'),
                onChanged: (_) {
                  if (_message != null) setState(() => _message = null);
                },
                onSubmitted: (_) => _save(),
              ),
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
  });

  final int patientId;
  final DateTime? visitDate;

  @override
  State<DischargePopup> createState() => _DischargePopupState();
}

class _DischargePopupState extends State<DischargePopup> {
  final _calendarDate = DateFormat('MM/dd/yyyy');
  DateTime? _pickedDate;
  PatientDailyVisitData? _visit;
  String? _message;
  bool _loading = false;

  String _visitLabel(PatientDailyVisitData visit) {
    final time = ClinicTime.parse(visit.timeFrom);
    final timeLabel = time == null ? visit.timeFrom : ClinicTime.time12(time);
    final parts = [visit.visitTypeName, timeLabel, visit.clinician.name];
    return parts.where((part) => part.trim().isNotEmpty).join(' · ');
  }

  Future<void> _pickVisit() async {
    final date = await CalendarDialogHelper.show(
      context: context,
      selectedDate: _pickedDate ?? widget.visitDate ?? ClinicTime.today(),
    );
    if (date == null || !mounted) return;
    setState(() {
      _loading = true;
      _pickedDate = date;
      _visit = null;
      _message = null;
    });
    final visits = await getPatientDailyVisitList(
      context,
      widget.patientId,
      ClinicTime.ymd(date),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (visits.isEmpty) {
      setState(() => _message = 'No visits were returned for this date.');
      return;
    }
    final selected = await showDialog<PatientDailyVisitData>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Visits on ${_calendarDate.format(date)}'),
        children: [
          for (final visit in visits)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(visit),
              child: Text(_visitLabel(visit)),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _visit = selected);
  }

  void _confirm() => setState(() {
        _message = _visit == null
            ? 'Select a discharge visit.'
            : 'Confirming discharge from this popup is unavailable.';
      });

  @override
  Widget build(BuildContext context) {
    final visit = _visit;
    return _DecisionDialog(
      title: 'Mark As Discharge',
      actionLabel: 'Confirm',
      onSubmit: _loading ? null : _confirm,
      message: _message,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Are you sure you want to discharge?',
            textAlign: TextAlign.center,
            style: _labelStyle,
          ),
          const SizedBox(height: 12),
          // Old label (visit-based discharge) — restore this line to revert:
          // const Text('Select Discharge Visit', style: _labelStyle),
          // Text only for now; the date-based flow will be built later by the
          // backend team (backend + frontend). The visit picker below is unchanged.
          const Text('Select Discharge Date', style: _labelStyle),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: _loading ? null : _pickVisit,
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
                    visit == null
                        // Old placeholder (visit-based): 'Select a visit'
                        ? 'Select a date'
                        : '${_calendarDate.format(_pickedDate!)} · ${_visitLabel(visit)}',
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

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: _inputStyle,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    border: _fieldBorder,
    enabledBorder: _fieldBorder,
    focusedBorder: _fieldBorder.copyWith(
      borderSide: const BorderSide(color: _blue),
    ),
  );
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
  });

  final String title;
  final String actionLabel;
  final Widget body;
  final VoidCallback? onSubmit;
  final String? message;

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
          height: 204,
          child: Column(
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
              Expanded(
                child: SingleChildScrollView(
                  child: FractionallySizedBox(
                    widthFactor: .775,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 12),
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
                          const SizedBox(height: 14),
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
