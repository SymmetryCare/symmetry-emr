import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/related_parties_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_demographics/related_parties_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Patient Profile → Demographics → Related Parties (read-only).
class EmrRelatedParty extends StatefulWidget {
  final int patientId;

  const EmrRelatedParty({super.key, required this.patientId});

  @override
  State<EmrRelatedParty> createState() => _EmrRelatedPartyState();
}

class _EmrRelatedPartyState extends State<EmrRelatedParty> {
  late final Future<List<EmergencyContactData>> _emergencyFuture;
  late final Future<List<PatientRepresentativeData>> _representativeFuture;

  @override
  void initState() {
    super.initState();
    _emergencyFuture = getPatientEmergencyContact(context: context, ptId: widget.patientId);
    _representativeFuture = getPatientRepresentative(context: context, ptId: widget.patientId);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _section<EmergencyContactData>(
          title: 'Emergency Contact',
          future: _emergencyFuture,
          empty: 'No Emergency Contact found!',
          items: (d) => [
            EmrInfoItem.text('First Name', d.firstName.value),
            EmrInfoItem.text('Last Name', d.lastName.value),
            EmrInfoItem.text('Relationship', d.relationship.relationshipName),
            EmrInfoItem.text('Street', d.street.street),
            EmrInfoItem.text('Suite/Apt#', d.suite.suite),
            EmrInfoItem.text('City', d.city.city),
            EmrInfoItem.text('State', d.state.state),
            EmrInfoItem.text('Zip Code', d.zipcode.zipcode),
            EmrInfoItem.text('Phone Number', d.phoneNumber.value),
            EmrInfoItem.text('Email', d.email.value),
          ],
        ),
        _section<PatientRepresentativeData>(
          title: 'Patient Representative',
          future: _representativeFuture,
          empty: 'No Representative found!',
          items: (d) => [
            EmrInfoItem.text('First Name', d.firstName.value),
            EmrInfoItem.text('Last Name', d.lastName.value),
            EmrInfoItem.text('Relationship', d.relationship.relationshipName),
            EmrInfoItem.text('Role', d.role.roleName),
            EmrInfoItem.text('Type', d.type.typeName),
            EmrInfoItem.text('Street', d.street.street),
            EmrInfoItem.text('Suite/Apt#', d.suite.suite),
            EmrInfoItem.text('City', d.city.city),
            EmrInfoItem.text('State', d.state.state),
            EmrInfoItem.text('Zip Code', d.zipcode.zipcode),
            EmrInfoItem.text('Phone Number', d.phoneNumber.value),
            EmrInfoItem.text('Email', d.email.value),
          ],
        ),
      ],
    );
  }

  Widget _section<T>({
    required String title,
    required Future<List<T>> future,
    required String empty,
    required List<EmrInfoItem> Function(T) items,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: BlueBGHeadConst(
        collapsedHeight: 0,
        HeadText: title,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(25, 20, 25, 0),
          child: FutureBuilder<List<T>>(
            future: future,
            builder: (context, snap) {
              return EmrLoadSwitch(
                loading: snap.connectionState == ConnectionState.waiting,
                skeleton: const EmrPanelShimmer(kind: EmrSkeleton.lines, count: 3, height: 200),
                builder: (context) {
                  final list = snap.data ?? <T>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (list.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Center(child: Text(empty, style: AllNoDataAvailable.customTextStyle(context))),
                        ),
                      for (var i = 0; i < list.length; i++) ...[
                        if (i > 0) const Divider(height: AppSize.s44),
                        if (list.length > 1) EmrInfoSubheading('$title ${i + 1}'),
                        EmrInfoGrid(items: items(list[i])),
                      ],
                      const Divider(height: AppSize.s56),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
