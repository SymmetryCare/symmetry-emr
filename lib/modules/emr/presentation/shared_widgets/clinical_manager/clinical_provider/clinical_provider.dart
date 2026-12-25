import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_my_clinical_data.dart';

class ClinicalProvider extends ChangeNotifier {
  final PageController tabPageController = PageController(initialPage: 0);

  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  void selectButton(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  void selectButtonWhenReady(int index) {
    _selectedIndex = index;
    notifyListeners();
    _jumpWhenAttached(index);
  }

  void _jumpWhenAttached(int index, [int retryCount = 0]) {
    if (tabPageController.hasClients) {
      tabPageController.jumpToPage(index);
    } else if (retryCount < 10) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _jumpWhenAttached(index, retryCount + 1);
      });
    }
  }

  @override
  void dispose() {
    tabPageController.dispose();
    super.dispose();
  }
}



class OutstandingDocSearchProvider extends ChangeNotifier {
  final TextEditingController searchController = TextEditingController();

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void onSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    searchController.clear();
    _searchQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

// ── QA Manager Tab Provider ───────────────────────────────────────────────────
class QAManagerTabProvider extends ChangeNotifier {
  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  void selectButton(int index) {
    _selectedIndex = index;
    notifyListeners();
  }
}

// ── Case Conference tab-switcher ──────────────────────────────────────────────
class ClinicalCaseConfTabProvider extends ChangeNotifier {
  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  final Set<int> _initializedTabs = {};

  bool isTabInitialized(int index) => _initializedTabs.contains(index);

  void markTabInitialized(int index) {
    _initializedTabs.add(index);
  }

  void resetTab(int index) {
    _initializedTabs.remove(index);
    notifyListeners();
  }

  void selectButton(int index) {
    _selectedIndex = index;
    notifyListeners();
  }
}

class ClinicalCoordinatorProvider extends ChangeNotifier {
  PageController _pageController = PageController(initialPage: 0);

  int  _pageIdx                   = 0;
  bool _showChat                  = false;
  bool _isViewingOutstandingDoc   = false;
  bool _isClinicianSliderOpen     = false;
  bool _isViewingClinicianDetails = false;
  bool _isClinicianFilterOpen     = false;
  bool _isTaskFilterOpen          = false;
  bool _taskFilterIsOrders        = true;
  PatientFormStaffData? _selectedClinician;

  // ── Task filter state ─────────────────────────────────────────────────
  List<int>    _filterClinicianIds   = [];
  List<String> _filterClinicianNames = [];
  List<int>    _filterCoderIds       = [];
  List<String> _filterCoderNames     = [];
  List<int>    _filterQaIds          = [];
  List<String> _filterQaNames        = [];
  List<int>    _filterFormIds        = [];
  List<String> _filterFormNames      = [];
  List<int>    _filterPatientIds     = [];
  List<String> _filterPatientNames   = [];
  List<String> _filterInsuranceNames = [];
  DateTime?    _filterFromDate;
  DateTime?    _filterSubmissionDate;
  bool         _filterApplied        = false;

  // ── Save counter ──────────────────────────────────────────────────────
  int _filterSaveCount = 0;
  int get filterSaveCount => _filterSaveCount;

  void onFilterSaved() {
    _filterSaveCount++;
    notifyListeners();
  }

  // ── Clinician screen filter state ─────────────────────────────────────
  List<int>    _clinicianFilterIds     = [];
  List<String> _clinicianFilterNames   = [];
  List<int>?   _clinicianFilterZoneIds;
  DateTime?    _clinicianFilterPtoFrom;
  DateTime?    _clinicianFilterPtoTo;
  // Numeric employeeTypeId values (e.g. [4, 79]) — API's employeeTypeIds
  // param needs IDs, not abbreviations.
  List<int>    _clinicianFilterSkillIds = [];

  // Increments only when filter VALUES actually change (apply/clear),
  // never on openClinicianFilter()/closeClinicianFilter(). Screens that
  // need to react only to real filter changes (not panel open/close)
  // should compare this instead of listening to every notifyListeners().
  int _clinicianFilterVersion = 0;
  int get clinicianFilterVersion => _clinicianFilterVersion;

