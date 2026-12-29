import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/physician_order/form_data_physician_order.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_builder.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/form_builder_provider.dart';

void main() {
  testWidgets(
      'Physician Order blocks blank Submit and reopens a saved blank draft',
      (tester) async {
    SharedPreferences.setMockInitialValues({'role': 'Clinician'});
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(() => GoogleFonts.config.allowRuntimeFetching = true);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final questions =
        (FormDataPhysicianOrder.physicianOrder['questions'] as List)
            .cast<Map<String, dynamic>>();
    final orderQuestion = questions.singleWhere(
      (question) =>
          question['question_type_id'] == physicianOrderVerbalQuestionId,
    );
    final requests = <String>[];
    List<dynamic>? savedQuestions;
    final mock = InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request.method);
      if (request.method == 'POST') {
        savedQuestions = request.data['data']['questions'] as List<dynamic>;
      }
      handler.resolve(Response(
        requestOptions: request,
        statusCode: request.method == 'POST' ? 201 : 200,
        data: {
          'data': {
            'questions': savedQuestions ?? [orderQuestion],
          },
        },
      ));
    });

    Widget orderForm() => ChangeNotifierProvider(
          create: (_) => FormBuilderProvider(),
          child: MaterialApp(
            home: Builder(builder: (context) {
              Api(context);
              if (!Api.dio.interceptors.contains(mock)) {
                Api.dio.interceptors.add(mock);
              }
              return OasisFormBuilder(
                formId: 73,
                subFormId: 1,
                patientFormID: 123,
                userRole: 'Clinician',
                formStatus: 'DRAFT',
              );
            }),
          ),
        );
    await tester.pumpWidget(orderForm());
    addTearDown(() => Api.dio.interceptors.remove(mock));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit').first);
    await tester.pumpAndSettle();
    expect(find.text(physicianOrderChoiceRequiredMessage), findsOneWidget);
    expect(requests, ['GET']);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save').first);
    await tester.pumpAndSettle();
    expect(requests, ['GET', 'POST']);
    expect(find.text(physicianOrderChoiceRequiredMessage), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(orderForm());
    await tester.pumpAndSettle();
    expect(requests, ['GET', 'POST', 'GET']);
    final radios = tester
        .widgetList<Radio>(find.byWidgetPredicate((widget) => widget is Radio))
        .toList();
    expect(radios, hasLength(2));
    expect(radios.map((radio) => radio.groupValue), everyElement(isNull));
    await tester.tap(find.text('Submit').first);
    await tester.pumpAndSettle();
    expect(find.text(physicianOrderChoiceRequiredMessage), findsOneWidget);
    expect(requests, ['GET', 'POST', 'GET']);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final nonVerbalRadio = find.byWidgetPredicate(
      (widget) => widget is Radio && widget.value == '<b>Non-Verbal Order</b>',
    );
    await tester.ensureVisible(nonVerbalRadio);
    await tester.tap(nonVerbalRadio);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit').first);
    await tester.pumpAndSettle();
    expect(find.text('Submit Form'), findsOneWidget);
    expect(find.text(physicianOrderChoiceRequiredMessage), findsNothing);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
