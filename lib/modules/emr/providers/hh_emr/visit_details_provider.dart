import 'package:flutter/material.dart';

// ── Patient data holder ───────────────────────────────────────────────────────
class EMRSelectedPatient {
  final int patientId;
  final String name;
  final String initials;
  final int avatarBgValue;
  final int avatarTextValue;
  final String mrn;
  final String episode;
  final String physician;
  final String diagnosis;
  final String insurance;
  final String authorization;
  final String status;
  final int chartId;
  final int episodeId;

  const EMRSelectedPatient({
    required this.patientId,
    required this.name,
    required this.initials,
    required this.avatarBgValue,
    required this.avatarTextValue,
    required this.mrn,
    required this.episode,
    required this.physician,
    required this.diagnosis,
    required this.insurance,
    required this.authorization,
    required this.status,
    required this.chartId,
    required this.episodeId,
  });
}

class EMRNavigationController extends ChangeNotifier {
  bool _isViewingVisit = false;
  int _visitId = 0;
  int get visitId => _visitId;

  bool get isViewingVisit => _isViewingVisit;

  void openVisit() {
    _isViewingVisit = true;
    notifyListeners();
  }

  void passVisitId({required int id}) {
    _visitId = id;
    notifyListeners();
  }

  void closeVisit() {
    _isViewingVisit = false;
    notifyListeners();
  }

  // ── Visit Details opened from a patient chart (Schedule tab list) ──────
  /// Its own screen, stacked over the chart (the calendar's Visit Details
  /// sits under it), so Back returns to the chart's Schedule tab.
  bool _isViewingChartVisit = false;
  int _chartVisitId = 0;
  bool get isViewingChartVisit => _isViewingChartVisit;
  int get chartVisitId => _chartVisitId;

  void openChartVisit(int visitId) {
    _chartVisitId = visitId;
    _isViewingChartVisit = true;
    notifyListeners();
  }

  void closeChartVisit() {
    _isViewingChartVisit = false;
    notifyListeners();
  }

  // ── Dashboard today visit tab ─────────────────────────────────────────────
  bool _isScheduleVisit = false;
  bool get isScheduleVisit => _isScheduleVisit;

  void openScheduleVisit() {
    _isScheduleVisit = true;
    notifyListeners();
  }

  void closeScheduleVisit() {
    _isScheduleVisit = false;
    notifyListeners();
  }

  // ── Today's Visits Map ────────────────────────────────────────────────────
  bool _isViewingMap = false;
  bool get isViewingMap => _isViewingMap;

  void openMap() {
    _isViewingMap = true;
    notifyListeners();
  }

  void closeMap() {
    _isViewingMap = false;
    notifyListeners();
  }

  // ── Patient Detail ────────────────────────────────────────────────────────
  bool _isViewingPatientDetail = false;
  EMRSelectedPatient? _selectedPatient;

  bool get isViewingPatientDetail => _isViewingPatientDetail;
  EMRSelectedPatient? get selectedPatient => _selectedPatient;

  void openPatientDetail(EMRSelectedPatient patient) {
    _selectedPatient = patient;
    _isViewingPatientDetail = true;
    notifyListeners();
  }

  /// Switches the open patient's chart to another chart/episode (the picker
  /// above the patient header). Screens reading selectedPatient reload.
  void selectChartEpisode({required int chartId, required int episodeId}) {
    final p = _selectedPatient;
    if (p == null || (p.chartId == chartId && p.episodeId == episodeId)) return;
    _selectedPatient = EMRSelectedPatient(
      patientId: p.patientId,
      name: p.name,
      initials: p.initials,
      avatarBgValue: p.avatarBgValue,
      avatarTextValue: p.avatarTextValue,
      mrn: p.mrn,
      episode: p.episode,
      physician: p.physician,
      diagnosis: p.diagnosis,
      insurance: p.insurance,
      authorization: p.authorization,
      status: p.status,
      chartId: chartId,
      episodeId: episodeId,
    );
    notifyListeners();
  }

  void closePatientDetail() {
    _isViewingPatientDetail = false;
    _selectedPatient = null;
    notifyListeners();
  }

  // ── Protocol Screen ───────────────────────────────────────────────────────
  bool _isViewingProtocol = false;
  bool get isViewingProtocol => _isViewingProtocol;

