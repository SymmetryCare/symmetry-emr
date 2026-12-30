import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/overlays/anchored_form_dropdown.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/order_medications_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/data/static_option_model.dart';

/// The Physician Order's Plan of Care question (form 73).
const int orderPlanOfCareQuestionId = 731136004;

/// Physician Order → Plan of Care. One order can change several parts of the
/// Plan of Care, so the field adds items (allergies, DME, supplies,
/// interventions, …) instead of holding one: each pick shows as a chip under
/// the field, removed with its X, and leaves the menu. The menu has a search
/// box. Adding an item opens it, like Edit Medications opens Add Medications:
/// "Allergies" the patient's Edit Allergies popup, any other its section of the
/// Plan of Care. What is changed there goes in this order. Clicking the chip
/// (or View Allergies) opens it again.
/// The choices are saved as the question's selected options.
class OrderPlanOfCareDropdown extends StatelessWidget {
  const OrderPlanOfCareDropdown(
      {super.key, required this.subQuestionWrapper, this.openAllergies, this.openSection});

  final SubQuestionWrapper subQuestionWrapper;

  /// Replaces [openOrderAllergies] in tests.
  @visibleForTesting
  final void Function(BuildContext context, int patientFormId)? openAllergies;

  /// Replaces [openOrderPlanOfCareSection] in tests.
  @visibleForTesting
  final void Function(BuildContext context, int patientFormId, String section)? openSection;

  void _open(BuildContext context, int patientFormId) => openAllergies != null
      ? openAllergies!(context, patientFormId)
      : openOrderAllergies(context, patientFormId: patientFormId);

  /// What the item [label] opens; null when it opens nothing.
  VoidCallback? _opener(BuildContext context, int? patientFormId, String label) {
    if (patientFormId == null) return null;
    if (isAllergiesOption(label)) return () => _open(context, patientFormId);
    final section = pocSectionOfOrderOption(label);
    if (section == null) return null;
    return () => openSection != null
        ? openSection!(context, patientFormId, section)
        : openOrderPlanOfCareSection(context,
            patientFormId: patientFormId, section: section);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: subQuestionWrapper,
      builder: (context, _) {
        final subQuestion = subQuestionWrapper.subQuestion;
        final options = subQuestion.options;
        final chosen = [for (final o in options) if (o.selected) o];
        final left = [for (final o in options) if (!o.selected) o];
        final patientFormId = FormPatientScope.of(context);
        final allergiesChosen = chosen.any((o) => isAllergiesOption(o.label));
        final style = FormBuilderTextStyle.normal10style;

        final field = AnchoredFormDropdown<StaticOptionModel>(
          items: left,
          selected: null,
          labelFor: (option) => option.label,
          onChanged: (option) {
            subQuestionWrapper.setOptionSelected(options.indexOf(option), true);
            _opener(context, patientFormId, option.label)?.call();
          },
          hint: chosen.isEmpty ? '(Select)' : 'Add another item',
          fieldPadding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: Responsive.isDesktop(context) ? 5 : 10,
          ),
          fieldRadius: 5.r,
          headerStyle: style,
          hintStyle: chosen.isEmpty
              ? style
              : style.copyWith(color: AppColors.textGreyColor),
          maxMenuHeight: 225,
          searchable: true,
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Html(
                data: subQuestion.title,
                style: FormBuilderTextStyle.htmlTextStyle(false),
              ),
            ),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (left.isNotEmpty) field,
                  if (chosen.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final option in chosen)
                          _ChosenItem(
                            label: option.label,
                            onRemove: () => subQuestionWrapper
                                .setOptionSelected(options.indexOf(option), false),
                            // Clicking an item opens what it is about (6.4).
                            onTap: _opener(context, patientFormId, option.label),
                          ),
                      ],
                    ),
                  ],
                  if (allergiesChosen && patientFormId != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _open(context, patientFormId),
                        icon: const Icon(Icons.healing_outlined, size: 16),
                        label: const Text('View Allergies'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One chosen Plan of Care item, with an X to take it off the order.
class _ChosenItem extends StatelessWidget {
  const _ChosenItem({required this.label, required this.onRemove, this.onTap});

  final String label;
  final VoidCallback onRemove;

  /// Opens what the item is about (its Plan of Care section).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.checkBoxBlueColor.withAlpha(18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.checkBoxBlueColor.withAlpha(70)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (onTap == null)
            Text(label, style: FormBuilderTextStyle.normal10style)
          else
            InkWell(
              onTap: onTap,
              child: Tooltip(
                message: 'Open $label',
                child: Text(label,
                    style: FormBuilderTextStyle.normal10style
                        .copyWith(decoration: TextDecoration.underline)),
              ),
            ),
          const SizedBox(width: 2),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onRemove,
            child: Tooltip(
              message: 'Remove $label',
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.close, size: 14, color: AppColors.textGreyColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
