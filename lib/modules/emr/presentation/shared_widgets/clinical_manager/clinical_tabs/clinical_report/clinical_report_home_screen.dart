import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/clanical_setting_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_setting_data.dart';

class ClinicalReportHomeScreen extends StatefulWidget {
  const ClinicalReportHomeScreen({super.key});

  @override
  State<ClinicalReportHomeScreen> createState() =>
      _ClinicalReportHomeScreenState();
}

class _ClinicalReportHomeScreenState extends State<ClinicalReportHomeScreen> {
  bool _isLoading = true;

  List<Map<String, dynamic>> _leftItems = [];
  List<Map<String, dynamic>> _rightItems = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await getDashboardReportsSettings(context);
    if (data != null) {
      _mapToCheckboxLists(data.settings);
    } else {
      _setDefaults();
    }
    setState(() => _isLoading = false);
  }

  void _mapToCheckboxLists(DashboardSettingsData s) {
    _leftItems = [
      {'label': 'Widgets',                'checked': s.widgets},
      {'label': 'Medication Management',  'checked': s.medicationManagement},
      {'label': 'Dyspnea',                'checked': s.dyspnea},
      {'label': 'Discharge Function',     'checked': s.dischargeFunction},
      {'label': 'Clinical Grouping',      'checked': s.clinicalGrouping},
      {'label': 'Comorbidity Adjustment', 'checked': s.comorbidityAdjustment},
    ];
    _rightItems = [
      {'label': 'Functional Impairment',  'checked': s.functionalImpairment},
      {'label': 'QA Summary',             'checked': s.qaSummary},
      {'label': 'QA Staff Performance',   'checked': s.qaStaffPerformance},
      {'label': 'Ongoing Corrections',    'checked': s.ongoingCorrections},
    ];
  }

  void _setDefaults() {
    _leftItems = [
      {'label': 'Widgets',                'checked': false},
      {'label': 'Medication Management',  'checked': false},
      {'label': 'Dyspnea',                'checked': false},
      {'label': 'Discharge Function',     'checked': false},
      {'label': 'Clinical Grouping',      'checked': false},
      {'label': 'Comorbidity Adjustment', 'checked': false},
    ];
    _rightItems = [
      {'label': 'Functional Impairment',  'checked': false},
      {'label': 'QA Summary',             'checked': false},
      {'label': 'QA Staff Performance',   'checked': false},
      {'label': 'Ongoing Corrections',    'checked': false},
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(top: AppPadding.p100),
      child: Row(
        children: [
          Expanded(flex: 3, child: Container()),
          Expanded(
            flex: 6,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _leftItems.asMap().entries.map((e) {
                      final index = e.key;
                      final item = e.value;
                      return _CheckboxRow(
                        label: item['label'],
                        checked: item['checked'],
                        onChanged: (val) =>
                            setState(() => _leftItems[index]['checked'] = val),
                      );
                    }).toList(),
                  ),
                ),

                // Right column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _rightItems.asMap().entries.map((e) {
                      final index = e.key;
                      final item = e.value;
                      return _CheckboxRow(
                        label: item['label'],
                        checked: item['checked'],
                        onChanged: (val) =>
                            setState(() => _rightItems[index]['checked'] = val),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 2, child: Container()),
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
      padding: const EdgeInsets.only(bottom: AppPadding.p12),
      child: Row(
        children: [
          SizedBox(
            width: AppSize.s18,
            height: AppSize.s18,
            child: Checkbox(
              splashRadius: 0,
              hoverColor: Colors.transparent,
              focusColor: Colors.transparent,

              value: checked,
              onChanged: (val) => onChanged(val ?? false),
              activeColor: ColorManager.blueprime,
              checkColor: Colors.white,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: ColorManager.blueprime, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSize.s3),
              ),
            ),
          ),
          const SizedBox(width: AppSize.s10),
          Text(
            label,
            style: TextStyle(
              fontSize: FontSize.s12,
              color: ColorManager.darkgrey,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}


