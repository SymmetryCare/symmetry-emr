import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/presentation/widgets/helper_widgets/dynamic_checkbox_element.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_option_label.dart';

void main() {
  setUp(() {
    FrequencyOptionLabel.lastKnown.clear();
    FrequencyOptionLabel.load = (_, __) async => true;
  });

  Future<void> pump(WidgetTester tester, double width, String label) async {
    tester.view.physicalSize = const Size(1600, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, __) => MaterialApp(
        home: Scaffold(
          body: FormPatientScope(
            patientFormId: 7,
            formId: 73,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: DynamicCheckboxElement(
                  label: label,
                  value: 'Reviewed on the patient calendar',
                  selected: true,
                  index: 1,
                  popupCode: 'x',
                  onTap: (_, __) {},
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder detail() => find.byWidgetPredicate(
      (w) => w is Html && (w.data ?? '').contains('Reviewed on the patient'));

  testWidgets('narrow row: the detail moves down instead of one letter per line',
      (tester) async {
    await pump(tester, 260, 'Edit Frequencies');
    final size = tester.getSize(detail());
    expect(size.width, greaterThan(150));
    expect(find.text('View Calendar'), findsOneWidget);
    // Detail sits under the label, not squeezed beside it.
    final label = tester.getRect(find.byWidgetPredicate(
        (w) => w is Html && w.data == 'Edit Frequencies'));
    expect(tester.getRect(detail()).top, greaterThanOrEqualTo(label.bottom - 1));
  });

  testWidgets('wide row: label, detail and button stay on one line', (tester) async {
    await pump(tester, 1500, 'Edit Frequencies');
    final label = tester.getRect(find.byWidgetPredicate(
        (w) => w is Html && w.data == 'Edit Frequencies'));
    final d = tester.getRect(detail());
    expect(d.left, greaterThan(label.right - 1));
    expect((d.center.dy - label.center.dy).abs(), lessThan(8));
  });

  testWidgets('a patient with no frequency yet: "Add Frequency", same button',
      (tester) async {
    FrequencyOptionLabel.load = (_, __) async => false;
    await pump(tester, 1500, 'Edit Frequencies');
    Finder html(String text) =>
        find.byWidgetPredicate((w) => w is Html && w.data == text);
    expect(html('Add Frequency'), findsOneWidget);
    expect(html('Edit Frequencies'), findsNothing);
    expect(find.text('View Calendar'), findsOneWidget);
  });
}