  // ── Getters ───────────────────────────────────────────────────────────
  int                   get pageIdx                   => _pageIdx;
  bool                  get showChat                  => _showChat;
  bool                  get isViewingOutstandingDoc   => _isViewingOutstandingDoc;
  bool                  get isClinicianSliderOpen     => _isClinicianSliderOpen;
  bool                  get isViewingClinicianDetails => _isViewingClinicianDetails;
  bool                  get isClinicianFilterOpen     => _isClinicianFilterOpen;
  bool                  get isTaskFilterOpen          => _isTaskFilterOpen;
  bool                  get taskFilterIsOrders        => _taskFilterIsOrders;
  PatientFormStaffData? get selectedClinician         => _selectedClinician;
  PageController        get pageController            => _pageController;
  List<int>             get filterClinicianIds        => _filterClinicianIds;
  List<String>          get filterClinicianNames      => _filterClinicianNames;
  List<int>             get filterCoderIds            => _filterCoderIds;
  List<String>          get filterCoderNames          => _filterCoderNames;
  List<int>             get filterQaIds               => _filterQaIds;
  List<String>          get filterQaNames             => _filterQaNames;
  List<int>             get filterFormIds             => _filterFormIds;
  List<String>          get filterFormNames           => _filterFormNames;
  List<int>             get filterPatientIds          => _filterPatientIds;
  List<String>          get filterPatientNames        => _filterPatientNames;
  List<String>          get filterInsuranceNames      => _filterInsuranceNames;
  DateTime?             get filterFromDate            => _filterFromDate;
  DateTime?             get filterSubmissionDate      => _filterSubmissionDate;
  bool                  get filterApplied             => _filterApplied;
  List<int>             get clinicianFilterIds        => _clinicianFilterIds;
  List<String>          get clinicianFilterNames      => _clinicianFilterNames;
  List<int>             get clinicianFilterZoneIds    => _clinicianFilterZoneIds ?? <int>[];
  DateTime?             get clinicianFilterPtoFrom    => _clinicianFilterPtoFrom;
  DateTime?             get clinicianFilterPtoTo      => _clinicianFilterPtoTo;
  List<int>             get clinicianFilterSkillIds   => _clinicianFilterSkillIds;

  // ── Task filter setters ───────────────────────────────────────────────
  void setFilterClinicians(List<int> ids, List<String> names) {
    _filterClinicianIds   = ids;
    _filterClinicianNames = names;
  }

  void setFilterCoders(List<int> ids, List<String> names) {
    _filterCoderIds   = ids;
    _filterCoderNames = names;
  }

  void setFilterQaStaff(List<int> ids, List<String> names) {
    _filterQaIds   = ids;
    _filterQaNames = names;
  }

  void setFilterForms(List<int> ids, List<String> names) {
    _filterFormIds   = ids;
    _filterFormNames = names;
  }

  void setFilterPatients(List<int> ids, List<String> names) {
    _filterPatientIds   = ids;
    _filterPatientNames = names;
  }

  void setFilterInsurances(List<String> names) {
    _filterInsuranceNames = names;
  }

  void setFilterFromDate(DateTime? date)       => _filterFromDate       = date;
  void setFilterSubmissionDate(DateTime? date) => _filterSubmissionDate = date;

  // ── Clinician screen filter setters ───────────────────────────────────
  // Combined setter: applies all clinician filter fields in one shot,
  // bumps clinicianFilterVersion (so listeners can distinguish a real
  // filter change from panel open/close), and notifies exactly once.
  void applyClinicianFilters({
    required List<int> clinicianIds,
    required List<String> clinicianNames,
    required List<int> zoneIds,
    required List<int> skillIds,
    DateTime? ptoFrom,
    DateTime? ptoTo,
  }) {
    _clinicianFilterIds      = clinicianIds;
    _clinicianFilterNames    = clinicianNames;
    _clinicianFilterZoneIds  = zoneIds;
    _clinicianFilterSkillIds = skillIds;
    _clinicianFilterPtoFrom  = ptoFrom;
    _clinicianFilterPtoTo    = ptoTo;
    _clinicianFilterVersion++;
    notifyListeners();
  }

