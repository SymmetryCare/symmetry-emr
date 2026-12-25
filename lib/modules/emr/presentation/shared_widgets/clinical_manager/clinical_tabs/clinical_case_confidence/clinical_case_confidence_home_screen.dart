import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/orders_poc_info_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/slider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/all_patients_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/recert_dc_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/visit_utilization_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_case_confidence/widgets/wound_care_screen.dart';

class ClinicalCaseConfidenceHomeScreen extends StatefulWidget {
  const ClinicalCaseConfidenceHomeScreen({super.key});

  @override
  State<ClinicalCaseConfidenceHomeScreen> createState() =>
      _ClinicalCaseConfidenceHomeScreenState();
}

class _ClinicalCaseConfidenceHomeScreenState
    extends State<ClinicalCaseConfidenceHomeScreen> {
  bool _isSliderOpen = false;
  Map<String, String>? _sliderItem;

  // ── Single shared horizontal scroll controller for all 4 tabs ────────────
  final ScrollController _horizontalScrollController = ScrollController();

  static const List<String> _labels = [
    'Recert/DC',
    'Wound Care',
    'Visit Utilization',
    'All Patients',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ClinicalCaseConfTabProvider>().selectButton(0);
    });
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  void _openSlider(Map<String, String> item) {
    setState(() {
      _isSliderOpen = true;
      _sliderItem   = item;
    });
  }

  void _closeSlider() {
    setState(() => _isSliderOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final tabProvider = context.watch<ClinicalCaseConfTabProvider>();

    return Stack(
      children: [
        // ── Main content ──────────────────────────────────────────
        Column(
          children: [
            const SizedBox(height: 10),

            // ── Tab bar ──────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_labels.length, (i) {
                final active = tabProvider.selectedIndex == i;
                return InkWell(
                  splashColor:    Colors.transparent,
                  hoverColor:     Colors.transparent,
                  focusColor:     Colors.transparent,
                  highlightColor: Colors.transparent,
                  onTap: () {
                    context.read<ClinicalCaseConfTabProvider>().selectButton(i);
                    setState(() => _isSliderOpen = false);
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10,left: 20,right: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _labels[i],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                            color: active ? ColorManager.blueprime : Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 3,
                          width: 120,
                          color: active ? ColorManager.blueprime : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 10),

            // ── Tab content — ONE shared horizontal scrollbar for all tabs ──
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const double minContentWidth = 1200;
                  final double contentWidth = constraints.maxWidth > minContentWidth
                      ? constraints.maxWidth
                      : minContentWidth;
                  return CustomScrollbar(
                    controller: _horizontalScrollController,
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      controller: _horizontalScrollController,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: contentWidth,
                        height: constraints.maxHeight,
                        child: IndexedStack(
                          index: tabProvider.selectedIndex,
                          children: [
                            _CaseConfTabGuard(
                              tabIndex: 0,
                              child: RecertDcScreen(onInfoTap: _openSlider),
                            ),
                            _CaseConfTabGuard(
                              tabIndex: 1,
                              child: WoundCareScreen(onInfoTap: _openSlider),
                            ),
                            _CaseConfTabGuard(
                              tabIndex: 2,
                              child: VisitUtilizationScreen(onInfoTap: _openSlider),
                            ),
                            _CaseConfTabGuard(
                              tabIndex: 3,
                              child: AllPatientsScreen(onInfoTap: _openSlider),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),

        // ── Transparent barrier ───────────────────────────────────
        if (_isSliderOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeSlider,
              behavior: HitTestBehavior.translucent,
              child: const SizedBox.expand(),
            ),
          ),

        // ── Right-side animated slider ────────────────────────────
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          right: _isSliderOpen ? 0 : -320,
          top: 0,
          bottom: 0,
          width: 300,
          child: OrderInfoSliderPanel(
            item: _sliderItem,
            onClose: _closeSlider,
          ),
        ),
      ],
    );
  }
}

// ── Guard wrapper — blocks re-fetch if tab already initialized ────────────────
class _CaseConfTabGuard extends StatefulWidget {
  final int tabIndex;
  final Widget child;

  const _CaseConfTabGuard({required this.tabIndex, required this.child});

  @override
  State<_CaseConfTabGuard> createState() => _CaseConfTabGuardState();
}

class _CaseConfTabGuardState extends State<_CaseConfTabGuard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tabProvider = context.read<ClinicalCaseConfTabProvider>();
      if (!tabProvider.isTabInitialized(widget.tabIndex)) {
        tabProvider.markTabInitialized(widget.tabIndex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tabProvider = context.watch<ClinicalCaseConfTabProvider>();

    if (!tabProvider.isTabInitialized(widget.tabIndex)) {
      return const SizedBox.shrink();
    }

    return widget.child;
  }
}