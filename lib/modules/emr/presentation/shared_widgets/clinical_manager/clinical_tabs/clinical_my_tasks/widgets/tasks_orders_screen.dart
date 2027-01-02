import 'dart:async';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/const_oasis_navigation.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/order_details_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup_short.dart';

class TasksOrdersScreen extends StatefulWidget {
  final void Function(Map<String, String>)? onInfoTap;
  final VoidCallback? onFilterTap;
  const TasksOrdersScreen({super.key, this.onInfoTap, this.onFilterTap});

  @override
  State<TasksOrdersScreen> createState() => _TasksOrdersScreenState();
}

class _TasksOrdersScreenState extends State<TasksOrdersScreen> {
  // ── Data ───────────────────────────────────────────────────────────────────
  List<PhysicianOrderData> _allData      = [];
  List<PhysicianOrderData> _filteredList = [];

  // ── Pagination ─────────────────────────────────────────────────────────────
  int       _currentPage  = 1;
  final int _itemsPerPage = 10;

  // ── State ──────────────────────────────────────────────────────────────────
  bool           _isLoading      = false;
  bool           _isBulkMode     = false;
  final Set<int> _checkedFormIds = {};

  int _rowKey(PhysicianOrderData item) =>
      item.isSupplyOrder ? -item.supplyOrderId : item.patientFormId;

  bool _isActionable(PhysicianOrderData item) =>
      item.isSupplyOrder ? item.status == 'New Request' : true;

  // Status filter is now driven by the *label* shown in the dropdown so the
  // dropdown always reflects the current selection instead of resetting to
  // a hardcoded "Sort By" placeholder that isn't even a valid item.
  String  _selectedStatusLabel = 'All';
  String? _selectedStatus; // resolved value used for actual comparisons

  ClinicalCoordinatorProvider? _coordinator;

  // The Clinical Manager's orders are Physician Orders (DME supply orders go
  // to QA since 2 Jan 2027). Pending = still in review; Completed = QA done.
  static const Map<String, String?> _statusMap = {
    'All':       null,
    'Pending':   'pending',
    'Completed': 'completed',
  };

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

  // Reload button next to the tab — re-hits the same GET API as initial load
  // and refreshes the list without touching filters/search state.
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

    final result = await getMyTasksList(
      context,
      page:  1,
      limit: 99999,
      tab:   'physician_orders',
    );

    setState(() {
      _allData   = result.data ?? [];
      _isLoading = false;
    });

