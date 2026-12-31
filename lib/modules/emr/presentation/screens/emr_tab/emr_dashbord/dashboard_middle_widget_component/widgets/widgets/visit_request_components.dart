import 'package:symmetry_emr/app/services/time/visit_duration.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/new_visit_request_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'visit_delay.dart';
import 'visit_delay_dialogs.dart';

// Text styles of the Approve / Reject popups: the same as the other visit
// action popups (Missed Visit, Reschedule).
/// Field and section labels ("Start Time", "Patient Details", ...).
TextStyle get _kLabel => TextStyle(
    fontSize: FontSize.s12,
    fontWeight: FontWeight.w600,
    color: ColorManager.mediumgrey);

/// A filled-in value (time, date, visit type, ...).
TextStyle get _kValue =>
    TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey);

/// An empty field's "Select".
TextStyle get _kHint =>
    TextStyle(fontSize: FontSize.s12, color: ColorManager.faintGrey);

/// Lines under the patient's name (MRN, age, address).
TextStyle get _kDetail =>
    TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey);
class VisitRequestRejectPopup extends StatefulWidget {
  final int visitId;
  final VoidCallback onRefresh;

  const VisitRequestRejectPopup({
    super.key,
    required this.visitId,
    required this.onRefresh,
  });

  @override
  State<VisitRequestRejectPopup> createState() => _VisitRequestRejectPopupState();
}

class _VisitRequestRejectPopupState extends State<VisitRequestRejectPopup> {
  /// Fixed rejection reasons (no backend list exists for these yet).
  static const List<String> _rejectReasons = [
    'Caseload Full',
    'PTO',
    'Sick',
    'Unable to Accommodate',
  ];

  String? _selectedReason;
  String? _reasonError;
  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _startCtrl = TextEditingController();
  final TextEditingController _endCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) {
      setState(() => _reasonError = 'Please select a reason');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final result = await rejectVisit(
          context,
          widget.visitId,
          _selectedReason!,
          _noteCtrl.text.trim()
      );
      if (result.success) {
        widget.onRefresh();
        Navigator.pop(context);
        showEmrCardDialog(
          context: context,
          builder: (_) => const EMRSuccessPopup(
            title: 'Rejected',
            message: 'Visit rejected successfully.',
          ),
        );
      } else {
        Navigator.pop(context);
        showEmrCardDialog(
          context: context,
          builder: (_) => EMRFailedPopup(
            title: 'Failed',
            message: result.message.isNotEmpty
                ? result.message
                : 'Failed to reject visit.',
          ),
        );
      }
    } catch (e) {
      print("Error $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplate(
      width: AppSize.s330,
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: AppPadding.p18),
      title: "Reject",
      body: [
        Center(
          child: Text(
            "Are you sure you want to reject the\nrequest?",
            textAlign: TextAlign.center,
            style: _kLabel,
          ),
        ),
        const SizedBox(height: AppSize.s20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Reason for Rejection",
                style: _kLabel,
              ),
              const SizedBox(height: 6),
              EmrDropdownConst(
                items: _rejectReasons,
                value: _selectedReason,
                hintText: 'Select a reason',
                height: 32,
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _selectedReason = val;
                    _reasonError = null;
                  });
                },
              ),
              if (_reasonError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _reasonError!,
                    style: CommonErrorMsg.customTextStyle(context),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSize.s16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Add Note To Scheduler", style: _kLabel),
              const SizedBox(height: 6),
              // Same text box as the Missed Visit popup.
              SizedBox(
                height: 30,
                child: TextField(
                  controller: _noteCtrl,
                  style: _kValue,
                  decoration: InputDecoration(
                    hintText: 'Enter Text',
                    hintStyle: _kHint,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: Colors.black45),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: ColorManager.blueprime),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(
            text: "Cancel",
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppSize.s20),
          CustomElevatedButton(
            width: AppSize.s100,
            text: "Reject",
            onPressed: _submit,
            isLoading: _isLoading,
          ),
        ],
      ),
    );
  }
}



///
///
///

