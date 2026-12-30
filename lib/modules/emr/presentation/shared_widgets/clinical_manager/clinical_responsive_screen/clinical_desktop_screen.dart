import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/app_bar.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/bottom_row.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_dashboard_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/clinical_dashboard_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/clinical_my_tasks_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/clinical_case_confidence_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_clinician_calendar/clinical_clinician_calendar_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/clinical_my_clinicians_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/widgets/my_clinician_filter.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/slider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_report/clinical_report_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_clinician_settings/clinician_settings_home_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/outstanding_documentation_details_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/clinician_details_screen.dart';

class ClinicalDesktopScreen extends StatefulWidget {
  final double screenWidth;
  const ClinicalDesktopScreen({super.key, required this.screenWidth});

  @override
  State<ClinicalDesktopScreen> createState() => _ClinicalDesktopScreenState();
}

class _ClinicalDesktopScreenState extends State<ClinicalDesktopScreen> {
  static const List<String> _tabs = [
    'Dashboard',
    'My Tasks',
    'Case Conference',
    'Clinician Calendar',
    'My Clinicians',
    'Reports',
    'Clinician Settings',
  ];

  // Hamburger menu overlay
  OverlayEntry? _menuOverlay;
  final GlobalKey _menuButtonKey = GlobalKey();

  // The monolith jumped to Dashboard here on open. The URL picks the page
  // now (RolePageSync in clinical_responsive_screen.dart), so a refresh stays
  // on the same tab.

  @override
  void dispose() {
    _closeMenu();
    super.dispose();
  }

