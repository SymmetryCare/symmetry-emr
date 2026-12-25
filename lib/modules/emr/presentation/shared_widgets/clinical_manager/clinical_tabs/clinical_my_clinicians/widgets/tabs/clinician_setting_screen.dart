import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';

class ClinicianSettingScreen extends StatelessWidget {
  const ClinicianSettingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppPadding.p0,
        AppPadding.p0,
        AppPadding.p80,
        AppPadding.p8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top-right dropdown ──────────────────────────────────────
          const Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                width: AppSize.s100,
                child: CustomDropdown(
                  items: ['Daily', 'Weekly', 'Monthly'],
                  initialValue: 'Yearly',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppPadding.p12),

          // ── Forms / Percentages Table — centered with max width ─────
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: _FormsTable(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Forms Table
// ─────────────────────────────────────────────────────────────────────────────

class _FormsTable extends StatefulWidget {
  @override
  State<_FormsTable> createState() => _FormsTableState();
}

class _FormsTableState extends State<_FormsTable> {
  final List<String> _formNames = [
    'OASIS SOC/ROC/Recert',
    'OASIS Transfer',
    'OASIS Discharge',
    'Evaluation/Reassessment',
    'Visit Notes',
  ];

  final Map<String, String?> _selections = {};

  final List<String> _percentageOptions = [
    '0%',
    '10%',
    '20%',
    '30%',
    '40%',
    '50%',
    '60%',
    '70%',
    '80%',
    '90%',
    '100%',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // ── Header row ──────────────────────────────────────────────
          Container(
            height: AppSize.s33,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color:ColorManager.SMFBlue,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 40),
                    child: Text(
                      'Forms',
                        style: EMRListViewHead.customTextStyle(context)
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: Center(
                    child: Text(
                      'Percentages',
                        style: EMRListViewHead.customTextStyle(context)
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Data rows ───────────────────────────────────────────────
          ...List.generate(_formNames.length, (index) {
            return _FormRow(
              formName: _formNames[index],
              selectedValue: _selections[_formNames[index]],
              options: _percentageOptions,

              onChanged: (value) {
                setState(() {
                  _selections[_formNames[index]] = value;
                });
              },
            );
          }),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single Form Row
// ─────────────────────────────────────────────────────────────────────────────

class _FormRow extends StatelessWidget {
  final String formName;
  final String? selectedValue;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _FormRow({
    required this.formName,
    required this.selectedValue,
    required this.options,

    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppPadding.p12,
              horizontal: AppPadding.p40,
          ),
          child: Row(
            children: [
              // Form label
              Expanded(
                child: Text(
                  formName,
                  style: TextStyle(
                    fontSize: FontSize.s11,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.darkgrey,
                  ),
                ),
              ),

              // Percentage dropdown
              SizedBox(
                width: 148,
                height: AppSize.s30,
                child: DropdownButtonFormField<String>(
                  value: selectedValue,
                  hint: Text(
                    'Select',
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  isExpanded: true,
                  isDense: true,
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: Colors.grey.shade500,
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppPadding.p10,
                      vertical: AppPadding.p6,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(
                        color: ColorManager.SMFBlue,
                        width: 1.5,
                      ),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  style: TextStyle(
                    fontSize: FontSize.s11,
                    color: ColorManager.darkgrey,
                  ),
                  items: options
                      .map(
                        (opt) => DropdownMenuItem<String>(
                      value: opt,
                      child: Text(opt),
                    ),
                  )
                      .toList(),
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
          const Divider(),
      ],
    );
  }
}




