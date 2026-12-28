// Run with: flutter test --platform chrome
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/all_intake_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/patient_header_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/patients_protocol_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/patients_tabs_container_header.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

const _patient = EMRSelectedPatient(
  patientId: 1, name: 'John Scott', initials: 'JS', avatarBgValue: 0,
  avatarTextValue: 0, mrn: '', episode: '', physician: '', diagnosis: '',
  insurance: '', authorization: '', status: '', chartId: 0, episodeId: 0,
);
const _precautions = 'Oxygen in use: no smoking or open flames within 10 feet, '
    'Fall precautions, Bleeding precautions, Seizure precautions, '
    'Aspiration precautions, Infection control';
const _insurance = 'Blue Cross Blue Shield of California Medicare Advantage '
    'PPO - Group 00123456';

/// Answers every request with an empty list, so nothing leaves the test.
void _mockApi(BuildContext context) {
  Api(context);
  final mock = InterceptorsWrapper(
    onRequest: (request, handler) => handler.resolve(
        Response(requestOptions: request, statusCode: 200, data: [])),
  );
  Api.dio.interceptors.insert(0, mock);
  addTearDown(() => Api.dio.interceptors.remove(mock));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final width in [980.0, 1240.0, 1700.0]) {
    testWidgets('precautions and insurance show in full at $width px',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late PatientDemographicsRequest request;
      await tester.pumpWidget(MaterialApp(
        // The test font is about twice as wide as Fira Sans.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(0.45)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(builder: (context) {
            _mockApi(context);
            request = PatientDemographicsRequest(context, 1);
            return SingleChildScrollView(
              child: PatientConstantHeader(
                patient: _patient,
                demographicsRequest: request,
                headerData: PatientReferralHeaderData(
                  patientId: 1, patientName: 'John Scott', imgUrl: '',
                  mrn: 1234, patientStatus: 'Admitted', careTeam: const ['RN'],
                  primaryPhysician: 'Dr Lee', physicianPhone: '555 0100',
                  primaryDiagnosis: 'I10', insurance: _insurance,
                  specialPrecautions: _precautions, rehospitalizationRisk: '',
                ),
              ),
            );
          }),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final text in [
        'Special Precautions : $_precautions',
        'Insurance : $_insurance',
      ]) {
        final p = tester.renderObject<RenderParagraph>(
            find.text(text, findRichText: true));
        expect(p.didExceedMaxLines, isFalse);
        expect(p.overflow, isNot(TextOverflow.ellipsis));
      }
      // The two columns start level.
      expect(
        tester.getTopLeft(find.text('Primary Physician : ')).dy,
        moreOrLessEquals(
            tester
                .getTopLeft(find.textContaining('Special Precautions',
                    findRichText: true))
                .dy,
            epsilon: 1),
      );
    });
  }

  testWidgets('Back on Protocols returns to the patient', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final nav = EMRNavigationController()
      ..openPatientDetail(_patient)
      ..openProtocol();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: nav,
      child: MaterialApp(
        home: Scaffold(body: Builder(builder: (context) {
          _mockApi(context);
          return const PatientsProtocolScreen(ptId: 1);
        })),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('Back'));
    expect(nav.isViewingProtocol, isFalse);
    expect(nav.isViewingPatientDetail, isTrue);
    await tester.pump(const Duration(seconds: 1));
  });
}
