import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/text_popup_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_frequency_calendar.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_rules.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_option_label.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_medications_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/add_discipline_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/new_discipline/new_discipline_data.dart';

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
    final wraps = !alignDetail && _trailing(context, showDetail).isNotEmpty;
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
              // A wrapped row keeps the box beside the label's first line.
              crossAxisAlignment: wraps
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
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
                // Label, detail and the View buttons wrap as whole pieces
                // when the row is narrow (e.g. the comment panel is open);
                // squeezed side by side they broke one letter per line.
                if (wraps)
                  Flexible(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      // Each piece only as wide as its text (an Html box
                      // otherwise fills the whole line).
                      children: [
                        if (label.isNotEmpty) IntrinsicWidth(child: _labelHtml(context)),
                        for (final w in _trailing(context, showDetail))
                          w is Html ? IntrinsicWidth(child: w) : w,
                      ],
                    ),
                  )
                else ...[
                  if (label.isNotEmpty)
                    Flexible(
                      fit: alignDetail && showDetail
                          ? FlexFit.tight
                          : FlexFit.loose,
                      flex: alignDetail && showDetail ? 2 : 1,
                      child: _labelHtml(context),
                    ),
                  if (showDetail)
                    Flexible(
                      fit: alignDetail ? FlexFit.tight : FlexFit.loose,
                      flex: alignDetail ? 3 : 1,
                      child: _detailHtml(),
                    ),
                  ..._buttons(context),
                ],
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

  /// The label; "Edit Frequencies" reads "Add Frequency" until the patient
  /// has one.
  Widget _labelHtml(BuildContext context) {
    final formId = _calendarFormId(context);
    return formId == null
        ? _labelText(label)
        : FrequencyOptionLabel(
            patientFormId: formId,
            label: label,
            detail: value,
            builder: _labelText,
          );
  }

  Widget _labelText(String text) => Html(
        data: text,
        shrinkWrap: true,
        style: FormBuilderTextStyle.enableDisableHtmlStyle(enabled),
      );

  Widget _detailHtml() => Html(
        data: ': <i>$value</i>',
        shrinkWrap: true,
        style: FormBuilderTextStyle.htmlTextStyle(false),
      );

  /// The detail and the View buttons after the label.
  List<Widget> _trailing(BuildContext context, bool showDetail) => [
        if (showDetail) _detailHtml(),
        ..._buttons(context),
      ];

  /// The Physician Order's View Calendar / View Medications, once ticked.
  List<Widget> _buttons(BuildContext context) => [
        // Edit Frequencies: the frequency calendar, opened again (task list 1.9).
        if (selected && _calendarFormId(context) != null)
          TextButton.icon(
            onPressed: () => openOrderFrequencyCalendar(context,
                    patientFormId: _calendarFormId(context)!, detail: value)
                .then((detail) {
              if (detail != null && detail.isNotEmpty) {
                onPopupValueChange?.call(detail);
              }
            }),
            icon: const Icon(Icons.calendar_month, size: 16),
            label: const Text('View Calendar'),
          ),
        // Edit Medications: the Add Medications popup, opened again.
        if (selected && _medicationsFormId(context) != null)
          TextButton.icon(
            onPressed: () => openOrderMedications(context,
                patientFormId: _medicationsFormId(context)!),
            icon: const Icon(Icons.medication_outlined, size: 16),
            label: const Text('View Medications'),
          ),
        // Add a New Discipline: the Add popup and calendar, opened again.
        if (selected && isAddNewDiscipline(label))
          TextButton.icon(
            onPressed: () => _openNewDiscipline(context, tickOnSave: false),
            icon: const Icon(Icons.group_add_outlined, size: 16),
            label: const Text('View Disciplines'),
          ),
      ];

  /// The patient form the "Add a New Discipline" order belongs to (0 when
  /// the form is not saved yet).
  int _orderKey(BuildContext context) => FormPatientScope.of(context) ?? 0;

  /// "Add a New Discipline": the Add popup, then the episode calendar.
  /// Static UI for now; TODO(backend) save the order.
  void _openNewDiscipline(BuildContext context, {required bool tickOnSave}) {
    openAddNewDiscipline(context, orderKey: _orderKey(context)).then((order) {
      if (order == null) return;
      onPopupValueChange?.call(order.summary);
      if (tickOnSave) onTap(true, index);
    });
  }

  Widget _getHintWidget(String hint) {
    return Html(
      data: hint,
      shrinkWrap: true,
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  /// The patient form whose calendar "Edit Frequencies" opens; null for
  /// every other option (and outside a saved form).
  int? _calendarFormId(BuildContext context) =>
      isEditFrequencies(label) ? FormPatientScope.of(context) : null;

  /// The patient form whose Add Medications "Edit Medications" opens; null
  /// for every other option (and outside a saved form).
  int? _medicationsFormId(BuildContext context) =>
      isEditMedications(label) ? FormPatientScope.of(context) : null;

  void processOnTap(BuildContext context, bool? value) {
    if (value != null) {
      final calendarFormId = _calendarFormId(context);
      final medicationsFormId = _medicationsFormId(context);
      if (value == true && medicationsFormId != null) {
        // Edit Medications: the patient's Add Medications popup; ticked once
        // it opened. Closing it comes back here, no second order.
        openOrderMedications(context, patientFormId: medicationsFormId)
            .then((opened) {
          if (opened) onTap(true, index);
        });
      } else if (value == true && calendarFormId != null) {
        // Edit Frequencies: the frequency calendar with the patient's visits
        // (task list 1.9), not a text box. The days changed go in the detail.
        openOrderFrequencyCalendar(context,
                patientFormId: calendarFormId, detail: this.value)
            .then((detail) {
          if (detail == null) return;
          onPopupValueChange?.call(
              detail.isEmpty ? editFrequenciesDetail(this.value) : detail);
          onTap(true, index);
        });
      } else if (value == true && isAddNewDiscipline(label)) {
        // Add a New Discipline: Add popup → calendar, not a text box.
        _openNewDiscipline(context, tickOnSave: true);
      } else if (value == true && (popupCode ?? '').isNotEmpty) {
        PopupHandler.showPopup(context, popupCode!, (popupValue) {
          if (popupValue.isNotEmpty) {
            if (onPopupValueChange != null) {
              onPopupValueChange!(popupValue);
            }
            onTap(value, index);
          }
        }, title: textPopupTitle(questionTitle, label));
      } else {
        if (value == false && isAddNewDiscipline(label)) {
          clearNewDisciplineOrder(_orderKey(context));
        }
        onTap(value, index);
      }
    }
  }
}
