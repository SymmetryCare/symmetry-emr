import 'package:flutter/material.dart';

import 'package:symmetry_emr/data/appconfige_data/app_confige_data.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/const_string.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/refferals_manager/refferals_patient_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_model_data/referral_service_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_model_data/sm_patient_refferal_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_profile_tab/emr_profile_info.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Patient Profile → Orders.
///
/// Entered during RIS intake; EMR only shows it, the way RIS shows a section
/// after it is saved. Disciplines and special-order flags read Yes / No.
class EmrOrderTab extends StatefulWidget {
  final int patientId;
  const EmrOrderTab({super.key, required this.patientId});

  @override
  State<EmrOrderTab> createState() => _EmrOrderTabState();
}

class _EmrOrderTabState extends State<EmrOrderTab> {
  // Fetched once; the old tab re-fired the diagnosis call on every rebuild.
  late final Future<List<PatientOrderData>> _orderFuture;
  late final Future<List<PatientDiagnosisWithIdData>> _diagnosisFuture;
  late final Future<List<EmployeeClinicalData>> _disciplinesFuture;
  late final Future<List<PatientMarketerData>> _marketerFuture;
  late final Future<List<ReferralSourcesData>> _referralSourceFuture;
  late final Future<List<SpacialOrderData>> _specialOrderFuture;

  static const _sectionPadding = EdgeInsets.symmetric(horizontal: 35);
  static const _bodyPadding = EdgeInsets.fromLTRB(25, 20, 25, 0);