  void openProtocol() {
    _isViewingProtocol = true;
    notifyListeners();
  }

  void closeProtocol() {
    _isViewingProtocol = false;
    notifyListeners();
  }

  // ── Alerts Screen ─────────────────────────────────────────────────────────
  bool _isViewingAlerts = false;
  bool get isViewingAlerts => _isViewingAlerts;

  void openAlerts() {
    _isViewingAlerts = true;
    notifyListeners();
  }

  void closeAlerts() {
    _isViewingAlerts = false;
    notifyListeners();
  }

  // ── Plan of Care Screen ───────────────────────────────────────────────────
  bool _isViewingPlanOfCare = false;
  bool get isViewingPlanOfCare => _isViewingPlanOfCare;

  // Patient card data for Plan of Care screen
  String _pocPatientName = '';
  String _pocPatientStatus = '';
  String _pocImgUrl = '';
  List<String> _pocCareTeam = [];

  String get pocPatientName => _pocPatientName;
  String get pocPatientStatus => _pocPatientStatus;
  String get pocImgUrl => _pocImgUrl;
  List<String> get pocCareTeam => _pocCareTeam;

  void openPlanOfCare({
    String patientName = '',
    String patientStatus = '',
    String imgUrl = '',
    List<String> careTeam = const [],
  }) {
    _pocPatientName = patientName;
    _pocPatientStatus = patientStatus;
    _pocImgUrl = imgUrl;
    _pocCareTeam = List.from(careTeam);
    _isViewingPlanOfCare = true;
    notifyListeners();
  }

  void closePlanOfCare() {
    _isViewingPlanOfCare = false;
    notifyListeners();
  }

  // ── Frequency Detail Screen ───────────────────────────────────────────────
  bool _isViewingFrequencyDetail = false;
  bool get isViewingFrequencyDetail => _isViewingFrequencyDetail;

  /// The patient has no frequency yet: the screen says "Add Frequency".
  bool _isAddingFrequency = false;
  bool get isAddingFrequency => _isAddingFrequency;

  void openFrequencyDetail({bool adding = false}) {
    _isViewingFrequencyDetail = true;
    _isAddingFrequency = adding;
    notifyListeners();
  }

  void closeFrequencyDetail() {
    _isViewingFrequencyDetail = false;
    notifyListeners();
  }

  // ── Reset — call on new login to clear stale session state ───────────────
  void reset() {
    _isViewingVisit           = false;
    _isScheduleVisit          = false;
    _isViewingMap             = false;
    _isViewingPatientDetail   = false;
    _isViewingProtocol        = false;
    _isViewingAlerts          = false;
    _isViewingPlanOfCare      = false;
    _isViewingFrequencyDetail = false;
    _isAddingFrequency        = false;
    _isViewingChartVisit      = false;
    _chartVisitId             = 0;
    _visitId                  = 0;
    _selectedPatient          = null;
    notifyListeners();
  }

  // ── Snapshot / restore — the top menu leaving and reopening a chart ──────
  /// Everything open now: which patient/visit screens and what they show.
  /// The desktop keeps one when the top menu leaves a page, so browser Back
  /// (or Forward) to it reopens the same chart, see [restore].
  EmrNavSnapshot snapshot() => EmrNavSnapshot._(
        isViewingVisit: _isViewingVisit,
        visitId: _visitId,
        isScheduleVisit: _isScheduleVisit,
        isViewingMap: _isViewingMap,
        isViewingPatientDetail: _isViewingPatientDetail,
        selectedPatient: _selectedPatient,
        isViewingProtocol: _isViewingProtocol,
        isViewingAlerts: _isViewingAlerts,
        isViewingPlanOfCare: _isViewingPlanOfCare,
        pocPatientName: _pocPatientName,
        pocPatientStatus: _pocPatientStatus,
        pocImgUrl: _pocImgUrl,
        pocCareTeam: List.of(_pocCareTeam),
        isViewingFrequencyDetail: _isViewingFrequencyDetail,
        isAddingFrequency: _isAddingFrequency,
        isViewingChartVisit: _isViewingChartVisit,
        chartVisitId: _chartVisitId,
      );

