import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/rehospitalization_risk_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/rehospitalization_risk_rows.dart';

/// Read-only view of the patient's rehospitalization / ER risk checklist.
/// The answers come from the assessment; nothing can be ticked here.
class RehospitalizationRiskPopup extends StatefulWidget {
  final int ptId;
  final String patientName;

  const RehospitalizationRiskPopup({
    super.key,
    required this.ptId,
    this.patientName = '',
  });

  @override
  State<RehospitalizationRiskPopup> createState() =>
      _RehospitalizationRiskPopupState();
}

class _RehospitalizationRiskPopupState
    extends State<RehospitalizationRiskPopup> {
  /// The design's left column holds the first six items, the right the rest.
  static const int _leftCount = 6;

  List<RehospitalizationRiskFactor> _factors = const [];
  bool _loading = true;
  String? _error;

  List<RehospitalizationRiskFactor> get _leftItems =>
      _factors.take(_leftCount).toList();
  List<RehospitalizationRiskFactor> get _rightItems =>
      _factors.skip(_leftCount).toList();

  int get _score => _factors.where((f) => f.checked).length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await getRehospitalizationRisk(context, widget.ptId);
      if (!mounted) return;
      setState(() {
        _factors = data.factors;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load the risk checklist';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final heading = AllPopupHeadings.customTextStyle(context);
    final text = PopupTextConst.customTextStyle(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 100.0,horizontal: 180),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        fitContent: true,
        title: "RISK FOR REHOSPITALIZATION / EMERGENCY ROOM VISIT",
        body: [
          EmrLoadSwitch(
            loading: _loading,
            skeleton: const EmrPanelShimmer(kind: EmrSkeleton.paragraph, count: 12, height: 300, padding: EdgeInsets.all(AppPadding.p20)),
            builder: (_) => _error != null
            ? Padding(
              padding: const EdgeInsets.all(AppPadding.p20),
              child: Column(
                children: [
                  Text(_error!, style: text),
                  const SizedBox(height: AppSize.s10),
                  TextButton(
                    onPressed: _load,
                    child: Text('Try again',
                        style: TransparentButtonTextConst.customTextStyle(context)),
                  ),
                ],
              ),
            )
            : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Summary: who, and the score the answers add up to.
                Wrap(
                  spacing: AppSize.s24,
                  runSpacing: AppSize.s10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.patientName.trim().isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Patient:', style: heading),
                          const SizedBox(width: AppSize.s8),
                          Text(widget.patientName, style: text),
                        ],
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Score:', style: heading),
                        const SizedBox(width: AppSize.s8),
                        RehospRiskScorePill(score: _score),
                        const SizedBox(width: AppSize.s10),
                        Text('$_score of ${_factors.length} risk factors present',
                            style: text),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSize.s16),

                // Two read-only tables: first six factors left, the rest right.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: RehospRiskFactorTable(factors: _rows(_leftItems))),
                    const SizedBox(width: AppSize.s24),
                    Expanded(child: RehospRiskFactorTable(factors: _rows(_rightItems))),
                  ],
                ),
                const SizedBox(height: AppSize.s12),
                Text(
                  '$rehospHighRiskFrom+ risk factors = high risk (select appropriate interventions/goals to reduce risk of hospitalization or emergency department visit).',
                  style: NumberTExtFieldLegalDoc.customTextStyle(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static List<({String label, bool present})> _rows(
          List<RehospitalizationRiskFactor> factors) =>
      [for (final f in factors) (label: f.label, present: f.checked)];
}
