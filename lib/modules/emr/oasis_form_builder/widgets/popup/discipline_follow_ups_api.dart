// Loads the patient's discipline follow-ups (task list 1.6).

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';

import 'discipline_follow_ups.dart';

/// The patient's follow-ups; empty when they cannot be read.
Future<Map<String, DisciplineFollowUp>> loadDisciplineFollowUps(
    BuildContext context, int patientId) async {
  if (patientId <= 0) return const {};
  try {
    final response = await Api(context)
        .get(path: '/discipline/patient/$patientId/follow-ups');
    if (response.statusCode == 200) return disciplineFollowUpsFrom(response.data);
  } catch (e) {
    debugPrint('Discipline follow-ups not loaded: $e');
  }
  return const {};
}
