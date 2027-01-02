import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/review_percentages_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/coder/coder_review_rules.dart';

void main() {
  test('a review percentage is a whole number from 0 to 100', () {
    expect(parseReviewPercentage('0'), 0);
    expect(parseReviewPercentage(' 100 '), 100);
    for (final bad in ['', '-1', '101', '2.5', 'ten']) {
      expect(parseReviewPercentage(bad), isNull, reason: bad);
    }
  });

  test('only visit notes have a percentage, 0% by default; only canEdit allows edits', () {
    final data = ReviewPercentagesData.fromJson({
      'clinicians': [
        {'clinicianId': 7, 'name': 'A', 'percentages': {'soc': 25}},
        {'clinicianId': 8, 'name': 'B', 'percentages': {'visitNotes': 10}},
      ],
    });
    expect(data.canEdit, isFalse);
    final a = data.clinicians.first.percentages;
    expect(a.keys, ['visitNotes']);
    expect(a['visitNotes'], 0);
    expect(data.clinicians.last.percentages['visitNotes'], 10);
  });

  test('the coder acts only while the form is theirs', () {
    expect(coderCanAct('SUBMITTED_BY_CLINICIAN'), isTrue);
    expect(coderCanAct('CODER_CORRECTED'), isTrue);
    expect(coderCanAct('UNDER_QA_REVIEW'), isFalse);
    expect(coderCanAct('CODER_SENT_FOR_CORRECTION'), isFalse);
    expect(coderCanAct('completed'), isFalse);
  });

  test('row colour and F2F label follow the server', () {
    expect(queueUrgencyColor(null), isNull);
    expect(queueUrgencyColor('yellow'), isNot(queueUrgencyColor('red')));
    expect(f2fLabel('missing'), 'Missing');
    expect(f2fLabel('not_required'), 'Not required');
    expect(f2fLabel(null), '-');
  });
}
