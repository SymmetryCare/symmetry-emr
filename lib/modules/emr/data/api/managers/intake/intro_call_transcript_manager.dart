import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/intake/initial_contact_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_initial_contact_data/intro_call_transcript_data.dart';

/// The patient's intro call transcript. A 404 means there is none (also what
/// the server answers until the endpoint is live); every other failure is
/// thrown so the popup can say so and offer Try again.
///
/// Never print the response: it is a patient's conversation.
Future<IntroCallTranscriptData> getIntroCallTranscript({
  required BuildContext context,
  required int ptId,
}) async {
  try {
    final response = await Api(context).get(path: InitialContactRepo.getIntroCallTranscript(ptId: ptId));
    return IntroCallTranscriptData.fromJson(response.data);
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) return IntroCallTranscriptData.none;
    rethrow;
  }
}
