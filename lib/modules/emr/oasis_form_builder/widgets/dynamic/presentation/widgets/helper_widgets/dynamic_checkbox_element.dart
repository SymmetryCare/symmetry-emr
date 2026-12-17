import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/text_popup_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

typedef DynamicCheckBoxCallBack = void Function(bool value, int index);
typedef PopupValueChangeCallBack = void Function(String popupValue);

class DynamicCheckboxElement extends StatelessWidget {
  const DynamicCheckboxElement({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
    required this.index,
    this.optionsAlignment = OptionsAlignment.horizontal,
    this.padding,
    this.labelSpacing = 4,
    this.alignDetail = false,
    this.enabled = true,
    this.hint,
    this.popupCode,
    this.questionTitle,
    this.onPopupValueChange,
  });

  final String label;
  final String value;
  final int index;
  final DynamicCheckBoxCallBack onTap;
  final PopupValueChangeCallBack? onPopupValueChange;
  final bool selected;
  final OptionsAlignment? optionsAlignment;
  final EdgeInsets? padding;
  final double labelSpacing;
  final bool alignDetail;
  final bool enabled;
  final String? hint;
  final String? popupCode;

  /// The question, for what the describe-it popup asks.
  final String? questionTitle;

  @override
  Widget build(BuildContext context) {
    final showDetail = selected && (popupCode ?? '').isNotEmpty;
    return Padding(
      padding:
          padding ?? const EdgeInsets.symmetric(vertical: 0, horizontal: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              if (enabled) {
                processOnTap(context, !selected);
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Fixed logical px: ScreenUtil runs on a 360-wide design, so
                // `20.w` was ~94 px on desktop and squeezed the label.
                SizedBox(
                  height: 24,
                  width: 24,
                  child: AbsorbPointer(
                    absorbing: !enabled || (popupCode ?? '').isNotEmpty,
                    child: Checkbox(
                      value: selected,
                      activeColor: enabled
                          ? AppColors.checkBoxBlueColor
                          : AppColors.checkBoxBlueColor.withAlpha(50),
                      focusColor: AppColors.checkBoxBlueColor,
                      side: BorderSide(
                          color: !enabled
                              ? AppColors.checkBoxBlueColor.withAlpha(50)
                              : AppColors.checkBoxBlueColor,
                          width: 1.5),
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(5.r),
                      ),
                      onChanged: (value) {
                        if (enabled) {
                          processOnTap(context, value);
                        }
                      },
                    ),
                  ),
                ),
                if (label.isNotEmpty) SizedBox(width: labelSpacing),
                if (label.isNotEmpty)
                  Flexible(
                    fit: alignDetail && showDetail
                        ? FlexFit.tight
                        : FlexFit.loose,
                    flex: alignDetail && showDetail ? 2 : 1,
                    child: Html(
                      data: label,
                      shrinkWrap: true,
                      style: FormBuilderTextStyle.enableDisableHtmlStyle(
                          enabled),
                    ),
                  ),
                if (showDetail)
                  Flexible(
                    fit: alignDetail ? FlexFit.tight : FlexFit.loose,
                    flex: alignDetail ? 3 : 1,
                    child: Html(
                      data: ': <i>$value</i>',
                      shrinkWrap: true,
                      style: FormBuilderTextStyle.htmlTextStyle(false),
                    ),
                  ),
                if (hint != null &&
                    hint!.isNotEmpty &&
                    !Responsive.isMobile(context))
                  Flexible(
                    child: _getHintWidget(hint!),
                  ),
              ],
            ),
          ),
          if (hint != null && hint!.isNotEmpty && Responsive.isMobile(context))
            _getHintWidget(hint!)
        ],
      ),
    );
  }

  Widget _getHintWidget(String hint) {
    return Html(
      data: hint,
      shrinkWrap: true,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  void processOnTap(BuildContext context, bool? value) {
    if (value != null) {
      if (value == true && (popupCode ?? '').isNotEmpty) {
        PopupHandler.showPopup(context, popupCode!, (popupValue) {
          if (popupValue.isNotEmpty) {
            if (onPopupValueChange != null) {
              onPopupValueChange!(popupValue);
            }
            onTap(value, index);
          }
        }, title: textPopupTitle(questionTitle, label));
      } else {
        onTap(value, index);
      }
    }
  }
}
