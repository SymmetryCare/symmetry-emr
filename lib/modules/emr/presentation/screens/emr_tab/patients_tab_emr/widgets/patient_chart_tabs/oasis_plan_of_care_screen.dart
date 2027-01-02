import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/note_assignee_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/const_form_tap.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';


class OasisPlanOfCareScreen extends StatefulWidget {
  final int patientId;
  final int chartId;
  final int episodeId;

  const OasisPlanOfCareScreen({
    super.key,
    required this.patientId,
    required this.chartId,
    required this.episodeId,
  });

  @override
  State<OasisPlanOfCareScreen> createState() => _OasisPlanOfCareScreenState();
}

class _OasisPlanOfCareScreenState extends State<OasisPlanOfCareScreen> {
  PatientFormEmrData? _emrData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final result = await getPatientFormEMR(
      context:      context,
      patientId:    widget.patientId,
      chartId:      widget.chartId,
      episodeId:    widget.episodeId,
      formCategory: 'oasis_plan_of_care',
      page:         1,
      limit:       9999,
    );
    if (mounted) {
      setState(() {
        _emrData   = result;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PatienFormTapping>(
      builder: (context,prividerData,data) {
        return Container(
          color: ColorManager.white,
          padding: const EdgeInsets.all( AppPadding.p20),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OASIS/Plan Of Care',
                  style: PatientsFormsHeadData.customTextStyle(context),
                ),
                const SizedBox(height: AppSize.s8),
                Text(
                  _emrData != null
                      ? 'Total Records: ${_emrData!.total}'
                      : '',
                  style: PatientsFormsSubData.customTextStyle(context),
                ),
                const SizedBox(height: AppSizeConst.A20),

                // ── loading / empty / list ──
                EmrLoadSwitch(
                  loading: _isLoading,
                  skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 4, height: 280, padding: EdgeInsets.zero),
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                if (_emrData == null || _emrData!.data.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppPadding.p50),
                    child: Center(child: Text('No records found!',
                    style: AllNoDataAvailable.customTextStyle(context),)),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _emrData!.data.length,
                    separatorBuilder: (_, __) => const Divider(
                        height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                    itemBuilder: (context, index) =>
                        _OasisNoteRow(note: _emrData!.data[index], onTapForm: () {
                          prividerData.onTap(context: context,
                              patientFormId: _emrData!.data[index].patientFormId,
                              ptId: _emrData!.data[index].patientId,
                              chartNo: _emrData!.data[index].chartId);
                        },),
                  ),
                  ]),
                ),
              ],
            ),
        );
      }
    );
  }
}

// ─────────────────────────────────────────────

class _OasisNoteRow extends StatelessWidget {
  final FormEMRData note;
  final VoidCallback onTapForm;
  const _OasisNoteRow({required this.note, required this.onTapForm});

  bool get _isCompleted => isFormStatusCompleted(note.status);

  // first assigned staff that matches a role
  AssignedTo? _staffByRole(String role) =>
      note.assignedTo.where((a) => a.role == role).firstOrNull;

  QaState get _qaState => formQaState(note.status);
  // Coded once the coder marked it coded (checklist 4.3); older rows without
  // the date fall back to having a coder on it.
  bool get _hasCoded  => note.codedAt != null || _staffByRole('Certified Coder') != null;

  @override
  Widget build(BuildContext context) {
    final provider = noteProvider(note.assignedTo);

    return ListViewContainerConstantEMR(
      paddingLeft:   AppPadding.p60,
      marginRight:   AppPadding.p30,
      paddingBottom: AppPadding.p8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── status badges ──
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (note.currentStep case final step?) ...[
                CurrentStepEMR(step: step),
                const SizedBox(width: AppSize.s6),
              ],
              if (_hasCoded) ...[
                const PhysicianOrderBadgeEMR(
                  label: 'Coded',
                  tooltip: 'The coder marked this OASIS coded.',
                  tone: OrderBadgeTone.done,
                ),
                const SizedBox(width: AppSize.s6),
              ],
              if (_qaState != QaState.none) ...[
                QaStateBadgeEMR(state: _qaState),
                const SizedBox(width: AppSize.s6),
              ],
              if (note.planOfCare != null) ...[
                _PlanOfCareBadge(poc: note.planOfCare!),
                const SizedBox(width: AppSize.s6),
              ],
              StatusBadgeEMR(
                status: _isCompleted ? NoteStatus.completed : NoteStatus.pending,
              ),
            ],
          ),
          const SizedBox(height: AppSize.s6),

