import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

/// Skilled Nursing Supervisory Visit (form 76), laid out as its Figma: every
/// question uses the card's full width (one-line labels, options on one line)
/// and the Name box sits at the right of the first row, "Supervisory visit
/// for: ( ) LVN ( ) HHA    Name: [Enter Text]".
///
/// The OASIS Supervision sections share [Question140436002] instead, which
/// keeps a separate Name column; this one is only for the standalone note.
///
/// Rows come by position, as in FormDataSupervisoryNote: 0 = Supervisory
/// visit for, 1-10 = Yes/No questions, 11 = follow-up text, 12 = Name.
class Question761146002 extends StatelessWidget {
  final QuestionWrapper questionWrapper;

  const Question761146002({super.key, required this.questionWrapper});

  /// Where the Name box starts and how wide it is, as fractions of the card
  /// (clear of LVN / HHA on the first row).
  static const _nameStart = 0.7;
  static const _nameWidth = 0.28;

  @override
  Widget build(BuildContext context) {
    final rows = questionWrapper.subQuestionWrappers;
    final isMobile = Responsive.isMobile(context);
    final questions = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StaticRadioWidget(subQuestionWrapper: rows[0]),
        if (isMobile) _name(),
        for (var i = 1; i <= 10; i++)
          StaticRadioWidget(subQuestionWrapper: rows[i]),
        StaticTextFieldWidget(subQuestionWrapper: rows[11]),
      ],
    );
    if (isMobile) return questions;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          questions,
          Positioned(
            top: 0,
            left: constraints.maxWidth * _nameStart,
            width: constraints.maxWidth * _nameWidth,
            child: _name(),
          ),
        ],
      ),
    );
  }

  /// "Name:" label next to a wide text box.
  Widget _name() => StaticTextFieldWidget(
        subQuestionWrapper: questionWrapper.subQuestionWrappers[12],
        titleFlex: 1,
        valueFlex: 3,
      );
}
