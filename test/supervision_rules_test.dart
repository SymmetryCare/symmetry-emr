import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/supervision_rules.dart';

VisitClinicianData _staff(int id, String abbr) => VisitClinicianData(
      employeeId: id,
      name: 'Person $id',
      imageUrl: '',
      phone: '',
      employeeTypeId: id,
      employeeTypeAbbreviation: abbr,
      employeeTypeColor: '#000000',
    );

void main() {
  final team = [_staff(1, 'RN'), _staff(2, 'PT'), _staff(4, 'MSW'), _staff(8, 'ST')];

  test('with a home health aide only the aide is listed, else the whole team', () {
    expect(supervisoryClinicians([...team, _staff(3, 'hha ')]).map((c) => c.employeeId), [3]);
    expect(supervisoryClinicians(team).map((c) => c.employeeId), [1, 2, 4, 8]);
    expect(supervisoryClinicians(const []), isEmpty);
  });

  test('every aide and assistant is listed, each once', () {
    final mixed = [...team, _staff(3, 'HHA'), _staff(5, 'pta'), _staff(6, 'LVN'), _staff(7, 'COTA'), _staff(3, 'HHA')];
    expect(supervisoryClinicians(mixed).map((c) => c.employeeId), [3, 5, 6, 7]);
  });

  test('each clinician has their own interval: 14 for an aide, else 30', () {
    expect(supervisionIntervalFor(_staff(3, 'HHA')), 14);
    expect(supervisionIntervalFor(_staff(5, 'PTA')), 30);
    expect(supervisionIntervalFor(_staff(6, 'LVN')), 30);
  });

  test('one row per supervised clinician, each with its own Due By', () {
    final teams = <String, List<VisitClinicianData>?>{
      'three': [_staff(1, 'RN'), _staff(3, 'HHA'), _staff(5, 'PTA'), _staff(6, 'LVN')],
      'loading': null,
      'none': const [],
    };
    final rows = supervisoryRows(['three', 'loading', 'none'], (p) => teams[p]);
    expect(rows.map((r) => (r.row, r.clinician?.employeeId)).toList(), [
      ('three', 3),
      ('three', 5),
      ('three', 6),
      ('loading', null),
      ('none', null),
    ]);
    final last = DateTime(2026, 12, 1);
    final due = [
      for (final r in rows.take(3)) followUpDueDate(last, supervisionIntervalFor(r.clinician!), null),
    ];
    expect(due, [DateTime(2026, 12, 15), DateTime(2026, 12, 31), DateTime(2026, 12, 31)]);
  });

  test('due every 14 days with a home health aide, else every 30', () {
    expect(supervisionIntervalDays([...team, _staff(3, 'HHA')]), 14);
    expect(supervisionIntervalDays([...team, _staff(5, 'PTA')]), 30);
    expect(supervisionIntervalDays(const []), 30);
  });

  test('Due By is the last visit + interval, else the scheduled visit', () {
    final last = DateTime(2026, 11, 1);
    final scheduled = DateTime(2026, 12, 20);
    expect(followUpDueDate(last, 14, scheduled), DateTime(2026, 11, 15));
    expect(followUpDueDate(null, 30, scheduled), scheduled);
    expect(followUpDueDate(null, 30, null), isNull);
  });

  test('a row is past due only when Due By is before today', () {
    final today = DateTime(2026, 12, 10, 15, 30);
    expect(isPastDue(DateTime(2026, 12, 9), today), isTrue);
    expect(isPastDue(DateTime(2026, 12, 10), today), isFalse);
    expect(isPastDue(DateTime(2026, 12, 11), today), isFalse);
    expect(isPastDue(null, today), isFalse);
  });

  test('the next visit comes with the clinician it is booked with', () {
    final f = SummaryFollowUp.fromJson({
      'patientId': 7,
      'lastReassessmentAt': '2026-12-03T10:00:00.000Z',
      'nextReassessment': {
        'visitId': 55,
        'at': '2026-12-07T09:30:00.000Z',
        'employeeId': 12,
        'clinicianName': 'Charles Baker',
        'clinicianImgUrl': 'https://x/y.png',
        'employeeTypeAbbreviation': 'PT',
        'employeeTypeColor': '#F28B82',
      },
      'nextSupervisory': null,
    });
    expect(f.nextReassessment!.at, DateTime(2026, 12, 7));
    expect(f.nextReassessment!.clinicianName, 'Charles Baker');
    expect(f.nextReassessment!.employeeTypeAbbreviation, 'PT');
    expect(f.nextSupervisory, isNull);
    expect(SummaryNextVisit.fromJson({'visitId': 1}), isNull);
  });
}
