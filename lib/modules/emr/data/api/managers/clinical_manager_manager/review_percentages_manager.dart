import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/modules/emr/data/api/repository/clinical_manager_repo/review_percentages_repo.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/review_percentages_data.dart';

/// GET the clinicians with their review percentages. Throws a message the
/// screen can show.
Future<ReviewPercentagesData> getReviewPercentages(BuildContext context) async {
  try {
    final response =
        await Api(context).get(path: ReviewPercentagesRepository.all);
    return ReviewPercentagesData.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  } catch (e) {
    throw friendlyApiError(e);
  }
}

/// PUT one clinician's percentages. Returns null, or why it failed.
Future<String?> saveReviewPercentages(
  BuildContext context, {
  required int clinicianId,
  required Map<String, int> percentages,
}) async {
  try {
    await Api(context).put(
      path: ReviewPercentagesRepository.forClinician(clinicianId),
      data: {'percentages': percentages},
    );
    return null;
  } catch (e) {
    return friendlyApiError(e);
  }
}
