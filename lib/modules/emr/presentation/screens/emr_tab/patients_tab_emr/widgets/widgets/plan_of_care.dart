import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'constant_components.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'widgets_poc/const_components.dart';
import 'widgets_poc/poc_async.dart';
import 'widgets_poc/poc_activities_permitted/poc_activities_permitted.dart';
import 'widgets_poc/poc_advance_directives/poc_advance_directives.dart';
import 'widgets_poc/poc_allergies/poc_allergies.dart';
import 'widgets_poc/poc_current_view_dialog.dart';
import 'widgets_poc/poc_diagnosis/poc_diagnosis_popup.dart';
import 'widgets_poc/poc_discharge_planning/poc_discharge_planning.dart';
import 'widgets_poc/poc_dme_supplies/poc_dme_supplies.dart';
import 'widgets_poc/poc_eligibility/poc_eligibility.dart';
import 'widgets_poc/poc_frequencies/poc_frequencies.dart';
import 'widgets_poc/poc_functional_limitations/poc_functional_limitations.dart';
import 'widgets_poc/poc_interventions_goals/poc_interventions_goals.dart';
import 'widgets_poc/poc_medications/poc_medications.dart';
import 'widgets_poc/poc_mental_status/poc_mental_status.dart';
import 'widgets_poc/poc_nutritional_requirements/poc_nutritional_requirements.dart';
import 'widgets_poc/poc_prognosis/poc_prognosis.dart';
import 'widgets_poc/poc_rehab_potential/poc_rehab_potential.dart';
import 'widgets_poc/poc_safety_measures/poc_safety_measures.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// Plan of Care — opened from the "Plan of Care" button on a patient's
/// details header. Left: patient card + section list. Right: the section.
///
/// Built from the shared EMR pieces (PatientBreadcrumbEMR, CustomIconButtonConst,
/// EmrAvatar, CareTeamTagEMR, emrCardDecoration, SectionHeaderPOC) so it
/// matches Alerts / Protocols / the patient header.
///
/// Wide (>= 1000 px): side column. Narrow: patient card + horizontal section
/// tabs stack above the content.
class PlanOfCareScreen extends StatefulWidget {
  final int ptId;
  const PlanOfCareScreen({super.key, required this.ptId});

  @override
  State<PlanOfCareScreen> createState() => _PlanOfCareScreenState();
}

class _PlanOfCareScreenState extends State<PlanOfCareScreen> {
  static const List<String> _tabs = [
    'Eligibility',
    'Diagnosis',
    'Medications',
    'DME/Supplies',
    'Safety Measures',
    'Nutritional Requirements',
    'Allergies',
    'Functional Limitations',
    'Activities Permitted',
    'Mental Status',
    'Prognosis',
    'Interventions/Goals',
    'Advance Directives',
    'Rehab Potential',
    'Discharge Planning',
    'Frequencies',
  ];

  // Opens on Diagnosis, as in the design.
  int _selectedTab = 1;

