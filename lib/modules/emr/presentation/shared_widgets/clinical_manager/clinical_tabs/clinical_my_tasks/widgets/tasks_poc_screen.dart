import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/const_oasis_navigation.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';

/// Clinical Manager → My Tasks → POC: the Plans of Care (form 83) given to
/// this Clinical Manager when QA approved the SOC / ROC / Recert OASIS. QA
/// reviews and approves them; the approved Plan of Care goes to the doctor in
/// Ordina. Each row shows where it is now and the doctor's signature. Tapping
/// a row opens the OASIS whose Plan of Care section it is.
class TasksPocScreen extends StatefulWidget {
  final void Function(Map<String, String>)? onInfoTap;
  final VoidCallback? onFilterTap;
  const TasksPocScreen({super.key, this.onInfoTap, this.onFilterTap});

  @override
  State<TasksPocScreen> createState() => _TasksPocScreenState();
}

class _TasksPocScreenState extends State<TasksPocScreen> {
  bool _isLoading = false;
  List<PhysicianOrderData> _rows = [];
  int? _opening;
  ClinicalCoordinatorProvider? _coordinator;

  String _search = '';
  String _stepFilter = 'All';
  static const Map<String, bool Function(PhysicianOrderData)?> _stepFilters = {
    'All': null,
    'In QA review': _inReview,
    'With doctor for signature': _withDoctor,
    'Signed': _signed,
    'Rejected by doctor': _rejected,
  };

