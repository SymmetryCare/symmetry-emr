import 'package:animated_custom_dropdown/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/overlays/anchored_form_dropdown.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_action_button.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class DynamicInsertTemplatePopup extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const DynamicInsertTemplatePopup({
    super.key,
    required this.questionWrapper,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: questionWrapper,
      child: InkWell(
        onTap: () async {
          await processShowDialog(
            context,
            questionWrapper.subQuestionWrappers.first,
          );
        },
        child: Html(
          shrinkWrap: true,
          data:
              '<u><p style="color:red;"><b>${questionWrapper.subQuestionWrappers.first.subQuestion.options.first.label}</b></p></u>',
          style: _htmlTextStyle(),
        ),
      ),
    );
  }

  Future<void> processShowDialog(
      BuildContext context, SubQuestionWrapper subQuestionWrapper) async {
    final label = subQuestionWrapper.subQuestion.options.first.label.trim();
    final compact = FormPatientScope.usesAnchoredMenus(context) &&
        !RegExp(r'^[A-Z][0-9][A-Z0-9]+$').hasMatch(label);
    await showDialog(
      context: context,
      builder: (context) {
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Html(
              data: '<b>MENTAL STATUS</b>',
              style: FormBuilderTextStyle.htmlTextStyle(false),
            ),
            sbh(compact ? 12 : 20),
            Html(
              data: '<b>Patient: OASIS, E - 43761</b>',
              style: FormBuilderTextStyle.htmlTextStyle(false),
            ),
            sbh(compact ? 8 : 15),
            Html(
              data: '<b>Chart # 3 | Lead</b>',
              style: FormBuilderTextStyle.htmlTextStyle(false),
            ),
            sbh(compact ? 16 : 20),
            InkWell(
              onTap: () {
                showDialog(
                    context: context,
                    builder: (context) {
                      return ChooseCategoryPopup(compact: compact);
                    });
              },
              child: Container(
                decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.greyColor,
                    ),
                    borderRadius: BorderRadius.circular(5)),
                width: compact ? 184 : null,
                alignment: compact ? Alignment.center : null,
                padding: compact
                    ? const EdgeInsets.symmetric(vertical: 6, horizontal: 8)
                    : EdgeInsets.symmetric(vertical: 5.h, horizontal: 25.w),
                child: Text(
                  'Insert From Template',
                  style: FormBuilderTextStyle.normal10style,
                ),
              ),
            ),
            sbh(10),
            _TemplateDialogActions(
              compact: compact,
              insert: CommonButton(onTap: () {}, label: 'Insert To Form'),
              cancel: CommonButton(
                onTap: () {
                  if (compact && ModalRoute.of(context)?.isCurrent == true) {
                    Navigator.of(context).pop();
                  }
                },
                label: 'Cancel',
                buttonColor: Colors.white,
                textColor: AppColors.textGreyColor,
              ),
            )
          ],
        );
        return Dialog(
          insetPadding: compact ? _templateDialogInsets : null,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: compact ? _templateDialogWidth(context) : null,
            constraints: compact ? null : BoxConstraints(maxWidth: 450.w),
            padding: EdgeInsets.all(compact ? 24 : 30),
            child: compact ? SingleChildScrollView(child: content) : content,
          ),
        );
      },
    );
  }

  Map<String, Style> _htmlTextStyle() {
    return {
      "h1": Style(
        color: AppColors.redColor, // Customize text color
        fontSize: FontSize(24), // Set font size
        fontWeight: FontWeight.bold, // Make it bold
      ),
      "p": Style(
        color: AppColors.redColor, // Set text color
      ),
      "body": Style(
        fontFamily: 'Fira_Sans',
        color: AppColors.redColor, // Set text color
      ),
      "b": Style(
        color: AppColors.redColor, // Style for <b> tags
      ),
    };
  }
}

const _templateDialogInsets =
    EdgeInsets.symmetric(horizontal: 20, vertical: 24);

double _templateDialogWidth(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width < 680
      ? width - 40
      : (width * .60).clamp(400.0, 1060.0).toDouble();
}

class _TemplateDialogActions extends StatelessWidget {
  const _TemplateDialogActions({
    required this.compact,
    required this.insert,
    required this.cancel,
  });

