import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/inirial_contact_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/intro_call_transcript_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_initial_contact_data/initial_contact_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/tab_screen/intro_call_details_button.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/tab_screen/intro_call_details_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Patient Profile → Initial Contact.
///
/// Entered during RIS intake; EMR only shows it (Jackie, Dec 18, 2026: "nothing
/// in the patient profile is changeable"). Ticked items read Yes / No.
class EmrInitialContactTab extends StatefulWidget {
  final int patientId;
  const EmrInitialContactTab({super.key, required this.patientId});

  @override
  State<EmrInitialContactTab> createState() => _EmrInitialContactTabState();
}

class _EmrInitialContactTabState extends State<EmrInitialContactTab> {
  // Cached so a rebuild doesn't refetch.
  late final Future<List<PatientInitialContactData>> _initialContactFuture;

  @override
  void initState() {
    super.initState();
    _initialContactFuture = getInitialContactWithPtid(
      context: context,
      ptId: widget.patientId,
    );
  }

  static String _dcDate(String? raw) {
    if (raw == null || raw.startsWith('0000-00-00')) return '';
    return usDateFromString(raw, empty: '');
  }

  /// The transcript of the RIS intro call. The endpoint is specified in
  /// docs/intro-call-transcript-backend-spec.md; until it is live the server
  /// answers 404 and the popup says there is no transcript.
  void _showIntroCallDetails() {
    showDialog<void>(
      context: context,
      builder: (_) => IntroCallDetailsPopup(
        load: () => getIntroCallTranscript(context: context, ptId: widget.patientId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PatientInitialContactData>>(
      future: _initialContactFuture,
      builder: (context, snapshot) {
        return EmrLoadSwitch(
          loading: snapshot.connectionState == ConnectionState.waiting,
          skeleton: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 30),
            child: Row(children: [
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
            ]),
          ),
          builder: (context) {
            final data = snapshot.data ?? const <PatientInitialContactData>[];
            final d = data.isEmpty ? null : data.first;
            final introDone = d?.introCallComplete ?? false;
            return Padding(
              padding: const EdgeInsets.fromLTRB(30, AppSize.s12, 30, 0),
              child: BlueBGHeadConst(
                collapsedHeight: 0,
                HeadText: 'Call Details',
                body: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 20, 25, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (snapshot.hasError)
                        Text('Something went wrong!', style: AllNoDataAvailable.customTextStyle(context))
                      else ...[
                        IntroCallDetailsButton(
                          introCallComplete: introDone,
                          onPressed: _showIntroCallDetails,
                        ),
                        EmrInfoGrid(items: [
                          EmrInfoItem.yesNo('Intro Call Complete', introDone),
                          EmrInfoItem.yesNo('Demographics Confirmed', d?.demographicsConfirmed ?? false),
                          EmrInfoItem.yesNo('Patient is home', d?.patientIsHome ?? false),
                          EmrInfoItem.text('Potential DC Date', _dcDate(d?.potentialDcDate)),
                          EmrInfoItem.yesNo('Consents Needed', d?.consentsNeeded ?? false),
                          EmrInfoItem.yesNo('Patient representative will be present at SOC',
                              d?.representativePresentSoc ?? false),
                          EmrInfoItem.yesNo('Send consents for signature', d?.sendConsentsForSign ?? false),
                        ]),
                      ],
                      const Divider(height: AppSize.s56),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
