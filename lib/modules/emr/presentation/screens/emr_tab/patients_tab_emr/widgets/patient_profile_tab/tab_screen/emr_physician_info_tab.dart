import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/intake_physician_info_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/refferals_manager/refferals_patient_manager.dart';

import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/sm_physician_info/physician_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';

class EmrPhysicianInfoTab extends StatefulWidget {
  final int patientId;
  const EmrPhysicianInfoTab({super.key, required this.patientId});

  @override
  State<EmrPhysicianInfoTab> createState() => _EmrPhysicianInfoTabState();
}

class _EmrPhysicianInfoTabState extends State<EmrPhysicianInfoTab> {

  // ── Controllers ───────────────────────────────────────────────────────────
  final TextEditingController physicianIdController  = TextEditingController();
  final TextEditingController nameController         = TextEditingController();
  final TextEditingController lastController         = TextEditingController();
  final TextEditingController suffixController       = TextEditingController();
  final TextEditingController streetController       = TextEditingController();
  final TextEditingController suitapiController      = TextEditingController();
  final TextEditingController cityController         = TextEditingController();
  final TextEditingController stateController        = TextEditingController();
  final TextEditingController zipcodeController      = TextEditingController();
  final TextEditingController phonenumberController  = TextEditingController();
  final TextEditingController faxnumController       = TextEditingController();
  final TextEditingController emailController        = TextEditingController();
  final TextEditingController npiController          = TextEditingController();
  final TextEditingController upiController          = TextEditingController();
  final TextEditingController protocalController     = TextEditingController();
  final TextEditingController noteController         = TextEditingController();
  final TextEditingController pecosController        = TextEditingController();
  final TextEditingController pecosStatus            = TextEditingController();
  final TextEditingController verificationController = TextEditingController();
  final TextEditingController trakingController      = TextEditingController();

  // ── State ─────────────────────────────────────────────────────────────────
  String? statustype;
  int     physicianSelectedId = 0;

  Future<List<PhysicianInfoPrefillData>>? _physicianFuture;


