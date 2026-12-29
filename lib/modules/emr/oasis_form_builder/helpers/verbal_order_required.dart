import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/enums.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

/// Task 3.2: a verbal order counts as signed, so once it is chosen every one
/// of its fields is needed to Submit: who received it, who gave it, and the
/// date and time.
///
/// - Physician Order: an explicit choice is required. "Verbal Order" also
///   requires the receipt fields. "Non-Verbal Order" needs no receipt fields.
/// - SOC, ROC, Recert and the evaluations ("Verbal Order Received"): once
///   any of it is filled in, unless "Not Received" is ticked.
///
/// Returns the missing choice or a message for each missing receipt field.
List<String> verbalOrderMissing(Iterable<QuestionWrapper> questions) => [
      for (final question in questions) ..._missingIn(question),
    ];

List<String> _missingIn(QuestionWrapper question) {
  final rows = question.subQuestionWrappers;
  final picked = {
    for (final row in rows)
      if (row.subQuestion.type == AnswerType.radio || row.subQuestion.type == AnswerType.checkbox)
        for (final o in row.subQuestion.options)
          if (o.selected) _key(o.label),
  };

  if (question.question.id == physicianOrderVerbalQuestionId) {
    if (picked.contains('non-verbal order')) return const [];
    if (!picked.contains('verbal order')) {
      return const [physicianOrderChoiceRequiredMessage];
    }
    return _empty([
      _row(rows, 'verbal order received by'),
      _row(rows, 'verbal order received from'),
      _row(rows, 'date order received'),
      _row(rows, 'time order received'),
    ]);
  }

  // SOC / evaluations: "Verbal Order Received" with a "Not Received" box.
  final header = _row(rows, 'verbal order received');
  if (header == null) return const [];
  if (header.subQuestion.options.any((o) => o.selected && _key(o.label) == 'not received')) return const [];
  final fields = [
    _row(rows, 'verbal order for plan of care received from'),
    _row(rows, 'date obtained'),
    _row(rows, 'time obtained'),
  ];
  if (!fields.any((r) => r != null && _filled(r))) return const [];
  return _empty(fields);
}

List<String> _empty(List<SubQuestionWrapper?> rows) => [
      for (final r in rows)
        if (r != null && !_filled(r)) 'Verbal Order: ${_plain(r.subQuestion.title).replaceAll(RegExp(r':$'), '')}',
    ];

bool _filled(SubQuestionWrapper row) =>
    row.subQuestion.options.any((o) => o.selected || o.value.trim().isNotEmpty);

SubQuestionWrapper? _row(List<SubQuestionWrapper> rows, String title) {
  for (final r in rows) {
    if (_key(r.subQuestion.title) == title) return r;
  }
  return null;
}

String _plain(String s) => s.replaceAll(RegExp(r'<[^>]*>'), '').trim();

/// "<b>Verbal Order received by:</b>" -> "verbal order received by".
String _key(String s) => _plain(s).toLowerCase().replaceAll(RegExp(r'[:.]+$'), '').trim();
