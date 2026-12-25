import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/insurance_filter_api.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/qa_coordinator_manager/qa_coader_filter_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/qa_coordinator_manager/qa_coader_patient_filter_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/qa_coordinator_data/qa_coader_filter_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/qa_coordinator_data/qa_coader_patient_filter_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';

enum TaskFilterSource { orders, poc }

class TaskFilterSliderPanel extends StatefulWidget {
  final VoidCallback onClose;
  final TaskFilterSource source;

  const TaskFilterSliderPanel({
    super.key,
    required this.onClose,
    this.source = TaskFilterSource.orders,
  });

  @override
  State<TaskFilterSliderPanel> createState() => _TaskFilterSliderPanelState();
}

class _TaskFilterSliderPanelState extends State<TaskFilterSliderPanel> {
  final TextEditingController _clinicianSearchController  = TextEditingController();
  final TextEditingController _formSearchController       = TextEditingController();
  final TextEditingController _coderSearchController      = TextEditingController();
  final TextEditingController _qaSearchController         = TextEditingController();
  final TextEditingController _patientSearchController    = TextEditingController();
  final TextEditingController _insuranceSearchController  = TextEditingController();

  // ── Real API data ──────────────────────────────────────────────────────
  List<PatientFormStaffData>           _allClinicians  = [];
  List<PatientFormStaffData>           _allCoders      = [];
  List<PatientFormStaffData>           _allQaStaff     = [];
  List<SupplyOrderPatientDropdownData> _allPatients    = [];
  List<FormData>                       _allForms       = [];
  List<DistinctInsuranceProviderData>  _allInsurances  = <DistinctInsuranceProviderData>[];

  List<PatientFormStaffData>           _filteredClinicians  = [];
  List<PatientFormStaffData>           _filteredCoders      = [];
  List<PatientFormStaffData>           _filteredQaStaff     = [];
  List<SupplyOrderPatientDropdownData> _filteredPatients    = [];
  List<FormData>                       _filteredForms       = [];
  List<DistinctInsuranceProviderData>  _filteredInsurances  = <DistinctInsuranceProviderData>[];

  bool _cliniciansLoading  = false;
  bool _codersLoading      = false;
  bool _qaLoading          = false;
  bool _patientsLoading    = false;
  bool _formsLoading       = false;
  bool _insurancesLoading  = false;

  // ── Local selection state ──────────────────────────────────────────────
  List<int>    _selectedClinicianIds   = [];
  List<String> _selectedClinicianNames = [];
  List<int>    _selectedCoderIds       = [];
  List<String> _selectedCoderNames     = [];
  List<int>    _selectedQaIds          = [];
  List<String> _selectedQaNames        = [];
  List<int>    _selectedPatientIds     = [];
  List<String> _selectedPatientNames   = [];
  List<int>    _selectedFormIds        = [];
  List<String> _selectedFormNames      = [];
  List<String> _selectedInsuranceNames = [];
  DateTime?    _fromDate;
  DateTime?    _submissionDate;

  // ── Expanded state ─────────────────────────────────────────────────────
  final Map<String, bool> _expanded = {
    'Content':            false,
    'Form Date':          false,
    'Patient Name':       false,
    'Clinician Name':     false,
    'Date of Submission': false,
    'Insurance Provider': false,
    'Agency':             false,
    'Form Name':          false,
    'Coding Staff':       false,
    'QA Staff':           false,
  };

  // ── Static checkbox lists ──────────────────────────────────────────────
  final List<Map<String, dynamic>> _submissionDates = [
    {'label': 'Today',      'checked': false},
    {'label': 'This Week',  'checked': false},
    {'label': 'This Month', 'checked': false},
    {'label': 'Custom',     'checked': false},
  ];

  final List<Map<String, dynamic>> _content = [
    {'label': 'Wheelchair',          'checked': false},
    {'label': 'Hospital Bed',        'checked': false},
    {'label': 'Oxygen Concentrator', 'checked': false},
    {'label': 'Walker',              'checked': false},
    {'label': 'CPAP Machine',        'checked': false},
  ];

  final List<Map<String, dynamic>> _summary = [
    {'label': 'Pending',   'checked': false},
    {'label': 'Completed', 'checked': false},
    {'label': 'Rejected',  'checked': false},
  ];

