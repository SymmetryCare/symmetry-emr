import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_request_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
// removed in extraction: import 'package:prohealth/modules/hr/presentation/screens/onboarding/widgets/widgets/banking_tab_constant.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/new_visit_request_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_request_address_map_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'open_emr_patient.dart';

class NewVisitRequestPopup extends StatefulWidget {
  const NewVisitRequestPopup({super.key, this.debugData});

  /// Tests only: show these requests instead of loading them from the API.
  @visibleForTesting
  final RequestVisitResponseData? debugData;

  @override
  State<NewVisitRequestPopup> createState() => _NewVisitRequestPopupState();
}

class _NewVisitRequestPopupState extends State<NewVisitRequestPopup> {
  final _stream = StreamController<RequestVisitResponseData?>();
  final _scrollController = ScrollController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _stream.close();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.debugData != null) {
      _stream.add(widget.debugData);
      return;
    }
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      final data = await getRequestVisitList(
        context,
        clinicianId: clinicianId,
        visitStatus: 'pending',
        patientName: 'all',
      );
      if (mounted) _stream.add(data);
    } catch (e) {
      print("Error loading visits: $e");
      if (mounted) _stream.add(null);
    }
  }

  Future<void> _approveAll(List<RequestVisitData> visits) async {
    final visitIds = visits.map((v) => v.visitId).toList();

    showEmrCardDialog(
      context: context,
      builder: (BuildContext ctx) {
        return ConfirmPopup(
          title: 'Approve all requests?',
          message: visitIds.length == 1
              ? 'The visit request will be approved and added to the schedule.'
              : 'All ${visitIds.length} visit requests will be approved and added to the schedule.',
          confirmText: 'Approve all',
          icon: Icons.done_all_rounded,
          onCancel: () => Navigator.pop(ctx),
          onConfirm: () async {
            Navigator.pop(ctx);
            setState(() => _isLoading = true);
            try {
              final result = await approveAllVisits(context, visitIds);
              if (result.success) {
                await _load();
                if (mounted) {
                  showEmrCardDialog(
                    context: context,
                    builder: (_) => const EMRSuccessPopup(
                      title: 'Approved',
                      message: 'All visits approved successfully.',
                    ),
                  );
                }
              } else {
                if (mounted) {
                  showEmrCardDialog(
                    context: context,
                    builder: (_) => EMRFailedPopup(
                      title: 'Failed',
                      message: result.message.isNotEmpty
                          ? result.message
                          : 'Failed to approve visits.',
                    ),
                  );
                }
              }
            } catch (e) {
              print("Error $e");
              if (mounted) {
                showEmrCardDialog(
                  context: context,
                  builder: (_) => EMRFailedPopup(
                    title: "Couldn't approve",
                    message: friendlyApiError(e),
                  ),
                );
              }
            } finally {
              if (mounted) setState(() => _isLoading = false);
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Same size as the other dashboard card dialogs (Late / Today's
    // Documentation, Needs Correction, Auth): the screen less 200 px a side
    // and 20 px top and bottom.
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 20.0, horizontal: emrCardPopupSideMargin(context)),
      child: StreamBuilder<RequestVisitResponseData?>(
        stream: _stream.stream,
        builder: (context, snapshot) {
          final visits = snapshot.data?.visits ?? [];
          return DialogueTemplateNoButtons(
            width: double.infinity,
            height: double.infinity,
            title: "New Visit Request",
            body: const [],
            expandedBody: Padding(
              padding: const EdgeInsets.fromLTRB(12, 17, 12, 12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final scale = emrDialogScale(constraints);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (visits.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          // Same font and size as the dialog's rows.
                          child: EmrDialogFullText(
                            scale: scale,
                            child: CustomButtonTransparent(
                              width: math.max(92 * scale, 104),
                              height: 29 * scale,
                              verticalPadding: 0,
                              text: "Approve all",
                              style: EmrDialogText.cell(scale,
                                  color: ColorManager.blueprime),
                              onPressed: () => _approveAll(visits),
                            ),
                          ),
                        ),
                        SizedBox(height: 12 * scale),
                      ],
                      Expanded(
                        child: EmrDialogFullText(scale: scale, child: !snapshot.hasData
                            ? EmrLoadSwitch(
                                loading: true,
                                skeleton: const EmrPanelShimmer(
                                    kind: EmrSkeleton.rows,
                                    count: 5,
                                    padding: EdgeInsets.zero),
                                builder: (_) => const SizedBox.shrink(),
                              )
                            : visits.isEmpty
                                ? Center(
                                    child: Text(
                                      'No visit requests found!',
                                      style: AllNoDataAvailable.customTextStyle(
                                          context),
                                    ),
                                  )
                                : EmrScrollbar(
                                    controller: _scrollController,
                                    scale: scale,
                                    child: ListView.builder(
                                      controller: _scrollController,
                                      padding: EdgeInsets.only(
                                          right: EmrScrollbar.gutter(scale)),
                                      itemCount: visits.length,
                                      itemBuilder: (ctx, i) => _VisitRequestRow(
                                        visit: visits[i],
                                        scale: scale,
                                        onRefresh: _load,
                                      ),
                                    ),
                                  )),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Text/layout scale of a dashboard card dialog body: the same formula as
/// Late / Today's Documentation and Needs Correction, so the text matches.
double emrDialogScale(BoxConstraints constraints) => math
    .min(constraints.maxWidth / 810, constraints.maxHeight / 555)
    .clamp(.8, kEmrDialogMaxScale)
    .toDouble();

// ─── Row Widget ───────────────────────────────────────────────────────────────

class _VisitRequestRow extends StatefulWidget {
  final RequestVisitData visit;
  final double scale;
  final VoidCallback onRefresh;

  const _VisitRequestRow({
    required this.visit,
    required this.scale,
    required this.onRefresh,
  });

  @override
  State<_VisitRequestRow> createState() => _VisitRequestRowState();
}

/// Background of a visit request that has a note to read.
const kVisitRequestNoteFill = Color(0xFFFFF7E6);

class _VisitRequestRowState extends State<_VisitRequestRow> {
  /// The dialog's text scale ([emrDialogScale]).
  double get _kScale => widget.scale;

  /// Fixed sizes (avatar, icons) were laid out for a text scale of 1.2.
  double get _r => _kScale / 1.2;

  bool _showNote = false;
  bool _isApproving = false;
  bool _isRejecting = false;
  bool _addressHover = false;

  void _openAddressMap(RequestVisitData v) {
    showEmrCardDialog(
      context: context,
      builder: (_) => VisitRequestAddressMapPopup(
        load: (date) => getVisitRequestMap(context, v.visitId, date),
        date: ClinicTime.parse(v.visitTimeframeFrom) ?? DateTime.now(),
      ),
    );
  }

  /// The "i": an AI summary of the patient in categories (no approve/reject
  /// advice), with a link to the patient's chart.
  Widget _aiSummaryButton(RequestVisitData v) {
    return Tooltip(
      message: 'AI summary of the patient',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showPatientAiSummary(
          context,
          patientId: v.ptId,
          openChart: () async {
            // Closes this summary and the New Visit Request popup.
            final opened = await openEmrPatient(context, v.ptId, closeRoutes: 2, notifyNotFound: false);
            return opened ? null : "This patient is not in your Patients list yet, so the chart can't be opened.";
          },
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(Icons.info_outline, size: 15 * _r, color: ColorManager.blueprime),
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '??';
  }

  String _formatDate(String isoString) {
    final dt = ClinicTime.parse(isoString);
    if (dt == null) return isoString;
    return '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  String _formatTimeframe(String from, String to) {
    final f = ClinicTime.parse(from);
    final t = ClinicTime.parse(to);
    if (f == null || t == null) return '';
    String fmt(DateTime d) =>
        '${d.month.toString().padLeft(2, '0')}/'
            '${d.day.toString().padLeft(2, '0')}/'
            '${d.year}';
    return '${fmt(f)}-${fmt(t)}';
  }


  @override
  Widget build(BuildContext context) {
    final v = widget.visit;
    final initials = _initials(v.patientName);
    // Only a request with a note is tinted and flips to it (ProHealth design).
    final hasNote = v.visitNote.trim().isNotEmpty;

    return GestureDetector(
      onTap: hasNote ? () => setState(() => _showNote = !_showNote) : null,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: _showNote || !hasNote ? Colors.white : kVisitRequestNoteFill,
              border: Border(
                  bottom: BorderSide(color: Colors.grey.shade400, width: 1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: _showNote
                ? _buildNoteView(v)
                : _buildCardView(v, initials),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildCardView(RequestVisitData v, String initials) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // ── Patient info ─────────────────────────────────────────────────────
        Expanded(
          flex: 3,
          child: Row(
            children: [
              EmrPatientTap(
                patientId: v.ptId,
                child: EmrAvatar(url: v.patientImage, name: v.patientName, radius: 20 * _r),
              ),
              SizedBox(width: 8,),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: EmrPatientTap(
                            patientId: v.ptId,
                            child: Text(v.patientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: EmrDialogText.name(_kScale)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        _aiSummaryButton(v),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text('MRN: ${v.mrn}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EmrDialogText.detail(_kScale)),
                    const SizedBox(height: 3),
                    Text('${v.patientAge}y | ${v.genderName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EmrDialogText.detail(_kScale)),
                    const SizedBox(height: 3),
                    Text(v.primaryDiagnosisName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: EmrDialogText.diagnosis(_kScale)),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Middle info block (top-aligned) ────────────────────────────────
        Expanded(
          flex: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _infoColumn('Visit Type:', v.visitType)),
              Expanded(flex: 2, child: _infoColumn('Visit Date:', _formatDate(v.visitTimeframeFrom))),

              // ── Address (opens the map) ──────────────────────────────────
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Tooltip(
                    message: 'View on map',
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (_) => setState(() => _addressHover = true),
                      onExit: (_) => setState(() => _addressHover = false),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openAddressMap(v),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.location_on, color: ColorManager.blueprime, size: 16 * _r),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                v.patientAddress.isNotEmpty
                                    ? v.patientAddress
                                    : 'Address not available',
                                style: EmrDialogText.cell(_kScale,
                                        color: _addressHover
                                            ? ColorManager.blueprime
                                            : EmrDialogText.ink)
                                    .copyWith(
                                        decoration: _addressHover
                                            ? TextDecoration.underline
                                            : TextDecoration.none,
                                        decorationColor: ColorManager.blueprime),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                flex: 3,
                child: _infoColumn(
                  'Visit Time Frame:',
                  v.timeFrameFrom.isNotEmpty && v.timeFrameTo.isNotEmpty
                      ? _formatTimeframe(v.timeFrameFrom, v.timeFrameTo)
                      : _formatTimeframe(v.visitTimeframeFrom, v.visitTimeframeTo),
                ),
              ),
              Expanded(flex: 2, child: _infoColumn('Request Type:', v.requestType ?? 'N/A')),
            ],
          ),
        ),

        // ── Approve button ───────────────────────────────────────────────────
        _actionBtn(
          label: 'Approve',
          bg: ColorManager.blueprime,
          fg: Colors.white,
          onTap: () => showEmrCardDialog(
            context: context,
            builder: (_) => VisitRequestApprovePopup(
              visitId: widget.visit.visitId,
              patientId: v.ptId,
              onRefresh: widget.onRefresh,
              patientName: v.patientName,
              mrn: v.mrn,
              patientAge: v.patientAge,
              genderName: v.genderName,
              primaryDiagnosisName: v.primaryDiagnosisName,
              patientAddress: v.patientAddress,
              visitType: v.visitType,
              requestType: v.requestType ?? 'N/A',
              visitTimeframeFrom: v.visitTimeframeFrom,
              visitTimeframeTo: v.visitTimeframeTo,
              timeFrameFrom: v.timeFrameFrom,
              timeFrameTo: v.timeFrameTo,
              canApproveDifferentDay: v.canApproveDifferentDay,
              patientImage: v.patientImage,
            ),
          ),
        ),
        const SizedBox(width: 8),

        // ── Reject button (an X for a Pending auto-assign request) ────────
        if (v.autoAssignRequest)
          _closeBtn(onTap: _isRejecting ? () {} : _openReject)
        else
          _actionBtn(
            label: 'Reject',
            bg: Colors.white,
            fg: const Color(0xFFDC2626),
            border: const Color(0xFFDC2626),
            onTap: _isRejecting ? () {} : _openReject,
          ),
      ],
    );
  }

  Widget _buildNoteView(RequestVisitData v) {
    final noteText = v.visitNote.trim();
    final hasNote = noteText.isNotEmpty;
    return SizedBox(
      height: 61 * _r,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // As the note card in the documentation dialogs (EmrNoteFlip).
              Text('Note :',
                  style: EmrDialogText.name(_kScale).copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFBF360C))),
              GestureDetector(
                onTap: () => setState(() => _showNote = false),
                child: Icon(Icons.close, size: 20 * _r, color: Colors.black45),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            hasNote ? noteText : 'No Note here',
            style: EmrDialogText.cell(_kScale,
                    color: const Color(0xFF616161), weight: FontWeight.w400)
                .copyWith(
                    fontStyle: hasNote ? FontStyle.normal : FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _infoColumn(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: EmrDialogText.header(_kScale)),
          const SizedBox(height: 2),
          Text(value,
              style: EmrDialogText.cell(_kScale),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  void _openReject() => showEmrCardDialog(
        context: context,
        builder: (_) => VisitRequestRejectPopup(
          visitId: widget.visit.visitId,
          onRefresh: widget.onRefresh,
        ),
      );

  Widget _closeBtn({required VoidCallback onTap}) {
    return Tooltip(
      message: 'Decline this request',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.all(6 * _r),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFDC2626), width: 1),
          ),
          child: Icon(Icons.close, size: 16 * _r, color: const Color(0xFFDC2626)),
        ),
      ),
    );
  }

  Widget _actionBtn({
    required String label,
    required Color bg,
    required Color fg,
    Color? border,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10 * _r, vertical: 7 * _r),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: border != null ? Border.all(color: border, width: 1) : null,
        ),
        child: Text(label, style: EmrDialogText.cell(_kScale, color: fg)),
      ),
    );
  }
}