class VisitRequestApprovePopup extends StatefulWidget {
  final int visitId;
  final VoidCallback onRefresh;
  final String patientName;
  final int mrn;
  final int patientAge;
  final String genderName;
  final String primaryDiagnosisName;
  final String patientAddress;
  final String visitType;
  final String requestType;
  final String visitTimeframeFrom;
  final String visitTimeframeTo;
  final String? patientImage;

  /// The visit time frame from the backend ('' from an older one: the
  /// visit's own dates are used).
  final String timeFrameFrom;
  final String timeFrameTo;

  /// Only SOC, ROC and evaluations may be approved for another day.
  final bool canApproveDifferentDay;

  /// The patient, for the Physician Order a delayed visit starts.
  final int patientId;

  const VisitRequestApprovePopup({
    super.key,
    required this.visitId,
    this.patientId = 0,
    required this.onRefresh,
    required this.patientName,
    required this.mrn,
    required this.patientAge,
    required this.genderName,
    required this.primaryDiagnosisName,
    required this.patientAddress,
    required this.visitType,
    required this.requestType,
    required this.visitTimeframeFrom,
    required this.visitTimeframeTo,
    this.timeFrameFrom = '',
    this.timeFrameTo = '',
    this.canApproveDifferentDay = true,
    this.patientImage,
  });

  @override
  State<VisitRequestApprovePopup> createState() =>
      _VisitRequestApprovePopupState();
}

class _VisitRequestApprovePopupState extends State<VisitRequestApprovePopup> {
  DateTime _selectedDifferentDay = DateTime.now();
  DateTime? _visitDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool _isLoadingApprove = false;
  bool _isLoadingDifferentDay = false;

  String? startTimeError;
  String? endTimeError;

  // ── Helpers ──────────────────────────────────────────────────────────────────

  bool get _hasFrame => widget.timeFrameFrom.isNotEmpty && widget.timeFrameTo.isNotEmpty;

  /// The time frame's first and last day (the visit's own dates without one).
  String get _frameFrom => _hasFrame ? widget.timeFrameFrom : widget.visitTimeframeFrom;
  String get _frameTo => _hasFrame ? widget.timeFrameTo : widget.visitTimeframeTo;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// First pickable day for Visit Date: the time frame's start, not before today.
  DateTime get _frameFirstPick {
    final today = _day(DateTime.now());
    final from = ClinicTime.parse(_frameFrom);
    if (from == null) return today;
    final start = _day(from);
    return start.isBefore(today) ? today : start;
  }

  /// Last pickable day for Visit Date: the time frame's end (null: no end).
  DateTime? get _frameLastPick {
    final to = ClinicTime.parse(_frameTo);
    return to == null ? null : _day(to);
  }

  /// The visit's planned day.
  DateTime? get _plannedDay {
    final d = ClinicTime.parse(widget.visitTimeframeFrom);
    return d == null ? null : _day(d);
  }

