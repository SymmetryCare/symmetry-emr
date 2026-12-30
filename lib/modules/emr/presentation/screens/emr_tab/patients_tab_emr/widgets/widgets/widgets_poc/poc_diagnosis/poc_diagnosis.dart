import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_diagnosis/poc_diagnosis_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';

/// Plan of Care → Diagnosis. GET /plan-of-care/patient/{id}/diagnoses; "+"
/// opens the Update Diagnosis Codes dialog, which saves with PATCH on the
/// same path.
class PocDiagnosis extends StatelessWidget {
  const PocDiagnosis({super.key});

  static const _flexDiag = 50, _flexCode = 19, _flexDate = 21, _flexIcon = 10;

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<PocDiagnoses>(
      load: (c) => getPocDiagnoses(c, ptId),
      builder: (context, data, ctl) => _content(context, ptId, data, ctl),
    );
  }

  Widget _content(BuildContext context, int ptId, PocDiagnoses data, PocLoaderController<PocDiagnoses> ctl) {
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
                if (saved == null) return;
                ctl.set(saved);
                if (context.mounted) PocOrderScope.read(context)?.saved('diagnosis');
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

  Widget _title(PocDiagnosisData r, int i) => r.diagnosisId == null
      ? _name(r, i)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _name(r, i),
            PocOrderLine(section: 'diagnosis', itemKey: '${r.diagnosisId}'),
          ],
        );

  Widget _name(PocDiagnosisData r, int i) => Text.rich(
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
