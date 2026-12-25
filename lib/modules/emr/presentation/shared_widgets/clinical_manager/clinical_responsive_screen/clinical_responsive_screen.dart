import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/screen_route_name.dart';
import 'package:symmetry_emr/app/router/emr_routes.dart';
import 'package:symmetry_emr/app/router/role_page_sync.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_responsive_screen/clinical_desktop_screen.dart';

class ButtonClinicalManaerController extends GetxController {
  var selectedIndex = 0.obs;
  void selectButton(int index) => selectedIndex.value = index;
}

class ResponsiveScreenClinical extends StatelessWidget {
  static String routeName = RouteStrings.clinicalDesktop;
  const ResponsiveScreenClinical({super.key, required this.page});

  /// The Clinical Manager page the URL names; see EmrRouter.
  final EmrPage page;

  @override
  Widget build(BuildContext context) {
    Get.put(ButtonClinicalManaerController());
    final ClinicalCoordinatorProvider coordinator =
        context.read<ClinicalCoordinatorProvider>();
    return RolePageSync(
      page: page,
      listenable: coordinator,
      current: () => coordinator.pageIdx,
      jumpTo: (int index) {
        // Outstanding Documentation covers the pages; jumpTo leaves it open.
        if (coordinator.isViewingOutstandingDoc) {
          coordinator.closeOutstandingDoc();
        }
        coordinator.jumpTo(index);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 800) {
            return Padding(
              padding: constraints.maxWidth > 1920
                  ? EdgeInsets.symmetric(horizontal: constraints.maxWidth / 8)
                  : EdgeInsets.zero,
              child: ClinicalDesktopScreen(screenWidth: constraints.maxWidth),
            );
          }
          return Material(
            color: Colors.white,
            child: Center(
              child: SvgPicture.asset(
                'images/tablet.svg',
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}