  void _openMenu(int currentIndex) {
    if (_menuOverlay != null) {
      _closeMenu();
      return;
    }

    final renderBox =
    _menuButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    _menuOverlay = OverlayEntry(
      builder: (_) => Stack(
        children: [
          // Transparent barrier to close on outside tap
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
              child: Container(color: Colors.transparent),
            ),
          ),
          // Dropdown menu
          Positioned(
            left: offset.dx,
            top: offset.dy + size.height + 4,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSize.s8),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_tabs.length, (i) {
                    final isSelected = currentIndex == i;
                    return InkWell(
                      onTap: () {
                        context
                            .read<ClinicalCoordinatorProvider>()
                            .jumpTo(i);
                        _closeMenu();
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppPadding.p16,
                          vertical: AppPadding.p10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? ColorManager.blueprime.withOpacity(0.08)
                              : Colors.transparent,
                          borderRadius: i == 0
                              ? const BorderRadius.vertical(
                              top: Radius.circular(AppSize.s8))
                              : i == _tabs.length - 1
                              ? const BorderRadius.vertical(
                              bottom: Radius.circular(AppSize.s8))
                              : BorderRadius.zero,
                        ),
                        child: Text(
                          _tabs[i],
                          style: TextStyle(
                            fontSize: FontSize.s13,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? ColorManager.blueprime
                                : ColorManager.darkgrey,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_menuOverlay!);
  }

  void _closeMenu() {
    _menuOverlay?.remove();
    _menuOverlay = null;
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<EMRNavigationController>();
    final coordinator = context.watch<ClinicalCoordinatorProvider>();
    final bool anyOverlay =
        nav.isViewingVisit || nav.isViewingMap || nav.isScheduleVisit;
    final bool isViewingOutstandingDoc = coordinator.isViewingOutstandingDoc;
    final bool isClinicianSliderOpen = coordinator.isClinicianSliderOpen;
    final bool isViewingClinicianDetails =
        coordinator.isViewingClinicianDetails;
    final bool isClinicianFilterOpen = coordinator.isClinicianFilterOpen;
    final bool isTaskFilterOpen = coordinator.isTaskFilterOpen;

    return WillPopScope(
      onWillPop: () async {
        if (nav.isViewingMap) {
          nav.closeMap();
          return false;
        }
        if (nav.isViewingVisit) {
          nav.closeVisit();
          return false;
        }
        if (nav.isScheduleVisit) {
          nav.closeScheduleVisit();
          return false;
        }
        if (isViewingClinicianDetails) {
          context
              .read<ClinicalCoordinatorProvider>()
              .closeClinicianDetails();
          return false;
        }
        if (isViewingOutstandingDoc) {
          context
              .read<ClinicalCoordinatorProvider>()
              .closeOutstandingDoc();
          return false;
        }
        if (isClinicianSliderOpen) {
          context
              .read<ClinicalCoordinatorProvider>()
              .closeClinicianSlider();
          return false;
        }
        if (coordinator.pageIdx > 0) {
          context
              .read<ClinicalCoordinatorProvider>()
              .jumpTo(coordinator.pageIdx - 1);
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Column(
              children: [
                // ── APP BAR ──────────────────────────────────────────────
                ApplicationEmrAppBar(
                  headingText:
                  anyOverlay ? ' ' : 'Clinical Manager',
                  body: [
                    if (anyOverlay) ...[
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Clinical Manager',
                            style: TextStyle(
                              fontSize: FontSize.s14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xff3E3B3B),
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ] else if (isViewingOutstandingDoc ||
                        isViewingClinicianDetails) ...[
                      const Spacer(),
                    ] else ...[
                      const SizedBox(width: 8),
                      // ── Responsive tab bar ──────────────────────────
                      if (widget.screenWidth >= 1400) ...[
                        // ── Full tab row ────────────────────────────────
                        ...List.generate(
                          _tabs.length,
                              (i) => Expanded(
                            child: CustomTitleButtonemr(
                              height: AppSize.s30,
                              width: AppSize.s100,
                              text: _tabs[i],
                              onPressed: () {
                                context
                                    .read<ClinicalCoordinatorProvider>()
                                    .jumpTo(i);
                              },
                              isSelected: coordinator.pageIdx == i,
                            ),
                          ),
                        ),
                      ] else ...[
                        // ── Hamburger menu button ───────────────────────
                        GestureDetector(
                          key: _menuButtonKey,
                          onTap: () => _openMenu(coordinator.pageIdx),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppPadding.p10,
                              vertical: AppPadding.p6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFDDDDDD),
                              ),
                              borderRadius:
                              BorderRadius.circular(AppSize.s6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.menu,
                                  size: AppSize.s18,
                                  color: ColorManager.darkgrey,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Menu',
                                  style: TextStyle(
                                    fontSize: FontSize.s13,
                                    fontWeight: FontWeight.w600,
                                    color: ColorManager.darkgrey,
                                  ),
                                ),

                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Active tab name
                        Flexible(
                          child: Text(
                            '— ${_tabs[coordinator.pageIdx]}',
                            style: TextStyle(
                              fontSize: FontSize.s13,
                              fontWeight: FontWeight.w700,
                              color: ColorManager.blueprime,
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                      const SizedBox(width: AppSize.s15),
                      // InkWell(
                      //   onTap: () {},
                      //   child: Icon(Icons.notifications_none,
                      //       color: ColorManager.redDark),
                      // ),
                      // const SizedBox(width: AppSize.s15),
                    ],
                  ],
                ),

                // ── BODY ─────────────────────────────────────────────────
                Expanded(
                  child: Stack(
                    children: [
                      PageView(
                        key: const PageStorageKey(
                            'clinical_manager_pageview'),
                        controller: coordinator.pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (i) => context
                            .read<ClinicalCoordinatorProvider>()
                            .jumpTo(i),
                        children: [
                          ClinicalDashboardHomeScreen(
                            onTap: (int subTabIndex) {
                              context
                                  .read<ClinicalDashboardProvider>()
                                  .selectButton(subTabIndex);
                              context
                                  .read<ClinicalCoordinatorProvider>()
                                  .jumpTo(1);
                            },
                          ),
                          const ClinicalMyTasksHomeScreen(),
                          const ClinicalCaseConfidenceHomeScreen(),
                          const ClinicalClinicianCalendarHomeScreen(),
                          const ClinicalMyCliniciansHomeScreen(),
                          const ClinicalReportHomeScreen(),
                          const ClinicianSettingsHomeScreen(),
                        ],
                      ),
                      if (isViewingOutstandingDoc)
                        const OutstandingDocumentationDetailsScreen(),
                      if (isViewingClinicianDetails)
                        const ClinicianDetailsScreen(),
                    ],
                  ),
                ),

                const BottomBarRow(),
              ],
            ),

            // ── Task filter backdrop ───────────────────────────────
            if (isTaskFilterOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context
                      .read<ClinicalCoordinatorProvider>()
                      .closeTaskFilter(),
                  child: Container(color: Colors.transparent),
                ),
              ),

            // ── Task filter panel ──────────────────────────────────
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              right: isTaskFilterOpen ? 0 : -320,
              top: 0,
              bottom: 0,
              width: 300,
              child: TaskFilterSliderPanel(
                onClose: () => context
                    .read<ClinicalCoordinatorProvider>()
                    .closeTaskFilter(),
                source: coordinator.taskFilterIsOrders
                    ? TaskFilterSource.orders
                    : TaskFilterSource.poc,
              ),
            ),

            // ── Clinician filter backdrop ──────────────────────────
            if (isClinicianFilterOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context
                      .read<ClinicalCoordinatorProvider>()
                      .closeClinicianFilter(),
                  child: Container(color: Colors.transparent),
                ),
              ),

            // ── Clinician filter panel ─────────────────────────────
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              right: isClinicianFilterOpen ? 0 : -320,
              top: 0,
              bottom: 0,
              width: 300,
              child: ClinicianFilterSliderPanel(
                onClose: () => context
                    .read<ClinicalCoordinatorProvider>()
                    .closeClinicianFilter(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}