import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/physician_order/physician_order_screen.dart';

/// Medications → "Discontinued Medications": the patient's discontinued
/// medications, newest first (GET /patient-medications/discontinued).
class DiscontinuedMedicationPopup extends StatefulWidget {
  const DiscontinuedMedicationPopup({super.key, required this.ptId});

  final int ptId;

  @override
  State<DiscontinuedMedicationPopup> createState() => _DiscontinuedMedicationPopupState();
}

class _DiscontinuedMedicationPopupState extends State<DiscontinuedMedicationPopup> {
  late Future<PocMedicationList> _list;

  @override
  void initState() {
    super.initState();
    _list = getPocDiscontinuedMedications(context, widget.ptId);
  }

  String _or(String v) => v.trim().isEmpty ? 'N/A' : v.trim();

  Widget _card(PocMedicationData m) => ListViewContainerConstantEMR(
        paddingLeft: AppPadding.p20,
        paddingBottom: AppPadding.p10,
        paddingTop: AppPadding.p10,
        paddingRight: AppPadding.p20,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Medication name (blue link): opens the Physician Order screen.
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => openPhysicianOrderForm(context),
                child: Text(
                  [m.name, m.dose].where((s) => s.trim().isNotEmpty).join(' '),
                  style: TextStyle(
                    fontSize: FontSize.s13,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.blueprime,
                    decoration: TextDecoration.underline,
                    decorationColor: ColorManager.blueprime,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSize.s16),
            _DetailRow(label: 'Start Date:', value: _or(usFromIsoDate(m.startDate))),
            const SizedBox(height: AppSize.s12),
            Wrap(
              spacing: AppSize.s45,
              runSpacing: AppSize.s8,
              children: [
                _InlineDetail(label: 'Dose:', value: _or(m.dose)),
                _InlineDetail(label: 'Frequency:', value: _or(m.frequency)),
                _InlineDetail(label: 'Route:', value: _or(m.route)),
              ],
            ),
            const SizedBox(height: AppSize.s12),
            _DetailRow(label: 'Indication:', value: _or(m.indication)),
            const SizedBox(height: AppSize.s12),
            _DetailRow(label: 'Special Instruction:', value: _or(m.specialInstructions)),
            if (m.discontinuedReason.trim().isNotEmpty) ...[
              const SizedBox(height: AppSize.s12),
              _DetailRow(label: 'Reason:', value: m.discontinuedReason.trim()),
            ],
            const SizedBox(height: AppSize.s16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'DISCONTINUED DATE: ${_or(usFromIsoDate(m.discontinuedDate))}',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: AppSize.s600,
      height: AppSize.s350,
      title: "Discontinued Medications",
      body: [
        FutureBuilder<PocMedicationList>(
          future: _list,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(AppPadding.p20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError) {
              return Column(children: [
                Text('${snap.error}', style: TextStyle(fontSize: FontSize.s11, color: ColorManager.red)),
                TextButton(
                  onPressed: () => setState(() => _list = getPocDiscontinuedMedications(context, widget.ptId)),
                  child: const Text('Try again'),
                ),
              ]);
            }
            final meds = snap.data?.data ?? const <PocMedicationData>[];
            if (meds.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppPadding.p20),
                child: Center(
                  child: Text('No discontinued medications.',
                      style: TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey)),
                ),
              );
            }
            return Column(children: [
              for (int i = 0; i < meds.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSize.s12),
                _card(meds[i]),
              ],
            ]);
          },
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
              color: ColorManager.darkgrey,
            ),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: FontSize.s12,
              color: ColorManager.grey,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineDetail extends StatelessWidget {
  final String label;
  final String value;
  const _InlineDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: ColorManager.darkgrey,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: FontSize.s12,
            color: ColorManager.grey,
          ),
        ),
      ],
    );
  }
}