  Widget _tabContent(int index) {
    switch (index) {
      case 0:  return const PocEligibility();
      case 1:  return _PocDiagnosisTable(ptId: widget.ptId);
      case 2:  return const PocMedications();
      case 3:  return const PocDmeSupplies();
      case 4:  return const PocSafetyMeasures();
      case 5:  return const PocNutritionalRequirements();
      case 6:  return const PocAllergies();
      case 7:  return const PocFunctionalLimitations();
      case 8:  return const PocActivitiesPermitted();
      case 9:  return const PocMentalStatus();
      case 10: return const PocPrognosis();
      case 11: return const PocInterventionsGoals();
      case 12: return const PocAdvanceDirectives();
      case 13: return const PocRehabPotential();
      case 14: return const PocDischargePlanning();
      default: return const PocFrequencies();
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<EMRNavigationController>();
    final name = nav.pocPatientName.isNotEmpty
        ? nav.pocPatientName
        : (nav.selectedPatient?.name ?? '');

    return PocScope(
      ptId: widget.ptId,
      child: Container(
      color: Colors.white,
      child: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 1000;
        final hPad = c.maxWidth >= 600 ? AppPadding.p40 : AppPadding.p16;

        final breadcrumb = PatientBreadcrumbEMR(
          patientName: name,
          current: 'Plan of Care',
          onPatients: () {
            nav.closePlanOfCare();
            nav.closePatientDetail();
          },
          onPatient: nav.closePlanOfCare,
        );
        final viewPoc = CustomIconButtonConst(
          icon: Icons.visibility,
          text: 'View Current POC',
          width: 180,
          onPressed: () =>
              showCurrentPocDialog(context, ptId: widget.ptId, patientName: name),
        );
        final header = Padding(
          padding: EdgeInsets.fromLTRB(hPad, AppPadding.p10, hPad, AppPadding.p10),
          child: c.maxWidth >= 560
              ? Row(children: [
                  Expanded(child: breadcrumb),
                  const SizedBox(width: AppSize.s16),
                  viewPoc,
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [breadcrumb, viewPoc],
                ),
        );

        final card = _PocPatientCard(
          name: name,
          status: nav.pocPatientStatus,
          imgUrl: nav.pocImgUrl,
          careTeam: nav.pocCareTeam,
          compact: !wide,
        );

        if (wide) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Left column ──────────────────────────────────
                    Padding(
                      padding: EdgeInsets.only(left: hPad),
                      child: SizedBox(
                        width: 240,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              card,
                              const SizedBox(height: AppSize.s12),
                              Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    right: BorderSide(color: EmrC.line, width: 1.5),
                                  ),
                                ),
                                padding: const EdgeInsets.only(right: AppPadding.p20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _PocBackButton(onTap: nav.closePlanOfCare),
                                    for (int i = 0; i < _tabs.length; i++)
                                      _PocSideTab(
                                        label: _tabs[i],
                                        selected: i == _selectedTab,
                                        onTap: () => setState(() => _selectedTab = i),
                                      ),
                                    const SizedBox(height: AppSize.s40),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSize.s20),
                    // ── Right content ────────────────────────────────
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: hPad - AppPadding.p20),
                        child: KeyedSubtree(
                          key: ValueKey(_selectedTab),
                          child: _tabContent(_selectedTab),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        // ── Narrow layout ───────────────────────────────────────────
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: Row(
                children: [
                  _PocBackButton(onTap: nav.closePlanOfCare, compact: true),
                  const SizedBox(width: AppSize.s12),
                  Expanded(child: card),
                ],
              ),
            ),
            const SizedBox(height: AppSize.s12),
            SizedBox(
              height: 42,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                scrollDirection: Axis.horizontal,
                itemCount: _tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSize.s6),
                itemBuilder: (_, i) => _PocChipTab(
                  label: _tabs[i],
                  selected: i == _selectedTab,
                  onTap: () => setState(() => _selectedTab = i),
                ),
              ),
            ),
            const Divider(height: 1, color: EmrC.line),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(_selectedTab),
                child: _tabContent(_selectedTab),
              ),
            ),
          ],
        );
      }),
      ),
    );
  }
}

// ── Patient card (status ribbon, photo, name, discipline tags) ───────────────
class _PocPatientCard extends StatelessWidget {
  final String name;
  final String status;
  final String imgUrl;
  final List<String> careTeam;
  final bool compact;
  const _PocPatientCard({
    required this.name,
    required this.status,
    required this.imgUrl,
    required this.careTeam,
    this.compact = false,
  });

