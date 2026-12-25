import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/case_confidence_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/case_confidence_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup_short.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/recert_decision_cell.dart';

class RecertDcScreen extends StatefulWidget {
  final void Function(Map<String, String>)? onInfoTap;
  const RecertDcScreen({super.key, this.onInfoTap});

  @override
  State<RecertDcScreen> createState() => _RecertDcScreenState();
}

class _RecertDcScreenState extends State<RecertDcScreen> {
  final _stream = StreamController<CaseConferenceResponseData>();
  int _currentPage = 1;
  final int _limit = 20;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _stream.close();
    super.dispose();
  }

  Future<void> _load() async {
    final data = await getCaseConferenceList(
      context,
      tabIndex: 0, // Recert/DC
      page: _currentPage,
      limit: _limit,
    );
    _stream.add(data);
  }

  // Reload button — re-hits the same GET API as initial load /
  // page navigation, refreshing the current page in place.
  Future<void> _onReload() async {
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<OutstandingDocSearchProvider>();
    final String query = searchProvider.searchQuery.toLowerCase();

    return StreamBuilder<CaseConferenceResponseData>(
      stream: _stream.stream,
      builder: (context, snapshot) {
        final List<CaseConferenceData> allItems = snapshot.data?.data ?? [];
        final int total = snapshot.data?.total ?? 0;

        final List<CaseConferenceData> items = query.isEmpty
            ? allItems
            : allItems.where((item) =>
        item.patient.name.toLowerCase().contains(query) ||
            item.clinician.name.toLowerCase().contains(query) ||
            item.patient.primaryDiagnosis.dgnName.toLowerCase().contains(query),
        ).toList();

        final int totalPages = (total / _limit).ceil().clamp(1, 999999);

        // ── Content (horizontal scroll now handled by parent tab-bar screen) ──
        return Padding(
          padding: const EdgeInsets.only(
              left: AppSizeConst.A40, right: AppSizeConst.A40, top: AppSizeConst.A20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ── Search + filter + sort ──────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CustomSearchFieldSM(
                        searchController: searchProvider.searchController,
                        width: 300,
                        onPressed: () => searchProvider.onSearch(searchProvider.searchController.text),
                      ),
                      const SizedBox(width: AppSize.s25),
                      ReloadIconButton(onTap: _onReload),
                    ],
                  ),
                  const SizedBox(
                    width: AppSize.s150,
                  ),
                ],
              ),

              const SizedBox(height: AppSize.s10),

              // ── Table header ────────────────────────────────────
              Container(
                height: AppSize.s33,
                decoration: BoxDecoration(
                  color: ColorManager.SMFBlue,
                  borderRadius: BorderRadius.circular(4),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
                child: Row(
                  children: [
                    Expanded(flex: 2, child: Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text('Decision', style: EMRListViewHead.customTextStyle(context)),
                    )),
                    Expanded(flex: 2, child: Padding(
                      padding: const EdgeInsets.only(left: 10.0),
                      child: Text('Form Date', style: EMRListViewHead.customTextStyle(context)),
                    )),
                    Expanded(flex: 3, child: Text('Patient Name', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                    Expanded(flex: 3, child: Text('Clinician Name', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                    Expanded(flex: 3, child: Text('Date of Submission', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                    Expanded(flex: 3, child: Padding(
                      padding: const EdgeInsets.only(left: 20.0),
                      child: Text('Insurance Provider', style: EMRListViewHead.customTextStyle(context)),
                    )),
                    Expanded(flex: 1, child: Text('Agency', style: EMRListViewHead.customTextStyle(context))),
                    const SizedBox(width: 10),
                  ],
                ),
              ),

              const SizedBox(height: AppSize.s10),

              // ── List ────────────────────────────────────────────
              Expanded(
                child: !snapshot.hasData
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                    ? Center(child: Text('No data found!',
                  style: AllNoDataAvailable.customTextStyle(context),))
                    : ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border(
                              bottom: BorderSide(color: Colors.grey.shade300, width: 3),
                              left:   BorderSide(color: Colors.grey.shade300, width: 1),
                              right:  BorderSide(color: Colors.grey.shade300, width: 1),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppPadding.p16,
                            vertical: AppPadding.p10,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Col 0 — Decision, with the reason on
                              // hover or click
                              Expanded(
                                flex: 2,
                                child: RecertDecisionCell(
                                  decisions: item.recertDecisions,
                                  decision: item.decision,
                                ),
                              ),

                              // Col 1 — Form Date
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item.createdAt.length >= 10
                                      ? item.createdAt.substring(0, 10)
                                      : item.createdAt,
                                  style: EMRListViewHead.customTextStyle(context)
                                      .copyWith(fontWeight: FontWeight.w400),
                                ),
                              ),

                              // Col 2 — Patient
                              Expanded(
                                flex: 3,
                                child: InkWell(
                                  onTap: () => showDialog(
                                    context: context,
                                    builder: (_) => ClinicianDetailsSubPopupShort(
                                      patientId: item.patient.ptId,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: Colors.orange.shade100,
                                        child: Text(
                                          item.patient.name
                                              .split(' ')
                                              .map((e) => e[0])
                                              .take(2)
                                              .join(),
                                          style: TextStyle(
                                            color: Colors.orange.shade800,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSize.s8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              item.patient.name,
                                              style: EMRListViewHead.customTextStyle(context),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            Text(
                                              item.patient.primaryDiagnosis.dgnName,
                                              style: EMRListViewHead.customTextStyle(context)
                                                  .copyWith(fontWeight: FontWeight.w400),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Col 3 — Clinician
                              Expanded(
                                flex: 3,
                                child: InkWell(
                                  splashColor: Colors.transparent,
                                  hoverColor: Colors.transparent,
                                  focusColor: Colors.transparent,
                                  onTap: () => showDialog(
                                    context: context,
                                    builder: (_) => ClinicianDetailsSubPopup(
                                      clinicianId: item.clinician.staffId, abbreviation: item.clinician.abbreviation,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClinicalAvatarWithBadge(
                                        name: item.clinician.abbreviation,
                                        badgeText: item.clinician.abbreviation,
                                        circleImage: item.clinician.imgurl.isNotEmpty
                                            ? item.clinician.imgurl
                                            : 'images/profile.png',
                                      ),
                                      const SizedBox(width: AppSize.s8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              item.clinician.name,
                                              style: TextStyle(
                                                fontSize: FontSize.s12,
                                                fontWeight: FontWeight.w600,
                                                color: ColorManager.darkgrey,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SvgPicture.asset(
                                              'images/sm/contact_sv.svg',
                                              height: AppSize.s15,
                                              width: AppSize.s15,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Col 4 — Submission Date
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 10),
                                  child: Text(
                                    item.dateOfSubmission.length >= 10
                                        ? item.dateOfSubmission.substring(0, 10)
                                        : item.dateOfSubmission,
                                    style: EMRListViewHead.customTextStyle(context)
                                        .copyWith(fontWeight: FontWeight.w400),
                                  ),
                                ),
                              ),

                              // Col 5 — Insurance Provider
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text(
                                    item.patient.primaryInsurance,
                                    textAlign: TextAlign.center,
                                    style: EMRListViewHead.customTextStyle(context)
                                        .copyWith(fontWeight: FontWeight.w400),
                                  ),
                                ),
                              ),

                              // Col 6 — Agency + Info icon
                              Expanded(
                                flex: 2,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      item.agency ?? '-',
                                      style: EMRListViewHead.customTextStyle(context)
                                          .copyWith(fontWeight: FontWeight.w400),
                                    ),
                                    const SizedBox(width: 10),
                                    InkWell(
                                      onTap: () => widget.onInfoTap?.call({
                                        'patient':          item.patient.name,
                                        'clinician':        item.clinician.name,
                                        'diagnosis':        item.patient.primaryDiagnosis.dgnName,
                                        'date':             item.createdAt,
                                        'submission date':  item.dateOfSubmission,
                                        'formType':         item.formName,
                                        'zone':             item.agency ?? '-',
                                        'content':          item.category,
                                        'initials':         item.patient.name.split(' ').map((e) => e[0]).take(2).join(),
                                      }),
                                      child: Icon(
                                        Icons.info_outline_rounded,
                                        color: ColorManager.blueprime,
                                        size: IconSize.I14,
                                      ),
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

              // ── Pagination ────────────────────────────────────
              if (snapshot.hasData && items.isNotEmpty) ...[
                const SizedBox(height: AppSize.s10),
                PaginationControlsWidget(
                  currentPage: _currentPage,
                  items: items,
                  itemsPerPage: _limit,
                  onPreviousPagePressed: () {
                    if (_currentPage > 1) {
                      setState(() => _currentPage--);
                      _load();
                    }
                  },
                  onPageNumberPressed: (page) {
                    setState(() => _currentPage = page);
                    _load();
                  },
                  onNextPagePressed: () {
                    if (_currentPage < totalPages) {
                      setState(() => _currentPage++);
                      _load();
                    }
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}