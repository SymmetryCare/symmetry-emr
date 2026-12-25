import 'dart:async';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/const_oasis_navigation.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_tasks_poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup_short.dart';

// Status label → API value map.
// 'All' maps to null so PocRepository.getPoc omits the status param
// entirely, returning every record — same as before any selection.
const Map<String, String?> _statusApiMap = {
  'Pending':          'pending',
  'Need Correction':  'needs_correction',
  'Corrected':        'corrected',
  'Completed':        'completed',
};

class TasksPocScreen extends StatefulWidget {
  final void Function(Map<String, String>)? onInfoTap;
  final VoidCallback? onFilterTap;
  const TasksPocScreen({super.key, this.onInfoTap, this.onFilterTap});

  @override
  State<TasksPocScreen> createState() => _TasksPocScreenState();
}

class _TasksPocScreenState extends State<TasksPocScreen> {
  // ── Data ───────────────────────────────────────────────────────────────────
  List<PocData> _allData       = [];
  List<PocData> _filteredList  = [];

  // ── Pagination ─────────────────────────────────────────────────────────────
  int       _currentPage   = 1;
  final int _itemsPerPage  = 10;

  // ── State ──────────────────────────────────────────────────────────────────
  bool    _isLoading           = false;
  // ✅ CHANGED — default to 'pending' since the API returns no data
  // when status is omitted.
  String? _selectedStatus      = 'pending';
  String  _selectedStatusLabel = 'Pending';

  // ✅ NEW — tracks which row's navigation is currently in flight.
  // Keyed by patientFormId so only the tapped row shows its loader
  // (rows are built inline via ListView.builder, not as separate
  // StatefulWidgets, so a single bool would light up every row).
  int? _navigatingFormId;

