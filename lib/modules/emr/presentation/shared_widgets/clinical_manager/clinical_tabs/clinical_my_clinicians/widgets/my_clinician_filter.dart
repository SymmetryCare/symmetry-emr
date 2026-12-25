import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/skill_filter_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/establishment_manager/zone_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/hr_module_manager/profile_mnager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/qa_coordinator_manager/qa_coader_filter_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/skill_filter_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/establishment_data/pay_rates/pay_rates_finance_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/qa_coordinator_data/qa_coader_filter_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';

class ClinicianFilterSliderPanel extends StatefulWidget {
  final VoidCallback onClose;
  const ClinicianFilterSliderPanel({super.key, required this.onClose});

  @override
  State<ClinicianFilterSliderPanel> createState() => _ClinicianFilterSliderPanelState();
}

class _ClinicianFilterSliderPanelState extends State<ClinicianFilterSliderPanel> {
  final TextEditingController _searchController = TextEditingController();

  List<PatientFormStaffData> _allClinicians      = [];
  List<PatientFormStaffData> _filteredClinicians = [];
  List<int>                  _selectedIds        = [];
  List<String>               _selectedNames      = [];
  bool                       _cliniciansLoading  = false;

  final Map<String, bool> _expanded = {
    'Clinician Name': false,
    'Skills':          false,
    'Productivity':   false,
    'Zones':           false,
    'Scheduled PTO':  false,
  };

  List<EmployeeTypeSkillData> _allSkills         = [];
  List<int>                    _selectedSkillIds = [];
  bool                        _skillsLoading    = true;

  final List<Map<String, dynamic>> _productivity = [
    {'label': 'High (≥ 90%)',    'checked': false},
    {'label': 'Medium (60–89%)', 'checked': false},
    {'label': 'Low (< 60%)',     'checked': false},
  ];

  List<SortByZoneData> _allZones        = [];
  List<int>            _selectedZoneIds = [];
  bool                 _zonesLoading    = true;

  DateTime? _ptoFromDate;
  DateTime? _ptoToDate;
  String?   _ptoDateError;

