import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/form_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/note_assignee_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/const_form_tap.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/patient_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_form_emr_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';


/// The timeline in date order, earliest first (the date each row shows,
/// [FormEMRData.createdAt]). Rows with the same date keep the API's order;
/// rows whose date can't be read go last.
List<FormEMRData> visitTimelineEarliestFirst(List<FormEMRData> rows) {
  final indexed = [
    for (var i = 0; i < rows.length; i++)
      (i: i, row: rows[i], at: DateTime.tryParse(rows[i].createdAt)),
  ];
  indexed.sort((a, b) {
    if (a.at == null || b.at == null) {
      if (a.at != null) return -1;
      if (b.at != null) return 1;
      return a.i.compareTo(b.i);
    }
    final byDate = a.at!.compareTo(b.at!);
    return byDate != 0 ? byDate : a.i.compareTo(b.i);
  });
  return [for (final e in indexed) e.row];
}

class VisitTimelineScreen extends StatefulWidget {
  final int patientId;
  final int chartId;
  final int episodeId;

  const VisitTimelineScreen({
    super.key,
    required this.patientId,
    required this.chartId,
    required this.episodeId,
  });

  @override
  State<VisitTimelineScreen> createState() => _VisitTimelineScreenState();
}

class _VisitTimelineScreenState extends State<VisitTimelineScreen> {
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
      formCategory: 'visit-timeline',
      page:         1,
      limit:        9999,
    );
    if (mounted) {
      setState(() {
        _emrData   = result == null
            ? null
            : PatientFormEmrData(
                category: result.category,
                data:     visitTimelineEarliestFirst(result.data),
                total:    result.total,
                page:     result.page,
                limit:    result.limit,
              );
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
          child: Padding(
            padding: const EdgeInsets.all(AppPadding.p20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visit Timeline',
                  style: PatientsFormsHeadData.customTextStyle(context),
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
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _emrData!.data.length,
                    itemBuilder: (context, index) => ListViewContainerConstantEMR(
                      marginRight: AppPadding.p20,
                      child: _VisitTimelineNoteRow(note: _emrData!.data[index],onTapForm: () {
                        prividerData.onTap(context: context,
                            patientFormId: _emrData!.data[index].patientFormId,
                            ptId: _emrData!.data[index].patientId,
                            chartNo: _emrData!.data[index].chartId);
                      },),
                    ),
                  ),
                  ]),
                ),
              ],
            ),
          ),
        );
      }
    );
  }
}

class _VisitTimelineNoteRow extends StatelessWidget {
  final FormEMRData note;
  final VoidCallback onTapForm;
  const _VisitTimelineNoteRow({required this.note, required this.onTapForm});

  bool get _isCompleted => isFormStatusCompleted(note.status);

  QaState get _qaState => formQaState(note.status);

  AssignedTo? get _provider => noteProvider(note.assignedTo);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        NoteRowContentEMR(
          status: _isCompleted ? NoteStatus.completed : NoteStatus.pending,
          leadingBadges: [
            if (_qaState != QaState.none) ...[
              QaStateBadgeEMR(state: _qaState),
              const SizedBox(width: AppSize.s8),
            ],
          ],
          deleteButton: _isCompleted ? null : const DeleteButtonEMR(),
          padding: const EdgeInsets.symmetric(
              vertical: AppPadding.p8, horizontal: AppPadding.p60),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Note title
              Expanded(
                flex: 2,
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

              // Avatar + provider name
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    CircleAvatarListViewData(
                      name:       _provider?.name ?? '',
                      bgColor:    _provider?.color.replaceAll("#", "") ?? '',
                      abrivation: _provider?.abbreviation ?? '',
                    ),
                    const SizedBox(width: AppSize.s6),
                    Flexible(
                      child: Text(
                        orEmpty(_provider?.name, fallback: kUnassigned),
                        style: const TextStyle(
                            fontSize: FontSize.s12, color: Colors.black87),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // Date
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
                flex: 1,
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
        const SizedBox(height: AppSize.s12),
      ],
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
