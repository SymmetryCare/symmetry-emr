import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/question_data_model.dart';

/// Same form the dashboard's Upcoming Supervisory Visits icon opens. The
/// patient chart opens form 76 with the backend's names, "Supervisory Note"
/// and section "Supervision".
Widget _supervisoryNote({
  String formName = 'Skilled Nursing Supervisory Visit',
  String sectionName = 'Skilled Nursing Supervisory Visit',
}) {
  final section = PatientSubForm(
    formID: 76,
    subFormID: 38,
    subFormName: sectionName,
    patientFormID: -1,
    fillStatus: false,
    commentCount: 0,
  );
  return OasisFormMapper(
    appBarString: 'Dashboard',
    form: PatientForm(
      formID: 76,
      formName: formName,
      fillStatus: '',
      subForms: [section],
    ),
    subForm: section,
    patient: ChartPatientReferral(
      patientId: 1,
      firstName: 'John',
      lastName: 'Scott',
      contactNumber: '',
      address: '',
      imageUrl: '',
      gender: null,
      dateOfBirth: DateTime(1997, 8, 3),
      chartNo: 123456,
      episodes: [],
    ),
  );
}

/// Rows tinted red by Submit's required check.
int _redRows(WidgetTester tester) => tester
    .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
    .where((c) =>
        c.decoration is BoxDecoration &&
        (c.decoration as BoxDecoration).color == const Color(0xFFFDECEA))
    .length;

/// The form's own list (the side menu has another one).
Finder _formList() => find
    .ancestor(
      of: find.text('Supervisory visit for:'),
      matching: find.byType(Scrollable),
    )
    .last;

/// A button under the form (the top bar has the same labels).
Finder _inFormList(String text) =>
    find.descendant(of: _formList(), matching: find.text(text));

