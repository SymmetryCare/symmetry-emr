import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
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
    final followUp = StaticTextFieldWidget(
      subQuestionWrapper: rows[11],
      showTitle: false,
    );
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final slot = supervisoryNameSlot(width);

      Widget questionRow(Widget label, Widget control) {
        if (width < 620) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label, control],
          );
        }
        return Row(
          children: [
            SizedBox(width: width * supervisoryLabelFraction, child: label),
            Expanded(child: control),
          ],
        );
      }

      Widget radioRow(int index) {
        final group = rows[index];
        final radio = StaticRadioWidget(subQuestionWrapper: group);
        return _required(
          index,
          questionRow(
            radio.getTitleWidget(context, group.subQuestion),
            _radioOptions(group),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          if (slot == null) ...[
            radioRow(0),
            SizedBox(width: 402, child: _name()),
          ] else
            Row(
              children: [
                SizedBox(width: slot.left, child: radioRow(0)),
                SizedBox(width: slot.width, child: _name()),
              ],
            ),
          const SizedBox(height: 2),
          for (var i = 1; i <= 10; i++) radioRow(i),
          Padding(
            padding: const EdgeInsets.only(left: 7),
            child: questionRow(
              followUp.getTitleWidget(context, rows[11].subQuestion),
              Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(width: 346, child: followUp),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _radioOptions(SubQuestionWrapper group) {
    return ChangeNotifierProvider.value(
      value: group,
      child: Consumer<SubQuestionWrapper>(
        builder: (context, group, _) {
          final options = group.subQuestion.options;
          return Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in options)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: option == options.first ? 96 : 0,
                  ),
                  child: StaticRadioElement(
                    subQueWrapper: group,
                    optionIndex: option.index,
                    compact: true,
                    tightLabel: true,
                  ),
                ),
            ],
          );
        },
      ),
    );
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
