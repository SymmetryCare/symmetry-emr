import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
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
        if (que.question.id == 360604001 || que.question.id == 390649001) {
          return _buildVisitNoteVitals(subQuestionWrappers);
        }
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

  Widget _buildVisitNoteVitals(List<SubQuestionWrapper> groups) {
    final isSpeechTherapy = queWrapper.question.id == 390649001;
    final readingWidth = isSpeechTherapy ? 148.0 : _shortField;
    final temperatureTitleStyle = FormBuilderTextStyle.htmlTextStyle(false);
    temperatureTitleStyle['body']!.margin = Margins.zero;
    Widget caption(String text, {bool bold = false}) => Text(
          text,
          style: bold
              ? FormBuilderTextStyle.normal10style
                  .copyWith(fontWeight: FontWeight.w600)
              : FormBuilderTextStyle.normal10style,
        );

    Widget reading(int index, String unit) => Row(
          spacing: 8,
          children: [
            _capped(readingWidth, _getTextField(groups[index])),
            caption(unit),
          ],
        );

    final heartRate = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        caption('Heart Rate:', bold: true),
        reading(6, 'beats / minute')
      ],
    );
    final heartOptions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        _visitNoteRadioGroup(
          groups[8],
          labelAbove: !isSpeechTherapy,
          labelWidth: isSpeechTherapy ? 128 : null,
        ),
        _visitNoteRadioGroup(
          groups[7],
          labelAbove: !isSpeechTherapy,
          labelWidth: isSpeechTherapy ? 128 : null,
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (isSpeechTherapy)
            Html(
              data: groups[0].subQuestion.title,
              style: temperatureTitleStyle,
            )
          else
            TitleDescription(title: groups[0].subQuestion.title),
          reading(0, 'F - Degrees Fahrenheit'),
          _dropdownRow(
            groups[1],
            label: 'Temperature Method:',
            labelWidth: isSpeechTherapy ? 146 : 148,
            fieldWidth: isSpeechTherapy ? 324 : 306,
            inset: 0,
          ),
          const SizedBox(height: 2),
          caption('Blood Pressure - Systolic / Diastolic:', bold: true),
          Row(
            spacing: 8,
            children: [
              _capped(readingWidth, _getTextField(groups[2])),
              caption('/'),
              _capped(readingWidth, _getTextField(groups[3])),
              caption('mmHg'),
            ],
          ),
          _dropdownRow(
            groups[4],
            label: isSpeechTherapy ? groups[4].subQuestion.title : null,
            labelWidth: isSpeechTherapy ? 68 : 64,
            fieldWidth: isSpeechTherapy ? 324 : 306,
            inset: 0,
          ),
          _visitNoteRadioGroup(
            groups[5],
            label: 'BP Location:',
            labelWidth: isSpeechTherapy ? 212 : null,
          ),
          const SizedBox(height: 2),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < (isSpeechTherapy ? 590 : 500)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [heartRate, heartOptions],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: isSpeechTherapy ? 3 : 5, child: heartRate),
                  Expanded(flex: isSpeechTherapy ? 5 : 4, child: heartOptions),
                ],
              );
            },
          ),
          const SizedBox(height: 2),
          caption('Respiratory Rate:', bold: true),
          reading(9, 'Breaths/Minute'),
          _visitNoteRadioGroup(
            groups[10],
            labelWidth: isSpeechTherapy ? 208 : null,
          ),
          const SizedBox(height: 2),
          caption('Pulse Oximetry:', bold: true),
          reading(11, '%'),
          _visitNoteRadioGroup(
            groups[12],
            labelWidth: isSpeechTherapy ? 142 : null,
          ),
          _controlRow(
            caption('Additional Readings / Details:'),
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: isSpeechTherapy ? 410 : 306,
                child: isSpeechTherapy
                    ? StaticTextFieldWidget(subQuestionWrapper: groups[13])
                    : _getTextField(groups[13]),
              ),
            ),
            labelWidth: 208,
          ),
        ],
      ),
    );
  }

  Widget _visitNoteRadioGroup(
    SubQuestionWrapper wrapper, {
    String? label,
    bool labelAbove = false,
    double? labelWidth,
  }) {
    final radio = StaticRadioWidget(subQuestionWrapper: wrapper);
    return ChangeNotifierProvider.value(
      value: wrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, group, _) {
          final title = label == null
              ? radio.getTitleWidget(context, group.subQuestion)
              : Text(label, style: FormBuilderTextStyle.normal10style);
          final choices = Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!labelAbove && labelWidth == null) title,
              for (final option in group.subQuestion.options)
                StaticRadioElement(
                  subQueWrapper: group,
                  optionIndex: option.index,
                  compact: true,
                  tightLabel: true,
                ),
            ],
          );
          if (labelWidth != null) {
            return _controlRow(title, choices, labelWidth: labelWidth);
          }
          return labelAbove
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, choices],
                )
              : choices;
        },
      ),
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

  Widget _dropdownRow(
    SubQuestionWrapper wrapper, {
    String? label,
    double labelWidth = 164,
    double fieldWidth = _dropdownWidth,
    double inset = 8,
  }) {
    final dropdown = StaticDropdownWidget(subQuestionWrapper: wrapper);
    return ChangeNotifierProvider.value(
      value: wrapper,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, options, _) => _controlRow(
          label == null
              ? dropdown.getTitleWidget(context, options.subQuestion)
              : Padding(
                  padding: EdgeInsets.only(left: inset),
                  child: Text(label, style: FormBuilderTextStyle.normal10style),
                ),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: fieldWidth),
              child: dropdown.getOptionsWidgets(context, options).single,
            ),
          ),
          labelWidth: labelWidth,
        ),
      ),
    );
  }

  Widget _plainLabel(String label) => Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text(label, style: FormBuilderTextStyle.normal10style),
      );

  Widget _controlRow(Widget label, Widget control, {double labelWidth = 164}) {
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
            SizedBox(width: labelWidth, child: label),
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
