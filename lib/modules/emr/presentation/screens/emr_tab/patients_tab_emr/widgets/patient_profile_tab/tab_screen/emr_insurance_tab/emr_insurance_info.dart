import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/resources/establishment_resources/establish_theme_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/download_doc_get_api/download_doc_get_api.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/patient_insurance_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_demographics/patient_insurance_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/onboarding/download_doc_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Patient Profile → Insurance → Primary / Secondary (read-only).
///
/// One insurance call returns every policy: the first is the primary, the
/// rest are secondary. Attachments keep their print and download buttons —
/// opening a document is reading, not editing.
class EmrInsuranceInfo extends StatefulWidget {
  final int patientId;
  final bool primary;

  const EmrInsuranceInfo({super.key, required this.patientId, required this.primary});

  @override
  State<EmrInsuranceInfo> createState() => _EmrInsuranceInfoState();
}

class _EmrInsuranceInfoState extends State<EmrInsuranceInfo> {
  late final Future<List<PatientInsuranceInfoData>> _insuranceFuture;
  late final Future<List<PatientInsuranceDocumentData>> _docFuture;
  Future<bool?>? _selfPayFuture;

  @override
  void initState() {
    super.initState();
    _insuranceFuture = getPatientInsuranceinfo(context: context, ptId: widget.patientId);
    _docFuture = getPatientInsuranceDocuments(
      context: context,
      patientId: widget.patientId,
      isPrimary: widget.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PatientInsuranceInfoData>>(
      future: _insuranceFuture,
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
            if (snapshot.hasError) return _message(context, 'Failed to load insurance data.');
            final all = snapshot.data ?? const <PatientInsuranceInfoData>[];
            final policies = widget.primary
                ? all.take(1).toList()
                : (all.length > 1 ? all.sublist(1) : const <PatientInsuranceInfoData>[]);
            if (policies.isEmpty) {
              if (widget.primary && all.isEmpty) return _noInsurance(context);
              return _message(
                context,
                widget.primary ? 'No insurance data available!' : 'No secondary insurance on file.',
              );
            }
            final selfPay = all.isNotEmpty && all.first.isSelfPay;
            return Column(
              children: [
                _section(
                  'Policy Details',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.primary) ...[
                        EmrInfoGrid(items: [EmrInfoItem.yesNo('Self Pay', selfPay)]),
                        const SizedBox(height: 24),
                      ],
                      for (var i = 0; i < policies.length; i++) ...[
                        if (i > 0) const Divider(height: AppSize.s44),
                        if (policies.length > 1) EmrInfoSubheading('Policy ${i + 1}'),
                        EmrInfoGrid(items: _policyItems(policies[i])),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSize.s5),
                _section('Attachments', _attachments()),
              ],
            );
          },
        );
      },
    );
  }

  /// No insurance on file: shows the patient's Self Pay flag, as RIS does
  /// (a patient without insurance is Self Pay unless it says otherwise).
  Widget _noInsurance(BuildContext context) {
    return FutureBuilder<bool?>(
      future: _selfPayFuture ??= getPatientSelfPay(context: context, ptId: widget.patientId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const EmrPanelShimmer(kind: EmrSkeleton.lines, count: 1, height: 80);
        }
        return _section(
          'Policy Details',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EmrInfoGrid(items: [EmrInfoItem.yesNo('Self Pay', snap.data ?? true)]),
              const SizedBox(height: 16),
              Text('No insurance on file.', style: AllNoDataAvailable.customTextStyle(context)),
            ],
          ),
        );
      },
    );
  }

  static String _first(String a, String b) => a.trim().isNotEmpty ? a : b;

  // Same fields and wording as the RIS saved insurance page.
  List<EmrInfoItem> _policyItems(PatientInsuranceInfoData d) => [
        EmrInfoItem.text('Name', _first(d.name.rptiName, d.insuranceProvider.rptiInsuranceProvider)),
        EmrInfoItem.text('Type', _first(d.type.rptiType, d.insurancePlan.rptiInsurancePlan)),
        EmrInfoItem.text('Category', d.category.rptiCategory),
        EmrInfoItem.text('Policy/HIC Number', d.policy.rptiPolicy),
        EmrInfoItem.text('Group Number', d.groupNumber.rptiGroupNumber == 0 ? '' : '${d.groupNumber.rptiGroupNumber}'),
        EmrInfoItem.text('Group Name', d.groupName.rptiGroupName),
        EmrInfoItem.text('Street', d.street.rptiStreet),
        EmrInfoItem.text('Suite/Apt#', d.suite.rptiSuite),
        EmrInfoItem.text('City', d.city.rptiCity),
        EmrInfoItem.text('State', d.state.rptiState),
        EmrInfoItem.text('Zip Code', d.zipcode.rptiZipcode),
        EmrInfoItem.text('Phone Number', d.contact.rptiContact),
        EmrInfoItem.text(widget.primary ? 'Primary Email' : 'Comments',
            widget.primary ? d.email.rptiEmail : d.comments.rptiComments),
        EmrInfoItem.text('Auth Status', d.rptiAuthorization ? 'Not Required' : 'Required'),
        EmrInfoItem.text('Effective From', usDateFromString(d.rptiEffectiveFrom, empty: '')),
        EmrInfoItem.text('Effective To', usDateFromString(d.rptiEffectiveTo, empty: '')),
        EmrInfoItem.text('Eligibility Status', d.rptiVerified ? 'Active Coverage' : 'Inactive Coverage'),
      ];

  Widget _attachments() {
    return FutureBuilder<List<PatientInsuranceDocumentData>>(
      future: _docFuture,
      builder: (context, snap) {
        return EmrLoadSwitch(
          loading: snap.connectionState == ConnectionState.waiting,
          skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 2, height: 160),
          builder: (context) {
            final docs = (snap.data ?? const <PatientInsuranceDocumentData>[])
                .where((d) => d.isPrimary == widget.primary)
                .toList();
            if (snap.hasError || docs.isEmpty) {
              return _message(context, AppStringSMModule.patientInsuranceDocNoData, height: 120);
            }
            return Column(children: [for (final doc in docs) _docRow(doc)]);
          },
        );
      },
    );
  }

  Widget _docRow(PatientInsuranceDocumentData doc) {
    final apiPath = DownloadDocumentRepository.getPatientInsuranceDocumentByFileName();
    const iconColor = Color(0xFF686464);
    return Container(
      height: AppSize.s77,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(width: 0.5, color: ColorManager.lightGrey)),
      ),
      child: Row(
        children: [
          const VerticalDivider(color: Color(0xFF50B5E5), thickness: 4.5),
          const SizedBox(width: AppSize.s20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doc.docName, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: DocDefineTableData.customTextStyle(context)),
                const SizedBox(height: AppSize.s8),
                Text(
                  'Uploaded ${usDate(doc.createdAt)}, ${DateFormat.jm().format(doc.createdAt)} PST by ${doc.updatedBy}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: FontSize.s12,
                    fontStyle: FontStyle.italic,
                    color: ColorManager.mediumgrey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Print',
            onPressed: () => downloadFile(
              context: context,
              fileUrl: doc.docUrl,
              documentName: doc.docName,
              apiPath: apiPath,
            ),
            icon: const Icon(Icons.print_outlined, color: iconColor),
            iconSize: IconSize.I22,
          ),
          const SizedBox(width: AppSize.s10),
          PdfDownloadButton(
            apiPath: apiPath,
            apiUrl: doc.docUrl,
            iconsize: IconSize.I22,
            documentName: doc.docName,
            iconColor: iconColor,
          ),
        ],
      ),
    );
  }

  Widget _section(String title, Widget body) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: BlueBGHeadConst(
        collapsedHeight: 0,
        HeadText: title,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(25, 20, 25, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [body, const Divider(height: AppSize.s56)],
          ),
        ),
      ),
    );
  }

  Widget _message(BuildContext context, String text, {double height = 300}) => SizedBox(
        height: height,
        child: Center(child: Text(text, style: AllNoDataAvailable.customTextStyle(context))),
      );
}
