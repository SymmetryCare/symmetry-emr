import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/dashboard_summary_model.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/late_doc_visit_note.dart';

SummaryVisit _visit(String type) => SummaryVisit(
      visitId: 10,
      patientId: 1,
      patientName: 'John Scott',
      mrn: '123456',
      imgUrl: '',
      visitType: type,
      from: DateTime(2026, 12, 4, 9),
      to: DateTime(2026, 12, 4, 10),
      dueAt: DateTime(2026, 12, 5, 9),
    );

void main() {
  test('visit type picks the discipline note', () {
    expect(visitNoteFormFor('Skilled Nursing Visit').$1, 36);
    expect(visitNoteFormFor('Physical Therapy Visit Note').$1, 37);
    expect(visitNoteFormFor('PT Revisit').$1, 37);
    expect(visitNoteFormFor('Occupational Therapy').$1, 38);
    expect(visitNoteFormFor('Speech Therapy').$1, 39);
    expect(visitNoteFormFor('HHA Visit').$1, 34);
    expect(visitNoteFormFor('Medical Social Services').$1, 65);
    // Words that only contain "pt"/"st" are not matched.
    expect(visitNoteFormFor('Revisit').$1, 36);
    expect(visitNoteFormFor('').$1, 36);
  });

  testWidgets('Late Documentation row opens the visit note, local only',
      (tester) async {
    SharedPreferences.setMockInitialValues({'role': 'Clinician'});
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.toString();
      // Test-only: wide fallback font overflows, and google_fonts can't
      // fetch Fira Sans offline.
      if (text.contains('overflowed') || text.contains('google_fonts') ||
          text.contains('GoogleFonts') || text.contains('FiraSans')) {
        return;
      }
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FormBuilderProvider()),
        ChangeNotifierProvider(create: (_) => SideDrawerProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openLateDocumentationNote(context,
                  visit: _visit('Physical Therapy Visit Note')),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('open'), findsNothing);
    expect(find.textContaining('Patient History & Signature'), findsWidgets);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('Restart Visit'), findsNothing);
  });
}
