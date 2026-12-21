import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/upcoming_dashboard_visits.dart';

void main() {
  final today = DateTime(2026, 12, 3);
  const reassessment = UpcomingVisitKind.reassessment;
  const supervisory = UpcomingVisitKind.supervisory;

  ClinicianCalendarVisitData calendar(
    int id,
    String date, {
    int patientId = 100,
    String type = 'PT Re-evaluation',
    bool completed = false,
    bool missed = false,
  }) =>
      ClinicianCalendarVisitData(
        visitId: id,
        patientId: patientId,
        visitTypeName: type,
        visiteDateTimeFrom: '${date}T09:00:00Z',
        isVisitCompleted: completed,
        isVisitMissed: missed,
        primaryDiagnosis: 'Recorded diagnosis',
      );

  SummaryVisit summary(int id, {String? date, int patientId = 100}) =>
      SummaryVisit.fromJson({
        'visitId': id,
        'patientId': patientId,
        'visitType': 'Physical Therapy Re-Assessment',
        'visitDateTimeFrom': date,
        'mrn': 1234,
      });

  test('merges calendar and dashboard visits by ID using the current schedule',
      () {
    final data = UpcomingDashboardVisits([
      calendar(1, '2026-12-06'),
      calendar(2, '2026-12-04', missed: true),
      calendar(3, '2026-12-05', type: 'Supervisory Visit'),
      calendar(4, '2026-12-07'),
    ], today);
    final dashboardRow = summary(1, date: '2026-12-02T09:00:00Z');
    final rows =
        data.rows(reassessment, [dashboardRow, dashboardRow, summary(2)]);

    expect(rows.map((visit) => visit.visitId), [1, 4]);
    expect(rows.first.mrn, '1234');
    expect(data.closestScheduled(reassessment, rows.first),
        DateTime(2026, 12, 6, 9));
    expect(data.diagnosis(rows.last), 'Recorded diagnosis');
    expect(data.rows(supervisory, []).single.visitId, 3);
  });

  test('uses completed history for the same patient and visit kind', () {
    final data = UpcomingDashboardVisits([
      calendar(11, '2026-11-01', completed: true),
      calendar(12, '2026-11-15', completed: true),
      calendar(13, '2026-11-20', completed: true, patientId: 101),
      calendar(14, '2026-11-22', missed: true),
      calendar(15, '2026-11-23', type: 'Supervisory Visit', completed: true),
      calendar(16, '2026-12-05', completed: true),
      calendar(17, '2026-12-06'),
    ], today);
    final undated = summary(18);

    expect(
        data.lastCompleted(reassessment, undated), DateTime(2026, 11, 15, 9));
    expect(data.lastCompleted(supervisory, undated), DateTime(2026, 11, 23, 9));
    expect(
        data.closestScheduled(reassessment, undated), DateTime(2026, 12, 6, 9));
    expect(data.closestScheduled(reassessment, summary(20, patientId: 101)),
        isNull);
  });

  test('lists only the tab\'s own visits; a recert patient lends its details',
      () {
    SummaryVisit recert(int visitId, int patientId) => SummaryVisit.fromJson({
          'visitId': visitId,
          'patientId': patientId,
          'patientName': 'Recert patient $patientId',
          'mrn': patientId + 1000,
          'visitType': 'OASIS RN Re-Cert',
          'visitDateTimeFrom': '2026-12-07T10:00:00Z',
        });
    final patients = [recert(90, 100), recert(91, 101), recert(92, 101)];
    final data = UpcomingDashboardVisits([
      calendar(11, '2026-12-06'),
      calendar(12, '2026-11-23',
          patientId: 101, type: 'Supervisory Visit', completed: true),
    ], today);

    final reassessments = data.patientRows(reassessment, patients);
    expect(reassessments.map((row) => row.patientRecord.patientId), [100]);
    expect(reassessments.first.patientRecord.mrn, '1100');
    expect(reassessments.first.visit?.visitId, 11);

    // No supervisory visit due: the recert patients are not listed.
    expect(data.patientRows(supervisory, patients), isEmpty);
    expect(data.lastCompleted(supervisory, patients[1]),
        DateTime(2026, 11, 23, 9));
  });

  test('counts the patients of each Recerts popup tab for the card', () {
    final data = UpcomingDashboardVisits([
      calendar(1, '2026-12-06'),
      calendar(2, '2026-12-08', patientId: 200),
      calendar(3, '2026-12-05', type: 'Supervisory Visit', patientId: 300),
    ], today);
    final recert = SummaryVisit.fromJson({
      'visitId': 9,
      'patientId': 400,
      'visitType': 'Recertification',
    });
    final counts = recertTabCounts([recert], data);
    expect(counts.recerts, 1);
    expect(counts.reassessments, 2);
    expect(counts.supervisory, 1);
  });

  test('a patient with two supervisory visits due is listed and counted once',
      () {
    final data = UpcomingDashboardVisits([
      calendar(31, '2026-12-07', type: 'Supervisory Visit'),
      calendar(32, '2026-12-05', type: 'Supervisory Visit'),
      calendar(33, '2026-12-06', type: 'Supervisory Visit', patientId: 101),
      // Two reassessments of a patient (PT and OT) both stay.
      calendar(34, '2026-12-05'),
      calendar(35, '2026-12-06', type: 'OT Re-evaluation'),
    ], today);

    final rows = data.patientRows(supervisory, []);
    expect(rows.map((r) => r.visit!.visitId), [32, 33]);
    expect(data.patientRows(reassessment, []).length, 2);
    expect(recertTabCounts([], data).supervisory, 2);
  });

  test('lists only what is due in the next 7 days', () {
    final data = UpcomingDashboardVisits([
      calendar(1, '2026-12-03'),
      calendar(2, '2026-12-09'),
      calendar(3, '2026-12-10'),
      calendar(4, '2026-12-20', patientId: 200),
    ], today);
    expect(data.rows(reassessment, []).map((v) => v.visitId), [1, 2]);
    // A dashboard row past the window is left out too.
    expect(
        data.rows(reassessment, [summary(5, date: '2026-12-12T09:00:00Z', patientId: 300)])
            .map((v) => v.visitId),
        [1, 2]);
    // Closest Scheduled still finds the later one.
    expect(data.closestScheduled(reassessment, summary(6, patientId: 200)),
        DateTime(2026, 12, 20, 9));
  });

  test("a nurse's card counts the team reassessments of their patients", () {
    final own = [calendar(3, '2026-12-05', type: 'Supervisory Visit', patientId: 300)];
    final team = [
      ClinicianCalendarVisitData(
        visitId: 40,
        patientId: 300,
        visitTypeName: 'Physical Therapy Reassessment',
        visiteDateTimeFrom: '2026-12-06T10:00:00Z',
        isVisitCompleted: false,
        isVisitMissed: false,
        teamVisit: true,
        clinicianName: 'Pat Therapist',
        discipline: 'PT',
      ),
      // Already on the own calendar: not doubled.
      calendar(3, '2026-12-05', type: 'Supervisory Visit', patientId: 300),
    ];
    final merged = withTeamVisits(own, team);
    expect(merged.map((v) => v.visitId), [3, 40]);
    expect(withTeamVisits(own, null), own);
    final data = UpcomingDashboardVisits(merged, today);
    expect(recertTabCounts(const [], data).reassessments, 1);
    expect(data.visit(40)?.teamVisit, isTrue);
    expect(data.visit(40)?.clinicianName, 'Pat Therapist');
    expect(data.visit(3)?.teamVisit, isFalse);
  });
}
