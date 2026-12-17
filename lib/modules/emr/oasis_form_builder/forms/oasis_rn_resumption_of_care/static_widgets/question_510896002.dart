import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/reusable_widgets/wrapper_checkbox.dart';

class Question510896002 extends StatelessWidget {
  const Question510896002({super.key, required this.queWrapper});
  final QuestionWrapper queWrapper;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(
          builder: (BuildContext context, que, Widget? child) {
        final isRnStartOfCare = que.question.id == 10024003;
        final recent = que.subQuestionWrappers[0];
        final descriptionField = StaticTextFieldWidget(
          subQuestionWrapper: que.subQuestionWrappers[1],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRnStartOfCare)
              _buildRecentFalls(context, recent)
            else
              StaticRadioWidget(subQuestionWrapper: recent),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                    child: Html(
                  data:
                      'Describe type of fall and outcome for any falls <1 year:',
                  shrinkWrap: isRnStartOfCare,
                  style: FormBuilderTextStyle.htmlTextStyle(false),
                )),
                // customWidth(50.w),
                IconButton(
                  onPressed: () {
                    PopupHandler.showPopup(context, "TEXTFIELDPOPUP",
                        (newValue) {
                      que.subQuestionWrappers[1]
                          .updateTextFieldValue(0, newValue);
                    });
                  },
                  icon: const Icon(Icons.edit_outlined),
                  color: AppColors.primaryAppLightColor,
                  iconSize: 22,
                )
              ],
            ),
            if (isRnStartOfCare)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: SizedBox(width: 350, child: descriptionField),
              )
            else
              descriptionField,
            // _getCheckBox(que, que.subQuestionWrappers[0], 0, true),
            // StaticCheckBoxWidget(
            //   subQuestionWrapper: que.subQuestionWrappers[1],
            //   enabled: !que
            //       .subQuestionWrappers[0].subQuestion.options.first.selected,
            // ),
            // StaticCheckBoxWidget(
            //   subQuestionWrapper: que.subQuestionWrappers[2],
            //   enabled: !que
            //       .subQuestionWrappers[0].subQuestion.options.first.selected,
            // ),
          ],
        );
      }),
    );
  }

  Widget _buildRecentFalls(
    BuildContext context,
    SubQuestionWrapper wrapper,
  ) {
    final radio = StaticRadioWidget(subQuestionWrapper: wrapper);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        radio.getTitleWidget(context, wrapper.subQuestion),
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 6),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in wrapper.subQuestion.options)
                StaticRadioElement(
                  subQueWrapper: wrapper,
                  optionIndex: option.index,
                  compact: true,
                  tightLabel: true,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _getCheckBox(QuestionWrapper questionWrapper,
      SubQuestionWrapper subQuestionWrapper, optionIndex, bool enabled) {
    return SubQuestionCheckbox(
      subQuestionWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
      isEnabled: enabled,
      onChange: (_) {
        questionWrapper.forceNotify();
      },
    );
  }
}