  static Color statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'resumption': return EmrC.onTheWay;
      case 'discharge':
      case 'discharged': return EmrC.missed;
      case 'pending':    return const Color(0xFFF9A825);
      default:           return EmrC.completed;
    }
  }

  Widget _tags() => Wrap(
        spacing: AppSize.s6,
        runSpacing: AppSize.s6,
        alignment: compact ? WrapAlignment.start : WrapAlignment.center,
        children: [for (final t in careTeam) CareTeamTagEMR(t.toUpperCase())],
      );

  @override
  Widget build(BuildContext context) {
    final label = status.isNotEmpty ? status : 'Admitted';
    final displayName = name.isNotEmpty ? name.toUpperCase() : kEmptyValue;
    final nameStyle = TextStyle(
      fontSize: FontSize.s14,
      fontWeight: FontWeight.w700,
      color: ColorManager.textBlack,
    );
    final ribbon = Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p14, vertical: AppPadding.p3),
      decoration: BoxDecoration(
        color: statusColor(label),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomRight: Radius.circular(8),
        ),
      ),
      child: Text(label, style: emrT(FontSize.s13, FontWeight.w700, Colors.white)),
    );

    final body = compact
        ? Padding(
            padding: const EdgeInsets.fromLTRB(
                AppPadding.p14, AppPadding.p30, AppPadding.p14, AppPadding.p12),
            child: Row(
              children: [
                EmrAvatar(url: imgUrl, name: name, radius: 26),
                const SizedBox(width: AppSize.s14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: nameStyle),
                      if (careTeam.isNotEmpty) ...[
                        const SizedBox(height: AppSize.s8),
                        _tags(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(
                AppPadding.p12, AppPadding.p30, AppPadding.p12, AppPadding.p20),
            child: Column(
              children: [
                EmrAvatar(url: imgUrl, name: name, radius: 45),
                const SizedBox(height: AppSize.s16),
                Text(displayName, textAlign: TextAlign.center, style: nameStyle),
                if (careTeam.isNotEmpty) ...[
                  const SizedBox(height: AppSize.s10),
                  _tags(),
                ],
              ],
            ),
          );

    return Container(
      width: double.infinity,
      decoration: emrCardDecoration(),
      child: Stack(
        children: [
          SizedBox(width: double.infinity, child: body),
          Positioned(left: 0, top: 0, child: ribbon),
        ],
      ),
    );
  }
}

// ── Left column pieces ───────────────────────────────────────────────────────
class _PocBackButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool compact;
  const _PocBackButton({required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: AppPadding.p12,
            vertical: compact ? AppPadding.p8 : AppPadding.p14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.arrow_back, size: IconSize.I20, color: ColorManager.darkgrey),
            if (!compact) ...[
              const SizedBox(width: AppSize.s20),
              Text('Back',
                  style: TextStyle(
                      fontSize: FontSize.s14,
                      fontWeight: FontWeight.w500,
                      color: ColorManager.darkgrey)),
            ],
          ],
        ),
      ),
    );
  }
}

class _PocSideTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PocSideTab(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: AppPadding.p3),
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p12, vertical: AppPadding.p12),
        decoration: BoxDecoration(
          color: selected ? ColorManager.lightBlue : Colors.transparent,
          border: Border(
            left: BorderSide(
                color: selected ? ColorManager.blueprime : Colors.transparent,
                width: 3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: FontSize.s14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ColorManager.blueprime : ColorManager.darkgrey,
          ),
        ),
      ),
    );
  }
}

class _PocChipTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PocChipTab(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppPadding.p14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? ColorManager.lightBlue : Colors.transparent,
          border: Border(
            bottom: BorderSide(
                color: selected ? ColorManager.blueprime : Colors.transparent,
                width: 3),
          ),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: FontSize.s13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? ColorManager.blueprime : ColorManager.darkgrey,
            )),
      ),
    );
  }
}

// ── Diagnosis tab ─────────────────────────────────────────────────────────────
// GET /plan-of-care/patient/{id}/diagnoses; "+" opens the Update Diagnosis
// Codes dialog, which saves with PATCH on the same path.
class _PocDiagnosisTable extends StatelessWidget {
  final int ptId;
  const _PocDiagnosisTable({required this.ptId});

  static const _flexDiag = 50, _flexCode = 19, _flexDate = 21, _flexIcon = 10;

  @override
  Widget build(BuildContext context) {
    return PocLoader<PocDiagnoses>(
      load: (c) => getPocDiagnoses(c, ptId),
      builder: (context, data, ctl) => _content(context, data, ctl),
    );
  }

