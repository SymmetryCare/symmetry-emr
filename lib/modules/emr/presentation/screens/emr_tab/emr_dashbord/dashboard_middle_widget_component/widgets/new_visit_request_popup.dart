import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_request_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
// removed in extraction: import 'package:prohealth/modules/hr/presentation/screens/onboarding/widgets/widgets/banking_tab_constant.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/new_visit_request_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_request_address_map_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'open_emr_patient.dart';

class NewVisitRequestPopup extends StatefulWidget {
  const NewVisitRequestPopup({super.key});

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

    showDialog(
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
                  showDialog(
                    context: context,
                    builder: (_) => const EMRSuccessPopup(
                      title: 'Approved',
                      message: 'All visits approved successfully.',
                    ),
                  );
                }
              } else {
                if (mounted) {
                  showDialog(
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
                showDialog(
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
    return StreamBuilder<RequestVisitResponseData?>(
      stream: _stream.stream,
      builder: (context, snapshot) {
        final visits = snapshot.data?.visits ?? [];
        return DialogueTemplateNoButtons(
          width:950,
          height: AppSize.s500,
          body: [
            if (visits.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CustomButtonTransparent(
                    width: 110,
                    text: "Approve all",
                    onPressed: () => _approveAll(visits),
                  ),
                ],
              ),
              const SizedBox(height: 15),
            ],
            if (!snapshot.hasData)
              SizedBox(
                height: 320,
                child: EmrLoadSwitch(
                  loading: true,
                  skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 5, padding: EdgeInsets.zero),
                  builder: (_) => const SizedBox.shrink(),
                ),
              )
            else if (visits.isEmpty)
              SizedBox(
                height: 320,
                child: Center(
                  child: Text(
                    'No visit requests found!',
                    style: AllNoDataAvailable.customTextStyle(context),
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 500),
                child: ScrollbarTheme(
                  data: ScrollbarThemeData(
                    thumbColor: WidgetStateProperty.all(ColorManager.mediumgrey),
                    trackColor: WidgetStateProperty.all(const Color(0xFFE5E7EB)),
                    thickness: WidgetStateProperty.all(6),
                    radius: const Radius.circular(10),
                    trackVisibility: WidgetStateProperty.all(true),
                  ),
                  child:  Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    child:ScrollConfiguration(
                      behavior: const ScrollBehavior().copyWith(scrollbars: false),
                      child:  ListView.builder(
                        controller: _scrollController,
                        shrinkWrap: true,
                        itemCount: visits.length,
                        itemBuilder: (ctx, i) => _VisitRequestRow(
                          visit: visits[i],
                          onRefresh: _load,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
          title: "New Visit Request",
        );
      },
    );
  }
}

// ─── Row Widget ───────────────────────────────────────────────────────────────

class _VisitRequestRow extends StatefulWidget {
  final RequestVisitData visit;
  final VoidCallback onRefresh;

  const _VisitRequestRow({
    required this.visit,
    required this.onRefresh,
  });

  @override
  State<_VisitRequestRow> createState() => _VisitRequestRowState();
}

/// Background of a visit request that has a note to read.
const kVisitRequestNoteFill = Color(0xFFFFF7E6);

class _VisitRequestRowState extends State<_VisitRequestRow> {
  bool _showNote = false;
  bool _isApproving = false;
  bool _isRejecting = false;
  bool _addressHover = false;

  void _openAddressMap(RequestVisitData v) {
    showDialog(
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
          child: Icon(Icons.info_outline, size: 15, color: ColorManager.blueprime),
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
              EmrAvatar(url: v.patientImage, name: v.patientName, radius: 20),
              SizedBox(width: 8,),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(v.patientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: FontSize.s12,
                                  color: ColorManager.mediumgrey,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 4),
                        _aiSummaryButton(v),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text('MRN: ${v.mrn}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: FontSize.s11,
                            color: ColorManager.mediumgrey,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 3),
                    Text('${v.patientAge}y | ${v.genderName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: FontSize.s11,
                            color: ColorManager.mediumgrey,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(v.primaryDiagnosisName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF795548))),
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
                            Icon(Icons.location_on, color: ColorManager.blueprime, size: 16),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                v.patientAddress.isNotEmpty
                                    ? v.patientAddress
                                    : 'Address not available',
                                style: TextStyle(
                                    fontSize: FontSize.s11,
                                    color: _addressHover
                                        ? ColorManager.blueprime
                                        : ColorManager.faintGrey,
                                    decoration: _addressHover
                                        ? TextDecoration.underline
                                        : TextDecoration.none,
                                    decorationColor: ColorManager.blueprime,
                                    fontWeight: FontWeight.w600),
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
                  'Wait Timeframe:',
                  _formatTimeframe(v.visitTimeframeFrom, v.visitTimeframeTo),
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
          onTap: () => showDialog(
            context: context,
            builder: (_) => VisitRequestApprovePopup(
              visitId: widget.visit.visitId,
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
            ),
          ),
        ),
        const SizedBox(width: 8),

        // ── Reject button ────────────────────────────────────────────────
        _actionBtn(
          label: 'Reject',
          bg: Colors.white,
          fg: const Color(0xFFDC2626),
          border: const Color(0xFFDC2626),
          onTap: _isRejecting
              ? () {}
              : () => showDialog(
            context: context,
            builder: (_) => VisitRequestRejectPopup(
              visitId: widget.visit.visitId,
              onRefresh: widget.onRefresh,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoteView(RequestVisitData v) {
    final noteText = v.visitNote.trim();
    final hasNote = noteText.isNotEmpty;
    return SizedBox(
      height: 61,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Note :',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFBF360C))),
              GestureDetector(
                onTap: () => setState(() => _showNote = false),
                child: const Icon(Icons.close, size: 20, color: Colors.black45),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            hasNote ? noteText : 'No Note here',
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade700,
              fontStyle: hasNote ? FontStyle.normal : FontStyle.italic,
            ),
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
              style: TextStyle(
                  fontSize: FontSize.s12,
                  color: ColorManager.mediumgrey,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: FontSize.s11,
                  color: ColorManager.faintGrey,
                  fontWeight: FontWeight.w600),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: border != null ? Border.all(color: border, width: 1) : null,
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12, color: fg, fontWeight: FontWeight.w500)),
      ),
    );
  }
}