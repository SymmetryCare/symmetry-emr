import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/rehospitalization_risk_manager.dart';

class RehospitalizationRiskPopup extends StatefulWidget {
  final int ptId;

  /// Called with the new risk level ("High" / "Moderate" / "Low") after a save,
  /// so the patient header can refresh its label.
  final ValueChanged<String>? onSaved;

  const RehospitalizationRiskPopup({super.key, required this.ptId, this.onSaved});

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
  bool _saving = false;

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

  /// Ticks or unticks an item and saves the whole checklist right away.
  Future<void> _toggle(String key, bool value) async {
    if (_saving) return;
    final before = _factors;
    setState(() {
      _saving = true;
      _factors = [
        for (final f in _factors) f.key == key ? f.copyWith(checked: value) : f,
      ];
    });
    try {
      final saved = await saveRehospitalizationRisk(
        context,
        widget.ptId,
        [for (final f in _factors) if (f.checked) f.key],
      );
      if (!mounted) return;
      setState(() => _factors = saved.factors);
      widget.onSaved?.call(saved.risk);
    } catch (_) {
      if (!mounted) return;
      setState(() => _factors = before);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save. Please try again.")),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 100.0,horizontal: 180),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        title: "Risk for Rehospitalization / Emergency Room Visit",
        body: [
          EmrLoadSwitch(
            loading: _loading,
            skeleton: const EmrPanelShimmer(kind: EmrSkeleton.paragraph, count: 12, height: 300, padding: EdgeInsets.all(AppPadding.p20)),
            builder: (_) => _error != null
            ? Padding(
              padding: const EdgeInsets.all(AppPadding.p20),
              child: Column(
                children: [
                  Text(_error!,
                      style: TextStyle(
                          fontSize: FontSize.s12, color: ColorManager.grey)),
                  const SizedBox(height: AppSize.s10),
                  TextButton(onPressed: _load, child: const Text('Try again')),
                ],
              ),
            )
            : SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select all that apply',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    color: ColorManager.grey,
                  ),
                ),
                const SizedBox(height: AppSize.s8),
                Text(
                  'Patient:',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.darkgrey,
                  ),
                ),
                const SizedBox(height: AppSize.s12),

                // Two-column checkbox grid
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _leftItems.map((f) {
                          return _CheckboxRow(
                            label: f.label,
                            checked: f.checked,
                            onChanged: (val) => _toggle(f.key, val),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(width: AppSize.s24),

                    // Right column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ..._rightItems.map((f) {
                            return _CheckboxRow(
                              label: f.label,
                              checked: f.checked,
                              onChanged: (val) => _toggle(f.key, val),
                            );
                          }),
                          // Score row
                          Row(
                            children: [
                              Text(
                                'Score:',
                                style: TextStyle(
                                  fontSize: FontSize.s12,
                                  fontWeight: FontWeight.w600,
                                  color: ColorManager.darkgrey,
                                ),
                              ),
                              const SizedBox(width: AppSize.s10),
                              Container(
                                width: 60,
                                height: 28,
                                decoration: BoxDecoration(
                                  border: Border.all(color: const Color(0xFFCCCCCC)),
                                  borderRadius: BorderRadius.circular(AppSize.s4),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$_score',
                                  style: TextStyle(
                                    fontSize: FontSize.s12,
                                    fontWeight: FontWeight.w600,
                                    color: ColorManager.darkgrey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSize.s10),
                          // Legend
                          Text(
                            '5+ more checked boxes = high risk (select appropriate interventions/goals to reduce risk of hospitalization or emergency department visit).',
                            style: TextStyle(
                              fontSize: FontSize.s10,
                              color: ColorManager.grey,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppSize.s20),


              ],
            ),
          ),
          ),
        ],
      ),
    );
  }
}

class _CheckboxRow extends StatelessWidget {
  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  const _CheckboxRow({
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppPadding.p8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSize.s18,
            height: AppSize.s18,
            child: Checkbox(
              value: checked,
              splashRadius: 0,
              onChanged: (val) => onChanged(val ?? false),
              activeColor: ColorManager.blueprime,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: ColorManager.mediumgrey, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSize.s2),
              ),
            ),
          ),
          const SizedBox(width: AppSize.s8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s12,
                color: ColorManager.darkgrey,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
