import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/recert_window.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/upcoming_dashboard_visits.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

/// Client call 22 Dec 2026, section 1 (Recert/DC Decisions): 1.1.1 two-week
/// list, 1.1.2 last-5-days window, 1.1.5 visit-in-window check.
void main() {
  final today = DateTime(2026, 12, 22);

  ClinicianCalendarVisitData visit(
    int id,
    String day, {
    int patientId = 100,
    String type = 'Recertification',
    String? discipline = 'RN',
    bool missed = false,
    bool completed = false,
  }) =>
      ClinicianCalendarVisitData(
        visitId: id,
        patientId: patientId,
        patientName: 'Patient $patientId',
        visitTypeName: type,
        visiteDateTimeFrom: '${day}T09:00:00',
        isVisitMissed: missed,
        isVisitCompleted: completed,
        discipline: discipline,
      );

  SummaryVisit summaryRecert(int id, int patientId) => SummaryVisit.fromJson({
        'visitId': id,
        'patientId': patientId,
        'patientName': 'Summary $patientId',
        'visitType': 'Recertification',
        'visitDateTimeFrom': '2026-12-26T09:00:00',
      });

  group('1.1.2 recert window', () {
    test('is the last 5 days of the episode when the server sends none', () {
      final w = recertWindowFor(episodeEnd: DateTime(2027, 2, 5))!;
      expect(w.from, DateTime(2027, 2, 1));
      expect(w.to, DateTime(2027, 2, 5));
    });

    test("uses the server's window dates when it sends them", () {
      final w = recertWindowFor(
        windowFrom: DateTime(2027, 1, 30),
        windowTo: DateTime(2027, 2, 3),
        episodeEnd: DateTime(2027, 2, 5),
      )!;
      expect(w.from, DateTime(2027, 1, 30));
      expect(w.to, DateTime(2027, 2, 3));
    });

    test('is unknown without an episode end', () {
      expect(recertWindowFor(), isNull);
    });
  });

  group('1.1.1 two-week list', () {
    test('lists the summary rows only: calendar recerts are not added', () {
      final calendar = UpcomingDashboardVisits([
        visit(1, '2027-01-02', patientId: 201), // day 11
        visit(6, '2027-01-01', patientId: 206), // day 10
      ], today);
      final rows = calendar.recertRows([summaryRecert(9, 300)]);
      expect([for (final r in rows) r.visitId], [9]);
    });

    test('a last visit that is a discharge until Recert is chosen is listed', () {
      // Client call 28 Dec 2026: every last visit starts as a discharge.
      final row = SummaryVisit.fromJson({
        'visitId': 12,
        'patientId': 400,
        'patientName': 'Summary 400',
        'visitType': 'Physical Therapy Discharge Visit Note',
        'visitDateTimeFrom': '2026-12-26T09:00:00',
      });
      final calendar = UpcomingDashboardVisits([
        visit(12, '2026-12-26',
            patientId: 400,
            type: 'Physical Therapy Discharge Visit Note',
            discipline: 'PT'),
      ], today);
      expect([for (final r in calendar.recertRows([row])) r.visitId], [12]);
      expect(calendar.discipline(row), 'PT');
      // Only the summary lists it: a discharge on the calendar alone does not.
      expect(calendar.recertRows(const []), isEmpty);
    });

    test('a decided recert whose visit became the Recert OASIS stays out', () {
      // The summary left the patient out (decided); the converted visit is
      // still a recert on the calendar.
      final calendar = UpcomingDashboardVisits(
          [visit(7, '2027-01-01', patientId: 300)], today);
      expect(calendar.recertRows(const []), isEmpty);
    });

    test('lists a patient once', () {
      final calendar = UpcomingDashboardVisits(const [], today);
      final rows = calendar
          .recertRows([summaryRecert(9, 300), summaryRecert(10, 300)]);
      expect([for (final r in rows) r.visitId], [9]);
    });

    test('the card counts the same rows', () {
      final calendar = UpcomingDashboardVisits(
          [visit(1, '2027-01-02', patientId: 201)], today);
      expect(recertTabCounts([summaryRecert(9, 300)], calendar).recerts, 1);
    });

    test('reassessments and supervisory visits are not recerts', () {
      expect(isRecertLabel('Recertification'), isTrue);
      expect(isRecertLabel('RN Recert'), isTrue);
      expect(isRecertLabel('PT Re-Assessment'), isFalse);
      expect(isRecertLabel('Supervisory Visit'), isFalse);
      expect(isRecertLabel('Routine Visit'), isFalse);
    });
  });

  group('1.1.5 visit in the recert window', () {
    final window = (from: DateTime(2027, 2, 1), to: DateTime(2027, 2, 5));

    test('a visit of the discipline inside the window covers it', () {
      final found = visitInRecertWindow(
        [visit(1, '2027-01-31'), visit(2, '2027-02-05', type: 'Routine')],
        window,
        discipline: 'RN',
      );
      expect(found?.visitId, 2);
    });

    test('a visit the day before the window does not (Monday vs Tuesday)', () {
      expect(
          visitInRecertWindow([visit(1, '2027-01-31')], window, discipline: 'RN'),
          isNull);
    });

    test('missed visits and other disciplines do not count', () {
      expect(
        visitInRecertWindow([
          visit(1, '2027-02-02', missed: true),
          visit(2, '2027-02-03', discipline: 'LVN'),
          visit(3, '2027-02-04', discipline: 'PT'),
        ], window, discipline: 'RN'),
        isNull,
      );
    });

    test('any visit counts when the discipline is not known', () {
      expect(
        visitInRecertWindow([visit(1, '2027-02-03', discipline: 'LVN')], window)
            ?.visitId,
        1,
      );
      expect(
        visitInRecertWindow([visit(2, '2027-02-03', discipline: null)], window,
                discipline: 'RN')
            ?.visitId,
        2,
      );
    });
  });

  group('1.1.4 the last visit in the window is the Recert OASIS', () {
    final window = (from: DateTime(2027, 2, 1), to: DateTime(2027, 2, 5));

    test('picks the last of two visits in the window', () {
      final found = visitInRecertWindow(
        [visit(2, '2027-02-04'), visit(1, '2027-02-02')],
        window,
        discipline: 'RN',
      );
      expect(found?.visitId, 2);
    });

    test('a visit already done does not count', () {
      expect(
        visitInRecertWindow([visit(1, '2027-02-02', completed: true)], window,
            discipline: 'RN'),
        isNull,
      );
    });
  });

  group('1.1.2 RN, PT, OT, ST order', () {
    test('assistants count as their discipline, aides never do one', () {
      expect(recertDisciplineGroup('LVN'), 'RN');
      expect(recertDisciplineGroup('pta'), 'PT');
      expect(recertDisciplineGroup('COTA'), 'OT');
      expect(recertDisciplineGroup('SLP'), 'ST');
      expect(recertDisciplineGroup('HHA'), isNull);
      expect(recertDisciplineGroup(null), isNull);
    });

    test('the highest discipline that recerts does the Recert OASIS', () {
      expect(recertLeadDiscipline(['OT', 'PT', 'ST']), 'PT');
      expect(recertLeadDiscipline(['ST', 'LVN']), 'RN');
      expect(recertLeadDiscipline(['OT', 'ST']), 'OT');
      expect(recertLeadDiscipline(['HHA', 'MSW']), isNull);
    });
  });

  group('1.1.5 Recert OASIS already plotted', () {
    final window = (from: DateTime(2027, 2, 1), to: DateTime(2027, 2, 5));

    test("the RN's Recert OASIS means no prompt for the PT", () {
      final rnOasis = visit(5, '2027-02-03', type: 'RN Recert OASIS');
      expect(
        recertOasisPlotted([rnOasis], window, discipline: 'PT')?.visitId,
        5,
      );
      final plan = planRecert([rnOasis], window, discipline: 'PT');
      expect(plan.kind, RecertPlanKind.alreadyPlotted);
      expect(plan.discipline, 'RN');
      expect(plan.date, DateTime(2027, 2, 3));
    });

    test("a PT's Recert OASIS does not stop the RN (RN comes first)", () {
      final ptOasis =
          visit(5, '2027-02-03', type: 'Recertification', discipline: 'PT');
      expect(
          recertOasisPlotted([ptOasis], window, discipline: 'RN'), isNull);
    });

    test('ignores the row\'s own visit, routine visits and missed ones', () {
      expect(
        recertOasisPlotted([
          visit(1, '2027-02-02', type: 'Recertification'), // own row
          visit(2, '2027-02-03', type: 'Routine Visit'),
          visit(3, '2027-02-04', type: 'Recertification', missed: true),
          visit(4, '2027-01-25', type: 'Recertification'), // before window
        ], window, discipline: 'PT', ownVisitId: 1),
        isNull,
      );
    });
  });

  group('1.1.5 / 1.1.6 prompt', () {
    final window = (from: DateTime(2027, 2, 2), to: DateTime(2027, 2, 6));
    final today = DateTime(2027, 1, 20);

    test('a visit the day before the window can be moved in', () {
      final plan = planRecert(
        [visit(1, '2027-02-01', type: 'Routine')],
        window,
        discipline: 'RN',
        today: today,
      );
      expect(plan.kind, RecertPlanKind.nearWindow);
      expect(plan.visit?.visitId, 1);
    });

    test('nothing in or near the window: a Physician Order is needed', () {
      final plan = planRecert([
        visit(1, '2027-01-25'), // 8 days before: not near
        visit(2, '2027-02-04', discipline: 'PT'), // other discipline
        visit(3, '2027-01-30', missed: true),
      ], window, discipline: 'RN', today: today);
      expect(plan.kind, RecertPlanKind.noVisit);
      expect(plan.discipline, 'RN');
    });

    test('a visit before today is not one to move', () {
      expect(
        visitNearRecertWindow([visit(1, '2027-01-30')], window,
            discipline: 'RN', today: DateTime(2027, 1, 31)),
        isNull,
      );
    });

    test('a visit in the window wins over one near it', () {
      final plan = planRecert(
        [visit(1, '2027-02-01'), visit(2, '2027-02-05')],
        window,
        discipline: 'RN',
        today: today,
      );
      expect(plan.kind, RecertPlanKind.inWindow);
      expect(plan.visit?.visitId, 2);
      expect(plan.confirmedByServer, isFalse);
    });
  });

  group("backend's answer (handover task B4)", () {
    final window = (from: DateTime(2027, 2, 2), to: DateTime(2027, 2, 6));

    test('reads recertOasis, wrapped in data or snake_case', () {
      final info = RecertOasisInfo.fromResponse({
        'message': 'ok',
        'recertOasis': {
          'visitId': 77,
          'discipline': 'RN',
          'date': '2027-02-05T09:00:00',
          'converted': true,
        },
      })!;
      expect(info.visitId, 77);
      expect(info.discipline, 'RN');
      expect(info.date, DateTime(2027, 2, 5, 9));
      expect(info.converted, isTrue);
      final snake = RecertOasisInfo.fromResponse({
        'data': {
          'recert_oasis': {'visit_id': '78', 'discipline': 'PT'},
        },
      })!;
      expect(snake.visitId, 78);
      expect(snake.converted, isFalse);
    });

    test('no recertOasis (today\'s backend, or no visit) is null', () {
      expect(RecertOasisInfo.fromResponse({'message': 'Saved'}), isNull);
      expect(RecertOasisInfo.fromResponse({'recertOasis': null}), isNull);
      expect(RecertOasisInfo.fromResponse(null), isNull);
    });

    test('the backend wins over the schedule', () {
      // The schedule shows nothing, but the backend converted a PT visit.
      final byPt = planRecert(const [], window,
          discipline: 'OT',
          server: RecertOasisInfo(discipline: 'PT', date: DateTime(2027, 2, 4)));
      expect(byPt.kind, RecertPlanKind.alreadyPlotted);
      expect(byPt.discipline, 'PT');
      final mine = planRecert(const [], window,
          discipline: 'RN',
          server: const RecertOasisInfo(discipline: 'RN', converted: true));
      expect(mine.kind, RecertPlanKind.inWindow);
      expect(mine.confirmedByServer, isTrue);
    });
  });

  test('the order asks for a visit in the recert window', () {
    expect(
      recertVisitNote(
        patientName: 'Charles Bennett',
        discipline: 'RN',
        window: '02/01/2027 - 02/05/2027',
        skilledNeed: 'Wound care teaching',
      ),
      'Recertification visit needed:\n'
      'Charles Bennett is due for recertification (skilled need: Wound care '
      'teaching). No RN visit is scheduled in the recert window (02/01/2027 - '
      '02/05/2027), the last 5 days of the episode.\n'
      'Requesting 1 additional RN visit in the recert window so the '
      'recertification can be completed.',
    );
    final plain = recertVisitNote(patientName: '', discipline: '', window: 'W');
    expect(plain, contains('The patient is due for recertification. No visit'));
    expect(plain, contains('Requesting 1 additional visit'));
  });

  test('finds the Physician Order form in the Patient Forms menu', () {
    const menu = NewFormsMenu(discipline: 'RN', columns: [
      [NewFormEntry(formId: 23, label: 'SOC')],
      [NewFormEntry(formId: 41, label: 'Physician Order')],
    ]);
    expect(physicianOrderFormIdIn(menu), 41);
    expect(
      physicianOrderFormIdIn(const NewFormsMenu(discipline: 'RN', columns: [
        [NewFormEntry(formId: 23, label: 'SOC')],
      ])),
      isNull,
    );
  });
}