  Widget _content(
      BuildContext context, PocDiagnoses data, PocLoaderController<PocDiagnoses> ctl) {
    final rows = data.all;
    return LayoutBuilder(builder: (context, c) {
      final stacked = c.maxWidth < 640;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeaderPOC(
              label: 'UPDATE DIAGNOSIS CODES',
              labelColor: ColorManager.red,
              compact: true,
              onAdd: () async {
                final saved = await showDialog<PocDiagnoses>(
                  context: context,
                  builder: (_) => PocDiagnosisPopup(ptId: ptId, initial: data),
                );
                if (saved != null) ctl.set(saved);
              },
            ),
            const SizedBox(height: AppSize.s20),
            Container(
              decoration: emrCardDecoration(),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  if (!stacked) _header(),
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppPadding.p16),
                      child: Text('No diagnosis codes yet. Use + to add them.',
                          style: _cellStyle),
                    ),
                  for (int i = 0; i < rows.length; i++)
                    stacked
                        ? _stackedRow(context, rows[i], i, i == rows.length - 1)
                        : _row(context, rows[i], i, i == rows.length - 1),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  static final _headStyle = emrT(FontSize.s14, FontWeight.w600, EmrC.ink);
  static final _cellStyle = emrT(FontSize.s14, FontWeight.w400, EmrC.ink2);

  Widget _header() => Container(
        color: kPocHeaderBg,
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p16, vertical: AppPadding.p12),
        child: Row(
          children: [
            Expanded(flex: _flexDiag, child: Text('Diagnosis', style: _headStyle)),
            Expanded(flex: _flexCode, child: Text('ICD-10 Code', style: _headStyle)),
            Expanded(
                flex: _flexDate,
                child: Text('Start Effective Date', style: _headStyle)),
            const Spacer(flex: _flexIcon),
          ],
        ),
      );

  static String _letter(int i) => String.fromCharCode('a'.codeUnitAt(0) + (i % 26));

  Widget _title(PocDiagnosisData r, int i) => Text.rich(
        TextSpan(children: [
          TextSpan(
              text: '${_letter(i)}. ',
              style: emrT(FontSize.s14, FontWeight.w700, EmrC.ink)),
          TextSpan(text: r.description),
        ]),
        style: _cellStyle,
      );

  Widget _info(BuildContext context, PocDiagnosisData r, int i) => Tooltip(
        message: 'Details',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => showPocItemDetails(
            context,
            rows: [
              MapEntry('Diagnosis', r.description),
              MapEntry('ICD-10', r.code),
              MapEntry('Symptom control rating', '${r.rating}'),
              if (r.sourceDetail.isNotEmpty) MapEntry('Source', r.sourceDetail),
              MapEntry('Start', pocDate(r.startDate)),
            ],
            history: r.diagnosisId == null
                ? null
                : () => getPocDiagnosisHistory(context, r.diagnosisId!),
          ),
          child: Icon(Icons.info_outline,
              size: IconSize.I24, color: ColorManager.blueprime),
        ),
      );

