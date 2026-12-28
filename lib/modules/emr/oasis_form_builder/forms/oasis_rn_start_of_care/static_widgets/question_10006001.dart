import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart'
    show Responsive;

class Question10006001 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question10006001({super.key, required this.questionWrapper});

  static const _type = 'Type of Assistance';
  static const _activity =
      '<b>Supervision and safety</b> (for example, due to cognitive impairment)';
  static const _assistance = [
    'No assistance needed-patient is independent or does not have needs in this area',
    'Non-agency caregiver(s) currently provide assistance',
    'Non-agency caregiver(s) need training/supportive services to provide assistance',
    'Assistance needed, but non-agency caregiver(s) available',
  ];
  static const _compactTableMinWidth = 480.0;
  static const _standardTableMinWidth = 540.0;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SubQuestionWrapper>.value(
      value: questionWrapper.subQuestionWrappers.first,
      child: Consumer<SubQuestionWrapper>(
        builder: (BuildContext context, subQuestionWrapper, Widget? child) {
          if (!Responsive.isMobile(context)) {
            return _buildRnTable(subQuestionWrapper);
          }
          return Responsive.isMobile(context)
              ? Column(
                  children: [
                    Html(
                      data: '<b>$_type</b> - $_activity',
                      style: FormBuilderTextStyle.htmlTextStyle(false),
                    ),
                    for (var index = 0; index < _assistance.length; index++)
                      buildMobileRow(
                        subQuestionWrapper: subQuestionWrapper,
                        optionIndex: index,
                        title: _assistance[index],
                      ),
                  ],
                )
              : Column(
                  children: [
                    Row(
                      children: [
                        _getTitle('<b>$_type</b>'),
                        for (final heading in _assistance)
                          _getTitle('<b>$heading</b>'),
                      ],
                    ),
                    SizedBox(
                      height: 20.h,
                    ),
                    const Divider(
                      thickness: 0.5,
                    ),
                    Row(
                      children: [
                        _getTitle(_activity),
                        _getRadio(subQuestionWrapper, 0),
                        _getRadio(subQuestionWrapper, 1),
                        _getRadio(subQuestionWrapper, 2),
                        _getRadio(subQuestionWrapper, 3),
                      ],
                    ),
                  ],
                );
        },
      ),
    );
  }

  Widget _buildRnTable(SubQuestionWrapper wrapper) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledWidth = constraints.maxWidth /
            (MediaQuery.textScalerOf(context).scale(14) / 14)
                .clamp(1.0, double.infinity);
        if (scaledWidth < _compactTableMinWidth) {
          return _buildStackedTable(wrapper);
        }

        final compact = scaledWidth < _standardTableMinWidth;
        final cellPadding = compact ? 3.0 : 5.0;
        final divider = BorderSide(
          color: Theme.of(context).dividerColor,
          width: 0.5,
        );
        return Table(
          columnWidths: compact
              // Logical column widths at the compact table's minimum width.
              ? const {
                  0: FlexColumnWidth(93),
                  1: FlexColumnWidth(109),
                  2: FlexColumnWidth(86),
                  3: FlexColumnWidth(101),
                  4: FlexColumnWidth(91),
                }
              : const {
                  0: FlexColumnWidth(0.95),
                  1: FlexColumnWidth(1.1),
                  3: FlexColumnWidth(1.1),
                },
          border: TableBorder(horizontalInside: divider, bottom: divider),
          children: [
            TableRow(
              children: [
                _tableText('<b>$_type</b>', horizontalPadding: cellPadding),
                for (final heading in _assistance)
                  _tableText('<b>$heading</b>', horizontalPadding: cellPadding),
              ],
            ),
            TableRow(
              children: [
                _tableText(_activity, horizontalPadding: cellPadding),
                for (var index = 0; index < _assistance.length; index++)
                  TableCell(
                    verticalAlignment: TableCellVerticalAlignment.middle,
                    child: Padding(
                      padding: EdgeInsets.only(left: cellPadding),
                      child: StaticRadioElement(
                        subQueWrapper: wrapper,
                        optionIndex: index,
                        compact: true,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStackedTable(SubQuestionWrapper wrapper) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tableText('<b>$_type</b>'),
        _tableText(_activity),
        const Divider(thickness: 0.5, height: 1),
        for (var index = 0; index < _assistance.length; index++)
          Row(
            children: [
              StaticRadioElement(
                subQueWrapper: wrapper,
                optionIndex: index,
                compact: true,
              ),
              Expanded(child: _tableText('<b>${_assistance[index]}</b>')),
            ],
          ),
        const Divider(thickness: 0.5, height: 1),
      ],
    );
  }

  Widget _tableText(String text, {double horizontalPadding = 5}) {
    final style = FormBuilderTextStyle.htmlTextStyle(false);
    style['body']!.margin = Margins.zero;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
      child: Html(
        data:
            text.replaceAll('training/supportive', 'training/\u200Bsupportive'),
        style: style,
      ),
    );
  }

  Widget buildMobileRow(
      {required SubQuestionWrapper subQuestionWrapper,
      required int optionIndex,
      required String title}) {
    return Row(
      children: [
        StaticRadioElement(
          subQueWrapper: subQuestionWrapper,
          optionIndex: optionIndex,
          compact: questionWrapper.question.id == 10006001,
        ),
        Expanded(
          child: Html(
            data: title,
            style: FormBuilderTextStyle.htmlTextStyle(false),
          ),
        ),
      ],
    );
  }

  Widget _getRadio(SubQuestionWrapper subQuestionWrapper, optionIndex) {
    return Expanded(
        child: StaticRadioElement(
      subQueWrapper: subQuestionWrapper,
      optionIndex: optionIndex,
    ));
  }

  Widget _getTitle(String title) {
    return Expanded(
      child: Html(
        data: title,
        style: FormBuilderTextStyle.htmlTextStyle(false),
      ),
    );
  }
}
