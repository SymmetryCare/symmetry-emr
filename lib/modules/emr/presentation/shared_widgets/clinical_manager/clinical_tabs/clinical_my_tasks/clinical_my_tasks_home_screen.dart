import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/orders_poc_info_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/tasks_orders_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/tasks_poc_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/tasks_visit_notes_screen.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/custom_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';

enum _ActiveSlider { none, info }

class ClinicalMyTasksHomeScreen extends StatefulWidget {
  const ClinicalMyTasksHomeScreen({super.key});

  @override
  State<ClinicalMyTasksHomeScreen> createState() => _ClinicalMyTasksHomeScreenState();
}

class _ClinicalMyTasksHomeScreenState extends State<ClinicalMyTasksHomeScreen> {
  int _tab = 0;
  _ActiveSlider _activeSlider = _ActiveSlider.none;
  Map<String, String>? _sliderItem;

  // ── Single shared horizontal scroll controller for both tabs ─────────────
  final ScrollController _horizontalScrollController = ScrollController();

  void _onTabTap(int i) {
    if (_tab != i) {
      context.read<ClinicalCoordinatorProvider>().clearTaskFilter();
    }
    setState(() {
      _tab = i;
      _activeSlider = _ActiveSlider.none;
    });
  }

  void _openInfoSlider(Map<String, String> item) {
    setState(() {
      _activeSlider = _ActiveSlider.info;
      _sliderItem = item;
    });
  }

  void _openFilterSlider() {
    context.read<ClinicalCoordinatorProvider>().openTaskFilter(isOrders: _tab == 0);
  }

  void _closeSlider() {
    setState(() => _activeSlider = _ActiveSlider.none);
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isOpen = _activeSlider == _ActiveSlider.info;

    return Stack(
      children: [
        // ── Main column content ───────────────────────────────────
        Column(
          children: [
            const SizedBox(height: 10),
            // ── Tab bar (Orders | POC | Visit Notes) ────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final label  = const ['Orders', 'POC', 'Visit Notes'][i];
                final active = _tab == i;
                return InkWell(
                  splashColor:    Colors.transparent,
                  hoverColor:     Colors.transparent,
                  focusColor:     Colors.transparent,
                  highlightColor: Colors.transparent,
                  onTap: () => _onTabTap(i),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10,left: 20,right: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                              color: active ? ColorManager.blueprime : Colors.grey,
                            )),
                        const SizedBox(height: 4),
                        Container(
                          height: 3,
                          width: 130,
                          color: active ? ColorManager.blueprime : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            // ── Tab content — ONE shared horizontal scrollbar for both tabs ──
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
                          index: _tab,
                          children: [
                            TasksOrdersScreen(
                              onInfoTap:   _openInfoSlider,
                              onFilterTap: _openFilterSlider,
                            ),
                            TasksPocScreen(
                              onInfoTap:   _openInfoSlider,
                              onFilterTap: _openFilterSlider,
                            ),
                            const TasksVisitNotesScreen(),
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

        // ── Transparent barrier — closes slider on outside tap ────
        if (isOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeSlider,
              behavior: HitTestBehavior.translucent,
              child: const SizedBox.expand(),
            ),
          ),

        // ── Right-side animated info slider ───────────────────────
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          right:  isOpen ? 0 : -320,
          top:    0,
          bottom: 0,
          width:  300,
          child: OrderInfoSliderPanel(item: _sliderItem, onClose: _closeSlider),
        ),
      ],
    );
  }
}