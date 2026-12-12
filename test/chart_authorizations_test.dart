import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';

Map<String, dynamic> row(int no, String start, String end, {int authorized = 6, int used = 1, int? remaining}) => {
      'authorization_no': no,
      'created_at': '2026-11-17T16:00:00.000Z',
      'updated_at': '2026-12-05T16:00:00.000Z',
      'created_by': {'id': 3, 'name': 'Henry, Rebecca'},
      'effective_start': start,
      'effective_end': end,
      'visits_authorized': authorized,
      'visits_used': used,
      'visits_remaining': remaining ?? authorized - used,
    };

void main() {
  final today = DateTime(2026, 12, 11);

  test('only authorizations in effect with visits left are active', () {
    final auths = ChartAuthorizations.fromApi({
      'active_all': [
        row(4, '2026-11-15', '2027-01-13'),
        row(3, '2026-11-15', '2027-01-13', used: 6), // used up
        row(2, '2025-02-15', '2025-07-05'), // expired (judged for an old episode)
      ],
      'upcoming': [row(5, '2027-01-14', '2027-03-14')],
      'old': [row(1, '2024-06-01', '2024-12-31')],
    }, today);
    expect(auths.active.map((a) => a.number), [4]);
    expect(auths.active.single.isActive, isTrue);
    expect(auths.old.map((a) => a.number), [3, 2, 1]);
    expect(auths.old.every((a) => !a.isActive), isTrue);
  });

  test('active authorizations come oldest first', () {
    final auths = ChartAuthorizations.fromApi({
      'active_all': [
        row(4, '2026-11-26', '2027-01-24'),
        row(3, '2026-11-26', '2027-01-24'),
        row(2, '2026-11-20', '2027-01-24'),
      ],
    }, today);
    expect(auths.active.map((a) => a.number), [2, 3, 4]);
  });

  test('reads dates, counts, added by and last updated', () {
    final a = ChartAuthorization.fromJson(row(4, '2026-11-15', '2027-01-13'))!;
    expect(a.effectiveLabel, 'Effective: 11/15/2026 - 01/13/2027');
    expect([a.authorized, a.used, a.remaining], [6, 1, 5]);
    expect(a.addedLabel, startsWith('Added 11/'));
    expect(a.addedLabel, endsWith('By Henry, Rebecca'));
    expect(a.lastUpdated, matches(RegExp(r'^12/0[45]/2026$')));
  });

  test('the end day counts, the day before the start does not', () {
    final a = ChartAuthorization.fromJson(row(1, '2026-12-11', '2026-12-11'))!;
    expect(a.isCurrentOn(today), isTrue);
    expect(a.isCurrentOn(DateTime(2026, 12, 12)), isFalse);
    expect(a.isCurrentOn(DateTime(2026, 12, 10)), isFalse);
  });

  test('no data or no dates: nothing', () {
    expect(ChartAuthorizations.fromApi(null, today).active, isEmpty);
    expect(ChartAuthorizations.fromApi({'active': null, 'old': []}, today).active, isEmpty);
    expect(ChartAuthorization.fromJson({'authorization_no': 1}), isNull);
  });
}