  List<String> get _sections => widget.source == TaskFilterSource.orders
      ? ['Content', 'Form Date', 'Patient Name', 'Clinician Name',
    'Date of Submission', 'Insurance Provider', 'Agency']
      : ['Form Name', 'Form Date', 'Patient Name', 'Clinician Name',
    'Date of Submission', 'Insurance Provider', 'Coding Staff', 'QA Staff'];

  @override
  void initState() {
    super.initState();
    final coordinator       = context.read<ClinicalCoordinatorProvider>();
    _selectedClinicianIds   = List.from(coordinator.filterClinicianIds);
    _selectedClinicianNames = List.from(coordinator.filterClinicianNames);
    _selectedInsuranceNames = List.from(coordinator.filterInsuranceNames);
    _fromDate               = coordinator.filterFromDate;
    _submissionDate         = coordinator.filterSubmissionDate;
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadClinicians(),
      _loadCoders(),
      _loadQaStaff(),
      _loadForms(),
      _loadPatients(),
      _loadInsurances(),
    ]);
  }

  Future<void> _loadClinicians() async {
    setState(() => _cliniciansLoading = true);
    try {
      final result = await getPatientFormStaff(context, type: 'clinician');
      if (mounted) setState(() {
        _allClinicians      = result.data ?? [];
        _filteredClinicians = List.from(_allClinicians);
        _cliniciansLoading  = false;
      });
    } catch (e) {
      print("Error loading clinicians $e");
      if (mounted) setState(() => _cliniciansLoading = false);
    }
  }

  Future<void> _loadCoders() async {
    setState(() => _codersLoading = true);
    try {
      final result = await getPatientFormStaff(context, type: 'coder');
      if (mounted) setState(() {
        _allCoders      = result.data ?? [];
        _filteredCoders = List.from(_allCoders);
        _codersLoading  = false;
      });
    } catch (e) {
      print("Error loading coders $e");
      if (mounted) setState(() => _codersLoading = false);
    }
  }

  Future<void> _loadQaStaff() async {
    setState(() => _qaLoading = true);
    try {
      final result = await getPatientFormStaff(context, type: 'qa');
      if (mounted) setState(() {
        _allQaStaff      = result.data ?? [];
        _filteredQaStaff = List.from(_allQaStaff);
        _qaLoading       = false;
      });
    } catch (e) {
      print("Error loading QA staff $e");
      if (mounted) setState(() => _qaLoading = false);
    }
  }

  Future<void> _loadPatients() async {
    setState(() => _patientsLoading = true);
    try {
      final result = await getSupplyOrderPatientDropdown(context, 'clinician-manager');
      if (mounted) setState(() {
        _allPatients      = result;
        _filteredPatients = List.from(_allPatients);
        _patientsLoading  = false;
      });
    } catch (e) {
      print("Error loading patients $e");
      if (mounted) setState(() => _patientsLoading = false);
    }
  }

  Future<void> _loadForms() async {
    setState(() => _formsLoading = true);
    try {
      final result = await getFormList(context);
      if (mounted) setState(() {
        _allForms      = result;
        _filteredForms = List.from(_allForms);
        _formsLoading  = false;
      });
    } catch (e) {
      print("Error loading forms $e");
      if (mounted) setState(() => _formsLoading = false);
    }
  }

  Future<void> _loadInsurances() async {
    setState(() => _insurancesLoading = true);
    try {
      final result = await getDistinctInsuranceProviders(context);
      if (mounted) setState(() {
        _allInsurances      = List<DistinctInsuranceProviderData>.from(result);
        _filteredInsurances = List<DistinctInsuranceProviderData>.from(result);
        _insurancesLoading  = false;
      });
    } catch (e) {
      print("Error loading insurances $e");
      if (mounted) setState(() => _insurancesLoading = false);
    }
  }

  // ── Search handlers ────────────────────────────────────────────────────
  void _onClinicianSearch(String val) => setState(() {
    _filteredClinicians = val.isEmpty
        ? List.from(_allClinicians)
        : _allClinicians.where((c) => c.name.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _onCoderSearch(String val) => setState(() {
    _filteredCoders = val.isEmpty
        ? List.from(_allCoders)
        : _allCoders.where((c) => c.name.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _onQaSearch(String val) => setState(() {
    _filteredQaStaff = val.isEmpty
        ? List.from(_allQaStaff)
        : _allQaStaff.where((c) => c.name.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _onPatientSearch(String val) => setState(() {
    _filteredPatients = val.isEmpty
        ? List.from(_allPatients)
        : _allPatients.where((p) => p.name.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _onFormSearch(String val) => setState(() {
    _filteredForms = val.isEmpty
        ? List.from(_allForms)
        : _allForms.where((f) => f.formName.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _onInsuranceSearch(String val) => setState(() {
    _filteredInsurances = val.isEmpty
        ? List<DistinctInsuranceProviderData>.from(_allInsurances)
        : _allInsurances.where((i) => i.providerName.toLowerCase().contains(val.toLowerCase())).toList();
  });

  void _clearAll() {
    setState(() {
      _selectedClinicianIds   = [];
      _selectedClinicianNames = [];
      _selectedCoderIds       = [];
      _selectedCoderNames     = [];
      _selectedQaIds          = [];
      _selectedQaNames        = [];
      _selectedPatientIds     = [];
      _selectedPatientNames   = [];
      _selectedFormIds        = [];
      _selectedFormNames      = [];
      _selectedInsuranceNames = [];
      _fromDate               = null;
      _submissionDate         = null;
      _clinicianSearchController.clear();
      _coderSearchController.clear();
      _qaSearchController.clear();
      _patientSearchController.clear();
      _formSearchController.clear();
      _insuranceSearchController.clear();
      _filteredClinicians = List.from(_allClinicians);
      _filteredCoders     = List.from(_allCoders);
      _filteredQaStaff    = List.from(_allQaStaff);
      _filteredPatients   = List.from(_allPatients);
      _filteredForms      = List.from(_allForms);
      _filteredInsurances = List<DistinctInsuranceProviderData>.from(_allInsurances);
      for (var key in _expanded.keys) _expanded[key] = false;
      for (var list in [_submissionDates, _content, _summary]) {
        for (var item in list) item['checked'] = false;
      }
    });
    context.read<ClinicalCoordinatorProvider>().clearTaskFilter();
  }

  // ── Select all helpers ─────────────────────────────────────────────────
  bool _allClinicianSelected() =>
      _allClinicians.isNotEmpty &&
          _allClinicians.every((c) => _selectedClinicianIds.contains(c.employeeId));

  void _toggleAllClinicians(bool? val) => setState(() {
    _selectedClinicianIds   = val == true ? _allClinicians.map((c) => c.employeeId).toList() : [];
    _selectedClinicianNames = val == true ? _allClinicians.map((c) => c.name).toList()       : [];
  });

  bool _allCodersSelected() =>
      _allCoders.isNotEmpty &&
          _allCoders.every((c) => _selectedCoderIds.contains(c.employeeId));

  void _toggleAllCoders(bool? val) => setState(() {
    _selectedCoderIds   = val == true ? _allCoders.map((c) => c.employeeId).toList() : [];
    _selectedCoderNames = val == true ? _allCoders.map((c) => c.name).toList()       : [];
  });

  bool _allQaSelected() =>
      _allQaStaff.isNotEmpty &&
          _allQaStaff.every((c) => _selectedQaIds.contains(c.employeeId));

  void _toggleAllQa(bool? val) => setState(() {
    _selectedQaIds   = val == true ? _allQaStaff.map((c) => c.employeeId).toList() : [];
    _selectedQaNames = val == true ? _allQaStaff.map((c) => c.name).toList()       : [];
  });

  bool _allPatientsSelected() =>
      _allPatients.isNotEmpty &&
          _allPatients.every((p) => _selectedPatientIds.contains(p.patientId));

  void _toggleAllPatients(bool? val) => setState(() {
    _selectedPatientIds   = val == true ? _allPatients.map((p) => p.patientId).toList() : [];
    _selectedPatientNames = val == true ? _allPatients.map((p) => p.name).toList()      : [];
  });

  bool _allFormsSelected() =>
      _allForms.isNotEmpty &&
          _allForms.every((f) => _selectedFormIds.contains(f.formId));

  void _toggleAllForms(bool? val) => setState(() {
    _selectedFormIds   = val == true ? _allForms.map((f) => f.formId).toList()   : [];
    _selectedFormNames = val == true ? _allForms.map((f) => f.formName).toList() : [];
  });

  bool _allChecked(List<Map<String, dynamic>> list) =>
      list.every((e) => e['checked'] == true);

  void _toggleAll(List<Map<String, dynamic>> list, bool? val) {
    setState(() {
      for (var item in list) item['checked'] = val ?? false;
    });
  }

  List<Map<String, dynamic>> _listFor(String label) {
    switch (label) {
      case 'Date of Submission': return _submissionDates;
      case 'Content':            return _content;
      case 'Agency':             return _summary;
      default:                   return [];
    }
  }

  // ── Search field widget ────────────────────────────────────────────────
  Widget _searchField(TextEditingController ctrl, String hint,
      void Function(String) onChanged) {
    return TextField(
      controller: ctrl,
      style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey),
        prefixIcon: Icon(Icons.search, size: AppSize.s16, color: ColorManager.mediumgrey),
        contentPadding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.s6),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.s6),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSize.s6),
          borderSide: BorderSide(color: ColorManager.blueprime, width: 1.5),
        ),
      ),
    );
  }

  // ── Generic staff list ─────────────────────────────────────────────────
  Widget _staffList({
    required List<PatientFormStaffData> items,
    required List<int> selectedIds,
    required List<String> selectedNames,
    required bool isLoading,
    required bool allSelected,
    required void Function(bool?) onToggleAll,
    required void Function(PatientFormStaffData, bool) onToggle,
    required TextEditingController searchCtrl,
    required String searchHint,
    required void Function(String) onSearch,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchField(searchCtrl, searchHint, onSearch),
          const SizedBox(height: AppSize.s8),
          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else ...[
            InkWell(
              onTap: () => onToggleAll(!allSelected),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSize.s18, height: AppSize.s18,
                    child: Checkbox(
                      value: allSelected,
                      onChanged: onToggleAll,
                      activeColor: ColorManager.blueprime,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: ColorManager.blueprime, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSize.s2)),
                    ),
                  ),
                  const SizedBox(width: AppSize.s8),
                  Text('Select all',
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          color: ColorManager.blueprime,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(height: AppSize.s4),
            ...items.map((staff) {
              final isSelected = selectedIds.contains(staff.employeeId);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppPadding.p6),
                child: InkWell(
                  onTap: () => onToggle(staff, !isSelected),
                  child: Row(
                    children: [
                      SizedBox(
                        width: AppSize.s18, height: AppSize.s18,
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (val) => onToggle(staff, val ?? false),
                          activeColor: ColorManager.blueprime,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSize.s2)),
                        ),
                      ),
                      const SizedBox(width: AppSize.s8),
                      Expanded(
                        child: Text(staff.name,
                            style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.darkgrey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
  }

  // ── Patient list ───────────────────────────────────────────────────────
  Widget _patientList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchField(_patientSearchController, 'Search patient', _onPatientSearch),
          const SizedBox(height: AppSize.s8),
          if (_patientsLoading)
            const Center(child: CircularProgressIndicator())
          else ...[
            InkWell(
              onTap: () => _toggleAllPatients(!_allPatientsSelected()),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSize.s18, height: AppSize.s18,
                    child: Checkbox(
                      value: _allPatientsSelected(),
                      onChanged: _toggleAllPatients,
                      activeColor: ColorManager.blueprime,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: ColorManager.blueprime, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSize.s2)),
                    ),
                  ),
                  const SizedBox(width: AppSize.s8),
                  Text('Select all',
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          color: ColorManager.blueprime,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(height: AppSize.s4),
            ..._filteredPatients.map((patient) {
              final isSelected = _selectedPatientIds.contains(patient.patientId);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppPadding.p6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final ids   = List<int>.from(_selectedPatientIds);
                      final names = List<String>.from(_selectedPatientNames);
                      if (isSelected) { ids.remove(patient.patientId); names.remove(patient.name); }
                      else            { ids.add(patient.patientId);    names.add(patient.name); }
                      _selectedPatientIds   = ids;
                      _selectedPatientNames = names;
                    });
                  },
                  child: Row(
                    children: [
                      SizedBox(
                        width: AppSize.s18, height: AppSize.s18,
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (val) {
                            setState(() {
                              final ids   = List<int>.from(_selectedPatientIds);
                              final names = List<String>.from(_selectedPatientNames);
                              if (val == true) { ids.add(patient.patientId); names.add(patient.name); }
                              else             { ids.remove(patient.patientId); names.remove(patient.name); }
                              _selectedPatientIds   = ids;
                              _selectedPatientNames = names;
                            });
                          },
                          activeColor: ColorManager.blueprime,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSize.s2)),
                        ),
                      ),
                      const SizedBox(width: AppSize.s8),
                      Expanded(
                        child: Text(patient.name,
                            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
  }

  // ── Form name list ─────────────────────────────────────────────────────
  Widget _formList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchField(_formSearchController, 'Search form', _onFormSearch),
          const SizedBox(height: AppSize.s8),
          if (_formsLoading)
            const Center(child: CircularProgressIndicator())
          else ...[
            InkWell(
              onTap: () => _toggleAllForms(!_allFormsSelected()),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSize.s18, height: AppSize.s18,
                    child: Checkbox(
                      value: _allFormsSelected(),
                      onChanged: _toggleAllForms,
                      activeColor: ColorManager.blueprime,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: ColorManager.blueprime, width: 1.5),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSize.s2)),
                    ),
                  ),
                  const SizedBox(width: AppSize.s8),
                  Text('Select all',
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          color: ColorManager.blueprime,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(height: AppSize.s4),
            ..._filteredForms.map((form) {
              final isSelected = _selectedFormIds.contains(form.formId);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppPadding.p6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final ids   = List<int>.from(_selectedFormIds);
                      final names = List<String>.from(_selectedFormNames);
                      if (isSelected) { ids.remove(form.formId); names.remove(form.formName); }
                      else            { ids.add(form.formId);    names.add(form.formName); }
                      _selectedFormIds   = ids;
                      _selectedFormNames = names;
                    });
                  },
                  child: Row(
                    children: [
                      SizedBox(
                        width: AppSize.s18, height: AppSize.s18,
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (val) {
                            setState(() {
                              final ids   = List<int>.from(_selectedFormIds);
                              final names = List<String>.from(_selectedFormNames);
                              if (val == true) { ids.add(form.formId);    names.add(form.formName); }
                              else             { ids.remove(form.formId); names.remove(form.formName); }
                              _selectedFormIds   = ids;
                              _selectedFormNames = names;
                            });
                          },
                          activeColor: ColorManager.blueprime,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSize.s2)),
                        ),
                      ),
                      const SizedBox(width: AppSize.s8),
                      Expanded(
                        child: Text(form.formName,
                            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
  }

  // ── Insurance list (API) ───────────────────────────────────────────────
  Widget _insuranceList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _searchField(_insuranceSearchController, 'Search insurance', _onInsuranceSearch),
          const SizedBox(height: AppSize.s8),
          if (_insurancesLoading)
            const Center(child: CircularProgressIndicator(strokeWidth: 2))
          else if (_filteredInsurances.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
              child: Text('No insurances found',
                  style: AllNoDataAvailable.customTextStyle(context)),
            )
          else
            ..._filteredInsurances.map((DistinctInsuranceProviderData ins) {
              final isSelected = _selectedInsuranceNames.contains(ins.providerName);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppPadding.p6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final list = List<String>.from(_selectedInsuranceNames);
                      isSelected ? list.remove(ins.providerName) : list.add(ins.providerName);
                      _selectedInsuranceNames = list;
                    });
                  },
                  child: Row(
                    children: [
                      SizedBox(
                        width: AppSize.s18, height: AppSize.s18,
                        child: Checkbox(
                          value: isSelected,
                          onChanged: (val) {
                            setState(() {
                              final list = List<String>.from(_selectedInsuranceNames);
                              val == true ? list.add(ins.providerName) : list.remove(ins.providerName);
                              _selectedInsuranceNames = list;
                            });
                          },
                          activeColor: ColorManager.blueprime,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSize.s2)),
                        ),
                      ),
                      const SizedBox(width: AppSize.s8),
                      Expanded(
                        child: Text(ins.providerName,
                            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
  }

  // ── Static checkbox list ───────────────────────────────────────────────
  Widget _checkboxList(List<Map<String, dynamic>> list) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _toggleAll(list, !_allChecked(list)),
            child: Row(
              children: [
                SizedBox(
                  width: AppSize.s18, height: AppSize.s18,
                  child: Checkbox(
                    value: _allChecked(list),
                    onChanged: (val) => _toggleAll(list, val),
                    activeColor: ColorManager.blueprime,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: ColorManager.blueprime, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSize.s2)),
                  ),
                ),
                const SizedBox(width: AppSize.s8),
                Text('Select all',
                    style: TextStyle(
                        fontSize: FontSize.s12,
                        color: ColorManager.blueprime,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const SizedBox(height: AppSize.s4),
          ...list.asMap().entries.map((e) {
            final index = e.key;
            final item  = e.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppPadding.p6),
              child: InkWell(
                onTap: () => setState(() => list[index]['checked'] = !item['checked']),
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSize.s18, height: AppSize.s18,
                      child: Checkbox(
                        value: item['checked'],
                        onChanged: (val) => setState(() => list[index]['checked'] = val),
                        activeColor: ColorManager.blueprime,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppSize.s2)),
                      ),
                    ),
                    const SizedBox(width: AppSize.s8),
                    Expanded(
                      child: Text(item['label'],
                          style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey)),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
  }

  // ── Form Date picker ───────────────────────────────────────────────────
  Widget _formDateSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p10, vertical: AppPadding.p8),
      child: InkWell(
        onTap: () async {
          final picked = await CalendarDialogHelper.show(
            context: context,
            selectedDate: _fromDate ?? DateTime.now(),
          );
          if (picked != null) setState(() => _fromDate = picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppPadding.p10, vertical: AppPadding.p12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: ColorManager.blueprime),
              const SizedBox(width: 8),
              Text(
                _fromDate != null
                    ? CalendarDialogHelper.fmt(_fromDate!)
                    : 'Select Date',
                style: CustomTextStylesCommon.commonStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  color: _fromDate != null ? ColorManager.mediumgrey : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Date of Submission picker ──────────────────────────────────────────
  Widget _submissionDateSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p10, vertical: AppPadding.p8),
      child: InkWell(
        onTap: () async {
          final picked = await CalendarDialogHelper.show(
            context: context,
            selectedDate: _submissionDate ?? DateTime.now(),
          );
          if (picked != null) setState(() => _submissionDate = picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppPadding.p10, vertical: AppPadding.p12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: ColorManager.blueprime),
              const SizedBox(width: 8),
              Text(
                _submissionDate != null
                    ? CalendarDialogHelper.fmt(_submissionDate!)
                    : 'Select Date',
                style: CustomTextStylesCommon.commonStyle(
                  fontWeight: FontWeight.w400,
                  fontSize: 12,
                  color: _submissionDate != null ? ColorManager.mediumgrey : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionContent(String label) {
    switch (label) {
      case 'Patient Name':      return _patientList();
      case 'Insurance Provider': return _insuranceList();   // ← API now

      case 'Clinician Name':
        return _staffList(
          items:         _filteredClinicians,
          selectedIds:   _selectedClinicianIds,
          selectedNames: _selectedClinicianNames,
          isLoading:     _cliniciansLoading,
          allSelected:   _allClinicianSelected(),
          onToggleAll:   _toggleAllClinicians,
          onToggle: (staff, selected) {
            setState(() {
              final ids   = List<int>.from(_selectedClinicianIds);
              final names = List<String>.from(_selectedClinicianNames);
              if (selected) { ids.add(staff.employeeId); names.add(staff.name); }
              else          { ids.remove(staff.employeeId); names.remove(staff.name); }
              _selectedClinicianIds   = ids;
              _selectedClinicianNames = names;
            });
          },
          searchCtrl: _clinicianSearchController,
          searchHint: 'Search clinician',
          onSearch:   _onClinicianSearch,
        );

      case 'Coding Staff':
        return _staffList(
          items:         _filteredCoders,
          selectedIds:   _selectedCoderIds,
          selectedNames: _selectedCoderNames,
          isLoading:     _codersLoading,
          allSelected:   _allCodersSelected(),
          onToggleAll:   _toggleAllCoders,
          onToggle: (staff, selected) {
            setState(() {
              final ids   = List<int>.from(_selectedCoderIds);
              final names = List<String>.from(_selectedCoderNames);
              if (selected) { ids.add(staff.employeeId); names.add(staff.name); }
              else          { ids.remove(staff.employeeId); names.remove(staff.name); }
              _selectedCoderIds   = ids;
              _selectedCoderNames = names;
            });
          },
          searchCtrl: _coderSearchController,
          searchHint: 'Search coder',
          onSearch:   _onCoderSearch,
        );

      case 'QA Staff':
        return _staffList(
          items:         _filteredQaStaff,
          selectedIds:   _selectedQaIds,
          selectedNames: _selectedQaNames,
          isLoading:     _qaLoading,
          allSelected:   _allQaSelected(),
          onToggleAll:   _toggleAllQa,
          onToggle: (staff, selected) {
            setState(() {
              final ids   = List<int>.from(_selectedQaIds);
              final names = List<String>.from(_selectedQaNames);
              if (selected) { ids.add(staff.employeeId); names.add(staff.name); }
              else          { ids.remove(staff.employeeId); names.remove(staff.name); }
              _selectedQaIds   = ids;
              _selectedQaNames = names;
            });
          },
          searchCtrl: _qaSearchController,
          searchHint: 'Search QA staff',
          onSearch:   _onQaSearch,
        );

      case 'Form Name':          return _formList();
      case 'Form Date':          return _formDateSection();
      case 'Date of Submission': return _submissionDateSection();
      default:                   return _checkboxList(_listFor(label));
    }
  }

  @override
  void dispose() {
    _clinicianSearchController.dispose();
    _formSearchController.dispose();
    _coderSearchController.dispose();
    _qaSearchController.dispose();
    _patientSearchController.dispose();
    _insuranceSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Material(
        elevation: 8,
        child: Container(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppPadding.p16, vertical: AppPadding.p12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.menu_open_outlined, size: AppSize.s18, color: ColorManager.mediumgrey),
                        const SizedBox(width: AppSize.s8),
                        Text('Filters',
                            style: TextStyle(
                                fontSize:   FontSize.s14,
                                fontWeight: FontWeight.w600,
                                color:      ColorManager.mediumgrey)),
                      ],
                    ),
                    InkWell(
                      onTap: _clearAll,
                      child: Text('CLEAR ALL',
                          style: TextStyle(
                              fontSize:   FontSize.s11,
                              fontWeight: FontWeight.w600,
                              color:      ColorManager.blueprime)),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

              // ── Body ──────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: _sections.map((label) {
                      return Column(
                        children: [
                          InkWell(
                            onTap: () => setState(() =>
                            _expanded[label] = !(_expanded[label] ?? false)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: AppPadding.p16,
                                  vertical: AppPadding.p12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(label,
                                      style: TextStyle(
                                          fontSize:   FontSize.s13,
                                          fontWeight: FontWeight.w500,
                                          color:      ColorManager.darkgrey)),
                                  Icon(
                                    (_expanded[label] ?? false)
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    color: ColorManager.mediumgrey,
                                    size:  AppSize.s18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_expanded[label] ?? false)
                            _buildSectionContent(label),
                          const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),

              // ── Footer — Save ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 20, top: 10, right: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () {
                        final coordinator = context.read<ClinicalCoordinatorProvider>();
                        coordinator.setFilterClinicians(_selectedClinicianIds, _selectedClinicianNames);
                        coordinator.setFilterCoders(_selectedCoderIds, _selectedCoderNames);
                        coordinator.setFilterQaStaff(_selectedQaIds, _selectedQaNames);
                        coordinator.setFilterForms(_selectedFormIds, _selectedFormNames);
                        coordinator.setFilterPatients(_selectedPatientIds, _selectedPatientNames);
                        coordinator.setFilterInsurances(_selectedInsuranceNames);
                        coordinator.setFilterFromDate(_fromDate);
                        coordinator.setFilterSubmissionDate(_submissionDate);
                        coordinator.applyTaskFilter();
                        widget.onClose();
                      },
                      child: Text(
                        'Save',
                        style: TextStyle(
                          fontSize:        FontSize.s13,
                          fontWeight:      FontWeight.w600,
                          color:           ColorManager.blueprime,
                          decoration:      TextDecoration.underline,
                          decorationColor: ColorManager.blueprime,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class SliderDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const SliderDetailRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppPadding.p10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: TextStyle(
                    fontSize: FontSize.s11,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.darkgrey)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(fontSize: FontSize.s11, color: ColorManager.grey)),
          ),
        ],
      ),
    );
  }
}