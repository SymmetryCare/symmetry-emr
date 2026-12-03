import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

/// "View Old Auth" dialog — lists the patient's previous (inactive)
/// authorizations with a red bar.
class PatientChartViewOldAuthPopup extends StatelessWidget {
  /// TODO(backend): pass the patient's old authorizations from the API
  /// (or load them here by patientId / chartId / episodeId with a loader).
  final List<ChartAuthorization>? oldAuths;

  const PatientChartViewOldAuthPopup({super.key, this.oldAuths});

  @override
  Widget build(BuildContext context) {
    final auths = oldAuths ?? sampleOldAuthorizations;
    // Header ≈ 50, padding ≈ 36, each row ≈ 100; cap so long lists scroll.
    final height =
        (110.0 + (auths.isEmpty ? 1 : auths.length) * 100).clamp(200.0, 520.0);
    return DialogueTemplateNoButtons(
      width: 620,
      height: height,
      title: 'View Old Auth',
      color: ColorManager.bluebottom,
      body: [
        const SizedBox(height: 12),
        if (auths.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Text(
                'No old authorizations',
                style: TextStyle(
                  fontSize: FontSize.s13,
                  color: ColorManager.mediumgrey,
                ),
              ),
            ),
          ),
        for (final a in auths) ...[
          ChartAuthorizationCard(auth: a),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}