  // Individual setters kept in case other callers still use them one at a
  // time — but the filter panel's Save button should use
  // applyClinicianFilters() above instead of calling these separately.
  void setClinicianFilter(List<int> ids, List<String> names) {
    _clinicianFilterIds   = ids;
    _clinicianFilterNames = names;
    notifyListeners();
  }

  void setClinicianZoneFilter(List<int> zoneIds) {
    _clinicianFilterZoneIds = zoneIds;
    notifyListeners();
  }

  void setClinicianPtoFilter(DateTime? from, DateTime? to) {
    _clinicianFilterPtoFrom = from;
    _clinicianFilterPtoTo   = to;
    notifyListeners();
  }

  void setClinicianSkillFilter(List<int> employeeTypeIds) {
    _clinicianFilterSkillIds = employeeTypeIds;
    notifyListeners();
  }

  // Bumps clinicianFilterVersion — this is a real filter change (going
  // from whatever was set back to empty), so screens listening for
  // filter changes should reload.
  void clearClinicianFilter() {
    _clinicianFilterIds      = [];
    _clinicianFilterNames    = [];
    _clinicianFilterZoneIds  = null;
    _clinicianFilterPtoFrom  = null;
    _clinicianFilterPtoTo    = null;
    _clinicianFilterSkillIds = [];
    _clinicianFilterVersion++;
    notifyListeners();
  }

  // ── Apply / clear task filter ─────────────────────────────────────────
  void applyTaskFilter() {
    _filterApplied    = !_filterApplied;
    _isTaskFilterOpen = false;
    _filterSaveCount++;
    notifyListeners();
  }

  void clearTaskFilter() {
    _filterClinicianIds   = [];
    _filterClinicianNames = [];
    _filterCoderIds       = [];
    _filterCoderNames     = [];
    _filterQaIds          = [];
    _filterQaNames        = [];
    _filterFormIds        = [];
    _filterFormNames      = [];
    _filterPatientIds     = [];
    _filterPatientNames   = [];
    _filterInsuranceNames = [];
    _filterFromDate       = null;
    _filterSubmissionDate = null;
    _filterApplied        = false;
    _filterSaveCount++;
    notifyListeners();
  }

  // ── Navigation ────────────────────────────────────────────────────────
  // NOTE: openClinicianFilter()/closeClinicianFilter() intentionally do
  // NOT touch _clinicianFilterVersion — they only toggle panel visibility,
  // not the filter values themselves.
  void openClinicianFilter() {
    _isClinicianFilterOpen = true;
    notifyListeners();
  }

  void closeClinicianFilter() {
    _isClinicianFilterOpen = false;
    notifyListeners();
  }

  void openTaskFilter({required bool isOrders}) {
    _isTaskFilterOpen   = true;
    _taskFilterIsOrders = isOrders;
    notifyListeners();
  }

  void closeTaskFilter() {
    _isTaskFilterOpen = false;
    notifyListeners();
  }

  void jumpTo(int index) {
    _pageIdx                   = index;
    _showChat                  = false;
    _isClinicianSliderOpen     = false;
    _isViewingClinicianDetails = false;
    _isClinicianFilterOpen     = false;
    _isTaskFilterOpen          = false;
    _selectedClinician         = null;
    if (_pageController.hasClients &&
        _pageController.positions.length == 1) {
      _pageController.jumpToPage(index);
    }
    notifyListeners();
  }

  void openClinicianSlider() {
    _isClinicianSliderOpen = true;
    notifyListeners();
  }

  void closeClinicianSlider() {
    _isClinicianSliderOpen = false;
    notifyListeners();
  }

  void openClinicianDetails(PatientFormStaffData clinician) {
    _selectedClinician         = clinician;
    _isViewingClinicianDetails = true;
    notifyListeners();
  }

  void closeClinicianDetails() {
    _isViewingClinicianDetails = false;
    _selectedClinician         = null;
    notifyListeners();
  }

  void openOutstandingDoc() {
    _isViewingOutstandingDoc = true;
    notifyListeners();
  }

  void closeOutstandingDoc() {
    _isViewingOutstandingDoc = false;
    notifyListeners();
  }

  void resetController() {
    _pageController.dispose();
    _pageController = PageController(initialPage: _pageIdx);
    notifyListeners();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}