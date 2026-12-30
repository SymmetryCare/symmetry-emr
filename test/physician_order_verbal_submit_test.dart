import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/verbal_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';

/// Answers the saved order; every request is kept as "METHOD path".
class _FakeServer implements HttpClientAdapter {
  final asked = <String>[];
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? b, Future<void>? c) async {
    asked.add('${o.method} ${o.uri.path}');
    final isSection = o.method == 'GET' && o.uri.path.contains('/subform/');
    return ResponseBody.fromString(
        jsonEncode(isSection ? {'data': FormDataPhysicianOrder.physicianOrder} : {'message': 'Not here'}),
        isSection ? 200 : 404,
        headers: {'content-type': ['application/json']});
  }
}

const _hint = 'Choose Verbal Order or Non-Verbal Order to submit.';

void main() {
  testWidgets('Physician Order: Submit needs Verbal or Non-Verbal picked', (tester) async {
    SharedPreferences.setMockInitialValues({'role': 'Clinical'});
    tester.view.physicalSize = const Size(1440, 2400);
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

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final server = _FakeServer();
    final answers = FormBuilderProvider();
    final section = PatientSubForm(
      formID: 73, subFormID: 900, subFormName: 'Physician Order', patientFormID: 500,
      fillStatus: false, commentCount: 0,
    );
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: answers),
        ChangeNotifierProvider(create: (_) => SideDrawerProvider()),
      ],
      child: MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: Scaffold(
          body: Builder(builder: (context) {
            Api(context);
            Api.dio.httpClientAdapter = server;
            return TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => OasisFormMapper(
                  appBarString: 'Dashboard',
                  form: PatientForm(formID: 73, formName: 'Physician Order', fillStatus: '', subForms: [section]),
                  subForm: section,
                  patient: ChartPatientReferral(
                    patientId: 1, firstName: 'Test', lastName: 'Patient', contactNumber: '', address: '',
                    imageUrl: '', gender: null, dateOfBirth: DateTime(1950), chartNo: 1, episodes: [],
                  ),
                ),
              )),
              child: const Text('open'),
            );
          }),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settle();

    final choice = answers.getQuestionById(physicianOrderVerbalQuestionId)!.subQuestionWrappers.first;
    expect(verbalChoiceMissing(choice), isTrue, reason: 'nothing is picked in advance');
    expect(find.text(_hint), findsNothing);

    Future<void> submit() async {
      await tester.tap(find.text('Submit').first);
      await settle();
    }

    // Nothing filled in: one popup lists both the S-BAR and the choice.
    await submit();
    expect(find.text('Answer all questions'), findsOneWidget);
    expect(find.textContaining('these 2 questions'), findsOneWidget);
    expect(find.textContaining(verbalChoiceTitle), findsWidgets);
    await tester.tap(find.text('OK'));
    await settle();
    expect(find.text(_hint), findsOneWidget);

    // The S-BAR is filled in: the choice alone still blocks it.
    final sbar = answers.getQuestionById(physicianOrderSbarQuestionId)!;
    sbar.subQuestionWrappers.isNotEmpty
        ? sbar.subQuestionWrappers.first.updateTextFieldValue(0, 'Text')
        : sbar.updateTextFieldValue(0, 'Text');
    await submit();
    expect(find.textContaining('this question'), findsOneWidget);
    expect(find.text('Submit Form'), findsNothing);
    await tester.tap(find.text('OK'));
    await settle();

    // Verbal: its details are needed, and the red line is gone.
    choice.setOption(0);
    await tester.pump();
    expect(find.text(_hint), findsNothing);
    await submit();
    expect(find.textContaining('these 4 questions'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await settle();

    // Non-Verbal: nothing more is needed, so Submit asks to confirm.
    choice.setOption(1);
    await submit();
    expect(find.text('Answer all questions'), findsNothing);
    expect(find.text('Submit Form'), findsOneWidget);
    // No status change was sent along the way.
    expect(server.asked.where((r) => r.startsWith('PATCH')), isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
