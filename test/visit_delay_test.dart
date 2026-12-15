import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/visit_delay.dart';

void main() {
  const from = '2026-12-14T09:00:00';
  const to = '2026-12-16T17:00:00';

  test('a day inside the requested dates is not delayed', () {
    expect(isVisitDelayed(from, to, DateTime(2026, 12, 14, 18)), isFalse);
    expect(isVisitDelayed(from, to, DateTime(2026, 12, 16, 23)), isFalse);
  });

  test('a day outside the requested dates is delayed', () {
    expect(isVisitDelayed(from, to, DateTime(2026, 12, 17)), isTrue);
    expect(isVisitDelayed(from, to, DateTime(2026, 12, 13)), isTrue);
  });

  test('only a start date: that one day', () {
    expect(isVisitDelayed(from, null, DateTime(2026, 12, 14)), isFalse);
    expect(isVisitDelayed(from, null, DateTime(2026, 12, 15)), isTrue);
  });

  test('no requested dates: not delayed', () {
    expect(isVisitDelayed(null, null, DateTime(2026, 12, 15)), isFalse);
  });
}