  /// Puts back what [snapshot] took, replacing whatever is open now.
  void restore(EmrNavSnapshot s) {
    _isViewingVisit = s.isViewingVisit;
    _visitId = s.visitId;
    _isScheduleVisit = s.isScheduleVisit;
    _isViewingMap = s.isViewingMap;
    _isViewingPatientDetail = s.isViewingPatientDetail;
    _selectedPatient = s.selectedPatient;
    _isViewingProtocol = s.isViewingProtocol;
    _isViewingAlerts = s.isViewingAlerts;
    _isViewingPlanOfCare = s.isViewingPlanOfCare;
    _pocPatientName = s.pocPatientName;
    _pocPatientStatus = s.pocPatientStatus;
    _pocImgUrl = s.pocImgUrl;
    _pocCareTeam = List.of(s.pocCareTeam);
    _isViewingFrequencyDetail = s.isViewingFrequencyDetail;
    _isAddingFrequency = s.isAddingFrequency;
    _isViewingChartVisit = s.isViewingChartVisit;
    _chartVisitId = s.chartVisitId;
    notifyListeners();
  }
}

/// What [EMRNavigationController.snapshot] keeps.
class EmrNavSnapshot {
  const EmrNavSnapshot._({
    required this.isViewingVisit,
    required this.visitId,
    required this.isScheduleVisit,
    required this.isViewingMap,
    required this.isViewingPatientDetail,
    required this.selectedPatient,
    required this.isViewingProtocol,
    required this.isViewingAlerts,
    required this.isViewingPlanOfCare,
    required this.pocPatientName,
    required this.pocPatientStatus,
    required this.pocImgUrl,
    required this.pocCareTeam,
    required this.isViewingFrequencyDetail,
    required this.isAddingFrequency,
    required this.isViewingChartVisit,
    required this.chartVisitId,
  });

  final bool isViewingVisit;
  final int visitId;
  final bool isScheduleVisit;
  final bool isViewingMap;
  final bool isViewingPatientDetail;
  final EMRSelectedPatient? selectedPatient;
  final bool isViewingProtocol;
  final bool isViewingAlerts;
  final bool isViewingPlanOfCare;
  final String pocPatientName;
  final String pocPatientStatus;
  final String pocImgUrl;
  final List<String> pocCareTeam;
  final bool isViewingFrequencyDetail;
  final bool isAddingFrequency;
  final bool isViewingChartVisit;
  final int chartVisitId;
}

// ── Filter drawer provider ────────────────────────────────────────────────────
class FilterDrawerProvider extends ChangeNotifier {
  bool _isFilterOpen = false;

  // ── selected (live UI state) ──────────────────────────────────────────────
  Set<String> _selectedFormNames  = {};
  Set<String> _selectedInsurances = {};

  // ── saved (committed on Save tap — drives actual filtering) ──────────────
  Set<String> _savedFormNames  = {};
  Set<String> _savedInsurances = {};

  bool get isFilterOpen => _isFilterOpen;

  Set<String> get selectedFormNames  => _selectedFormNames;
  Set<String> get selectedInsurances => _selectedInsurances;
  Set<String> get savedFormNames     => _savedFormNames;
  Set<String> get savedInsurances    => _savedInsurances;

  bool get hasActiveFilters =>
      _savedFormNames.isNotEmpty || _savedInsurances.isNotEmpty;

  void openFilter() {
    _isFilterOpen = true;
    notifyListeners();
  }

  void closeFilter() {
    _isFilterOpen = false;
    notifyListeners();
  }

  void toggleFilter() {
    _isFilterOpen = !_isFilterOpen;
    notifyListeners();
  }

  // ── called on every checkbox toggle (live UI only) ────────────────────────
  void applyFilters({
    required Set<String> formNames,
    required Set<String> insurances,
  }) {
    _selectedFormNames  = Set.from(formNames);
    _selectedInsurances = Set.from(insurances);
    notifyListeners();
  }

  // ── called on Save tap — commits selected → saved ─────────────────────────
  void saveFilters() {
    _savedFormNames  = Set.from(_selectedFormNames);
    _savedInsurances = Set.from(_selectedInsurances);
    notifyListeners();
  }

  // ── clears both selected and saved ───────────────────────────────────────
  void clearFilters() {
    _selectedFormNames.clear();
    _selectedInsurances.clear();
    _savedFormNames.clear();
    _savedInsurances.clear();
    notifyListeners();
  }
}