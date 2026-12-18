import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_radio_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/static_textfield_widget.dart';

import 'supervisory_name_slot.dart';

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

  @override
  Widget build(BuildContext context) {
    final rows = questionWrapper.subQuestionWrappers;
    final isMobile = Responsive.isMobile(context);
    Widget questions({required bool nameBelow}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _required(0, StaticRadioWidget(subQuestionWrapper: rows[0])),
            if (nameBelow)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _name(),
              ),
            for (var i = 1; i <= 10; i++)
              _required(i, StaticRadioWidget(subQuestionWrapper: rows[i])),
            StaticTextFieldWidget(subQuestionWrapper: rows[11]),
          ],
        );
    if (isMobile) return questions(nameBelow: true);
    return LayoutBuilder(builder: (context, constraints) {
      final slot = supervisoryNameSlot(constraints.maxWidth);
      if (slot == null) return questions(nameBelow: true);
      return Stack(
        children: [
          questions(nameBelow: false),
          Positioned(top: 0, left: slot.left, width: slot.width, child: _name()),
        ],
      );
    });
  }

  /// "Name" on one line, vertically centred with its text box. Drawn here
  /// (not by the field) so it never wraps and has no HTML margin; same font
  /// and colour as the other row labels.
  Widget _name() => _required(
        12,
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Name',
              maxLines: 1,
              softWrap: false,
              // Fixed 14 px like the row labels (FormBuilderTextStyle
              // .htmlTextStyle); .sp grows with screen width.
              style: TextStyle(
                fontFamily: 'Fira_Sans',
                fontSize: 14,
                color: Color(0xff686464),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StaticTextFieldWidget(
                subQuestionWrapper: questionWrapper.subQuestionWrappers[12],
                showTitle: false,
              ),
            ),
          ],
        ),
      );

  static const _missingTint = Color(0xFFFDECEA);
  static const _missingLine = Color(0x80E5372B);

  /// Row [index], tinted red while Submit has flagged it as empty. The
  /// wrapper is always there (only its colour changes), so typing in a
  /// row never rebuilds or refocuses it.
  Widget _required(int index, Widget row) => ListenableBuilder(
        listenable: questionWrapper,
        child: row,
        builder: (context, child) {
          final missing = questionWrapper.showRequired &&
              supervisoryRowMissing(questionWrapper.subQuestionWrappers[index]);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.only(left: 6),
            decoration: BoxDecoration(
              color: missing ? _missingTint : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: missing ? _missingLine : Colors.transparent,
              ),
            ),
            child: child,
          );
        },
      );
}
