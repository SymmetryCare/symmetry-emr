import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/note_assignee_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/const_form_tap.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/physician_order_state.dart';

class PhysicianOrdersScreen extends StatefulWidget {
  final int patientId;
  final int chartId;
  final int episodeId;

  const PhysicianOrdersScreen({
    super.key,
    required this.patientId,
    required this.chartId,
    required this.episodeId,
  });

  @override
  State<PhysicianOrdersScreen> createState() => _PhysicianOrdersScreenState();
}

class _PhysicianOrdersScreenState extends State<PhysicianOrdersScreen> {
  PatientFormEmrData? _emrData;
  bool _isLoading = true;

  /// The orders the signed-in user can delete (saved, or submitted and still
  /// QA Pending, not sent for signature, and they are a manager or the
  /// clinician who made it), and where each
  /// order is with the physician.
  PhysicianOrdersAccess _access = const PhysicianOrdersAccess();

  @override
  void initState() {
    super.initState();
    _fetchData();
    // An order made, changed or deleted elsewhere (Plan of Care, Add
    // Medications, Edit Allergies) shows here without a page reload.
    physicianOrdersChanged.addListener(_reload);
  }

  @override
  void dispose() {
    physicianOrdersChanged.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (mounted) _fetchData();
  }

  Future<void> _fetchData() async {
    final result = await getPatientFormEMR(
      context:      context,
      patientId:    widget.patientId,
      chartId:      widget.chartId,
      episodeId:    widget.episodeId,
      formCategory: 'physician_orders',
      page:         1,
      limit:        9999,
    );
    PhysicianOrdersAccess access = const PhysicianOrdersAccess();
    if (mounted) {
      try {
        access = await getDeletablePhysicianOrders(context, widget.patientId,
            episodeId: widget.episodeId);
      } catch (_) {
        // No delete buttons when it cannot be checked.
      }
    }
    if (mounted) {
      setState(() {
        _emrData   = result;
        _access    = access;
        _isLoading = false;
      });
    }
  }

  /// Deletes an order not sent for signature and everything it added (5.3.2):
  /// its medications, allergies, diagnoses and interventions; what it changed
  /// is put back.
  Future<void> _deleteOrder(int patientFormId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final undone = await deletePhysicianOrderForm(context, patientFormId);
      // The list reloads from physicianOrdersChanged.
      messenger.showSnackBar(SnackBar(content: Text(orderDeletedMessage(undone))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PatienFormTapping>(
        builder: (context,prividerData,data) {
        return Container(
          color: ColorManager.white,
          padding: const EdgeInsets.all(AppPadding.p20),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Physician Order',
                          style: PatientsFormsHeadData.customTextStyle(context),
                        ),
                        const SizedBox(height: AppSize.s8),
                        Text(
                          _emrData != null
                              ? 'Total Records: ${_emrData!.total}'
                              : '',
                          style: PatientsFormsSubData.customTextStyle(context),
                        ),
                      ],
                    ),
                  ],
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
                        _OasisNoteRow(note: _emrData!.data[index],
                          state: _access.states[_emrData!.data[index].patientFormId],
                          verbal: _access.verbal.contains(_emrData!.data[index].patientFormId),
                          onDelete: _access.deletable.contains(_emrData!.data[index].patientFormId)
                              ? () => _deleteOrder(_emrData!.data[index].patientFormId)
                              : null,
                          onTapForm: () async {
                          await prividerData.onTap(context: context,
                              patientFormId: _emrData!.data[index].patientFormId,
                              ptId: _emrData!.data[index].patientId,
                              chartNo: _emrData!.data[index].chartId);
                          // Saved or submitted in the form: show its new status.
                          _reload();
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
  /// Set only on an order the user may delete (not QA approved, not sent for
  /// signature): the backend decides, so a submitted QA Pending order has one.
  final VoidCallback? onDelete;

  /// Where the order is with the physician (null: not known).
  final PhysicianOrderState? state;

  /// A verbal order: "VO ✓" next to Signed and QA (task 3.2).
  final bool verbal;
  const _OasisNoteRow({required this.note, required this.onTapForm, this.onDelete, this.state, this.verbal = false});

  /// Sent for signature / Signed / Rejected, or before Completed; an order
  /// not completed yet is a "Draft" (or "Submitted"), never "Pending".
  Widget? get _statusBadge {
    final badge = physicianOrderBadge(state);
    if (badge != null && !_isCompleted) {
      return PhysicianOrderBadgeEMR(label: badge.label, tooltip: badge.tooltip, tone: badge.tone);
    }
    if (_isCompleted) return null;
    final draft = unfinishedOrderBadge(state);
    return Tooltip(message: draft.tooltip, child: StatusBadgeEMR(status: NoteStatus.pending, label: draft.label));
  }

  bool get _isCompleted => isFormStatusCompleted(note.status);

  // first assigned staff that matches a role
  AssignedTo? _staffByRole(String role) =>
      note.assignedTo.where((a) => a.role == role).firstOrNull;

  QaState get _qaState => formQaState(note.status);
  bool get _hasCoded  => _staffByRole('Certified Coder') != null;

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
          NoteRowContentEMR(
            currentStep: note.currentStep,
            status: _isCompleted ? NoteStatus.completed : NoteStatus.pending,
            leadingBadges: [
              if (_isCompleted && _hasCoded) ...[
                const StatusBadgeEMR(status: NoteStatus.completed),
                const SizedBox(width: AppSize.s6),
              ],
              if (_isCompleted)
                if (physicianOrderBadge(state) case final b?) ...[
                PhysicianOrderBadgeEMR(label: b.label, tooltip: b.tooltip, tone: b.tone),
                const SizedBox(width: AppSize.s6),
              ],
              if (_qaState != QaState.none) ...[
                QaStateBadgeEMR(state: _qaState),
                const SizedBox(width: AppSize.s6),
              ],
              if (verbal) ...[
                const PhysicianOrderBadgeEMR(
                  label: 'VO',
                  tooltip: 'Verbal order: it counts as signed while it waits for the physician\'s signature.',
                  tone: OrderBadgeTone.done,
                ),
                const SizedBox(width: AppSize.s6),
              ],
            ],
            badgeBodyGap: AppSize.s6,
            statusBadge: _statusBadge,
            deleteButton: onDelete != null
                ? DeleteButtonEMR(
                    onTap: onDelete,
                    title: 'Delete Physician Order',
                    message: kDeleteOrderQuestion)
                : null,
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

                // Date (createdAt)
                Expanded(
                  flex: 2,
                  child: Text(
                    _formatDate(note.createdAt),
                    style: const TextStyle(
                        fontSize: FontSize.s12, color: Colors.black87),
                  ),
                ),

                // AI Summary
                Expanded(
                  flex: 2,
                  child: AiSummaryLinkEMR(
                  onTap: _isCompleted
                      ? () => showFormAiSummary(context, patientFormId: note.patientFormId)
                      : null,
                ),
                ),

                const SizedBox(width: AppSize.s16), // fixed: delete is an overlay, so rows stay aligned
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
