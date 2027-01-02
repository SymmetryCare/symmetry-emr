import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/api/emr_data_version.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/unhandled_visits_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/miss_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/reschedule_visit_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/start_patient_visit.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/hh_emr_appbar.dart';

/// Keeps the clinician out of the EMR while visits from an earlier day were
/// not started, rescheduled or marked missed: [child] stays covered by a popup
/// that only closes once every one of them is handled.
///
/// Checked when the EMR opens (login, refresh) and again when the day
/// changes, for a browser left open overnight.
///
/// The popup is drawn over [child] instead of being a dialog route, so the
/// browser's Back button cannot close it, and the note a started or missed
/// visit opens goes over it: back from the note, the visits still left show.
///
/// If the list cannot be loaded the EMR stays open. Locking clinicians out of
/// today's patients would be worse than missing one reminder.
class UnhandledVisitsGate extends StatefulWidget {
  const UnhandledVisitsGate({
    super.key,
    required this.child,
    this.load = getUnhandledVisits,
  });

  final Widget child;
  final Future<List<UnhandledVisit>> Function(BuildContext context) load;

  @override
  State<UnhandledVisitsGate> createState() => _UnhandledVisitsGateState();
}

class _UnhandledVisitsGateState extends State<UnhandledVisitsGate> {
  static const int _maxTries = 3;

  List<UnhandledVisit> _visits = const [];
  bool _reloadFailed = false;

  /// The day the list was last checked for, and failed tries for that day.
  String? _checkedDay;
  int _tries = 0;

  /// The newest request; an older one that answers later is ignored.
  int _request = 0;