    _applyFilters();
  }

  void _applyFilters() {
    if (!mounted) return;
    final coordinator = context.read<ClinicalCoordinatorProvider>();

    List<PhysicianOrderData> result = List.of(_allData);

    if (_selectedStatus == 'pending') {
      result = result.where((item) => item.status != 'COMPLETED').toList();
    } else if (_selectedStatus == 'completed') {
      result = result.where((item) => item.status == 'COMPLETED').toList();
    }

    final selectedPatientIds = coordinator.filterPatientIds;
    if (selectedPatientIds.isNotEmpty) {
      result = result.where((item) => selectedPatientIds.contains(item.patient.ptId)).toList();
    }

    final selectedClinicianIds = coordinator.filterClinicianIds;
    if (selectedClinicianIds.isNotEmpty) {
      result = result.where((item) => selectedClinicianIds.contains(item.clinician.staffId)).toList();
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

    // ── Insurance filter ──────────────────────────────────────────────────
    final selectedInsuranceNames = coordinator.filterInsuranceNames;
    if (selectedInsuranceNames.isNotEmpty) {
      result = result.where((item) =>
          selectedInsuranceNames.contains(item.patient.primaryInsurance ?? '')).toList();
    }

    final fromDate = coordinator.filterFromDate;
    if (fromDate != null) {
      final fromDateStr = _toDateStr(fromDate);
      result = result.where((item) {
        if (item.formDate.isEmpty) return false;
        try { return _toDateStr(DateTime.parse(item.formDate)) == fromDateStr; }
        catch (_) { return false; }
      }).toList();
    }

    final submissionDate = coordinator.filterSubmissionDate;
    if (submissionDate != null) {
      final submissionDateStr = _toDateStr(submissionDate);
      result = result.where((item) {
        if (item.timelyFilingDeadline == null || item.timelyFilingDeadline!.isEmpty) return false;
        try { return _toDateStr(DateTime.parse(item.timelyFilingDeadline!)) == submissionDateStr; }
        catch (_) { return false; }
      }).toList();
    }

    setState(() {
      _filteredList = result;
      final totalPages = (_filteredList.length / _itemsPerPage).ceil().clamp(1, 999999);
      if (_currentPage > totalPages) _currentPage = totalPages;
    });
  }

  // ── Paginated slice ────────────────────────────────────────────────────────
  List<PhysicianOrderData> _paginatedList(List<PhysicianOrderData> source) {
    final start = (_currentPage - 1) * _itemsPerPage;
    final end   = (start + _itemsPerPage).clamp(0, source.length);
    return source.sublist(start, end);
  }

  Widget? _statusBadge(String status) {
    const Map<String, (String, Color, Color)> styles = {
      'New Request':      ('Pending',  Color(0xFFFFF3CD), Color(0xFF8A6D1D)),
      'Pending Delivery': ('Approved', Color(0xFFD4EDDA), Color(0xFF1B6B34)),
      'Rejected':         ('Rejected', Color(0xFFF8D7DA), Color(0xFF9A2530)),
    };
    final style = styles[status];
    if (style == null) return null;
    final (label, bg, fg) = style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label,
          style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 11)),
    );
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '-';
    try {
      final dt   = DateTime.parse(isoDate);
      final mm   = dt.month.toString().padLeft(2, '0');
      final dd   = dt.day.toString().padLeft(2, '0');
      final yyyy = dt.year.toString();
      return '$mm/$dd/$yyyy';
    } catch (_) {
      return '-';
    }
  }

  String _initials(String name) {
    return name.trim().split(' ')
        .map((e) => e.isEmpty ? '' : e[0])
        .take(2).join().toUpperCase();
  }

  // ── Select all / clear all (bulk mode) ──────────────────────────────────
  void _toggleSelectAll(bool selectAll, List<PhysicianOrderData> items) {
    setState(() {
      if (selectAll) {
        _checkedFormIds
          ..clear()
          ..addAll(items.where(_isActionable).map(_rowKey));
      } else {
        _checkedFormIds.clear();
      }
    });
  }

  // ── Bulk approve / reject for whatever is currently checked ─────────────
  Future<void> _bulkAction(String action) async {
    if (_checkedFormIds.isEmpty) {
      setState(() {
        _isBulkMode = false;
        _checkedFormIds.clear();
      });
      return;
    }

    final selected = _allData.where((e) => _checkedFormIds.contains(_rowKey(e))).toList();
    final supplyOrderIds  = selected.where((e) => e.isSupplyOrder).map((e) => e.supplyOrderId).toList();
    final physicianOrderIds = selected.where((e) => !e.isSupplyOrder).map((e) => e.patientFormId).toList();
    final isApprove = action == 'APPROVED';

    bool success = true;
    String errorMessage = '';

    if (supplyOrderIds.isNotEmpty) {
      final res = await bulkUpdateSupplyOrderStatus(context, supplyOrderIds, action);
      if (!res.success) { success = false; errorMessage = res.message; }
    }
    if (physicianOrderIds.isNotEmpty) {
      final res = await bulkApprovePhysicianOrders(context, physicianOrderIds);
      if (!res.success) { success = false; errorMessage = res.message; }
    }

    if (success) {
      showDialog(
        context: context,
        builder: (_) => EMRSuccessPopup(
          title:   'Success',
          message: isApprove
              ? 'Orders approved\nsuccessfully.'
              : 'Orders rejected\nsuccessfully.',
        ),
      );
      setState(() {
        _isBulkMode = false;
        _checkedFormIds.clear();
      });
      _load();
    } else {
      showDialog(
        context: context,
        builder: (_) => EMRFailedPopup(
          title:   'Failed',
          message: errorMessage,
        ),
      );
    }
  }

  // ── Approve / reject a single row from its "⋮" menu ──────────────────────
  Future<void> _singleAction(PhysicianOrderData item, String action) async {
    final isApprove = action == 'APPROVED';

    final res = item.isSupplyOrder
        ? await updateSupplyOrderStatus(context, item.supplyOrderId, action)
        : await bulkApprovePhysicianOrders(context, [item.patientFormId]);

    if (res.success) {
      showDialog(
        context: context,
        builder: (_) => EMRSuccessPopup(
          title:   'Success',
          message: isApprove
              ? 'Order approved\nsuccessfully.'
              : 'Order rejected\nsuccessfully.',
        ),
      );
      _load();
    } else {
      showDialog(
        context: context,
        builder: (_) => EMRFailedPopup(
          title:   'Failed',
          message: res.message,
        ),
      );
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
        item.formType.toLowerCase().contains(query) ||
        item.status.toLowerCase().contains(query) ||
        (item.patient.primaryDiagnosis?.dgnName
            .toLowerCase().contains(query) ?? false))
        .toList();

    final paginatedList = _paginatedList(displayList);
    final actionableDisplayList = displayList.where(_isActionable).toList();

    // ── Content (horizontal scroll now handled by parent tab-bar screen) ──
    return Padding(
      padding: const EdgeInsets.only(
          left: AppSizeConst.A40, right: AppSizeConst.A40, top: AppSizeConst.A20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ── Search + filter + bulk ──────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const SizedBox(width: 40,),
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
              Row(
                children: [
                  SizedBox(
                    width: AppSize.s120,
                    child: CustomDropdown(
                      items:        _statusMap.keys.toList(),
                      // ✅ FIXED — reflects the *actual* current
                      // selection instead of a hardcoded
                      // 'Sort By' placeholder that isn't even
                      // part of the items list.
                      initialValue: _selectedStatusLabel,
                      onChanged: (val) {
                        setState(() {
                          _selectedStatusLabel = val;
                          _selectedStatus      = _statusMap[val];
                          _currentPage         = 1;
                        });
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSize.s20),

                  if (_isBulkMode) ...[
                    // "Select All" toggles every row currently
                    // matching filters/search, not just the
                    // current page — one tap selects everything.
                    InkWell(
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () {
                        final allSelected = actionableDisplayList.isNotEmpty &&
                            actionableDisplayList.every((e) =>
                                _checkedFormIds.contains(_rowKey(e)));
                        _toggleSelectAll(!allSelected, displayList);
                      },
                      child: Row(
                        children: [
                          Checkbox(
                            value: actionableDisplayList.isNotEmpty &&
                                actionableDisplayList.every((e) =>
                                    _checkedFormIds.contains(_rowKey(e))),
                            activeColor: ColorManager.blueprime,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            onChanged: (val) =>
                                _toggleSelectAll(val ?? false, displayList),
                          ),
                          const SizedBox(width: AppSize.s5),
                          Text('Select All',
                              style: EMRListViewHead.customTextStyle(context)),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSize.s20),
                    CustomElevatedButton(
                      width: AppSize.s120,
                      onPressed: () => _bulkAction('APPROVED'),
                      text: "Approve",
                    ),
                    const SizedBox(width: AppSize.s10),
                    CustomElevatedButton(
                      width: AppSize.s120,
                      onPressed: () => _bulkAction('REJECTED'),
                      text: "Reject",
                    ),
                    const SizedBox(width: AppSize.s10),
                    InkWell(
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () {
                        setState(() {
                          _isBulkMode = false;
                          _checkedFormIds.clear();
                        });
                      },
                      child: const Text("Cancel"),
                    ),
                  ] else
                    CustomElevatedButton(
                      width: AppSize.s120,
                      onPressed: () {
                        setState(() {
                          _isBulkMode = true;
                          _checkedFormIds.addAll(actionableDisplayList.map(_rowKey));
                        });
                      },
                      text: "Bulk Approval",
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: AppSize.s10),
          // ── Table header ──────────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.only(left: 40),
            height: AppSize.s33,
            decoration: BoxDecoration(
              color: ColorManager.SMFBlue,
              borderRadius: BorderRadius.circular(4),
            ),
            padding: const EdgeInsets.only(left: AppPadding.p16, right: AppPadding.p20),
            child: Row(
              children: [
                Expanded(
                    flex: 2,
                    child: Text("  Content",
                        style: EMRListViewHead.customTextStyle(context))),
                const SizedBox(width: AppSize.s20),
                Expanded(
                    flex: 2,
                    child: Text("Form Date",
                        style: EMRListViewHead.customTextStyle(context))),
                Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        // Spacer width matches the CircleAvatar (40)
                        // + gap (AppSize.s10) used in the data row
                        // below, so the label sits above the name
                        // text itself rather than the avatar.
                        const SizedBox(width: 40),

                        Text("Patient Name",
                            style: EMRListViewHead.customTextStyle(context)),
                      ],
                    )),
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [
                      // Spacer matches ClinicalAvatarWithBadge + gap
                      // in the data row below.
                      const SizedBox(width: 40),

                      Text("Clinician Name",
                          style: EMRListViewHead.customTextStyle(context)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text("Date of Submission",
                      textAlign: TextAlign.center,
                      style: EMRListViewHead.customTextStyle(context)),
                ),
                Expanded(
                  flex: 2,
                  child: Text("Insurance Provider",
                      textAlign: TextAlign.center,
                      style: EMRListViewHead.customTextStyle(context)),
                ),
                Expanded(
                    flex: 1,
                    child: Text("Agency",
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context))),
                const SizedBox(width: AppSize.s10),
                Expanded(
                    flex: 2,
                    child: Text("Actions",
                        textAlign: TextAlign.center,
                        style: EMRListViewHead.customTextStyle(context))),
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
                  final item              = paginatedList[index];
                  final isChecked         = _checkedFormIds.contains(_rowKey(item));
                  final actionable        = _isActionable(item);
                  final clinician         = item.clinician;
                  final clinicianInitials = _initials(clinician.name);
                  final diagnosisName     =
                      item.patient.primaryDiagnosis?.dgnName ?? '-';
                  final insuranceProvider = item.patient.primaryInsurance ?? '-';

                  Color badgeColor;
                  try {
                    badgeColor = Color(int.parse(
                        clinician.color.replaceFirst('#', '0xFF')));
                  } catch (_) {
                    badgeColor = Colors.grey.shade300;
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: InkWell(
                      splashColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: item.patientFormId == 0
                          ? null
                          : () => formNavigation(
                        context: context,
                        patientFormId: item.patientFormId,
                        ptId:          item.patient.ptId,
                        chartNo:       item.patient.chartNo,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // checkbox column
                          SizedBox(
                            width: 40,
                            child: _isBulkMode && actionable
                                ? Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 20.0),
                                child: Transform.scale(
                                  scale: 0.75,
                                  child: Checkbox(
                                    value: isChecked,
                                    activeColor: ColorManager.blueprime,
                                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true)
                                          _checkedFormIds.add(_rowKey(item));
                                        else
                                          _checkedFormIds.remove(_rowKey(item));
                                      });
                                    },
                                  ),
                                ),
                              ),
                            )
                                : const SizedBox(),
                          ),

                          // row card
                          Expanded(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InkWell(
                                  splashColor: Colors.transparent,
                                  hoverColor: Colors.transparent,
                                  focusColor: Colors.transparent,
                                  onTap: () => showDialog(
                                      context: context,
                                      builder: (_) =>
                                          OrderDetailsPopup(
                                              supplyOrderId:
                                              item.supplyOrderId)),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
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
                                          // Content
                                          Expanded(
                                            flex: 2,
                                            child: Text("     -",
                                                style: EMRListViewHead
                                                    .customTextStyle(context)
                                                    .copyWith(
                                                    fontWeight: FontWeight.w400)),
                                          ),
                                          const SizedBox(width: AppSize.s20),

                                          // Form Date
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                                _formatDate(item.formDate),
                                                style: EMRListViewHead.customTextStyle(context)),
                                          ),

                                          // Patient Info
                                          Expanded(
                                            flex: 3,
                                            child: (item.patient.name.trim().isEmpty ||
                                                item.patient.name.trim().toLowerCase() == 'unknown')
                                                ? Text("           -", style: EMRListViewHead.customTextStyle(context))
                                                : InkWell(
                                              splashColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              onTap: () => showDialog(
                                                  context: context,
                                                  builder: (_) =>
                                                      ClinicianDetailsSubPopupShort(
                                                          patientId:
                                                          item.patient.ptId)),
                                              child: Row(
                                                children: [
                                                  const SizedBox(width: 20,),
                                                  ClipOval(
                                                    child: (item.patient.ptImgUrl ?? '').isNotEmpty
                                                        ? Image.network(
                                                      item.patient.ptImgUrl!,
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
                                                  Column(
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
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSize.s5),

                                          // Clinician Info
                                          Expanded(
                                            flex: 3,
                                            child: (clinician.name.trim().isEmpty ||
                                                clinician.name.trim().toLowerCase() == 'unknown')
                                                ? Text("             -", style: EMRListViewHead.customTextStyle(context))
                                                : InkWell(
                                              splashColor: Colors.transparent,
                                              hoverColor: Colors.transparent,
                                              focusColor: Colors.transparent,
                                              onTap: () => showDialog(
                                                  context: context,
                                                  builder: (_) =>
                                                      ClinicianDetailsSubPopup(
                                                          clinicianId:
                                                          clinician.staffId,
                                                          abbreviation:
                                                          clinician.abbreviation)),
                                              child: Row(
                                                children: [
                                                  const SizedBox(width: 20,),
                                                  ClinicalAvatarWithBadge(
                                                    name:        clinicianInitials,
                                                    badgeText:   clinician.abbreviation,
                                                    circleImage: clinician.imgurl,
                                                    badgeColor:  badgeColor,
                                                  ),
                                                  const SizedBox(width: AppSize.s10),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(clinician.name,
                                                            style: TextStyle(
                                                                fontSize: FontSize.s12,
                                                                fontWeight: FontWeight.w600,
                                                                color: ColorManager.darkgrey)),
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

                                          // Date of Submission
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                                _formatDate(item.timelyFilingDeadline),
                                                textAlign: TextAlign.center,
                                                style: EMRListViewHead
                                                    .customTextStyle(context)),
                                          ),

                                          // Insurance Provider
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(insuranceProvider,
                                                  style: EMRListViewHead
                                                      .customTextStyle(context)
                                                      .copyWith(
                                                      fontWeight:
                                                      FontWeight.w400)),
                                            ),
                                          ),

                                          // Agency
                                          Expanded(
                                            flex: 1,
                                            child: Center(
                                              child: Text("-",
                                                  style: EMRListViewHead
                                                      .customTextStyle(context)
                                                      .copyWith(
                                                      fontWeight:
                                                      FontWeight.w400)),
                                            ),
                                          ),
                                          const SizedBox(width: AppSize.s10),

                                          // Actions
                                          Expanded(
                                            flex: 2,
                                            child: Row(
                                              mainAxisAlignment:
                                              MainAxisAlignment.center,
                                              children: [
                                                InkWell(
                                                  splashColor: Colors.transparent,
                                                  highlightColor: Colors.transparent,
                                                  hoverColor: Colors.transparent,
                                                  onTap: () =>
                                                      widget.onInfoTap?.call({
                                                        'patient':    item.patient.name,
                                                        'formType':   item.formType,
                                                        'status':     item.status,
                                                        'formDate':   item.formDate,
                                                        'timelyFiling':
                                                        item.timelyFilingDeadline ?? '-',
                                                        'clinician':  clinician.name,
                                                        'clinicianImgUrl':
                                                        clinician.imgurl ?? '',
                                                        'clinicianAbbr':
                                                        clinician.abbreviation,
                                                        'clinicianColor':
                                                        clinician.color,
                                                        'diagnosis':  diagnosisName,
                                                        'insuranceProvider':
                                                        insuranceProvider,
                                                        'insuranceCategory':
                                                        item.patient.insuranceCategory ?? '-',
                                                        'eligibilityStatus':
                                                        item.patient.insuranceEligibilityStatus.toString() ?? 'false',
                                                      }),
                                                  child: Icon(
                                                      Icons.info_outline_rounded,
                                                      color: ColorManager.blueprime,
                                                      size: IconSize.I18),
                                                ),
                                                // "⋮" menu — approve or reject this single row without
                                                if (actionable) ...[
                                                  const SizedBox(width: 6),
                                                  Builder(
                                                    builder: (iconContext) {
                                                      return InkWell(
                                                        splashColor: Colors.transparent,
                                                        highlightColor: Colors.transparent,
                                                        hoverColor: Colors.transparent,
                                                        onTap: () async {
                                                          final RenderBox button =
                                                          iconContext.findRenderObject() as RenderBox;
                                                          final RenderBox overlay = Navigator.of(context)
                                                              .overlay!
                                                              .context
                                                              .findRenderObject() as RenderBox;
                                                          final RelativeRect position = RelativeRect.fromRect(
                                                            Rect.fromPoints(
                                                              button.localToGlobal(Offset.zero, ancestor: overlay),
                                                              button.localToGlobal(
                                                                  button.size.bottomRight(Offset.zero),
                                                                  ancestor: overlay),
                                                            ),
                                                            Offset.zero & overlay.size,
                                                          );
                                                          final selected = await showMenu<String>(
                                                            context: context,
                                                            position: position,
                                                            items: [
                                                              PopupMenuItem(
                                                                value: 'APPROVED',
                                                                child: Row(
                                                                  children: [
                                                                    Icon(Icons.check_circle_outline,
                                                                        size: 18, color: Colors.green),
                                                                    SizedBox(width: 8),
                                                                    Text('Approve', style: TextStyle(
                                                                        fontSize: FontSize.s12,
                                                                        fontWeight: FontWeight.w600,
                                                                        color: ColorManager.darkgrey)),
                                                                  ],
                                                                ),
                                                              ),
                                                              PopupMenuItem(
                                                                value: 'REJECTED',
                                                                child: Row(
                                                                  children: [
                                                                    Icon(Icons.cancel_outlined,
                                                                        size: 18, color: Colors.red),
                                                                    SizedBox(width: 8),
                                                                    Text('Reject', style: TextStyle(
                                                                        fontSize: FontSize.s12,
                                                                        fontWeight: FontWeight.w600,
                                                                        color: ColorManager.darkgrey)),
                                                                  ],
                                                                ),
                                                              ),
                                                            ],
                                                          );
                                                          if (selected != null) {
                                                            _singleAction(item, selected);
                                                          }
                                                        },
                                                        child: Icon(Icons.more_vert,
                                                            color: ColorManager.blueprime,
                                                            size: IconSize.I18),
                                                      );
                                                    },
                                                  ),
                                                ] else
                                                  SizedBox(width: 6 + IconSize.I18),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (_statusBadge(item.status) != null)
                                  Positioned(
                                    top:   0,
                                    right: 0,
                                    child: _statusBadge(item.status)!,
                                  ),
                              ],
                            ),
                          ),
                        ],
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
                final totalPages =
                (displayList.length / _itemsPerPage).ceil();
                if (_currentPage < totalPages) setState(() => _currentPage++);
              },
            ),
            // const SizedBox(height: AppSize.s10),
          ],
        ],
      ),
    );
  }
}