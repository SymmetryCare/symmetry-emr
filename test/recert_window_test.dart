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
    test('adds calendar recerts due in days 8-14 after the summary rows', () {
      final calendar = UpcomingDashboardVisits([
        visit(1, '2027-01-02', patientId: 201), // day 11: listed
        visit(2, '2027-01-05', patientId: 202), // day 14: past the list
        visit(3, '2026-12-30', patientId: 203, missed: true), // missed
        visit(4, '2026-12-28', patientId: 204, completed: true), // done
        visit(6, '2027-01-01', patientId: 206), // day 10: listed, sorted first
      ], today);
      final rows = calendar.recertRows([summaryRecert(9, 300)]);
      expect([for (final r in rows) r.visitId], [9, 6, 1]);
    });

    test('days 1-7 are the summary\'s: a recert it left out (decided) stays out',
        () {
      final calendar = UpcomingDashboardVisits([
        visit(5, '2026-12-25', patientId: 205), // day 3, not in the summary
        visit(7, '2026-12-28', patientId: 207), // day 6, not in the summary
        visit(8, '2026-12-29', patientId: 208), // day 7: first calendar day
      ], today);
      final rows = calendar.recertRows([summaryRecert(9, 300)]);
      expect([for (final r in rows) r.visitId], [9, 8]);
    });

    test('lists a patient once, preferring the summary row', () {
      final calendar = UpcomingDashboardVisits([
        visit(9, '2026-12-26', patientId: 300), // same visit as the summary
        visit(10, '2027-01-01', patientId: 300), // another recert, same patient
      ], today);
      final rows = calendar.recertRows([summaryRecert(9, 300)]);
      expect([for (final r in rows) r.visitId], [9]);
    });

    test('the card counts the same rows', () {
      final calendar = UpcomingDashboardVisits(
          [visit(1, '2027-01-02', patientId: 201)], today);
      expect(recertTabCounts([summaryRecert(9, 300)], calendar).recerts, 2);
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
