import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/app/services/text/ssn_mask.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/all_intake_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_demographics/demographic_patient_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Patient Profile → Demographics → Patient Info (read-only).
///
/// Every value comes from the one demographics call; the old screen also
/// fetched six dropdown lists only to draw (disabled) pickers.
class EmrPatientInfo extends StatefulWidget {
  final int patientId;

  const EmrPatientInfo({super.key, required this.patientId});

  @override
  State<EmrPatientInfo> createState() => _EmrPatientInfoState();
}

class _EmrPatientInfoState extends State<EmrPatientInfo> {
  late final Future<DemographicPatientDataModel> _future;

  @override
  void initState() {
    super.initState();
    _future = getDemographichPatientDetail(context: context, patientId: widget.patientId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DemographicPatientDataModel>(
      future: _future,
      builder: (context, snapshot) {
        return EmrLoadSwitch(
          loading: snapshot.connectionState == ConnectionState.waiting,
          skeleton: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
            ]),
          ),
          builder: (context) {
            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 100),
                  child: Text('No data found!', style: AllNoDataAvailable.customTextStyle(context)),
                ),
              );
            }
            final d = snapshot.data!;
            return Column(
              children: [
                _section('Contact Information', [
                  EmrInfoItem.text('First Name', d.firstName.demoFirstName),
                  EmrInfoItem.text('Middle Initial', d.middleInitial.demoMiddleInitial),
                  EmrInfoItem.text('Last Name', d.lastName.demoLastName),
                  EmrInfoItem.text('Suffix', d.suffix.demoSuffix),
                  EmrInfoItem.text('Street', d.street.demoStreet),
                  EmrInfoItem.text('Suite/Apt#', d.suite.demoSuite),
                  EmrInfoItem.text('City', d.city.demoCity),
                  EmrInfoItem.text('State', d.state.demoState),
                  EmrInfoItem.text('Zip Code', d.zipcode.demoZipcode),
                  EmrInfoItem.text('Country', pickedOrEmpty(d.country.name)),
                  EmrInfoItem.text('Residence Type', pickedOrEmpty(d.residenceType.detail)),
                  EmrInfoItem.text('Facility Name', d.facilityName.demoFacilityName),
                  EmrInfoItem.text('Zone', pickedOrEmpty(d.zone.zoneName)),
                  EmrInfoItem.text('Location Notes', d.locationNotes.demoLocationNotes),
                  EmrInfoItem.text('Primary Patient Representative', d.primaryContact.demoPrimaryContact),
                  EmrInfoItem.text('Representative Name', d.primaryContactName.demoPrimaryContactName),
                  EmrInfoItem.text('Primary Phone #', d.primaryPhone.demoPrimaryPhone),
                  EmrInfoItem.text('Primary Email', d.primaryEmail.demoPrimaryEmail),
                  EmrInfoItem.text('CAHPS Contact', d.cahpsContact.demoCahpsContact),
                  EmrInfoItem.text('Secondary Patient Representative', d.secondaryContact.demoSecondaryContact),
                  EmrInfoItem.text('Representative Name', d.secondaryContactName.demoSecondaryContactName),
                  EmrInfoItem.text('Secondary Phone #', d.secondaryPhone.demoSecondaryPhone),
                  EmrInfoItem.text('Secondary Email', d.secondaryEmail.demoSecondaryEmail),
                ]),
                _section('Additional Information', [
                  EmrInfoItem.text('Date of Birth', usDateFromString(d.demoDob, empty: '')),
                  EmrInfoItem.text('Gender', pickedOrEmpty(d.gender.gender)),
                  EmrInfoItem.text('Primary Language', d.spokenLanguage.languageSpoken),
                  EmrInfoItem.text('Social Security', maskedSsn(d.socialSecurity.demoSocialSecurity)),
                  EmrInfoItem.text('Race/Ethnicity', pickedOrEmpty(d.race.race)),
                  EmrInfoItem.text('Marital Status', pickedOrEmpty(d.maritalStatus.maritalStatus)),
                ]),
              ],
            );
          },
        );
      },
    );
  }

  Widget _section(String title, List<EmrInfoItem> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: BlueBGHeadConst(
        collapsedHeight: 0,
        HeadText: title,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(25, 20, 25, 0),
          child: Column(
            children: [
              EmrInfoGrid(items: items),
              const Divider(height: AppSize.s56),
            ],
          ),
        ),
      ),
    );
  }
}