          // ── row content ──
          Padding(
            padding: const EdgeInsets.only(right: 40.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Title
                Expanded(
                  flex: 3,
                  child: InkWell(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onTap: onTapForm,
                    child: Text(
                      note.formName,
                      style: TextStyle(
                        fontSize:        FontSize.s13,
                        fontWeight:      FontWeight.w500,
                        color:           ColorManager.blueprime,
                        decoration:      TextDecoration.underline,
                        decorationColor: ColorManager.blueprime,
                      ),
                    ),
                  ),
                ),

                // Avatar + Provider name
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      CircleAvatarListViewData(
                        name:    provider?.name ?? '',
                        bgColor: provider?.color.replaceAll("#", "") ?? '',
                        abrivation: provider?.abbreviation ?? '',
                      ),
                      const SizedBox(width: AppSize.s6),
                      Flexible(
                        child: Text(
                          orEmpty(provider?.name, fallback: kUnassigned),
                          style: const TextStyle(
                              fontSize: FontSize.s12, color: Colors.black87),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                // Date (createdAt), then when it was coded and QA approved
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatDate(note.createdAt),
                        style: const TextStyle(
                            fontSize: FontSize.s12, color: Colors.black87),
                      ),
                      if (note.codedAt != null)
                        Text('Coded ${_formatDate(note.codedAt!)}',
                            style: const TextStyle(fontSize: FontSize.s10, color: Colors.black54)),
                      if (note.qaApprovedAt != null)
                        Text('QA ${_formatDate(note.qaApprovedAt!)}',
                            style: const TextStyle(fontSize: FontSize.s10, color: Colors.black54)),
                    ],
                  ),
                ),

                // AI Summary
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => showFormAiSummary(context, patientFormId: note.patientFormId),
                    child: Text(
                      'AI Summary',
                      style: TextStyle(
                        fontSize:        FontSize.s12,
                        color:           ColorManager.blueprime,
                        fontWeight:      FontWeight.w500,
                        decoration:      TextDecoration.underline,
                        decorationColor: ColorManager.blueprime,
                      ),
                    ),
                  ),
                ),

                // Delete (pending only)
                if (!_isCompleted)
                  GestureDetector(
                    onTap: () {},
                    child: Icon(Icons.delete_outline,
                        size: AppSize.s16, color: ColorManager.redDark),
                  )
                else
                  const SizedBox(width: AppSize.s28),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Converts ISO date string → MM/DD/YYYY
  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return iso;
    }
  }
}

/// Where the OASIS's Plan of Care is: with the Clinical Manager and QA, with
/// the physician for signature, signed, or rejected by the physician.
class _PlanOfCareBadge extends StatelessWidget {
  final PlanOfCareInfo poc;
  const _PlanOfCareBadge({required this.poc});

  @override
  Widget build(BuildContext context) {
    if (!poc.reviewed) {
      return const PhysicianOrderBadgeEMR(
        label: 'POC In Review',
        tooltip: 'The Plan of Care is with the Clinical Manager and QA.',
        tone: OrderBadgeTone.waiting,
      );
    }
    if (poc.signed) {
      return const PhysicianOrderBadgeEMR(
        label: 'POC Signed',
        tooltip: 'The physician signed the Plan of Care.',
        tone: OrderBadgeTone.done,
      );
    }
    if (poc.rejected) {
      return const PhysicianOrderBadgeEMR(
        label: 'POC Rejected',
        tooltip: 'The physician rejected the Plan of Care.',
        tone: OrderBadgeTone.rejected,
      );
    }
    return const PhysicianOrderBadgeEMR(
      label: 'POC Sent for Signature',
      tooltip: 'QA approved the Plan of Care. It is waiting for the physician\'s signature.',
      tone: OrderBadgeTone.waiting,
    );
  }
}