  Timer? _dayTimer;
  Timer? _changeDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkNewDay());
    _dayTimer = Timer.periodic(const Duration(minutes: 1), (_) => _checkNewDay());
    EmrDataVersion.notifier.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    _dayTimer?.cancel();
    _changeDebounce?.cancel();
    EmrDataVersion.notifier.removeListener(_onDataChanged);
    super.dispose();
  }

  void _checkNewDay() {
    if (mounted && _checkedDay != ClinicTime.ymd()) _check();
  }

  /// Something was saved. While the popup is up that is usually one of its
  /// visits being handled, possibly several popups further on.
  void _onDataChanged() {
    if (_visits.isEmpty) return;
    _changeDebounce?.cancel();
    _changeDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted && _visits.isNotEmpty) _check();
    });
  }

  Future<void> _check() async {
    final request = ++_request;
    final day = ClinicTime.ymd();
    try {
      final visits = await widget.load(context);
      if (!mounted || request != _request) return;
      _checkedDay = day;
      _tries = 0;
      setState(() {
        _visits = visits;
        _reloadFailed = false;
      });
    } catch (e) {
      debugPrint('[UNHANDLED-VISITS] not loaded: $e');
      if (!mounted || request != _request) return;
      // Not on this server yet, or it keeps failing: stop asking today.
      final missing = e is DioException && e.response?.statusCode == 404;
      if (missing || ++_tries >= _maxTries) {
        _checkedDay = day;
        _tries = 0;
      }
      if (_visits.isNotEmpty) setState(() => _reloadFailed = true);
    }
  }

  Future<void> _startLate(UnhandledVisit visit) async {
    final reason = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _LateStartReasonDialog(visit: visit),
    );
    if (reason == null || !mounted) return;
    await showStartPatientVisit(context,
        visitId: visit.visitId, lateStartReason: reason);
    if (mounted) _check();
  }

  Future<void> _reschedule(UnhandledVisit visit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => RescheduleVisitTodaysVisit(visitId: visit.visitId),
    );
    if (mounted) _check();
  }

  Future<void> _missed(UnhandledVisit visit) async {
    await showDialog<void>(
      context: context,
      builder: (_) => MissVisitFormPopup(
        visitId: visit.visitId,
        ptId: visit.patientId,
        lastFormFillByAssist: 'Clinical',
      ),
    );
    if (mounted) _check();
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _visits.isNotEmpty;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Nothing under the popup can be reached with the keyboard either.
        ExcludeFocus(excluding: blocked, child: widget.child),
        if (blocked)
          // The dashboard's maps would otherwise take clicks made on the popup.
          PointerInterceptor(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ModalBarrier(dismissible: false, color: Colors.black54),
                _UnhandledVisitsPopup(
                  visits: _visits,
                  reloadFailed: _reloadFailed,
                  onRetry: _check,
                  onStartLate: _startLate,
                  onReschedule: _reschedule,
                  onMissed: _missed,
                  onLogOut: () => showLogOutPopup(context),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Jan 1, 2027, 9:00 AM - 10:00 AM"
String _when(UnhandledVisit v) {
  final end = v.to == null ? '' : ' - ${ClinicTime.time12(v.to)}';
  return '${usDateText(v.from)}, ${ClinicTime.time12(v.from)}$end';
}

class _UnhandledVisitsPopup extends StatelessWidget {
  const _UnhandledVisitsPopup({
    required this.visits,
    required this.reloadFailed,
    required this.onRetry,
    required this.onStartLate,
    required this.onReschedule,
    required this.onMissed,
    required this.onLogOut,
  });

  final List<UnhandledVisit> visits;
  final bool reloadFailed;
  final VoidCallback onRetry;
  final ValueChanged<UnhandledVisit> onStartLate;
  final ValueChanged<UnhandledVisit> onReschedule;
  final ValueChanged<UnhandledVisit> onMissed;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ColorManager.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: SizedBox(
        width: 760,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The app's popup bar, without its close button.
            Container(
              height: 44,
              color: ColorManager.blueprime,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Visits Not Done', style: PopupBlueBarText.customTextStyle(context)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
              child: Text(
                'These visits were not started, rescheduled or marked missed. '
                'Please handle each one before you continue.',
                style: emrT(13, FontWeight.w400, EmrC.ink2),
              ),
            ),
            const Divider(height: 1, color: EmrC.line),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: visits.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: EmrC.line),
                itemBuilder: (_, i) => _row(visits[i]),
              ),
            ),
            const Divider(height: 1, color: EmrC.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: reloadFailed
                        ? Row(
                            children: [
                              Flexible(
                                child: Text("Couldn't update this list.",
                                    style: emrT(12, FontWeight.w400, EmrC.missed)),
                              ),
                              TextButton(
                                onPressed: onRetry,
                                child: Text('Try Again',
                                    style: emrT(12, FontWeight.w600, EmrC.brand)),
                              ),
                            ],
                          )
                        : Text(
                            visits.length == 1 ? '1 visit left' : '${visits.length} visits left',
                            style: emrT(12, FontWeight.w600, EmrC.ink2),
                          ),
                  ),
                  TextButton(
                    onPressed: onLogOut,
                    child: Text('Log Out', style: emrT(12, FontWeight.w600, EmrC.ink2)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(UnhandledVisit v) {
    return Padding(
      key: ValueKey('unhandled-visit-${v.visitId}'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(orEmpty(v.patientName), style: emrT(14, FontWeight.w600)),
                const SizedBox(height: 3),
                Text(orEmpty(v.visitTypeName), style: emrT(12, FontWeight.w400, EmrC.ink2)),
                const SizedBox(height: 3),
                Text(_when(v), style: emrT(12, FontWeight.w400, EmrC.ink2)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          _button('Start Late', () => onStartLate(v), filled: true),
          const SizedBox(width: 8),
          _button('Reschedule', () => onReschedule(v)),
          const SizedBox(width: 8),
          _button('Missed Visit', () => onMissed(v)),
        ],
      ),
    );
  }

  Widget _button(String text, VoidCallback onPressed, {bool filled = false}) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: filled ? ColorManager.blueprime : ColorManager.white,
        side: BorderSide(color: ColorManager.blueprime),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(text,
          style: emrT(12, FontWeight.w600,
              filled ? ColorManager.white : ColorManager.blueprime)),
    );
  }
}

/// Asks why the visit is started late. Pops the reason, or null on cancel
/// (nothing is started then).
class _LateStartReasonDialog extends StatefulWidget {
  const _LateStartReasonDialog({required this.visit});
  final UnhandledVisit visit;

  @override
  State<_LateStartReasonDialog> createState() => _LateStartReasonDialogState();
}

class _LateStartReasonDialogState extends State<_LateStartReasonDialog> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _continue() {
    final text = _reason.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Enter the reason for starting late.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplate(
      width: 400,
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: AppPadding.p18),
      title: 'Start Late',
      body: [
        Text(
          '${orEmpty(widget.visit.patientName)}\n${_when(widget.visit)}',
          textAlign: TextAlign.center,
          style: EmrAppText.value,
        ),
        const SizedBox(height: AppSize.s20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Why is this visit being started late?', style: EmrAppText.label),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('late-start-reason'),
                controller: _reason,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                maxLength: 2000,
                style: EmrAppText.value,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: emrFieldDecoration('Reason'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(_error!, style: CommonErrorMsg.customTextStyle(context)),
                ),
            ],
          ),
        ),
      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(
            text: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AppSize.s20),
          CustomElevatedButton(text: 'Continue', onPressed: _continue),
        ],
      ),
    );
  }
}
