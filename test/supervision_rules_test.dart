import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/schedule_visit_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/supervision_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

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

  group('only the pairs a discipline supervises', () {
    final careTeam = [
      _staff(1, 'RN'),
      _staff(3, 'HHA'),
      _staff(5, 'PTA'),
      _staff(6, 'LVN'),
      _staff(7, 'COTA'),
      _staff(9, 'LPN'),
    ];
    List<int> listed(String? supervisor, [List<VisitClinicianData>? t]) =>
        supervisoryClinicians(t ?? careTeam, supervisor: supervisor)
            .map((c) => c.employeeId)
            .toList();

    test('RN: LVN (LPN) and HHA; PT: PTA and HHA; OT: COTA and HHA; ST: HHA', () {
      expect(listed('RN'), [3, 6, 9]);
      expect(listed('PT'), [3, 5]);
      expect(listed('ot'), [3, 7]);
      expect(listed('ST'), [3]);
    });

    test('office staff (no discipline) see every aide and assistant', () {
      expect(listed(null), [3, 5, 6, 7, 9]);
      expect(listed(''), [3, 5, 6, 7, 9]);
    });

    test('a discipline that supervises nobody lists nobody, never the whole team', () {
      expect(listed('LVN'), isEmpty);
      expect(listed('MSW'), isEmpty);
      expect(listed('PT', [_staff(1, 'RN'), _staff(6, 'LVN')]), isEmpty);
    });

    test("a patient with nobody the supervisor supervises is left out", () {
      final teams = <String, List<VisitClinicianData>?>{
        'aide': [_staff(3, 'HHA'), _staff(6, 'LVN')],
        'lvn only': [_staff(1, 'RN'), _staff(6, 'LVN')],
        'loading': null,
      };
      final rows = supervisoryRows(['aide', 'lvn only', 'loading'], (p) => teams[p],
          supervisor: 'PT');
      expect(rows.map((r) => (r.row, r.clinician?.employeeId)).toList(), [
        ('aide', 3),
        ('loading', null),
      ]);
    });
  });

  test("the note icon opens the discipline's own Supervisory Visit form", () {
    NewFormsMenu menu(String d, int? id) => NewFormsMenu(discipline: d, columns: [
          [const NewFormEntry(formId: 35, label: 'Care Coordination Note')],
          [if (id != null) NewFormEntry(formId: id, label: 'Supervisory Visit')],
        ]);
    expect(supervisoryFormIdIn(menu('RN', 76)), 76);
    expect(supervisoryFormIdIn(menu('PT', 77)), 77);
    expect(supervisoryFormIdIn(menu('ST', 79)), 79);
    expect(supervisoryFormIdIn(menu('LVN', null)), isNull);
  });

  group('the note form follows who is supervised (plan 1.4)', () {
    test('LVN 76, PTA 77, COTA 78, an aide the HHA Supervisory Assessment', () {
      expect(supervisoryFormForClinician(_staff(1, 'LVN'), 76), 76);
      expect(supervisoryFormForClinician(_staff(2, 'PTA'), 77), 77);
      expect(supervisoryFormForClinician(_staff(3, 'COTA'), 78), 78);
      expect(supervisoryFormForClinician(_staff(4, 'HHA'), 76), 80);
      expect(supervisoryFormForClinician(_staff(4, 'HHA'), 79), 80);
    });

    test("no clinician yet: the signed-in clinician's own form", () {
      expect(supervisoryFormForClinician(null, 77), 77);
    });

    test('a discipline that supervises nobody gets no note', () {
      expect(supervisoryFormForClinician(_staff(4, 'HHA'), null), isNull);
    });
  });

  group('server due dates (plan 4.2)', () {
    final followUp = SummaryFollowUp.fromJson({
      'patientId': 5,
      'episodeFrom': '2026-11-01T00:00:00.000Z',
      'supervision': [
        {'kind': 'AIDE_SUPERVISION', 'discipline': 'HHA', 'dueAt': '2026-12-20T00:00:00.000Z', 'status': 'OVERDUE', 'last': {'visitId': 1, 'at': '2026-12-06T09:00:00.000Z'}},
        {'kind': 'THERAPY_REASSESSMENT', 'discipline': 'PT', 'dueAt': '2026-12-26T00:00:00.000Z', 'status': 'DUE_SOON', 'last': null},
        {'kind': 'ASSISTANT_SUPERVISION', 'discipline': 'PTA', 'dueAt': '2027-01-10T00:00:00.000Z', 'status': 'OK'},
        {'kind': 'THERAPY_REASSESSMENT', 'discipline': 'OT'},
      ],
    });
    final items = followUp.supervision;

    test('parses the items; one with no due date is dropped', () {
      expect(items.map((d) => d.discipline), ['HHA', 'PT', 'PTA']);
      expect(items.first.lastAt, DateTime(2026, 12, 6));
      expect(items.first.dueAt, DateTime(2026, 12, 20));
      expect(items[1].lastAt, isNull);
      expect(followUp.episodeFrom, DateTime(2026, 11, 1));
      expect(SummaryFollowUp.fromJson({'patientId': 1}).supervision, isEmpty);
    });

    test("a reassessment row takes its discipline's therapy clock; a PTA's visit the PT's", () {
      expect(serverDueFor(items, reassessment: true, discipline: 'PT')?.discipline, 'PT');
      expect(serverDueFor(items, reassessment: true, discipline: 'PTA')?.discipline, 'PT');
      expect(serverDueFor(items, reassessment: true, discipline: 'RN'), isNull);
      expect(serverDueFor(items, reassessment: true)?.discipline, 'PT');
    });

    test('a supervisory row takes its supervised clinician; none known: the soonest', () {
      expect(serverDueFor(items, reassessment: false, discipline: 'PTA')?.dueAt, DateTime(2027, 1, 10));
      expect(serverDueFor(items, reassessment: false, discipline: 'HHA')?.status, 'OVERDUE');
      expect(serverDueFor(items, reassessment: false, discipline: 'LVN'), isNull);
      expect(serverDueFor(items, reassessment: false)?.discipline, 'HHA');
      expect(serverDueFor(const [], reassessment: false), isNull);
    });
  });
}
