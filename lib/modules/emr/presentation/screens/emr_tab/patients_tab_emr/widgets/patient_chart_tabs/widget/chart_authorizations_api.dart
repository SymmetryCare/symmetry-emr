import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';

typedef ChartAuthorizationsLoader = Future<ChartAuthorizations> Function(
  BuildContext context, {
  required int patientId,
  required int chartId,
  required int episodeId,
});

/// The patient's authorizations for the Ch/Ep picked on the chart page:
/// `GET /patient-authorization/patient/{patientId}?chartId=&episodeId=`.
Future<ChartAuthorizations> loadChartAuthorizations(
  BuildContext context, {
  required int patientId,
  required int chartId,
  required int episodeId,
}) async {
  final query = chartId > 0 && episodeId > 0 ? '?chartId=$chartId&episodeId=$episodeId' : '';
  final response = await Api(context).get(path: '/patient-authorization/patient/$patientId$query');
  if (response.statusCode != 200) {
    throw StateError('Authorizations failed (${response.statusCode})');
  }
  return ChartAuthorizations.fromApi(response.data, ClinicTime.today());
}