  // ── Shared gaps ───────────────────────────────────────────────────────────
  static const _rowGap = SizedBox(height: AppSize.s16);

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _physicianFuture = _loadPhysician();
  }

  // The patient's own primary physician (fk_pt_pcp). The old tab read it
  // from the RIS intake provider, which EMR never fills, so it asked for
  // physician 0 and always showed "No physician data available!".
  Future<List<PhysicianInfoPrefillData>> _loadPhysician() async {
    final patient = await getPatientReffrealsDataUsingId(context: context, patientId: widget.patientId);
    physicianSelectedId = patient.fkPtPcp;
    if (physicianSelectedId == 0 || !mounted) return const [];
    return getPhysicianInfoById(
      context: context,
      patientId: widget.patientId,
      physicianId: physicianSelectedId,
    );
  }

  void _populateControllers(PhysicianInfoPrefillData d) {
    physicianIdController.text = '${d.firstName.phyFirstName} ${d.lastName.phyLastName}';
    if (nameController.text.isEmpty)         nameController.text         = d.firstName.phyFirstName;
    if (lastController.text.isEmpty)         lastController.text         = d.lastName.phyLastName;
    if (suffixController.text.isEmpty)       suffixController.text       = d.suffix.phySuffix ?? '';
    if (streetController.text.isEmpty)       streetController.text       = d.street.phyStreet ?? '';
    if (suitapiController.text.isEmpty)      suitapiController.text      = d.suite.phySuite ?? '';
    if (cityController.text.isEmpty)         cityController.text         = d.city.phyCity ?? '';
    if (stateController.text.isEmpty)        stateController.text        = d.state.phyState ?? '';
    if (zipcodeController.text.isEmpty)      zipcodeController.text      = d.zipcode.phyZipCode ?? '';
    if (phonenumberController.text.isEmpty)  phonenumberController.text  = d.contact.phyContact;
    if (faxnumController.text.isEmpty)       faxnumController.text       = d.fax.phyFax ?? '';
    if (emailController.text.isEmpty)        emailController.text        = d.email.phyEmail;
    if (npiController.text.isEmpty)          npiController.text          = d.phyNPI.phyNPI.toString();
    if (upiController.text.isEmpty)          upiController.text          = d.upi.phyUPI ?? '';
    if (protocalController.text.isEmpty)     protocalController.text     = d.protocols.phyProtocols ?? '';
    if (noteController.text.isEmpty)         noteController.text         = d.notes.phyNotes ?? '';
    if (verificationController.text.isEmpty) verificationController.text = d.verificationDetails.phyVerificationDetails ?? '';
    if (trakingController.text.isEmpty)      trakingController.text      = d.trackingNotes.phyTrackingNotes ?? '';
    if (pecosController.text.isEmpty)        pecosController.text        = d.picoNo.phyPicoNo;
    if (pecosStatus.text.isEmpty)            pecosStatus.text            = d.phyPicoStatus.toString();
    statustype = d.phyVerified == true ? 'Yes' : 'No';
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) => _buildMainContent(widget.patientId);

  Widget _buildMainContent(int currentPatientId) {
    if (_physicianFuture == null) {
      return SizedBox(
        height: 300,
        child: EmrLoadSwitch(loading: true, skeleton: _physicianSkeleton, builder: (_) => const SizedBox.shrink()),
      );
    }
    return FutureBuilder<List<PhysicianInfoPrefillData>>(
      future: _physicianFuture,
      builder: (context, snapshot) {
        return EmrLoadSwitch(
          loading: snapshot.connectionState == ConnectionState.waiting,
          skeleton: _physicianSkeleton,
          builder: (context) {
        if (snapshot.hasError) {
          return SizedBox(
            height: 300,
            child: Center(child: Text('Something went wrong!',style: AllNoDataAvailable.customTextStyle(context),)),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return SizedBox(
            height: 300,
            child: Center(
              child: Text('No physician data available!',
                  style: AllNoDataAvailable.customTextStyle(context)),
            ),
          );
        }
        _populateControllers(snapshot.data![0]);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [_buildPhysicianForm()]),
        );
          },
        );
      },
    );
  }

  // Form-shaped skeleton shown while the physician data loads.
  static const Widget _physicianSkeleton = Row(children: [
    Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
    Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
    Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
  ]);

  // ── Physician Info (read-only, RIS saved style) ──────────────────────────
  // Entered in RIS; EMR only shows it. No database picker, no input boxes.
  Widget _buildPhysicianForm() {
    return BlueBGHeadConst(
      collapsedHeight: 0,
      HeadText: 'Certifying F2F Physician Or Allowed Practitioner',
      body: Padding(
        padding: const EdgeInsets.fromLTRB(25, 20, 25, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EmrInfoGrid(items: [
              EmrInfoItem.text('Name', '${nameController.text} ${lastController.text}'.trim()),
              EmrInfoItem.field('Suffix', suffixController),
              EmrInfoItem.field('Street', streetController),
              EmrInfoItem.field('Suite/Apt#', suitapiController),
              EmrInfoItem.field('City', cityController),
              EmrInfoItem.field('State', stateController),
              EmrInfoItem.field('Zip Code', zipcodeController),
              EmrInfoItem.field('Phone Number', phonenumberController),
              EmrInfoItem.field('Fax Number', faxnumController),
              EmrInfoItem.field('Email', emailController),
              EmrInfoItem.field('NPI Number', npiController),
              EmrInfoItem.field('UPI Number', upiController),
              EmrInfoItem.field('Protocols', protocalController),
              EmrInfoItem.field('Notes', noteController),
            ]),
            _rowGap,
            _rowGap,
            _buildPecosSection(),
          ],
        ),
      ),
    );
  }

  // The backend sends PECOS enrollment as true / false.
  static String _pecosText(String raw) => switch (raw.trim().toLowerCase()) {
        'true' => 'Enrolled',
        'false' => 'Not Enrolled',
        _ => raw,
      };

  // ── PECOS (read-only) ─────────────────────────────────────────────────────
  Widget _buildPecosSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EmrInfoSubheading('PECOS Eligibility Status'),
        EmrInfoGrid(items: [
          EmrInfoItem.yesNo('Physician Verified', statustype == 'Yes'),
          EmrInfoItem.text('PECOS Status', _pecosText(pecosStatus.text)),
          EmrInfoItem.field('Verification Details', verificationController),
          EmrInfoItem.field('Tracking Notes', trakingController),
        ]),
        const Divider(height: AppSize.s56),
      ],
    );
  }
}