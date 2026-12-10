import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/recert_reassessment_popup.dart';

void main() {
  testWidgets('Discharge popup reads as scheduling a future discharge',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // The test font is wider than Fira Sans; overflow here is not what this
    // test checks.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.toString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DischargePopup(patientId: 1)),
    ));

    expect(find.text('Schedule Discharge'), findsOneWidget);
    expect(find.text('The patient will be discharged on the date you select.'),
        findsOneWidget);
    expect(find.text('Select Discharge Date'), findsOneWidget);
    expect(find.text('Mark As Discharge'), findsNothing);
    expect(find.text('Are you sure you want to discharge?'), findsNothing);
  });
}