void main() {
  testWidgets('Supervisory Note opens in the OASIS form screen, local only',
      (tester) async {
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
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => _supervisoryNote(),
              )),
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

    expect(find.text('Supervisory visit for:'), findsOneWidget);
    // Skilled Nursing Supervisory Visit (Figma): LVN and HHA only.
    expect(find.text('LVN'), findsOneWidget);
    expect(find.text('HHA'), findsOneWidget);
    expect(find.text('PTA'), findsNothing);
    expect(find.text('COTA'), findsNothing);
    expect(find.text('This page is not applicable'), findsNothing);
    expect(find.textContaining("Honors patient's rights"), findsOneWidget);
    expect(find.text('NA, no changes to plan'), findsOneWidget);
    // Name is a text box on the right of "Supervisory visit for", on the
    // same line, as in the Figma.
    expect(find.text('Name:'), findsNothing);
    final name = tester.getTopLeft(find.text('Name'));
    expect(name.dx, greaterThan(tester.getTopRight(find.text('HHA')).dx));
    expect(
      name.dy,
      lessThan(tester.getTopLeft(find.text('Present on this visit?')).dy),
    );
    // "Name" is one line, centred on its text box.
    final nameBox = tester.getRect(find.text('Name'));
    final field = tester.getRect(find
        .descendant(
            of: find.ancestor(of: find.text('Name'), matching: find.byType(Row)).first,
            matching: find.byType(TextField))
        .first);
    expect(nameBox.height, lessThan(30));
    // Same 14 px as the other row labels.
    expect(tester.widget<Text>(find.text('Name')).style?.fontSize, 14);
    expect((nameBox.center.dy - field.center.dy).abs(), lessThan(3));
    expect(field.left, greaterThan(nameBox.right));
    // The follow-up question is a text box, not radios.
    expect(
      find.textContaining('Indicate details of any follow up actions'),
      findsOneWidget,
    );
    // One heading, and the Figma's buttons: Save and Close + Submit, at the
    // top and again under the form (no Cancel / Save).
    expect(find.text('Skilled Nursing Supervisory Visit'), findsWidgets);
    expect(find.text('Supervisory Note'), findsNothing);
    // Top bar, above the heading (the bottom pair is built once scrolled to).
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('Save and Close'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Submit').first).dy,
      lessThan(tester
          .getTopLeft(find.text('Skilled Nursing Supervisory Visit').first)
          .dy),
    );
    await tester.scrollUntilVisible(
      _inFormList('Save and Close'),
      200,
      scrollable: _formList(),
    );
    // Under the form.
    expect(find.text('Submit'), findsNWidgets(2));
    expect(find.text('Save and Close'), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('Submit').last).dy,
      greaterThan(tester
          .getTopLeft(
              find.textContaining('Indicate details of any follow up actions'))
          .dy),
    );
    expect(find.text('Cancel'), findsNothing);
    expect(find.text('Save'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Submit').last).dx,
      greaterThan(tester.getTopLeft(find.text('Save and Close').last).dx),
    );
    // No saved record to restart.
    expect(find.text('Restart Visit'), findsNothing);

    // Only "Supervisory visit for" answered: Submit lists every empty
    // required row (not "Something went wrong") and tints those rows red.
    final rows = Provider.of<FormBuilderProvider>(
      tester.element(find.text('Supervisory visit for:')),
      listen: false,
    ).wrapperQuestions.first;
    rows.subQuestionWrappers.first.toggleOption(0);
    await tester.pump();
    expect(_redRows(tester), 0);
    await tester.ensureVisible(find.text('Submit').last);
    await tester.pump();
    await tester.tap(find.text('Submit').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Answer all questions'), findsOneWidget);
    expect(find.textContaining('Something went wrong'), findsNothing);
    expect(find.textContaining('these 11 questions'), findsOneWidget);
    expect(find.text('Submit Form'), findsNothing);
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 500));
    // 10 Yes/No rows + Name; not the answered first row or the follow-up text.
    expect(_redRows(tester), 11);

    // Answering a row clears its red; all answered → confirm → closes
    // without calling the API.
    for (final row in rows.subQuestionWrappers.skip(1)) {
      if (row.subQuestion.title.startsWith('Indicate details')) continue;
      if (row.subQuestion.title == 'Name') {
        row.updateTextFieldValue(0, 'Maria');
      } else {
        row.toggleOption(0);
      }
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(_redRows(tester), 0);
    await tester.tap(find.text('Submit').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Submit Form'), findsOneWidget);
    await tester.tap(find.text('Submit').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Supervisory visit for:'), findsNothing);
    expect(find.text('open'), findsOneWidget);

    // Close the "Form Submitted Successfully." popup.
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(milliseconds: 500));

    // Save and Close leaves the form (nothing to save on a local form).
    await tester.tap(find.text('open'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.scrollUntilVisible(
      _inFormList('Save and Close'),
      200,
      scrollable: _formList(),
    );
    await tester.drag(_formList(), const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Save and Close').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Supervisory visit for:'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('From the patient chart (backend names) it shows the Figma heading',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.toString();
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
        theme: ThemeData(fontFamily: 'Roboto'),
        home: _supervisoryNote(
          formName: 'Supervisory Note',
          sectionName: 'Supervision',
        ),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Supervisory visit for:'), findsOneWidget);
    // Heading + side menu item, no "Supervisory Note" / "Supervision".
    expect(find.text('Skilled Nursing Supervisory Visit'), findsNWidgets(2));
    expect(find.text('Supervisory Note'), findsNothing);
    expect(find.text('Supervision'), findsNothing);
  });

  test("The backend's \"This page is not applicable\" box is recognised", () {
    final box = QuestionDataModel.fromJson({
      'question_type_id': 761146001,
      'type': 'CHECKBOX',
      'question_type': 'COMPREHENSIVE',
      'dynamic_type': true,
      'options': [
        {'label': 'This page is not applicable', 'value': ''}
      ],
    });
    final otherId = QuestionDataModel.fromJson({
      'question_type_id': 123,
      'type': 'CHECKBOX',
      'question_type': 'COMPREHENSIVE',
      'dynamic_type': true,
      'options': [
        {'label': 'This page is not applicable', 'value': ''}
      ],
    });
    final rows = QuestionDataModel.fromJson({
      'question_type_id': 761146002,
      'type': 'STATIC',
      'question_type': 'COMPREHENSIVE',
      'dynamic_type': false,
    });
    expect(isSupervisoryNotApplicableBox(box), isTrue);
    expect(isSupervisoryNotApplicableBox(otherId), isTrue);
    expect(isSupervisoryNotApplicableBox(rows), isFalse);
  });
}
