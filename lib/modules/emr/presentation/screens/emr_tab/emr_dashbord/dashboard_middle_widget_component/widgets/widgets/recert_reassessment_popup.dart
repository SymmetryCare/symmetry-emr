import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';

/// Discharges the patient on [date] (YYYY-MM-DD). Null when done, else the
/// message to show.
Future<String?> dischargePatientOnDate(
  BuildContext context, {
  required int patientId,
  required String date,
}) async {
  try {
    final res = await Api(context).post(
      path: '/patient-visits/patient/$patientId/discharge',
      data: {'date': date},
    );
    final code = res.statusCode ?? 0;
    if (code >= 200 && code < 300) return null;
    final data = res.data;
    return data is Map && data['message'] is String
        ? data['message'] as String
        : 'Could not discharge the patient. Please try again.';
  } on DioException catch (e) {
    final data = e.response?.data;
    final m = data is Map ? data['message'] : null;
    if (m is String && m.trim().isNotEmpty) return m;
    if (m is List && m.isNotEmpty) return m.join('\n');
    return 'Could not discharge the patient. Please try again.';
  } catch (_) {
    return 'Could not discharge the patient. Please try again.';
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
            SizedBox(
              height: _fieldHeight(context) + 6,
              child: Padding(
                // Keep the space reserved above the existing action row.
                padding: const EdgeInsets.only(top: 4, bottom: 7),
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
  String? _message;
  bool _loading = false;

  /// Picking a date is the whole choice: no visit list to pick from.
  Future<void> _pickDate() async {
    final date = await CalendarDialogHelper.show(
      context: context,
      selectedDate: _pickedDate ?? widget.visitDate ?? ClinicTime.today(),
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
    final error = await dischargePatientOnDate(
      context,
      patientId: widget.patientId,
      date: ClinicTime.ymd(date),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(date);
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

InputDecoration _inputDecoration(String hint) {
  final border = _fieldBorder.copyWith(borderRadius: BorderRadius.circular(8));
  return InputDecoration(
    hintText: hint,
    hintStyle: _inputStyle,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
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
