import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_schedule_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patint_schedule_tab/patient_schedule_home.dart';

EpisodeChartDropdownData _ep(int no, String from, String to,
        {bool current = false, String display = ''}) =>
    EpisodeChartDropdownData(
      ptEpisodeId: 100 + no,
      episodeId: no,
      chartId: 1,
      label: 'Ch #1 (server)',
      episodeFrom: '${from}T00:00:00.000Z',
      episodeTo: '${to}T23:59:59.999Z',
      isCurrent: current,
      displayLabel: display,
    );

void main() {
  // Episode 2 starts the day after episode 1 ends.
  final ep1 = _ep(1, '2026-12-19', '2027-02-16');
  final ep2 = _ep(2, '2027-02-17', '2027-04-17');

  group('episodeInEffect', () {
    test('stays on episode 1 until episode 2 starts', () {
      for (final list in [
        [ep1, ep2],
        [ep2, ep1],
      ]) {
        // The recert is done on day 56, so episode 2 is already in the list.
        expect(episodeInEffect(list, today: DateTime(2027, 2, 12)), ep1);
        expect(episodeInEffect(list, today: DateTime(2027, 2, 16)), ep1);
        expect(episodeInEffect(list, today: DateTime(2027, 2, 17)), ep2);
        expect(episodeInEffect(list, today: DateTime(2027, 6, 1)), ep2);
      }
    });

    test('the episode the server marks wins', () {
      final marked = _ep(1, '2026-12-19', '2027-02-16', current: true);
      expect(episodeInEffect([marked, ep2], today: DateTime(2027, 3, 1)),
          marked);
    });

    test('no started episode opens the last one; no episodes is null', () {
      expect(episodeInEffect([ep1], today: DateTime(2026, 12, 1)), ep1);
      expect(episodeInEffect([]), isNull);
    });
  });

  test('the label always has the chart and the episode number', () {
    expect(ep2.pickerLabel, 'Ch #1 Ep #2:02/17/2027-04/17/2027');
    expect(_ep(2, '2027-02-17', '2027-04-17', display: 'From server').pickerLabel,
        'From server');
  });

  testWidgets('Schedule tab dropdown lists episode 1 and episode 2',
      (tester) async {
    EpisodeChartDropdownData? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: EpisodeChartDropdown(
            value: ep1,
            items: [ep1, ep2],
            onChanged: (e) => picked = e,
          ),
        ),
      ),
    ));
    expect(find.text(ep1.pickerLabel), findsOneWidget);
    await tester.tap(find.byType(EpisodeChartDropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ep2.pickerLabel));
    await tester.pumpAndSettle();
    expect(picked, ep2);
    expect(find.text(ep2.pickerLabel), findsOneWidget);
  });
}