  final bool compact;
  final Widget insert;
  final Widget cancel;

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [insert, cancel],
      );
    }
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(width: 196, child: insert),
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: SizedBox(width: 196, child: cancel),
          ),
        ],
      ),
    );
  }
}

class ChooseCategoryPopup extends StatefulWidget {
  const ChooseCategoryPopup({super.key, this.compact = false});

  final bool compact;

  @override
  State<ChooseCategoryPopup> createState() => _ChooseCategoryPopupState();
}

class _ChooseCategoryPopupState extends State<ChooseCategoryPopup> {
  String selectedCategory = "";
  String? _categorySelection;

  static const _categories = [
    "( No Category )",
    "HOMEBOUND STATUS:",
    "RECERTIFICATION OF PATIENT ELIGIBILITY.",
    "FACE TO FACE ENCOUNTER :",
  ];

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final categoryLabel = Text(
      'Category:',
      style: FormBuilderTextStyle.normal10style,
      textAlign: TextAlign.center,
    );
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (compact)
          AnchoredFormDropdown<String>(
            items: _categories,
            selected: _categorySelection,
            labelFor: (category) => category,
            onChanged: (category) =>
                setState(() => _categorySelection = category),
            hint: '(Select Category)',
            fieldPadding:
                const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
            fieldRadius: 5,
            headerStyle: FormBuilderTextStyle.normal10style
                .copyWith(fontWeight: FontWeight.bold),
            maxMenuHeight: 220,
            itemPadding:
                const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
            searchable: true,
          )
        else
          CustomDropdown<String>.search(
            items: _categories,
            onChanged: (newValue) {
              // subQuestionWrapper.toggleOption(newOption!.index);
            },
            hintText: '(Select Category)',
            listItemBuilder: (context, value, _, __) {
              return Text(value, style: FormBuilderTextStyle.normal10style);
            },
            headerBuilder: (context, value, ___) {
              return Text(
                value,
                style: FormBuilderTextStyle.normal10style
                    .copyWith(fontWeight: FontWeight.bold),
              );
            },
            decoration: CustomDropdownDecoration(
              closedBorder: Border.all(color: AppColors.textFieldBorderColor),
              closedBorderRadius: BorderRadius.circular(5),
              hintStyle: FormBuilderTextStyle.normal10style,
            ),
            closedHeaderPadding:
                const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
          ),
        sbh(compact ? 24 : 15),
        Text(
          selectedCategory.isEmpty
              ? 'Please Select a Category'
              : selectedCategory,
          style: FormBuilderTextStyle.normal10style,
          textAlign: compact ? TextAlign.center : null,
        ),
        sbh(compact ? 40 : 15),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.greyColor),
            borderRadius: BorderRadius.circular(5),
          ),
          padding: compact
              ? const EdgeInsets.symmetric(vertical: 6, horizontal: 8)
              : EdgeInsets.symmetric(vertical: 5.h, horizontal: 20.w),
          width: double.infinity,
          child: Center(
            child: Text(
              'Insert Template To ELIGIBILITY',
              textAlign: compact ? TextAlign.center : null,
              style: FormBuilderTextStyle.normal10style,
            ),
          ),
        ),
      ],
    );
    final categoryRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (compact)
          SizedBox(
            width: 92,
            child: Padding(
              padding: const EdgeInsets.only(top: 7),
              child: categoryLabel,
            ),
          )
        else
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: categoryLabel,
            ),
          ),
        Expanded(flex: 2, child: controls),
      ],
    );
    return Dialog(
      insetPadding: compact ? _templateDialogInsets : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: compact ? _templateDialogWidth(context) : null,
        constraints: compact ? null : BoxConstraints(maxWidth: 400.w),
        padding: compact
            ? const EdgeInsets.fromLTRB(20, 30, 20, 44)
            : const EdgeInsets.symmetric(vertical: 60, horizontal: 30),
        child: compact
            ? SingleChildScrollView(
                child: Align(
                  child: SizedBox(width: 400, child: categoryRow),
                ),
              )
            : categoryRow,
      ),
    );
  }
}
