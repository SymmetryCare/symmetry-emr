import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/static_question_renderer.dart';

/// The Physician Order's Verbal / Non-Verbal Order section: received by,
/// received from, date, time and effective date show only once "Verbal
/// Order" is picked. Picking another choice empties them, so a non-verbal
/// order carries no verbal order details.
class VerbalOrderSection extends StatefulWidget {
  const VerbalOrderSection({super.key, required this.questionWrapper});

  final QuestionWrapper questionWrapper;

  @override
  State<VerbalOrderSection> createState() => _VerbalOrderSectionState();
}

class _VerbalOrderSectionState extends State<VerbalOrderSection> {
  List<SubQuestionWrapper> get _rows => widget.questionWrapper.subQuestionWrappers;
  SubQuestionWrapper get _radio => _rows.first;
  late bool _verbal = verbalOrderPicked(_radio);

  @override
  void initState() {
    super.initState();
    _radio.addListener(_picked);
  }

  @override
  void didUpdateWidget(covariant VerbalOrderSection old) {
    super.didUpdateWidget(old);
    if (!identical(old.questionWrapper, widget.questionWrapper)) {
      old.questionWrapper.subQuestionWrappers.first.removeListener(_picked);
      _radio.addListener(_picked);
      _verbal = verbalOrderPicked(_radio);
    }
  }

  @override
  void dispose() {
    _radio.removeListener(_picked);
    super.dispose();
  }

  void _picked() {
    final verbal = verbalOrderPicked(_radio);
    if (verbal == _verbal) return;
    if (!verbal && _radio.isAnswered) _emptyDetails();
    setState(() => _verbal = verbal);
  }

  void _emptyDetails() {
    for (final row in _rows.skip(1)) {
      for (var i = 0; i < row.subQuestion.options.length; i++) {
        if (row.subQuestion.options[i].value.isNotEmpty) row.updateTextFieldValue(i, '');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.questionWrapper.question.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        StaticQuestionRenderer(subQuestionWrapper: _radio, questionId: id),
        if (_verbal)
          for (final row in _rows.skip(1)) StaticQuestionRenderer(subQuestionWrapper: row, questionId: id),
      ],
    );
  }
}