  @override
  void initState() {
    super.initState();
    _orderFuture = getPatientOrderprifill(context: context, patientId: widget.patientId);
    _diagnosisFuture = getPatientDiagnosisData(context: context, ptId: widget.patientId);
    _disciplinesFuture = getEmployeeClinicalInReffreals(context: context);
    _marketerFuture = getMarketerWithDeptId(
      context: context,
      deptId: FrontendConfigStore.data!.config.salesId,
    );
    _referralSourceFuture = getReferalSourceDD(context: context);
    _specialOrderFuture = getSpecialOrder(context: context);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PatientOrderData>>(
      future: _orderFuture,
      builder: (context, snapshot) {
        return EmrLoadSwitch(
          loading: snapshot.connectionState == ConnectionState.waiting,
          skeleton: const Padding(
            padding: _sectionPadding,
            child: Row(children: [
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
              Expanded(child: EmrPanelShimmer(kind: EmrSkeleton.lines, count: 4, height: 300)),
            ]),
          ),
          builder: (context) {
            if (snapshot.hasError) {
              return SizedBox(
                height: 300,
                child: Center(
                  child: Text('Something went wrong!', style: AllNoDataAvailable.customTextStyle(context)),
                ),
              );
            }
            final orders = snapshot.data ?? const <PatientOrderData>[];
            final order = orders.isEmpty ? null : orders.first;
            return Padding(
              padding: const EdgeInsets.only(top: AppSize.s12),
              child: Column(
                children: [
                  _section('Order Details', _orderDetails(order)),
                  const SizedBox(height: AppSize.s5),
                  _section('Primary Diagnosis', _diagnoses()),
                  const SizedBox(height: AppSize.s5),
                  _section('Special Orders', _specialOrders(order)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _section(String title, Widget body) {
    return Padding(
      padding: _sectionPadding,
      child: BlueBGHeadConst(
        collapsedHeight: 0,
        HeadText: title,
        body: Padding(
          padding: _bodyPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [body, const Divider(height: AppSize.s56)],
          ),
        ),
      ),
    );
  }

  // ── Order Details ─────────────────────────────────────────────────────────
  Widget _orderDetails(PatientOrderData? order) {
    return FutureBuilder<List<Object>>(
      future: Future.wait<Object>([_marketerFuture, _referralSourceFuture]),
      builder: (context, snap) {
        String? marketer;
        String? source;
        if (snap.hasData && order != null) {
          for (final m in snap.data![0] as List<PatientMarketerData>) {
            if (m.employeeId == order.marketerId) marketer = m.firstName;
          }
          for (final s in snap.data![1] as List<ReferralSourcesData>) {
            if (s.refsouid == order.referralSourceId) source = s.sourcename;
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EmrInfoGrid(items: [
              EmrInfoItem.text('Date Received', usDateFromString(order?.dateReceived, empty: '')),
              EmrInfoItem.text('Order Date', usDateFromString(order?.orderDate, empty: '')),
              EmrInfoItem.yesNo('Orders Signed and Date', order?.ordersSignedDate ?? false),
              EmrInfoItem.text('Marketer', marketer),
              EmrInfoItem.text('Referral Source', source),
              EmrInfoItem.text('Case Manager', order?.caseManager.caseManager),
              EmrInfoItem.text('Tracking Notes', order?.trackingNotes.trackingNotes),
            ]),
            const SizedBox(height: 28),
            const EmrInfoSubheading('Disciplines'),
            _disciplines(order),
          ],
        );
      },
    );
  }

  Widget _disciplines(PatientOrderData? order) {
    return FutureBuilder<List<EmployeeClinicalData>>(
      future: _disciplinesFuture,
      builder: (context, snap) {
        return EmrLoadSwitch(
          loading: snap.connectionState == ConnectionState.waiting,
          skeleton: const EmrPanelShimmer(kind: EmrSkeleton.paragraph, count: 3, height: 90),
          builder: (context) {
            // One row per discipline type; several employee types can share a title.
            final titleToIds = <String, Set<int>>{};
            for (final item in snap.data ?? const <EmployeeClinicalData>[]) {
              final title = item.empType.trim();
              if (title.isNotEmpty) titleToIds.putIfAbsent(title, () => <int>{}).add(item.emptypeId);
            }
            if (titleToIds.isEmpty) return _none(context, 'No disciplines found!');
            final ordered = order?.ptDisciplines ?? const <int>[];
            return EmrInfoGrid(items: [
              for (final e in titleToIds.entries)
                EmrInfoItem.yesNo(e.key, e.value.any(ordered.contains)),
            ]);
          },
        );
      },
    );
  }

  // ── Primary Diagnosis ─────────────────────────────────────────────────────
  Widget _diagnoses() {
    return FutureBuilder<List<PatientDiagnosisWithIdData>>(
      future: _diagnosisFuture,
      builder: (context, snap) {
        return EmrLoadSwitch(
          loading: snap.connectionState == ConnectionState.waiting,
          skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 2, height: 160),
          builder: (context) {
            final list = snap.data ?? const <PatientDiagnosisWithIdData>[];
            if (list.isEmpty) return _none(context, AppStringSMModule.patientDiagnosisNoData);
            return Column(
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) Divider(color: ColorManager.containerBorderGrey, height: 32),
                  _diagnosisRow(list[i]),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _diagnosisRow(PatientDiagnosisWithIdData d) {
    // Red = not PDGM-acceptable, green = acceptable (colour from RIS).
    final Color? flag = switch (d.colorId) {
      0 => ColorManager.red,
      1 => ColorManager.greenDark,
      _ => null,
    };
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 4, color: flag ?? Colors.transparent),
          const SizedBox(width: 16),
          Expanded(
            child: EmrInfoGrid(items: [
              EmrInfoItem.text('Possible Diagnosis', d.dgnName),
              EmrInfoItem.text('ICD Code', d.dgnCode),
              EmrInfoItem.yesNo('PDGM - Acceptable', d.pdgm),
            ]),
          ),
        ],
      ),
    );
  }

  // ── Special Orders ────────────────────────────────────────────────────────
  Widget _specialOrders(PatientOrderData? order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const EmrInfoSubheading('Flags'),
        FutureBuilder<List<SpacialOrderData>>(
          future: _specialOrderFuture,
          builder: (context, snap) {
            return EmrLoadSwitch(
              loading: snap.connectionState == ConnectionState.waiting,
              skeleton: const EmrPanelShimmer(kind: EmrSkeleton.paragraph, count: 3, height: 80),
              builder: (context) {
                if (snap.hasError) return _none(context, 'Failed to load special orders.');
                final list = snap.data ?? const <SpacialOrderData>[];
                if (list.isEmpty) return _none(context, 'No special orders found!');
                final selected = order?.specialOrderIds ?? const <int>[];
                return EmrInfoGrid(items: [
                  for (final o in list) EmrInfoItem.yesNo(o.spcialordername, selected.contains(o.spcialorderid)),
                ]);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _none(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text(text, style: AllNoDataAvailable.customTextStyle(context))),
      );
}