  @override
  void initState() {
    super.initState();
    _loadClinicians();
    _loadZones();
    _loadSkills();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final coordinator = context.read<ClinicalCoordinatorProvider>();
      _ptoFromDate  = coordinator.clinicianFilterPtoFrom;
      _ptoToDate    = coordinator.clinicianFilterPtoTo;
      _selectedSkillIds = List.from(coordinator.clinicianFilterSkillIds);
      if (mounted) setState(() {});
    });
  }

  Future<void> _loadClinicians() async {
    setState(() => _cliniciansLoading = true);
    try {
      final result = await getPatientFormStaff(context, type: 'clinician');
      if (mounted) {
        setState(() {
          _allClinicians      = result.data ?? [];
          _filteredClinicians = List.from(_allClinicians);
          _cliniciansLoading  = false;
        });
      }
    } catch (e) {
      print("Error loading clinicians $e");
      if (mounted) setState(() => _cliniciansLoading = false);
    }
  }

  Future<void> _loadZones() async {
    try {
      final employeeId = await TokenManager.getEmployeeId();
      final profile    = await getSearchByEmployeeIdProfileByText(context, employeeId);
      final officeId   = profile.officeId;
      print("Office ID: $officeId");
      final result     = await ZoneZipcodeDropdown(officeId, context);
      if (mounted) {
        setState(() {
          _allZones     = result;
          _zonesLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _zonesLoading = false);
    }
  }

  Future<void> _loadSkills() async {
    setState(() => _skillsLoading = true);
    try {
      final result = await getEmployeeTypesForCurrentDepartment(context);
      if (mounted) {
        setState(() {
          _allSkills     = result;
          _skillsLoading = false;
        });
      }
    } catch (e) {
      print("Error loading skills $e");
      if (mounted) setState(() => _skillsLoading = false);
    }
  }

  void _onSearch(String val) {
    setState(() {
      _filteredClinicians = val.isEmpty
          ? List.from(_allClinicians)
          : _allClinicians
          .where((c) => c.name.toLowerCase().contains(val.toLowerCase()))
          .toList();
    });
  }

  bool _allClinicianSelected() =>
      _allClinicians.isNotEmpty &&
          _allClinicians.every((c) => _selectedIds.contains(c.employeeId));

  void _toggleAllClinicians(bool? val) {
    setState(() {
      if (val == true) {
        _selectedIds   = _allClinicians.map((c) => c.employeeId).toList();
        _selectedNames = _allClinicians.map((c) => c.name).toList();
      } else {
        _selectedIds   = [];
        _selectedNames = [];
      }
    });
  }

  void _toggleAll(List<Map<String, dynamic>> list, bool? val) {
    setState(() {
      for (var item in list) item['checked'] = val ?? false;
    });
  }
  bool _allChecked(List<Map<String, dynamic>> list) => list.every((e) => e['checked'] == true);

  void _clearAll() {
    setState(() {
      _selectedIds   = [];
      _selectedNames = [];
      _searchController.clear();
      _filteredClinicians = List.from(_allClinicians);
      _selectedZoneIds  = [];
      _selectedSkillIds = [];
      _ptoFromDate  = null;
      _ptoToDate    = null;
      _ptoDateError = null;
      for (var item in _productivity) {
        item['checked'] = false;
      }
      for (var key in _expanded.keys) {
        _expanded[key] = false;
      }
    });
    // Bumps clinicianFilterVersion internally — screens listening for real
    // filter changes will correctly reload after Clear All.
    context.read<ClinicalCoordinatorProvider>().clearClinicianFilter();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _clinicianList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey),
            onChanged: _onSearch,
            decoration: InputDecoration(
              hintText: 'Search clinician',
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
          ),
          const SizedBox(height: AppSize.s8),
          if (_cliniciansLoading)
            const Center(child: CircularProgressIndicator())
          else ...[
            InkWell(
              onTap: () => _toggleAllClinicians(!_allClinicianSelected()),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSize.s18, height: AppSize.s18,
                    child: Checkbox(
                      value: _allClinicianSelected(),
                      onChanged: _toggleAllClinicians,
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
            ..._filteredClinicians.map((clinician) {
              final isSelected = _selectedIds.contains(clinician.employeeId);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppPadding.p6),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final ids   = List<int>.from(_selectedIds);
                      final names = List<String>.from(_selectedNames);
                      if (isSelected) {
                        ids.remove(clinician.employeeId);
                        names.remove(clinician.name);
                      } else {
                        ids.add(clinician.employeeId);
                        names.add(clinician.name);
                      }
                      _selectedIds   = ids;
                      _selectedNames = names;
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
                              final ids   = List<int>.from(_selectedIds);
                              final names = List<String>.from(_selectedNames);
                              if (val == true) {
                                ids.add(clinician.employeeId);
                                names.add(clinician.name);
                              } else {
                                ids.remove(clinician.employeeId);
                                names.remove(clinician.name);
                              }
                              _selectedIds   = ids;
                              _selectedNames = names;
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
                        child: Text(clinician.name,
                            style: TextStyle(
                                fontSize: FontSize.s12, color: ColorManager.darkgrey),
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

  Widget _skillList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_skillsLoading)
            const Center(child: CircularProgressIndicator())
          else if (_allSkills.isEmpty)
            Text('No skills found!',
                style: AllNoDataAvailable.customTextStyle(context))
          else ...[
              InkWell(
                onTap: () => setState(() {
                  if (_allSkills.every((s) =>
                      _selectedSkillIds.contains(s.employeeTypeId))) {
                    _selectedSkillIds = [];
                  } else {
                    _selectedSkillIds =
                        _allSkills.map((s) => s.employeeTypeId).toList();
                  }
                }),
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSize.s18, height: AppSize.s18,
                      child: Checkbox(
                        value: _allSkills.isNotEmpty &&
                            _allSkills.every((s) =>
                                _selectedSkillIds.contains(s.employeeTypeId)),
                        onChanged: (val) => setState(() {
                          _selectedSkillIds = val == true
                              ? _allSkills.map((s) => s.employeeTypeId).toList()
                              : [];
                        }),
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
              ..._allSkills.map((skill) {
                final isSelected = _selectedSkillIds.contains(skill.employeeTypeId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppPadding.p6),
                  child: InkWell(
                    onTap: () => setState(() {
                      final list = List<int>.from(_selectedSkillIds);
                      isSelected ? list.remove(skill.employeeTypeId) : list.add(skill.employeeTypeId);
                      _selectedSkillIds = list;
                    }),
                    child: Row(
                      children: [
                        SizedBox(
                          width: AppSize.s18, height: AppSize.s18,
                          child: Checkbox(
                            value: isSelected,
                            onChanged: (val) => setState(() {
                              final list = List<int>.from(_selectedSkillIds);
                              val == true
                                  ? list.add(skill.employeeTypeId)
                                  : list.remove(skill.employeeTypeId);
                              _selectedSkillIds = list;
                            }),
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
                          child: Text(skill.abbreviation,
                              style: TextStyle(
                                  fontSize: FontSize.s12, color: ColorManager.darkgrey),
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
                        onChanged: (val) =>
                            setState(() => list[index]['checked'] = val),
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
                          style: TextStyle(
                              fontSize: FontSize.s12, color: ColorManager.darkgrey)),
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

  Widget _zoneList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_zonesLoading)
            const Center(child: CircularProgressIndicator())
          else if (_allZones.isEmpty)
            Text('No zones found!',
                style: AllNoDataAvailable.customTextStyle(context))
          else ...[
              InkWell(
                onTap: () => setState(() {
                  if (_allZones.every((z) => _selectedZoneIds.contains(z.zoneId))) {
                    _selectedZoneIds = [];
                  } else {
                    _selectedZoneIds = _allZones.map((z) => z.zoneId).toList();
                  }
                }),
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSize.s18, height: AppSize.s18,
                      child: Checkbox(
                        value: _allZones.isNotEmpty &&
                            _allZones.every((z) => _selectedZoneIds.contains(z.zoneId)),
                        onChanged: (val) => setState(() {
                          _selectedZoneIds = val == true
                              ? _allZones.map((z) => z.zoneId).toList()
                              : [];
                        }),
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
              ..._allZones.map((zone) {
                final isSelected = _selectedZoneIds.contains(zone.zoneId);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppPadding.p6),
                  child: InkWell(
                    onTap: () => setState(() {
                      final ids = List<int>.from(_selectedZoneIds);
                      isSelected ? ids.remove(zone.zoneId) : ids.add(zone.zoneId);
                      _selectedZoneIds = ids;
                    }),
                    child: Row(
                      children: [
                        SizedBox(
                          width: AppSize.s18, height: AppSize.s18,
                          child: Checkbox(
                            value: isSelected,
                            onChanged: (val) => setState(() {
                              final ids = List<int>.from(_selectedZoneIds);
                              val == true ? ids.add(zone.zoneId) : ids.remove(zone.zoneId);
                              _selectedZoneIds = ids;
                            }),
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
                          child: Text(zone.zoneName,
                              style: TextStyle(
                                  fontSize: FontSize.s12, color: ColorManager.darkgrey),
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

  Widget _ptoDateRangeSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p16, vertical: AppPadding.p8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Date From',
              style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w500,
                  color: ColorManager.darkgrey)),
          const SizedBox(height: AppSize.s4),
          InkWell(
            onTap: () async {
              final picked = await CalendarDialogHelper.show(
                context: context,
                selectedDate: _ptoFromDate ?? DateTime.now(),
              );
              if (picked == null) return;
              setState(() {
                _ptoFromDate = picked;
                if (_ptoToDate != null && _ptoToDate!.isBefore(picked)) {
                  _ptoToDate    = null;
                  _ptoDateError = 'Date To was before the new Date From, so it has been cleared. '
                      'Please select a new Date To. ';
                } else {
                  _ptoDateError = null;
                }
              });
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
                    _ptoFromDate != null
                        ? CalendarDialogHelper.fmt(_ptoFromDate!)
                        : 'Select Date',
                    style: CustomTextStylesCommon.commonStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                      color: _ptoFromDate != null ? ColorManager.mediumgrey : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSize.s12),
          Text('Date To',
              style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w500,
                  color: ColorManager.darkgrey)),
          const SizedBox(height: AppSize.s4),
          InkWell(
            onTap: () async {
              final picked = await CalendarDialogHelper.show(
                context: context,
                selectedDate: _ptoToDate ?? (_ptoFromDate ?? DateTime.now()),
              );
              if (picked == null) return;

              if (_ptoFromDate != null && picked.isBefore(_ptoFromDate!)) {
                setState(() {
                  _ptoDateError =
                  'Date To cannot be before Date From (${CalendarDialogHelper.fmt(_ptoFromDate!)}). ';
                });
                return;
              }

              setState(() {
                _ptoToDate    = picked;
                _ptoDateError = null;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p10, vertical: AppPadding.p12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _ptoDateError != null ? ColorManager.red : Colors.grey.shade300,
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: ColorManager.blueprime),
                  const SizedBox(width: 8),
                  Text(
                    _ptoToDate != null
                        ? CalendarDialogHelper.fmt(_ptoToDate!)
                        : 'Select Date',
                    style: CustomTextStylesCommon.commonStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                      color: _ptoToDate != null ? ColorManager.mediumgrey : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_ptoDateError != null) ...[
            const SizedBox(height: AppSize.s4),
            Text(
              _ptoDateError!,
              style: CommonErrorMsg.customTextStyle(context),
            ),
          ],
          const SizedBox(height: AppSize.s8),
        ],
      ),
    );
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
                                fontSize: FontSize.s14,
                                fontWeight: FontWeight.w600,
                                color: ColorManager.mediumgrey)),
                      ],
                    ),
                    InkWell(
                      onTap: _clearAll,
                      child: Text('CLEAR ALL',
                          style: TextStyle(
                              fontSize: FontSize.s11,
                              fontWeight: FontWeight.w600,
                              color: ColorManager.blueprime)),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SectionHeader(
                        label: 'Clinician Name',
                        isExpanded: _expanded['Clinician Name']!,
                        onTap: () => setState(() =>
                        _expanded['Clinician Name'] = !_expanded['Clinician Name']!),
                      ),
                      if (_expanded['Clinician Name']!) _clinicianList(),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

                      SectionHeader(
                        label: 'Skills',
                        isExpanded: _expanded['Skills']!,
                        onTap: () => setState(() =>
                        _expanded['Skills'] = !_expanded['Skills']!),
                      ),
                      if (_expanded['Skills']!) _skillList(),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

                      SectionHeader(
                        label: 'Productivity',
                        isExpanded: _expanded['Productivity']!,
                        onTap: () => setState(() =>
                        _expanded['Productivity'] = !_expanded['Productivity']!),
                      ),
                      if (_expanded['Productivity']!)
                        _checkboxList(_productivity),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

                      SectionHeader(
                        label: 'Zones',
                        isExpanded: _expanded['Zones']!,
                        onTap: () => setState(() =>
                        _expanded['Zones'] = !_expanded['Zones']!),
                      ),
                      if (_expanded['Zones']!) _zoneList(),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),

                      SectionHeader(
                        label: 'Scheduled PTO',
                        isExpanded: _expanded['Scheduled PTO']!,
                        onTap: () => setState(() =>
                        _expanded['Scheduled PTO'] = !_expanded['Scheduled PTO']!),
                      ),
                      if (_expanded['Scheduled PTO']!) _ptoDateRangeSection(),
                      const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(right: 12,bottom: 20,top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () {
                        if (_ptoDateError != null) return;
                        final provider = context.read<ClinicalCoordinatorProvider>();
                        provider.applyClinicianFilters(
                          clinicianIds:   _selectedIds,
                          clinicianNames: _selectedNames,
                          zoneIds:        _selectedZoneIds,
                          skillIds:       _selectedSkillIds,
                          ptoFrom:        _ptoFromDate,
                          ptoTo:          _ptoToDate,
                        );
                        widget.onClose();
                      },
                      child: Text('Save',
                          style: TextStyle(
                              fontSize: FontSize.s13,
                              fontWeight: FontWeight.w600,
                              color: ColorManager.blueprime,
                              decoration: TextDecoration.underline,
                              decorationColor: ColorManager.blueprime)),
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