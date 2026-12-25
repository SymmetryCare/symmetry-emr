import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/clinical_my_clinical_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/clinical_my_clinical_manager.dart';

class ClinicalMyCliniciansHomeScreen extends StatefulWidget {
  const ClinicalMyCliniciansHomeScreen({super.key});

  @override
  State<ClinicalMyCliniciansHomeScreen> createState() =>
      _ClinicalMyCliniciansHomeScreenState();
}

class _ClinicalMyCliniciansHomeScreenState
    extends State<ClinicalMyCliniciansHomeScreen> {
  // ── Data ───────────────────────────────────────────────────────────────────
  List<PatientFormStaffData> _allData      = [];
  List<PatientFormStaffData> _filteredList = [];

  // ── Pagination (client-side, same pattern as TasksOrdersScreen) ───────────
  int       _currentPage  = 1;
  final int _itemsPerPage = 10;

  // ── State ──────────────────────────────────────────────────────────────────
  bool    _isLoading = false;
  String? _selectedEmployment;

  ClinicalCoordinatorProvider? _coordinatorProvider;

  // Tracks the last filter version we reacted to, so opening/closing the
  // filter panel (which also calls notifyListeners() via openClinicianFilter/
  // closeClinicianFilter) does NOT trigger a reload — only an actual
  // applied/cleared filter (which bumps clinicianFilterVersion) does.
  int _lastSeenFilterVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _coordinatorProvider = context.read<ClinicalCoordinatorProvider>();
      _lastSeenFilterVersion = _coordinatorProvider!.clinicianFilterVersion;
      _coordinatorProvider!.addListener(_onFilterChanged);
    });
  }

  @override
  void dispose() {
    _coordinatorProvider?.removeListener(_onFilterChanged);
    super.dispose();
  }

  // Reload button next to the filter icon — re-hits the same GET
  // API as initial load and refreshes the list.
  Future<void> _onReload() async {
    await _load();
  }

  void _onFilterChanged() {
    if (!mounted || _coordinatorProvider == null) return;
    final currentVersion = _coordinatorProvider!.clinicianFilterVersion;
    // Fixed: ignore notifications caused by openClinicianFilter()/
    // closeClinicianFilter() (panel show/hide) — only reload when the
    // filter version actually changed, i.e. Save or Clear All was pressed.
    if (currentVersion == _lastSeenFilterVersion) return;
    _lastSeenFilterVersion = currentVersion;

    setState(() => _currentPage = 1);
    _load();
  }

  String? _isoDate(DateTime? date) {
    if (date == null) return null;
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ── Load — fetch everything once. employment AND ptoFrom/ptoTo are sent
  // server-side because PTO range filtering genuinely needs server data:
  // the client only ever sees `nextScheduledPto` (the single upcoming PTO
  // relative to *today*), which has no relation to an arbitrary ptoFrom/
  // ptoTo range. clinician/zone/skill stay client-side in _applyFilters(),
  // same as TasksOrdersScreen. ──────────────────────────────────────────
  Future<void> _load() async {
    setState(() => _isLoading = true);

    final coordinator = context.read<ClinicalCoordinatorProvider>();

    final result = await getPatientFormStaff(
      context,
      type:       'clinician',
      employment: _selectedEmployment,
      ptoFrom:    _isoDate(coordinator.clinicianFilterPtoFrom),
      ptoTo:      _isoDate(coordinator.clinicianFilterPtoTo),
      page:       1,
      limit:      99999,
    );

    setState(() {
      _allData   = result.data;
      _isLoading = false;
    });

    _applyFilters();
  }

  void _applyFilters() {
    if (!mounted) return;
    final coordinator      = context.read<ClinicalCoordinatorProvider>();
    final selectedIds      = coordinator.clinicianFilterIds;
    final selectedZones    = coordinator.clinicianFilterZoneIds;
    final selectedSkillIds = coordinator.clinicianFilterSkillIds;

    List<PatientFormStaffData> result = List.of(_allData);

    if (selectedIds.isNotEmpty) {
      result = result.where((item) => selectedIds.contains(item.employeeId)).toList();
    }

    if (selectedZones.isNotEmpty) {
      result = result.where((item) => selectedZones.contains(item.zone.zoneId)).toList();
    }

    if (selectedSkillIds.isNotEmpty) {
      final availableIds = _allData.map((e) => e.employeeType.employeeTypeId).toSet();
      print("Skill filter debug — selected: $selectedSkillIds, available in list: $availableIds");

      result = result.where((item) =>
          selectedSkillIds.contains(item.employeeType.employeeTypeId)).toList();
    }

    setState(() {
      _filteredList = result;
      final totalPages = (_filteredList.length / _itemsPerPage).ceil().clamp(1, 999999);
      if (_currentPage > totalPages) _currentPage = totalPages;
    });
  }

  // ── Paginated slice ────────────────────────────────────────────────────────
  List<PatientFormStaffData> _paginatedList(List<PatientFormStaffData> source) {
    final start = (_currentPage - 1) * _itemsPerPage;
    final end   = (start + _itemsPerPage).clamp(0, source.length);
    return source.sublist(start, end);
  }

  Color _parseBadgeColor(String? hex) {
    if (hex == null || hex.isEmpty) return ColorManager.blueprime;
    try {
      return Color(int.parse(hex.replaceAll('#', '0xFF')));
    } catch (_) {
      return ColorManager.blueprime;
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<OutstandingDocSearchProvider>();
    final coordinator    = context.watch<ClinicalCoordinatorProvider>();
    final String query   = searchProvider.searchQuery.toLowerCase();

    final displayList = query.isEmpty
        ? _filteredList
        : _filteredList.where((item) =>
    item.name.toLowerCase().contains(query) ||
        (item.zone.zoneName?.toLowerCase().contains(query) ?? false))
        .toList();

    final paginatedList = _paginatedList(displayList);

    return Padding(
      padding: const EdgeInsets.only(
          left: AppSizeConst.A40, right: AppSizeConst.A40, top: AppSizeConst.A40),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CustomSearchFieldSM(
                    searchController: searchProvider.searchController,
                    width: 300,
                    onPressed: () => searchProvider
                        .onSearch(searchProvider.searchController.text),
                  ),
                  const SizedBox(width: AppSize.s30),
                  IconButton(
                    hoverColor:     Colors.transparent,
                    splashColor:    Colors.transparent,
                    highlightColor: Colors.transparent,
                    onPressed: () => coordinator.openClinicianFilter(),
                    icon: Image.asset(
                      'images/sm/sm_refferal/filter_icon.png',
                      height: AppSize.s18,
                      width:  AppSize.s16,
                    ),
                  ),
                  const SizedBox(width: AppSize.s25),
                  ReloadIconButton(onTap: _onReload),
                ],
              ),
              SizedBox(
                width: AppSize.s130,
                child: CustomDropdownhint(
                  hint: 'Sort by',
                  items: const [
                    'All',
                    'Full Time',
                    'Part Time',
                    'Per Diem',
                  ],
                  initialValue: _selectedEmployment,
                  onChanged: (val) {
                    setState(() {
                      _selectedEmployment = (val == 'All') ? null : val;
                      _currentPage = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSize.s10),

          Container(
            height: AppSize.s33,
            decoration: BoxDecoration(
              color: ColorManager.SMFBlue,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.only(
                left: AppPadding.p20, right: AppPadding.p20),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Text('Clinician Name',
                        style: EMRListViewHead.customTextStyle(context)),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text('Score Card',
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context)),
                  ),
                ),
                const SizedBox(width: 20,),
                const Expanded(
                  flex: 2,
                  child: Padding(
                    padding: EdgeInsets.only(left: 10.0),
                    child: CustomDropdownNoBorders(
                      items: ['Fraction', 'Percentage'],
                      initialValue: 'Productivity',
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 15.0),
                    child: Text('Missed Visits',
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context)),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 5.0),
                    child: Text('Zones',
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context)),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20.0),
                    child: Text('Scheduled PTO',
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context)),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text('Performance Evaluation',
                      textAlign: TextAlign.end,
                      style: EMRListViewHead.customTextStyle(context)),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSize.s10),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayList.isEmpty
                ? Center(child: Text('No clinicians found!',
              style: AllNoDataAvailable.customTextStyle(context),))
                : ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: ListView.builder(
                itemCount: paginatedList.length,
                itemBuilder: (context, index) {
                  final item = paginatedList[index];
                  String ptoDisplay = '—';
                  if (item.nextScheduledPto != null) {
                    final dt = DateTime.tryParse(
                        item.nextScheduledPto!.startDate);
                    if (dt != null) {
                      ptoDisplay =
                      '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}/${dt.year}';
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: InkWell(
                      hoverColor:     Colors.transparent,
                      splashColor:    Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () => context
                          .read<ClinicalCoordinatorProvider>()
                          .openClinicianDetails(item),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius:
                          BorderRadius.circular(12),
                          border: Border(
                            bottom: BorderSide(
                                color: Colors.grey.shade300,
                                width: 3),
                            left: BorderSide(
                                color: Colors.grey.shade300,
                                width: 1),
                            right: BorderSide(
                                color: Colors.grey.shade300,
                                width: 1),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left:   AppPadding.p12,
                            right:  AppPadding.p20,
                            top:    AppPadding.p10,
                            bottom: AppPadding.p10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: InkWell(
                                  onTap: () => showDialog(
                                      context: context,
                                      builder: (_) =>
                                          ClinicianDetailsSubPopup(
                                              clinicianId:
                                              item.employeeId,
                                              abbreviation: item
                                                  .employeeType
                                                  .abbreviation)),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Padding(
                                          padding: const EdgeInsets
                                              .only(left: 25),
                                          child: Row(
                                            children: [
                                              Column(
                                                children: [
                                                  ClinicalAvatarWithBadge(
                                                    name: item.name,
                                                    badgeText: item
                                                        .employeeType
                                                        .abbreviation,
                                                    circleImage: item.imgurl !=
                                                        null &&
                                                        item.imgurl!
                                                            .isNotEmpty
                                                        ? item.imgurl!
                                                        : 'images/profilepic.png',
                                                    badgeColor:
                                                    _parseBadgeColor(
                                                        item.employeeType.color),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(
                                                  width: AppSize.s10),
                                              Column(
                                                crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    style: TextStyle(
                                                        fontSize: FontSize.s12,
                                                        fontWeight: FontWeight.w600,
                                                        color: ColorManager.darkgrey),
                                                  ),
                                                  Image.asset(
                                                    'images/emr_clinician/patient_chat.png',
                                                    height: 30,
                                                    width: 20,
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets
                                      .only(right: 10),
                                  child: Text('—',
                                      style: EMRListViewHead
                                          .customTextStyle(context)
                                          .copyWith(
                                          fontWeight:
                                          FontWeight.w400)),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text('—',
                                  style: EMRListViewHead
                                      .customTextStyle(context)
                                      .copyWith(fontWeight: FontWeight.w400),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 40),
                                  child: Text(
                                      item.totalTaskCount.toString(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: FontSize.s12,
                                          color: ColorManager.redDark,
                                          fontWeight: FontWeight.w700)

                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets
                                      .only(right: 25),
                                  child: Text(
                                    item.zone.zoneName ?? '—',
                                    textAlign: TextAlign.center,
                                    style: EMRListViewHead
                                        .customTextStyle(context)
                                        .copyWith(
                                        fontWeight:
                                        FontWeight.w400),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets
                                      .only(right: 45),
                                  child: Text(
                                    ptoDisplay,
                                    textAlign: TextAlign.center,
                                    style: EMRListViewHead
                                        .customTextStyle(context)
                                        .copyWith(
                                        fontWeight:
                                        FontWeight.w400),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: Text('—',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: FontSize.s12,
                                        fontWeight:
                                        FontWeight.w600,
                                        color: ColorManager
                                            .darkgrey)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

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
                final totalPages =
                (displayList.length / _itemsPerPage).ceil();
                if (_currentPage < totalPages) setState(() => _currentPage++);
              },
            ),
          ],
        ],
      ),
    );
  }
}