  static bool _inReview(PhysicianOrderData r) => r.status != 'COMPLETED';
  static bool _withDoctor(PhysicianOrderData r) =>
      r.status == 'COMPLETED' && r.signatureStatus != 'SIGNED' && r.signatureStatus != 'REJECTED';
  static bool _signed(PhysicianOrderData r) => r.signatureStatus == 'SIGNED';
  static bool _rejected(PhysicianOrderData r) => r.signatureStatus == 'REJECTED';

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _coordinator = context.read<ClinicalCoordinatorProvider>();
      _coordinator!.addListener(_onFilterChanged);
    });
  }

  @override
  void dispose() {
    _coordinator?.removeListener(_onFilterChanged);
    super.dispose();
  }

  void _onFilterChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final result = await getMyTasksList(context, page: 1, limit: 99999, tab: 'plans_of_care');
    if (!mounted) return;
    setState(() {
      _rows = result.data ?? [];
      _isLoading = false;
    });
  }

  List<PhysicianOrderData> get _visibleRows {
    final q = _search.trim().toLowerCase();
    final step = _stepFilters[_stepFilter];
    final patientIds = _coordinator?.filterPatientIds ?? const [];
    final qaIds = _coordinator?.filterQaIds ?? const [];
    return _rows.where((r) {
      if (step != null && !step(r)) return false;
      if (patientIds.isNotEmpty && !patientIds.contains(r.patient.ptId)) return false;
      if (qaIds.isNotEmpty && (r.qa == null || !qaIds.contains(r.qa!.staffId))) return false;
      if (q.isEmpty) return true;
      return r.patient.name.toLowerCase().contains(q) ||
          r.formType.toLowerCase().contains(q) ||
          (r.qa?.name.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _open(PhysicianOrderData item) async {
    if (_opening != null) return;
    setState(() => _opening = item.patientFormId);
    try {
      await formPOCNavigation(
        context: context,
        patientFormId: item.sourcePatientFormId ?? item.patientFormId,
        ptId: item.patient.ptId,
        chartNo: item.patient.chartNo,
      );
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  /// Doctor's signature as a short badge: label, background, text colour.
  static (String, Color, Color)? _signatureBadge(PhysicianOrderData r) {
    if (r.status != 'COMPLETED') return ('POC In Review', const Color(0xFFFFF3CD), const Color(0xFF8A6D00));
    return switch (r.signatureStatus) {
      'SIGNED' => ('Signed', const Color(0xFFD4EDDA), const Color(0xFF1B6B34)),
      'REJECTED' => ('Rejected', const Color(0xFFF8D7DA), const Color(0xFF9B1C24)),
      null => null,
      _ => ('Sent for Signature', const Color(0xFFDCEBFA), const Color(0xFF1E5AA8)),
    };
  }

  Widget _header(String text, int flex) => Expanded(
        flex: flex,
        child: Text(text,
            style: TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: ColorManager.mediumgrey)),
      );

  Widget _cell(String text, int flex) => Expanded(
        flex: flex,
        child: Text(text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: FontSize.s12, color: Colors.black87)),
      );

  @override
  Widget build(BuildContext context) {
    final rows = _visibleRows;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 260,
                height: 34,
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: const TextStyle(fontSize: FontSize.s12),
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.search, size: 18),
                    hintText: 'Patient, form or QA',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                hoverColor: Colors.transparent,
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                onPressed: widget.onFilterTap,
                icon: Image.asset("images/sm/sm_refferal/filter_icon.png", height: AppSize.s18, width: AppSize.s16),
              ),
              const SizedBox(width: 8),
              ReloadIconButton(onTap: _load),
              const SizedBox(width: 16),
              DropdownButton<String>(
                value: _stepFilter,
                underline: const SizedBox.shrink(),
                style: const TextStyle(fontSize: FontSize.s12, color: Colors.black87),
                items: _stepFilters.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                onChanged: (v) => setState(() => _stepFilter = v ?? 'All'),
              ),
              const Spacer(),
              Text(
                'QA approves the Plan of Care; then it goes to the doctor for signature.',
                style: TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              _header('Patient', 3),
              _header('Plan of Care', 3),
              _header('Created', 2),
              _header('QA', 2),
              _header('Current step', 3),
              _header('Signature', 2),
              _header('', 1),
            ]),
          ),
          const Divider(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? Center(
                        child: Text('No plans of care.',
                            style: TextStyle(fontSize: FontSize.s13, color: ColorManager.mediumgrey)),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final item = rows[i];
                          final badge = _signatureBadge(item);
                          final opening = _opening == item.patientFormId;
                          return InkWell(
                            onTap: _opening != null ? null : () => _open(item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(children: [
                                _cell(item.patient.name, 3),
                                Expanded(
                                  flex: 3,
                                  child: Row(children: [
                                    Flexible(
                                      child: Text(
                                        item.formType,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: FontSize.s12,
                                          color: ColorManager.blueprime,
                                          decoration: TextDecoration.underline,
                                          decorationColor: ColorManager.blueprime,
                                        ),
                                      ),
                                    ),
                                    if (opening) ...[
                                      const SizedBox(width: 8),
                                      const SizedBox(
                                          width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                                    ],
                                  ]),
                                ),
                                _cell(item.formDate, 2),
                                _cell(item.qa?.name ?? '-', 2),
                                _cell(item.currentStep ?? '-', 3),
                                Expanded(
                                  flex: 2,
                                  child: badge == null
                                      ? const Text('-', style: TextStyle(fontSize: FontSize.s12))
                                      : Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: badge.$2,
                                              borderRadius: BorderRadius.circular(AppSize.s4),
                                            ),
                                            child: Text(badge.$1,
                                                style: TextStyle(
                                                    fontSize: FontSize.s11,
                                                    fontWeight: FontWeight.w600,
                                                    color: badge.$3)),
                                          ),
                                        ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: InkWell(
                                      onTap: () => widget.onInfoTap?.call({
                                        'patient': item.patient.name,
                                        'formType': item.formType,
                                        'status': item.currentStep ?? item.status,
                                        'createdAt': item.formDate,
                                        'updatedAt': item.formDate,
                                        'clinician': '-',
                                        'clinicianImgUrl': '',
                                        'clinicianAbbr': '--',
                                        'clinicianColor': '#C5E1A5',
                                        'diagnosis': item.patient.primaryDiagnosis?.dgnName ?? '-',
                                        'subFormName': '-',
                                        'codingStaff': item.codingStaff?.name ?? '-',
                                        'qa': item.qa?.name ?? '-',
                                        'dateOfSubmission': item.formDate,
                                      }),
                                      child: Icon(Icons.info_outline_rounded,
                                          color: ColorManager.blueprime, size: IconSize.I18),
                                    ),
                                  ),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
