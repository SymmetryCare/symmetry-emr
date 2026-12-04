import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';

/// One item of the Risk for Rehospitalization / ER Visit checklist.
class RehospitalizationRiskFactor {
  final String key;
  final String label;
  final bool checked;

  const RehospitalizationRiskFactor({
    required this.key,
    required this.label,
    required this.checked,
  });

  RehospitalizationRiskFactor copyWith({bool? checked}) =>
      RehospitalizationRiskFactor(
          key: key, label: label, checked: checked ?? this.checked);
}

/// GET/PATCH /patient-referral/:id/rehospitalization-risk
class RehospitalizationRiskData {
  final List<RehospitalizationRiskFactor> factors;
  final int score;

  /// "High" | "Moderate" | "Low" (or the level stored before the checklist).
  final String risk;

  const RehospitalizationRiskData({
    required this.factors,
    required this.score,
    required this.risk,
  });

  factory RehospitalizationRiskData.fromJson(Map<String, dynamic> json) =>
      RehospitalizationRiskData(
        factors: [
          for (final f in (json['factors'] as List? ?? const []))
            RehospitalizationRiskFactor(
              key: f['key']?.toString() ?? '',
              label: f['label']?.toString() ?? '',
              checked: f['checked'] == true,
            ),
        ],
        score: (json['score'] as num?)?.toInt() ?? 0,
        risk: json['risk']?.toString() ?? '',
      );
}

String _riskPath(int ptId) => '/patient-referral/$ptId/rehospitalization-risk';

/// Throws when the request fails, so the popup can show the error.
Future<RehospitalizationRiskData> getRehospitalizationRisk(
    BuildContext context, int ptId) async {
  final response = await Api(context).get(path: _riskPath(ptId));
  if (response.statusCode == 200 || response.statusCode == 201) {
    return RehospitalizationRiskData.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  }
  throw Exception('Failed to load rehospitalization risk');
}

/// Saves the ticked items; the backend sets the header risk level.
Future<RehospitalizationRiskData> saveRehospitalizationRisk(
    BuildContext context, int ptId, List<String> factors) async {
  final response = await Api(context)
      .patch(path: _riskPath(ptId), data: {'factors': factors});
  if (response.statusCode == 200 || response.statusCode == 201) {
    return RehospitalizationRiskData.fromJson(
        Map<String, dynamic>.from(response.data as Map));
  }
  throw Exception('Failed to save rehospitalization risk');
}