  static String _isoDay(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatTimeframe(String from, String to) {
    final f = ClinicTime.parse(from);
    final t = ClinicTime.parse(to);
    if (f == null || t == null) return '';
    String fmt(DateTime d) =>
        '${d.month.toString().padLeft(2, '0')}/'
            '${d.day.toString().padLeft(2, '0')}/'
            '${d.year}';
    return '${fmt(f)} - ${fmt(t)}';
  }

  String _formatDate(String isoString) {
    final dt = ClinicTime.parse(isoString);
    if (dt == null) return isoString;
    return '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  String _to24h(TimeOfDay t) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  // ── Time pickers ─────────────────────────────────────────────────────────────

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
        startTimeError = null;
        // End time follows the start: start + 1 hour (user can still change it).
        _endTime = picked.defaultEnd;
        endTimeError = null;
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? (_startTime ?? TimeOfDay.now()).defaultEnd,
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
        endTimeError = null;
      });
    }
  }

  bool _validate() {
    bool valid = true;
    if (_startTime == null) {
      setState(() => startTimeError = 'Start time is required');
      valid = false;
    }
    if (_endTime == null) {
      setState(() => endTimeError = 'End time is required');
      valid = false;
    }
    if (_startTime != null && _endTime != null) {
      final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
      final endMinutes = _endTime!.hour * 60 + _endTime!.minute;
      final gap = endMinutes - startMinutes;
      if (gap < 30) {
        setState(() => endTimeError = 'End time must be at least 30 minutes after start time.');
        valid = false;
      }
    }
    return valid;
  }

  // ── API calls ─────────────────────────────────────────────────────────────────

  Future<void> _approve() async {
    if (!_validate()) return;
    setState(() => _isLoadingApprove = true);
    try {
      // A Visit Date picked within the time frame but not the planned day
      // moves the visit there (no delay: it is inside the time frame).
      final picked = _visitDate == null ? null : _day(_visitDate!);
      final planned = _plannedDay;
      final moves = picked != null && planned != null && picked != planned;
      final result = moves
          ? await approveVisitForDifferentDay(
              context,
              widget.visitId,
              _isoDay(picked),
              _to24h(_startTime!),
              _to24h(_endTime!),
            )
          : await approveRejectedVisit(
              context,
              widget.visitId,
              _to24h(_startTime!),
              _to24h(_endTime!),
            );
      if (result.success) {
        widget.onRefresh();
        Navigator.pop(context);
        showEmrCardDialog(
          context: context,
          builder: (_) => const EMRSuccessPopup(
            title: 'Approved',
            message: 'Visit approved successfully.',
          ),
        );
      } else {
        Navigator.pop(context);
        showEmrCardDialog(
          context: context,
          builder: (_) => EMRFailedPopup(
            title: 'Failed',
            message: result.message.isNotEmpty
                ? result.message
                : 'Failed to approve visit.',
          ),
        );
      }
    } catch (e) {
      print("Error $e");
    } finally {
      if (mounted) setState(() => _isLoadingApprove = false);
    }
  }

  Future<void> _approveForDifferentDay() async {
    if (!_validate()) return;
    final picked = await CalendarDialogHelperFeturedate.show(
      context: context,
      selectedDate: _selectedDifferentDay,
      firstDate: DateTime.now(),
    );
    if (picked == null) return;
    // Outside the requested dates the visit is delayed: ask why first (a
    // Physician Order is created with the reason).
    String? delayReason;
    if (isVisitDelayed(_frameFrom, _frameTo, picked)) {
      if (!mounted) return;
      delayReason = await askVisitDelayReason(
        context,
        requested: _formatTimeframe(_frameFrom, _frameTo),
        approvedFor: '${picked.month.toString().padLeft(2, '0')}/'
            '${picked.day.toString().padLeft(2, '0')}/${picked.year}',
      );
      if (delayReason == null || !mounted) return;
    }
    setState(() {
      _selectedDifferentDay = picked;
      _isLoadingDifferentDay = true;
    });
    try {
      final newDate = '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';

      print("approveForDifferentDay — visitId: ${widget.visitId}");
      print("approveForDifferentDay — newDate: $newDate");
      print("approveForDifferentDay — startTime: ${_to24h(_startTime!)}");
      print("approveForDifferentDay — endTime: ${_to24h(_endTime!)}");

      final result = await approveVisitForDifferentDay(
        context,
        widget.visitId,
        newDate,
        _to24h(_startTime!),
        _to24h(_endTime!),
        delayReason: delayReason,
      );

      print("approveForDifferentDay — result.success: ${result.success}");
      print("approveForDifferentDay — result.message: ${result.message}");

      if (result.success) {
        widget.onRefresh();
        final order = result.data is Map ? (result.data as Map)['delayOrder'] : null;
        final orderFormId =
            order is Map ? (order['patientFormId'] as num?)?.toInt() : null;
        final navigator = Navigator.of(context);
        final outer = navigator.context;
        navigator.pop();
        if (delayReason != null && orderFormId != null && orderFormId > 0) {
          // Fill the order in now, or leave it for later.
          await showDelayOrderCreated(outer,
              patientFormId: orderFormId, patientId: widget.patientId);
          return;
        }
        showEmrCardDialog(
          context: outer,
          builder: (_) => EMRSuccessPopup(
            title: 'Approved',
            message: delayReason == null
                ? 'Visit approved for different day.'
                : "Visit approved for different day. The Physician Order couldn't be "
                    "created; start one from the patient's Patient Forms.",
          ),
        );
      } else {
        print("approveForDifferentDay — FAILED: ${result.statusCode} | ${result.message}");
        Navigator.pop(context);
        showEmrCardDialog(
          context: context,
          builder: (_) => EMRFailedPopup(
            title: 'Failed',
            message: result.message.isNotEmpty
                ? result.message
                : 'Failed to approve visit for different day.',
          ),
        );
      }
    } catch (e) {
      print("Error $e");
    } finally {
      if (mounted) setState(() => _isLoadingDifferentDay = false);
    }
  }
  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    const maxDetailsWidth = 522.0;
    final actionTextStyle = BlueButtonTextConst.customTextStyle(context);
    final fontSize = actionTextStyle.fontSize!;
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(fontSize);
    final actionScale = (scaledFontSize / fontSize).clamp(1.0, double.infinity);
    final actionHeight = 34.0 * actionScale;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 580,
        // Room for the dashboard popups' (+1) text without scrolling.
        height: 500,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            ColoredBox(
              color: ColorManager.blueprime,
              child: SizedBox(
                height: 35,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Approve",
                        style: PopupBlueBarText.customTextStyle(context),
                      ),
                      IconButton(
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 35,
                        ),
                        padding: EdgeInsets.zero,
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close, color: ColorManager.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final detailsWidth =
                      constraints.maxWidth.clamp(0.0, maxDetailsWidth);
                  final horizontalInset =
                      (constraints.maxWidth - detailsWidth) / 2 +
                          detailsWidth * .112;
                  return ScrollConfiguration(
                    behavior: const ScrollBehavior().copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalInset,
                        26,
                        horizontalInset,
                        12,
                      ),
                      child: _buildDetails(context),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 37),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    CustomButtonTransparent(
                      text: "Cancel",
                      width: 100.0 * actionScale,
                      height: actionHeight,
                      verticalPadding: 2,
                      style: actionTextStyle.copyWith(
                        color: ColorManager.blueprime,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    // Only SOC, ROC and evaluations: any other visit must be
                    // seen within its frequency week, or rejected.
                    Tooltip(
                      message: widget.canApproveDifferentDay
                          ? ''
                          : 'Only SOC, ROC and evaluation visits can be approved for another day. '
                              'If you cannot see the patient within the visit time frame, reject the visit.',
                      child: Opacity(
                        opacity: widget.canApproveDifferentDay ? 1 : 0.45,
                        child: IgnorePointer(
                          ignoring: !widget.canApproveDifferentDay,
                          child: CustomElevatedButton(
                            width: 240.0 * actionScale,
                            height: actionHeight,
                            paddingHorizontal: AppSize.s12,
                            paddingVertical: 2,
                            color: widget.canApproveDifferentDay ? null : ColorManager.mediumgrey,
                            onPressed: _approveForDifferentDay,
                            isLoading: _isLoadingDifferentDay,
                            child: Text(
                              "Approve for a Different Day",
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              softWrap: false,
                              style: actionTextStyle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    CustomElevatedButton(
                      width: 100.0 * actionScale,
                      height: actionHeight,
                      paddingHorizontal: AppSize.s12,
                      paddingVertical: 2,
                      text: "Approve",
                      style: actionTextStyle,
                      onPressed: _approve,
                      isLoading: _isLoadingApprove,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle get _labelStyle => _kLabel.copyWith(fontSize: FontSize.s13);
  TextStyle get _valueStyle => _kValue.copyWith(fontSize: FontSize.s13);
  TextStyle get _hintStyle => _kHint.copyWith(fontSize: FontSize.s13);
  TextStyle get _detailStyle => _kDetail.copyWith(fontSize: FontSize.s12);

  Widget _buildDetails(BuildContext context) {
    const rightLabelInset = EdgeInsetsDirectional.only(start: 8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "Are you sure you want to approve the request?",
          textAlign: TextAlign.center,
          style: _labelStyle,
        ),
        const SizedBox(height: 10),
        _detailRow(
          crossAxisAlignment: CrossAxisAlignment.start,
          left: _timeField(context, 'Start Time', _startTime, startTimeError,
              _pickStartTime),
          right: _timeField(
              context, 'End Time', _endTime, endTimeError, _pickEndTime),
        ),
        const SizedBox(height: 7),
        Text("Patient Details", style: _labelStyle),
        const SizedBox(height: 9),
        _detailRow(
          left: Row(
            children: [
              EmrAvatar(
                url: widget.patientImage,
                name: widget.patientName,
                radius: 16.5,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.patientName, style: _labelStyle),
                    const SizedBox(height: 3),
                    Text('MRN: ${widget.mrn}', style: _detailStyle),
                    const SizedBox(height: 3),
                    Text(
                      '${_formatDate(widget.visitTimeframeFrom)} | ${widget.patientAge}y | ${widget.genderName}',
                      style: _detailStyle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.primaryDiagnosisName,
                      style: _detailStyle.copyWith(fontWeight: FontWeight.w300),
                    ),
                  ],
                ),
              ),
            ],
          ),
          right: Row(
            children: [
              Icon(Icons.location_on, color: ColorManager.blueprime, size: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.patientAddress.isNotEmpty
                      ? widget.patientAddress
                      : 'Address not available',
                  style: _detailStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        _detailRow(
          left: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Visit Date', style: _labelStyle),
              const SizedBox(height: 4),
              _pickerField(
                value: _visitDate != null
                    ? '${_visitDate!.month.toString().padLeft(2, '0')}/'
                        '${_visitDate!.day.toString().padLeft(2, '0')}/'
                        '${_visitDate!.year}'
                    : 'Select',
                hasValue: _visitDate != null,
                icon: Icons.calendar_month_sharp,
                onTap: () async {
                  // Only the visit time frame's days can be picked.
                  final picked = await CalendarDialogHelperFeturedate.show(
                    context: context,
                    selectedDate: _visitDate ?? _plannedDay ?? DateTime.now(),
                    firstDate: _frameFirstPick,
                    lastDate: _frameLastPick,
                  );
                  if (picked != null) {
                    setState(() => _visitDate = picked);
                  }
                },
              ),
            ],
          ),
          right: Padding(
            padding: rightLabelInset,
            child: _infoColumn("Visit Type:", widget.visitType),
          ),
        ),
        const SizedBox(height: 20),
        _detailRow(
          crossAxisAlignment: CrossAxisAlignment.start,
          left: _infoColumn("Request Type:", widget.requestType),
          right: Padding(
            padding: rightLabelInset,
            child: _infoColumn(
              "Visit Time Frame:",
              _formatTimeframe(_frameFrom, _frameTo),
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow({
    required Widget left,
    required Widget right,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
  }) {
    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Expanded(child: left),
        const SizedBox(width: 22),
        Expanded(child: right),
      ],
    );
  }

  Widget _timeField(BuildContext context, String label, TimeOfDay? time,
      String? error, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 4),
        _pickerField(
          value: time?.format(context) ?? 'Select',
          hasValue: time != null,
          icon: Icons.access_time,
          onTap: onTap,
        ),
        if (error != null)
          Text(error, style: CommonErrorMsg.customTextStyle(context))
        else
          const SizedBox(height: 6),
      ],
    );
  }

  Widget _pickerField({
    required String value,
    required bool hasValue,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black45),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(value, style: hasValue ? _valueStyle : _hintStyle),
            ),
            Icon(icon, size: 18, color: Colors.black45),
          ],
        ),
      ),
    );
  }

  Widget _infoColumn(String label, String value, {double maxWidth = 130}) {
    return SizedBox(
      width: maxWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _labelStyle),
          const SizedBox(height: 2),
          Text(value,
              style: _valueStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
