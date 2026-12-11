import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';

class DialogueTemplateNoButtons extends StatelessWidget {
  final double width;
  final double height;
  final String title;
  final Color? color;
  final List<Widget> body;
  final Widget? expandedBody;

  /// Uses [height] as the maximum instead of a fixed size.
  final bool fitContent;
  final EdgeInsets bodyPadding;
  const DialogueTemplateNoButtons(
      {super.key,
        this.color,
        this.expandedBody,
        this.fitContent = false,
        this.bodyPadding = const EdgeInsets.symmetric(
          vertical: AppPadding.p18,
          horizontal: AppPadding.p30,
        ),
        required this.width,
        required this.height,
        required this.body,
        required this.title});
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: width,
        height: fitContent ? null : height,
        constraints: fitContent ? BoxConstraints(maxHeight: height) : null,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: color ?? ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              padding: EdgeInsets.symmetric(
                vertical: AppPadding.p2,
                horizontal: expandedBody == null ? AppPadding.p20 : AppPadding.p12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: expandedBody == null ? AppPadding.p10 : 0),
                    child: Text(
                      title,
                      style:PopupBlueBarText.customTextStyle(context),
                    ),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: (){
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      Icons.close,
                      color: ColorManager.white,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              fit: fitContent ? FlexFit.loose : FlexFit.tight,
              child: ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(scrollbars: false),
                child: expandedBody ?? SingleChildScrollView(
                  child: Padding(
                    padding: bodyPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: body,
                    ),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class DialogueTemplateCoder extends StatelessWidget {
  final double width;
  final double height;
  final String title;
  final Color? color;
  final List<Widget> body;

  const DialogueTemplateCoder({
    super.key,
    this.color,
    required this.width,
    required this.height,
    required this.body,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start, // ✅ changed from spaceBetween
          children: [
            // Title Bar
            Container(
              decoration: BoxDecoration(
                color: color ?? ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                  vertical: AppPadding.p2, horizontal: AppPadding.p20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: AppPadding.p10),
                    child: Text(
                      title,
                      style: PopupBlueBarText.customTextStyle(context),
                    ),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: ColorManager.white),
                  ),
                ],
              ),
            ),

            // ✅ Expanded gives body a bounded height — fixes unbounded viewport error
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppPadding.p18,
                  horizontal: AppPadding.p30,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}










///prajwal
///
///
class DialogueTemplateNoButtonsColoum extends StatelessWidget {
  final double width;
  final double height;
  final String title;
  final Color? color;
  final List<Widget> body;
  final bool fitContent;
  const DialogueTemplateNoButtonsColoum(
      {super.key,
        this.color,
        this.fitContent = false,
        required this.width,
        required this.height,
        required this.body,
        required this.title});
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: width,
        height: fitContent ? null : height,
        constraints: fitContent ? BoxConstraints(maxHeight: height) : null,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Container(
              decoration: BoxDecoration(
                color: color ?? ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: AppPadding.p2, horizontal: AppPadding.p20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: AppPadding.p10),
                    child: Text(
                      title,
                      style:PopupBlueBarText.customTextStyle(context),
                    ),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: (){
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      Icons.close,
                      color: ColorManager.white,
                    ),
                  ),
                ],
              ),
            ),
            // Flexible: the body scrolls inside the fixed height instead of
            // overflowing it when content runs long.
            Flexible(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppPadding.p18,
                    horizontal: AppPadding.p30,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: body,
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