  BoxDecoration _rowBorder(bool last) => BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: EmrC.line, width: 1.2)),
      );

  Widget _row(BuildContext context, PocDiagnosisData r, int i, bool last) => Container(
        decoration: _rowBorder(last),
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p16, vertical: AppPadding.p14),
        child: Row(
          children: [
            Expanded(
                flex: _flexDiag,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppPadding.p16),
                  child: _title(r, i),
                )),
            Expanded(flex: _flexCode, child: Text(r.code, style: _cellStyle)),
            Expanded(
                flex: _flexDate,
                child: Text(pocDate(r.startDate), style: _cellStyle)),
            Expanded(
                flex: _flexIcon,
                child: Align(
                    alignment: Alignment.centerRight, child: _info(context, r, i))),
          ],
        ),
      );

  Widget _stackedRow(BuildContext context, PocDiagnosisData r, int i, bool last) =>
      Container(
        decoration: _rowBorder(last),
        padding: const EdgeInsets.fromLTRB(
            AppPadding.p16, AppPadding.p14, AppPadding.p12, AppPadding.p14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _title(r, i),
                  const SizedBox(height: AppSize.s8),
                  Wrap(
                    spacing: AppSize.s16,
                    runSpacing: AppSize.s4,
                    children: [
                      _kv('ICD-10', r.code),
                      _kv('Start', pocDate(r.startDate)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSize.s8),
            _info(context, r, i),
          ],
        ),
      );

  Widget _kv(String k, String v) => Text.rich(TextSpan(children: [
        TextSpan(text: '$k: ', style: emrT(FontSize.s12, FontWeight.w600, EmrC.ink)),
        TextSpan(text: v, style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
      ]));
}

////



///dont delete
// class PlanOfCareScreen extends StatefulWidget {
//   final int ptId;
//   const PlanOfCareScreen({super.key, required this.ptId});
//
//   @override
//   State<PlanOfCareScreen> createState() => _PlanOfCareScreenState();
// }
//
// class _PlanOfCareScreenState extends State<PlanOfCareScreen> {
//   int _selectedTab = 0;
//   final ScrollController _horizontalScrollController = ScrollController();
//
//   Color _pocStatusColor(String status) {
//     switch (status) {
//       case 'Resumption': return const Color(0xFFE65100);
//       case 'Discharge':  return const Color(0xFFC62828);
//       case 'Admitted':   return const Color(0xFF2E7D32);
//       default:           return const Color(0xFFF9A825);
//     }
//   }
//
//   Color _pocCareTeamColor(String tag) {
//     switch (tag.toUpperCase()) {
//       case 'RN':  return Colors.teal;
//       case 'PT':  return Colors.orange;
//       case 'OT':  return Colors.blue;
//       case 'SLP': return Colors.purple;
//       case 'HHA': return Colors.indigo;
//       case 'MSW': return Colors.green;
//       default:    return Colors.blueGrey;
//     }
//   }
//
//   @override
//   void dispose() {
//     _horizontalScrollController.dispose();
//     super.dispose();
//   }
//
//   static const List<String> _tabs = [
//     'Eligibility',
//     'Diagnosis',
//     'Medications',
//     'DME/Supplies',
//     'Safety Measures',
//     'Nutritional Requirements',
//     'Allergies',
//     'Functional Limitations',
//     'Activities Permitted',
//     'Mental Status',
//     'Prognosis',
//     'Interventions/Goals',
//     'Advance Directives',
//     'Rehab Potential',
//     'Discharge Planning',
//     'Frequencies',
//   ];
//   @override
//   Widget build(BuildContext context) {
//     final nav = context.watch<EMRNavigationController>();
//
//     return Container(
//       color: Colors.white,
//       padding: EdgeInsets.only(left: AppPadding.p10,right: AppPadding.p20),
//       child: LayoutBuilder(builder: (context, constraints) {
//         const double minContentWidth = 1200;
//         final double contentWidth = constraints.maxWidth > minContentWidth
//             ? constraints.maxWidth
//             : minContentWidth;
//         return CustomScrollbar(
//           controller: _horizontalScrollController,
//           scrollDirection: Axis.horizontal,
//           child: SingleChildScrollView(
//             controller: _horizontalScrollController,
//             scrollDirection: Axis.horizontal,
//             child: Padding(
//               padding: const EdgeInsets.only(bottom: AppPadding.p10),
//               child: SizedBox(
//                 width: contentWidth,
//                 height: constraints.maxHeight,
//                 child: Row(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//           // ── LEFT SIDEBAR — Back + Tabs only ─────────────────────
//           SizedBox(
//             width: 200,
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const SizedBox(height: AppSize.s20),
//
//                 // Back button
//                 Padding(
//                   padding: const EdgeInsets.only(left: AppPadding.p20),
//                   child: InkWell(
//                     onTap: () => nav.closePlanOfCare(),
//                     child: Row(
//                       children: [
//                         Icon(Icons.arrow_back,
//                             size: AppSize.s14, color: ColorManager.darkgrey),
//                         const SizedBox(width: AppSize.s6),
//                         Text(
//                           'Back',
//                           style: TextStyle(
//                             fontSize: FontSize.s13,
//                             fontWeight: FontWeight.w600,
//                             color: ColorManager.darkgrey,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//
//                 const SizedBox(height: AppSize.s16),
//
//                 // Tabs list (scrollable)
//                 Expanded(
//                   child: SingleChildScrollView(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: _tabs.asMap().entries.map((e) {
//                         final index = e.key;
//                         final label = e.value;
//                         final isSelected = _selectedTab == index;
//                         return InkWell(
//                           onTap: () => setState(() => _selectedTab = index),
//                           child: Container(
//                             width: double.infinity,
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: AppPadding.p20,
//                                 vertical: AppPadding.p14),
//                             decoration: BoxDecoration(
//                               border: Border(
//                                 left: BorderSide(
//                                   color: isSelected
//                                       ? ColorManager.blueprime
//                                       : Colors.transparent,
//                                   width: 3,
//                                 ),
//                               ),
//                             ),
//                             child: Text(
//                               label,
//                               style: TextStyle(
//                                 fontSize: FontSize.s12,
//                                 fontWeight: isSelected
//                                     ? FontWeight.w700
//                                     : FontWeight.w500,
//                                 color: isSelected
//                                     ? ColorManager.blueprime
//                                     : ColorManager.darkgrey,
//                               ),
//                             ),
//                           ),
//                         );
//                       }).toList(),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//
//           // ── Vertical Divider ──────────────────────────────────
//           Container(
//             width: 1,
//             color: Colors.grey.shade200,
//           ),
//           // ── RIGHT — Breadcrumb + Patient card + Content ─────────
//           Expanded(
//             child: Container(
//               margin: EdgeInsets.only(left: AppPadding.p20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Breadcrumb
//                   Padding(
//                     padding: const EdgeInsets.only(
//                         left: AppPadding.p20,
//                         right: AppPadding.p25,
//                         top: AppPadding.p20,
//                         bottom: AppPadding.p12),
//                     child: Row(
//                       children: [
//                         InkWell(
//                           onTap: () {
//                             nav.closePlanOfCare();
//                             nav.closePatientDetail();
//                           },
//                           child: Text(
//                             'Patients',
//                             style: TextStyle(
//                               fontSize: FontSize.s13,
//                               fontWeight: FontWeight.w600,
//                               color: ColorManager.blueprime,
//                             ),
//                           ),
//                         ),
//                         Padding(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: AppPadding.p6),
//                           child: Icon(Icons.chevron_right,
//                               size: IconSize.I18,
//                               color: ColorManager.mediumgrey),
//                         ),
//                         InkWell(
//                           onTap: () => nav.closePlanOfCare(),
//                           child: Text(
//                             nav.selectedPatient?.name ?? '--',
//                             style: TextStyle(
//                               fontSize: FontSize.s13,
//                               fontWeight: FontWeight.w600,
//                               color: ColorManager.blueprime,
//                             ),
//                           ),
//                         ),
//                         Padding(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: AppPadding.p6),
//                           child: Icon(Icons.chevron_right,
//                               size: IconSize.I18,
//                               color: ColorManager.mediumgrey),
//                         ),
//                         Text(
//                           'Plan of Care',
//                           style: TextStyle(
//                             fontSize: FontSize.s13,
//                             fontWeight: FontWeight.w600,
//                             color: ColorManager.blueprime,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//
//                   // ── Patient card row ─────────────────────────────
//                   Container(
//                     margin: EdgeInsets.symmetric(horizontal: AppPadding.p20),
//                     padding: EdgeInsets.symmetric(vertical: AppPadding.p8,horizontal: AppPadding.p20),
//                     decoration: BoxDecoration(
//                       color: ColorManager.white,
//                       borderRadius: BorderRadius.only(
//                           bottomLeft: Radius.circular(12),
//                           bottomRight: Radius.circular(12),
//                           topLeft: Radius.circular(12),
//                           topRight: Radius.circular(12)),
//                       border: Border(
//                         bottom: BorderSide(
//                           color: Colors.grey.shade300,
//                           width: 3,
//                         ),
//                         left: BorderSide(
//                           color: Colors.grey.shade300,
//                           width: 1,
//                         ),
//                         right: BorderSide(
//                           color: Colors.grey.shade300,
//                           width: 1,
//                         ),
//                         top: BorderSide(
//                           color: Colors.grey.shade300,
//                           width: 1,
//                         ),
//                       ),
//                     ),
//                     child: Padding(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: AppPadding.p20),
//                       child: Row(
//                         children: [
//                           // Avatar
//                           CircleAvatar(
//                             radius: 35,
//                             backgroundColor: Colors.transparent,
//                             child: ClipOval(
//                               child: nav.pocImgUrl.isNotEmpty
//                                   ? Image.network(
//                                 nav.pocImgUrl,
//                                 width: 65,
//                                 height: 65,
//                                 fit: BoxFit.cover,
//                                 errorBuilder: (_, __, ___) => Image.asset(
//                                   "images/profilepic.png",
//                                   width: 65,
//                                   height: 65,
//                                   fit: BoxFit.cover,
//                                 ),
//                               )
//                                   : Image.asset(
//                                 "images/profilepic.png",
//                                 width: 65,
//                                 height: 65,
//                                 fit: BoxFit.cover,
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: AppSize.s12),
//
//                           // Name + Status + tags
//                           Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Row(
//                                 children: [
//                                   Text(
//                                     nav.pocPatientName.isNotEmpty
//                                         ? nav.pocPatientName
//                                         : '—',
//                                     style: TextStyle(
//                                       fontSize: FontSize.s13,
//                                       fontWeight: FontWeight.w700,
//                                       color: ColorManager.darkgrey,
//                                     ),
//                                   ),
//                                   if (nav.pocPatientStatus.isNotEmpty) ...[
//                                     const SizedBox(width: AppSize.s20),
//                                     Container(
//                                       padding: const EdgeInsets.symmetric(
//                                           horizontal: AppPadding.p8,
//                                           vertical: AppPadding.p2),
//                                       decoration: BoxDecoration(
//                                         color: _pocStatusColor(nav.pocPatientStatus).withOpacity(0.15),
//                                         borderRadius:
//                                         BorderRadius.circular(AppSize.s10),
//                                       ),
//                                       child: Text(
//                                         nav.pocPatientStatus,
//                                         style: TextStyle(
//                                           fontSize: FontSize.s10,
//                                           fontWeight: FontWeight.w600,
//                                           color: _pocStatusColor(nav.pocPatientStatus),
//                                         ),
//                                       ),
//                                     ),
//                                   ],
//                                 ],
//                               ),
//                               const SizedBox(height: AppSize.s10),
//
//                               // Tag badges
//                               Row(
//                                 children: [
//                                   for (int i = 0; i < nav.pocCareTeam.length; i++) ...[
//                                     if (i > 0) const SizedBox(width: 3),
//                                     _Tag(nav.pocCareTeam[i], _pocCareTeamColor(nav.pocCareTeam[i])),
//                                   ],
//                                 ],
//                               ),
//                             ],
//                           ),
//
//                           // const Spacer(),
//                           //
//                           // // View Current POC button
//                           // ElevatedButton.icon(
//                           //   onPressed: () {},
//                           //   icon: const Icon(Icons.visibility_outlined,
//                           //       size: 14, color: Colors.white),
//                           //   label: Text(
//                           //     'View Current POC',
//                           //     style: TextStyle(
//                           //       color: Colors.white,
//                           //       fontSize: FontSize.s12,
//                           //       fontWeight: FontWeight.w600,
//                           //     ),
//                           //   ),
//                           //   style: ElevatedButton.styleFrom(
//                           //     backgroundColor: ColorManager.blueprime,
//                           //     padding: const EdgeInsets.symmetric(
//                           //         horizontal: AppPadding.p16,
//                           //         vertical: AppPadding.p10),
//                           //     shape: RoundedRectangleBorder(
//                           //         borderRadius:
//                           //         BorderRadius.circular(AppSize.s6)),
//                           //     elevation: 0,
//                           //   ),
//                           // ),
//                         ],
//                       ),
//                     ),
//                   ),
//
//                   const SizedBox(height: AppSize.s16),
//
//                   // ── Content area ─────────────────────────────────
//                   Expanded(
//                     child: IndexedStack(
//                       index: _selectedTab,
//                       children: const [
//                         PocEligibility(),
//                         PocDiagnosis(),
//                         PocMedications(),
//                         PocDmeSupplies(),
//                         PocSafetyMeasures(),
//                         PocNutritionalRequirements(),
//                         PocAllergies(),
//                         PocFunctionalLimitations(),
//                         PocActivitiesPermitted(),
//                         PocMentalStatus(),
//                         PocPrognosis(),
//                         PocInterventionsGoals(),
//                         PocAdvanceDirectives(),
//                         PocRehabPotential(),
//                         PocDischargePlanning(),
//                         PocFrequencies(),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//                   ],    // Row children
//                 ),      // Row
//               ),        // SizedBox
//             ),          // Padding(bottom)
//           ),            // SingleChildScrollView
//         );              // CustomScrollbar
//       }),               // LayoutBuilder
//     );
//   }
// }
//
// // ── Tag badge for sidebar ─────────────────────────────────────────────────────
// class _Tag extends StatelessWidget {
//   final String label;
//   final Color color;
//   const _Tag(this.label, this.color);
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//       decoration: BoxDecoration(
//         color: color,
//         borderRadius: BorderRadius.circular(3),
//       ),
//       child: Text(
//         label,
//         style: const TextStyle(
//           color: Colors.white,
//           fontSize: 9,
//           fontWeight: FontWeight.w600,
//         ),
//       ),
//     );
//   }
// }