import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_dropdown_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/title_description.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class Question10008001 extends StatelessWidget {
  const Question10008001({super.key, required this.queWrapper});

  final QuestionWrapper queWrapper;

  // Plain logical pixels, not ScreenUtil `.w`: the form builder runs
  // ScreenUtil with its default 360-wide design size, so e.g. `150.w` became
  // ~700 px on desktop and these rows overflowed the half-width card.
  static const double _wideField = 200;
  static const double _shortField = 140;
  static const double _dropdownWidth = 260;

  /// Field that takes up to [maxWidth] but shrinks when the card is narrow.
  static Widget _capped(double maxWidth, Widget child) => Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<QuestionWrapper>.value(
      value: queWrapper,
      child: Consumer<QuestionWrapper>(builder: (context, que, ch) {
        final subQuestionWrappers = que.subQuestionWrappers;
        final isRnStartOfCare = que.question.id == 10008001;
        final groupGap = isRnStartOfCare ? const SizedBox(height: 4) : sbh(0);
        return Column(
          spacing: isRnStartOfCare ? 7 : 12.h,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isRnStartOfCare) sbh(0),
            TitleDescription(
              title: subQuestionWrappers[0].subQuestion.title,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _capped(
                    isRnStartOfCare ? _shortField : _wideField,
                    _getTextField(subQuestionWrappers[0]),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'F - Degrees Fahrenheit',
                    style: FormBuilderTextStyle.normal10style,
                  )
                ],
              ),
            ),
            if (isRnStartOfCare)
              _dropdownRow(subQuestionWrappers[1], label: 'Temperature Method:')
            else
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Responsive.isMobile(context)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Temperature Method:',
                            style: FormBuilderTextStyle.normal10style,
                          ),
                          StaticDropdownWidget(
                            subQuestionWrapper: subQuestionWrappers[1],
                          )
                        ],
                      )
                    : Row(
                        children: [
                          Text(
                            'Temperature Method:',
                            style: FormBuilderTextStyle.normal10style,
                          ),
                          const SizedBox(width: 12),
                          _capped(
                            _dropdownWidth,
                            StaticDropdownWidget(
                              subQuestionWrapper: subQuestionWrappers[1],
                              hideEmptyTitle: true,
                            ),
                          ),
                        ],
                      ),
              ),
            groupGap,
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                'Blood Pressure - Systolic / Diastolic:',
                style: FormBuilderTextStyle.normal10style
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                children: [
                  _capped(_shortField, _getTextField(subQuestionWrappers[2])),
                  const SizedBox(width: 8),
                  Text(
                    '/',
                    style: FormBuilderTextStyle.normal10style,
                  ),
                  const SizedBox(width: 8),
                  _capped(_shortField, _getTextField(subQuestionWrappers[3])),
                  const SizedBox(width: 8),
                  Text(
                    'mmHg',
                    style: FormBuilderTextStyle.normal10style,
                  )
                ],
              ),
            ),
            if (isRnStartOfCare)
              _dropdownRow(subQuestionWrappers[4])
            else
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: StaticDropdownWidget(
                    subQuestionWrapper: que.subQuestionWrappers[4],
                  ),
                ),
              ),
            if (isRnStartOfCare)
              _radioRow(subQuestionWrappers[5], label: 'BP Location:')
            else
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Row(
                  children: [
                    Text(
                      'BP Location:',
                      style: FormBuilderTextStyle.normal10style,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StaticRadioWidget(
                          subQuestionWrapper: que.subQuestionWrappers[5]),
                    ),
                  ],
                ),
              ),
            groupGap,
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                'Heart Rate:',
                style: FormBuilderTextStyle.normal10style
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                children: [
                  _capped(_shortField, _getTextField(subQuestionWrappers[6])),
                  const SizedBox(width: 12),
                  Text(
                    'beats / minute',
                    style: FormBuilderTextStyle.normal10style,
                  )
                ],
              ),
            ),
            for (final index in [7, 8])
              if (isRnStartOfCare)
                _radioRow(subQuestionWrappers[index])
              else
                StaticRadioWidget(
                    subQuestionWrapper: subQuestionWrappers[index]),
            groupGap,
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                'Respiratory Rate:',
                style: FormBuilderTextStyle.normal10style
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                children: [
                  _capped(_shortField, _getTextField(subQuestionWrappers[9])),
                  const SizedBox(width: 12),
                  Text(
                    'Breaths/Minute',
                    style: FormBuilderTextStyle.normal10style,
                  )
                ],
              ),
            ),
            if (isRnStartOfCare)
              _radioRow(subQuestionWrappers[10])
            else
              StaticRadioWidget(subQuestionWrapper: subQuestionWrappers[10]),
            groupGap,
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Text(
                'Pulse Oximetry:',
                style: FormBuilderTextStyle.normal10style
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: Row(
                children: [
                  _capped(_shortField, _getTextField(subQuestionWrappers[11])),
                  const SizedBox(width: 12),
                  Text(
                    '%',
                    style: FormBuilderTextStyle.normal10style,
                  )
                ],
              ),
            ),
            if (isRnStartOfCare)
              _radioRow(subQuestionWrappers[12])
            else
              StaticRadioWidget(subQuestionWrapper: subQuestionWrappers[12]),
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: SizedBox(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Additional Readings / Details:',
                        style: FormBuilderTextStyle.normal10style,
                      ),
                    ),
                    // SizedBox(
                    //     height: 15.w,
                    //     child: InkWell(
                    //         onTap: () {
                    //           PopupHandler.showPopup(context, 'TEXTFIELDPOPUP',
                    //               (newValue) {
                    //             que.subQuestionWrappers[13]
                    //                 .updateTextFieldValue(0, newValue);
                    //             que
                    //                 .subQuestionWrappers[13]
                    //                 .subQuestion
                    //                 .options[0]
                    //                 .textEditingController!
                    //                 .text = newValue;
                    //           });
                    //         },
                    //         child: Image.asset(AppAsset.editIcon)))
                  ],
                ),
              ),
            ),
            Padding(
              padding:
                  EdgeInsets.only(left: 8, right: isRnStartOfCare ? 0 : 40),
              child: SizedBox(
                width: double.infinity,
                child: StaticTextFieldWidget(
                    subQuestionWrapper: subQuestionWrappers[13]),
              ),
            ),
            if (!isRnStartOfCare) sbh(1),
          ],
        );
      }),
    );
  }

  Widget _radioRow(SubQuestionWrapper wrapper, {String? label}) {
    final radio = StaticRadioWidget(subQuestionWrapper: wrapper, compact: true);
    return ChangeNotifierProvider.value(
      value: wrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, options, _) => _controlRow(
          label == null
              ? radio.getTitleWidget(context, options.subQuestion)
              : _plainLabel(label),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: radio.getWidget(context, options),
          ),
        ),
      ),
    );
  }

  Widget _dropdownRow(SubQuestionWrapper wrapper, {String? label}) {
    final dropdown = StaticDropdownWidget(subQuestionWrapper: wrapper);
    return ChangeNotifierProvider.value(
      value: wrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, options, _) => _controlRow(
          label == null
              ? dropdown.getTitleWidget(context, options.subQuestion)
              : _plainLabel(label),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _dropdownWidth),
              child: dropdown.getOptionsWidgets(context, options).single,
            ),
          ),
        ),
      ),
    );
  }

  Widget _plainLabel(String label) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text(label, style: FormBuilderTextStyle.normal10style),
      );

  Widget _controlRow(Widget label, Widget control) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 310) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              label,
              Padding(padding: const EdgeInsets.only(left: 8), child: control),
            ],
          );
        }
        return Row(
          children: [
            SizedBox(width: 164, child: label),
            Expanded(child: control),
          ],
        );
      },
    );
  }

  Widget _getTextField(SubQuestionWrapper subQuestionWrapper) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: subQuestionWrapper,
      child: Consumer<SubQuestionWrapper>(
        builder:
            (BuildContext context, SubQuestionWrapper value, Widget? child) {
          return StaticTextFieldElement(
              option: subQuestionWrapper.subQuestion.options.first,
              subQuestion: subQuestionWrapper.subQuestion,
              onUpdate: (optionIndex, value) {
                subQuestionWrapper.updateTextFieldValue(optionIndex, value);
              });
        },
      ),
    );
  }
}