  ClinicalCoordinatorProvider? _coordinator;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _coordinator = context.read<ClinicalCoordinatorProvider>();
      _coordinator!.addListener(_onFilterChanged);
    });
  }

  @override
  void dispose() {
    _coordinator?.removeListener(_onFilterChanged);
    super.dispose();
  }

  // Reload button next to the filter icon — re-hits the same GET
  // API as initial load and refreshes the list.
  Future<void> _onReload() async {
    await _load();
  }

  void _onFilterChanged() {
    if (!mounted) return;
    setState(() => _currentPage = 1);
    _applyFilters();
  }

  String _toDateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() => _isLoading = true);

    final data = await getPocList(
      context,
      page:   1,
      limit:  99999,
      status: _selectedStatus,
    );

    setState(() {
      _allData   = data.data ?? [];
      _isLoading = false;
    });

    _applyFilters();
  }

  void _applyFilters() {
    if (!mounted) return;
    final coordinator = context.read<ClinicalCoordinatorProvider>();

    List<PocData> result = List.of(_allData);

    final selectedPatientIds = coordinator.filterPatientIds;
    if (selectedPatientIds.isNotEmpty) {
      result = result.where((item) => selectedPatientIds.contains(item.patient.ptId)).toList();
    }

    final selectedClinicianIds = coordinator.filterClinicianIds;
    if (selectedClinicianIds.isNotEmpty) {
      result = result.where((item) =>
      item.clinician != null &&
          selectedClinicianIds.contains(item.clinician!.staffId)).toList();
    }

    final selectedCoderIds = coordinator.filterCoderIds;
    if (selectedCoderIds.isNotEmpty) {
      result = result.where((item) =>
      item.codingStaff != null &&
          selectedCoderIds.contains(item.codingStaff!.staffId)).toList();
    }

    final selectedQaIds = coordinator.filterQaIds;
    if (selectedQaIds.isNotEmpty) {
      result = result.where((item) =>
      item.qa != null &&
          selectedQaIds.contains(item.qa!.staffId)).toList();
    }

    final selectedFormIds = coordinator.filterFormIds;
    if (selectedFormIds.isNotEmpty) {
      result = result.where((item) => selectedFormIds.contains(item.formId)).toList();
    }

    final fromDate = coordinator.filterFromDate;
    if (fromDate != null) {
      final fromDateStr = _toDateStr(fromDate);
      result = result.where((item) {
        if (item.createdAt.isEmpty) return false;
        try {
          final dt = DateTime.parse(item.createdAt);
          return _toDateStr(dt) == fromDateStr;
        } catch (_) { return false; }
      }).toList();
    }

    final submissionDate = coordinator.filterSubmissionDate;
    if (submissionDate != null) {
      final submissionDateStr = _toDateStr(submissionDate);
      result = result.where((item) {
        if (item.dateOfSubmission == null || item.dateOfSubmission!.isEmpty) return false;
        try {
          final dt = DateTime.parse(item.dateOfSubmission!);
          return _toDateStr(dt) == submissionDateStr;
        } catch (_) { return false; }
      }).toList();
    }

    setState(() {
      _filteredList = result;
      final totalPages = (_filteredList.length / _itemsPerPage).ceil().clamp(1, 999999);
      if (_currentPage > totalPages) _currentPage = totalPages;
    });
  }

  // ── Paginated slice ────────────────────────────────────────────────────────
  List<PocData> _paginatedList(List<PocData> source) {
    final start = (_currentPage - 1) * _itemsPerPage;
    final end   = (start + _itemsPerPage).clamp(0, source.length);
    return source.sublist(start, end);
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso);
      return '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return '-';
    }
  }

  // ✅ NEW — same "is this name usable" convention used across the
  // other task screens (empty or literally "unknown" → treat as
  // missing).
  bool _isUnknownName(String? name) {
    final trimmed = (name ?? '').trim();
    return trimmed.isEmpty || trimmed.toLowerCase() == 'unknown';
  }

  // ✅ NEW — wraps formPOCNavigation with a per-row loader. Blocks
  // re-tap while navigating (both on the same row and others),
  // clears the flag in `finally` so it resets even if navigation
  // throws.
  Future<void> _onFormTap(PocData item) async {
    if (_navigatingFormId != null) return;
    setState(() => _navigatingFormId = item.patientFormId);
    try {
      await formPOCNavigation(
        context: context,
        patientFormId: item.patientFormId,
        ptId:          item.patient.ptId,
        chartNo:       int.parse(item.patient.chartNo),
      );
    } finally {
      if (mounted) setState(() => _navigatingFormId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<OutstandingDocSearchProvider>();
    final String query   = searchProvider.searchQuery.toLowerCase();

    // client-side search on top of filtered list
    final displayList = query.isEmpty
        ? _filteredList
        : _filteredList.where((item) =>
    item.patient.name.toLowerCase().contains(query) ||
        item.formName.toLowerCase().contains(query) ||
        item.status.toLowerCase().contains(query) ||
        (item.patient.primaryDiagnosis?.dgnName.toLowerCase()
            .contains(query) ?? false) ||
        (item.clinician?.name.toLowerCase().contains(query) ?? false))
        .toList();

    final paginatedList = _paginatedList(displayList);

    // ── Content (horizontal scroll now handled by parent tab-bar screen) ──
    return Padding(
      padding: const EdgeInsets.only(
          left: AppSizeConst.A40, right: AppSizeConst.A40, top: AppSizeConst.A20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ── Search + filter ───────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CustomSearchFieldSM(
                    searchController: searchProvider.searchController,
                    width: 300,
                    onPressed: () => searchProvider.onSearch(
                        searchProvider.searchController.text),
                  ),
                  const SizedBox(width: AppSize.s25),
                  IconButton(
                    hoverColor:     Colors.transparent,
                    splashColor:    Colors.transparent,
                    highlightColor: Colors.transparent,
                    onPressed: widget.onFilterTap,
                    icon: Image.asset(
                      "images/sm/sm_refferal/filter_icon.png",
                      height: AppSize.s18,
                      width:  AppSize.s16,
                    ),
                  ),
                  const SizedBox(width: AppSize.s25),
                  ReloadIconButton(onTap: _onReload),
                ],
              ),

              // ── Status dropdown ─────────────────────────────────────
              SizedBox(
                width: 180,
                child: CustomDropdownhint(
                  items: _statusApiMap.keys.toList(),
                  hint: 'Sort By',
                  initialValue: _selectedStatusLabel,
                  onChanged: (label) {
                    setState(() {
                      _selectedStatusLabel = label;
                      _selectedStatus      = _statusApiMap[label];
                      _currentPage         = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSize.s10),

          // ── Table header ──────────────────────────────────────────────────
          Container(
            height: AppSize.s33,
            decoration: BoxDecoration(
              color:        ColorManager.SMFBlue,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.only(
                left: AppPadding.p40, right: AppPadding.p35),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text("Form Type",      style: EMRListViewHead.customTextStyle(context))),
                Expanded(flex: 2, child: Text("Form Date",      style: EMRListViewHead.customTextStyle(context))),
                Expanded(flex: 2, child: Text("Patient Name",   style: EMRListViewHead.customTextStyle(context))),
                Expanded(flex: 2, child: Padding(
                  padding: const EdgeInsets.only(left: AppPadding.p8),
                  child: Text("Clinician Name", textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context)),
                )),
                Expanded(flex: 3, child: Text("Date of Creation", textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                Expanded(flex: 2, child: Padding(
                  padding: const EdgeInsets.only(left: AppPadding.p5),
                  child: Text("Coding Staff", style: EMRListViewHead.customTextStyle(context)),
                )),
                Expanded(flex: 1, child: Text("QA Staff", textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                const Expanded(flex: 1, child: SizedBox()),
              ],
            ),
          ),

          const SizedBox(height: AppSize.s10),

          // ── List ──────────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayList.isEmpty
                ? Center(child: Text('No data found!',
              style: AllNoDataAvailable.customTextStyle(context),))
                : ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: ListView.builder(
                itemCount: paginatedList.length,
                itemBuilder: (BuildContext context, int index) {
                  final item          = paginatedList[index];
                  final clinician     = item.clinician;
                  final diagnosisName = item.patient.primaryDiagnosis?.dgnName ?? '-';
                  final subFormName   = item.subForms.isNotEmpty
                      ? item.subForms.first.subFormName
                      : '-';

                  // ✅ NEW — resolved once per row, drives the
                  // Clinician Info column below.
                  final bool isClinicianUnknown =
                      clinician == null || _isUnknownName(clinician.name);

                  // ✅ NEW — is this specific row's navigation in flight.
                  final bool isRowNavigating =
                      _navigatingFormId == item.patientFormId;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppPadding.p7),
                    child: InkWell(
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: (item.patientFormId == 0 || _navigatingFormId != null)
                          ? null
                          : () => _onFormTap(item),

                      child: Container(
                        decoration: BoxDecoration(
                          color:    Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade300, width: 3),
                            left:   BorderSide(color: Colors.grey.shade300, width: 1),
                            right:  BorderSide(color: Colors.grey.shade300, width: 1),
                          ),
                        ),
                        // ✅ CHANGED — wrapped content in a Stack so a
                        // small loader can render centered over the
                        // row while its navigation is in flight,
                        // instead of a bare Padding → Row.
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                left:   AppPadding.p12,
                                right:  AppPadding.p20,
                                top:    AppPadding.p10,
                                bottom: AppPadding.p10,
                              ),
                              child: Opacity(
                                opacity: isRowNavigating ? 0.4 : 1,
                                child: Row(
                                  children: [
                                    // ── Form Type ──────────────────
                                    Expanded(
                                      flex: 2,
                                      child: Text(item.formName,
                                          textAlign: TextAlign.center,
                                          style: EMRListViewHead.customTextStyle(context)
                                              .copyWith(fontWeight: FontWeight.w400)),
                                    ),
                                    const SizedBox(width: AppSize.s20),

                                    // ── Form Date ──────────────────
                                    Expanded(
                                      flex: 2,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 15.0),
                                        child: Text(_formatDate(item.createdAt),
                                            style: EMRListViewHead.customTextStyle(context)
                                                .copyWith(fontWeight: FontWeight.w400)),
                                      ),
                                    ),

                                    // ── Patient Info ────────────────
                                    Expanded(
                                      flex: 3,
                                      child: InkWell(
                                        splashColor: Colors.transparent,
                                        hoverColor: Colors.transparent,
                                        focusColor: Colors.transparent,
                                        onTap: () => showDialog(
                                            context: context,
                                            builder: (_) => ClinicianDetailsSubPopupShort(
                                                patientId: item.patient.ptId)),
                                        child: Padding(
                                          padding: const EdgeInsets.only(left: 20),
                                          child: Row(
                                            children: [
                                              ClipOval(
                                                child: item.patient.imgurl.isNotEmpty
                                                    ? Image.network(
                                                  item.patient.imgurl,
                                                  width:  44,
                                                  height: 44,
                                                  fit:    BoxFit.cover,
                                                  errorBuilder: (_, __, ___) => Image.asset(
                                                    "images/profilepic.png",
                                                    width:  44,
                                                    height: 44,
                                                    fit:    BoxFit.cover,
                                                  ),
                                                )
                                                    : Image.asset(
                                                  "images/profilepic.png",
                                                  width:  44,
                                                  height: 44,
                                                  fit:    BoxFit.cover,
                                                ),
                                              ),
                                              const SizedBox(width: AppSize.s10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(item.patient.name,
                                                        style: EMRListViewHead.customTextStyle(context)),
                                                    const SizedBox(height: AppSize.s6),
                                                    Text(diagnosisName,
                                                        style: EMRListViewHead.customTextStyle(context)
                                                            .copyWith(fontWeight: FontWeight.w400)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSize.s5),

                                    // ── Clinician Info ──────────────
                                    // ✅ CHANGED — when clinician is null or
                                    // its name is empty/"unknown", show a
                                    // plain "-" instead of avatar + badge +
                                    // name, and the onTap (which navigates
                                    // using clinician.staffId) is disabled.
                                    Expanded(
                                      flex: 3,
                                      child: isClinicianUnknown
                                          ? Text("              -",
                                          style: EMRListViewHead.customTextStyle(context))
                                          : InkWell(
                                        splashColor: Colors.transparent,
                                        hoverColor: Colors.transparent,
                                        focusColor: Colors.transparent,
                                        onTap: () => showDialog(
                                          context: context,
                                          builder: (_) => ClinicianDetailsSubPopup(
                                            clinicianId:  clinician!.staffId,
                                            abbreviation: clinician.abbreviation,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.only(left: 10),
                                          child: Row(
                                            children: [
                                              Stack(
                                                clipBehavior: Clip.none,
                                                children: [
                                                  CircleAvatar(
                                                    radius:          22,
                                                    backgroundColor: Colors.transparent,
                                                    child: ClipOval(
                                                      child: clinician!.imgurl.isNotEmpty
                                                          ? Image.network(
                                                        clinician.imgurl,
                                                        width:  44,
                                                        height: 44,
                                                        fit:    BoxFit.cover,
                                                        errorBuilder: (_, __, ___) => Image.asset(
                                                          "images/profilepic.png",
                                                          width:  44,
                                                          height: 44,
                                                          fit:    BoxFit.cover,
                                                        ),
                                                      )
                                                          : Image.asset(
                                                        "images/profilepic.png",
                                                        width:  44,
                                                        height: 44,
                                                        fit:    BoxFit.cover,
                                                      ),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    bottom: -3,
                                                    right:  -6,
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: Color(int.parse(clinician.color.replaceFirst('#', '0xFF'))),
                                                        borderRadius: BorderRadius.circular(AppSize.s4),
                                                        border: Border.all(color: Colors.white, width: 1),
                                                      ),
                                                      child: Text(
                                                        clinician.abbreviation,
                                                        style: const TextStyle(
                                                          fontSize:   FontSize.s7,
                                                          fontWeight: FontWeight.w600,
                                                          color:      Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(width: AppSize.s10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      clinician.name,
                                                      style: TextStyle(
                                                        fontSize:   FontSize.s12,
                                                        fontWeight: FontWeight.w600,
                                                        color:      ColorManager.darkgrey,
                                                      ),
                                                    ),
                                                    Image.asset(
                                                      'images/emr_clinician/patient_chat.png',
                                                      height: 25,
                                                      width: 20,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    // ── Date of Creation ────────────
                                    Expanded(
                                      flex: 2,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 8),
                                        child: Text(_formatDate(item.updatedAt),
                                            style: EMRListViewHead.customTextStyle(context)
                                                .copyWith(fontWeight: FontWeight.w400)),
                                      ),
                                    ),

                                    // ── Coding Staff ────────────────
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                          item.codingStaff?.name ?? '-',
                                          textAlign: TextAlign.center,
                                          style: EMRListViewHead.customTextStyle(context)
                                              .copyWith(fontWeight: FontWeight.w400)),
                                    ),

                                    // ── QA Staff ────────────────────
                                    Expanded(
                                      flex: 2,
                                      child: Padding(
                                        padding: const EdgeInsets.only(left: 10),
                                        child: Text(
                                          item.qa?.name ?? '-',
                                          textAlign: TextAlign.center,
                                          style: EMRListViewHead.customTextStyle(context)
                                              .copyWith(fontWeight: FontWeight.w400),
                                        ),
                                      ),
                                    ),

                                    // ── Info icon ───────────────────
                                    Expanded(
                                      flex: 1,
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: InkWell(
                                          onTap: () => widget.onInfoTap?.call({
                                            'patient':          item.patient.name,
                                            'formType':         item.formName,
                                            'status':           item.status,
                                            'createdAt':        item.createdAt,
                                            'updatedAt':        item.updatedAt,
                                            'clinician':        clinician?.name         ?? '-',
                                            'clinicianImgUrl':  clinician?.imgurl       ?? '',
                                            'clinicianAbbr':    clinician?.abbreviation ?? '--',
                                            'clinicianColor':   clinician?.color        ?? '#C5E1A5',
                                            'diagnosis':        diagnosisName,
                                            'subFormName':      subFormName,
                                            'codingStaff':      item.codingStaff?.name  ?? '-',
                                            'qa':               item.qa?.name           ?? '-',
                                            'dateOfSubmission': _formatDate(item.dateOfSubmission),
                                          }),
                                          child: Icon(
                                              Icons.info_outline_rounded,
                                              color: ColorManager.blueprime,
                                              size:  IconSize.I18),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // ✅ NEW — small centered loader shown only
                            // on the row currently navigating.
                            if (isRowNavigating)
                              SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: ColorManager.blueprime,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ── Pagination ────────────────────────────────────────────────────
          if (!_isLoading && displayList.isNotEmpty) ...[
            const SizedBox(height: AppSize.s10),
            PaginationControlsWidget(
              currentPage:  _currentPage,
              items:        displayList,
              itemsPerPage: _itemsPerPage,
              onPreviousPagePressed: () {
                if (_currentPage > 1) setState(() => _currentPage--);
              },
              onPageNumberPressed: (page) {
                setState(() => _currentPage = page);
              },
              onNextPagePressed: () {
                final totalPages = (displayList.length / _itemsPerPage).ceil();
                if (_currentPage < totalPages) setState(() => _currentPage++);
              },
            ),
          ],
        ],
      ),
    );
  }
}