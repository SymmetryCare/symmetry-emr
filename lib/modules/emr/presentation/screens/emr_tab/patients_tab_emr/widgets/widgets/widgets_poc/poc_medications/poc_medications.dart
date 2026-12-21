import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/open_visit_form.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_medications/medication_profile_pdf.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_allergies/poc_allergies_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/discontinued_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_tablet_popup.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// Where a medication stands in this plan of care (the coloured side bar).
enum MedicationTag { none, new_, existing, changed }

class MedicationItem {
  final String name;
  final String dose;
  final String frequency;
  final String route;
  final String specialInstructions;
  final MedicationTag tag;
  final bool isHighRisk;
  final bool isPrn;

  /// The medication it shows (its popup's details and actions).
  final PocMedicationData? data;

  bool get isOnHold => data?.status == 'on_hold';

  const MedicationItem({
    required this.name,
    required this.dose,
    required this.frequency,
    required this.route,
    required this.specialInstructions,
    this.tag = MedicationTag.none,
    this.isHighRisk = false,
    this.isPrn = false,
    this.data,
  });
}

/// Opens a medication's popup from the table (set by PocMedications).
class _MedicationOpener extends InheritedWidget {
  const _MedicationOpener({required this.open, required super.child});

  final Future<void> Function(BuildContext context, PocMedicationData med) open;

  static _MedicationOpener? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MedicationOpener>();

  @override
  bool updateShouldNotify(_MedicationOpener oldWidget) => oldWidget.open != open;
}

String _tagLabel(MedicationTag t) => switch (t) {
      MedicationTag.new_ => 'New',
      MedicationTag.existing => 'Existing',
      MedicationTag.changed => 'Changed',
      MedicationTag.none => '',
    };

/// The patient's name from the EMR navigation state ('' when there is none).
String _patientName(BuildContext context) {
  try {
    final nav = context.read<EMRNavigationController>();
    return nav.pocPatientName.isNotEmpty
        ? nav.pocPatientName
        : (nav.selectedPatient?.name ?? '');
  } catch (_) {
    return '';
  }
}

MedicationProfileReport _report(BuildContext context, _MedicationsBundle b,
        List<MedicationItem> medications) =>
    MedicationProfileReport(
      patientName: _patientName(context),
      updatedAt: b.meds.updatedAt.isEmpty ? '' : pocDateTime(b.meds.updatedAt),
      allergies: [for (final a in b.allergies) a.text],
      medications: [
        for (final m in medications)
          MedicationProfileRow(
            status: _tagLabel(m.tag),
            name: m.name,
            dose: m.dose,
            frequency: m.frequency,
            route: m.route,
            specialInstructions: m.specialInstructions,
            isPrn: m.isPrn,
            isHighRisk: m.isHighRisk,
          ),
      ],
    );

class _MedicationsBundle {
  final PocMedicationList meds;
  final List<PocAllergyData> allergies;
  const _MedicationsBundle(this.meds, this.allergies);
}

MedicationItem _toItem(PocMedicationData m) => MedicationItem(
      name: m.name,
      dose: orEmpty(m.dose),
      frequency: orEmpty(m.frequency),
      route: orEmpty(m.route),
      specialInstructions: m.specialInstructions.isEmpty ? 'n/a' : m.specialInstructions,
      tag: switch (m.pocStatus) {
        'new' => MedicationTag.new_,
        'changed' => MedicationTag.changed,
        'existing' => MedicationTag.existing,
        _ => MedicationTag.none,
      },
      isHighRisk: m.isHighRisk,
      isPrn: m.isPrn,
      data: m,
    );

/// Plan of Care → Medications. Allergies, actions, and the medication table
/// (side status bar, PRN / High Risk pills).
/// GET /patient-medications?patientId= (discontinued ones left out) and
/// GET /patient-allergies?patientId=.
class PocMedications extends StatelessWidget {
  const PocMedications({super.key});

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<_MedicationsBundle>(
      load: (c) async {
        final results = await Future.wait([
          getPocMedications(c, ptId),
          getPocAllergies(c, ptId),
        ]);
        return _MedicationsBundle(
            results[0] as PocMedicationList, results[1] as List<PocAllergyData>);
      },
      builder: (context, b, ctl) {
        final medications = [
          for (final m in b.meds.data)
            if (m.status != 'discontinued') _toItem(m),
        ];
        Future<void> openOrder(BuildContext context, int patientFormId) =>
            openVisitForm(context, patientFormId: patientFormId, patientId: ptId);
        // Add Medications (on a medication as Changed when given); reloads after a save.
        Future<void> addMedications(BuildContext context, {int? change}) async {
          final saved = await showDialog<bool>(
            context: context,
            builder: (_) => AddMedicationPopup(
              ptId: ptId,
              changeMedicationId: change,
              // Create Order opens the Physician Order it started.
              openOrderForm: openOrder,
            ),
          );
          if (saved == true) ctl.reload();
        }

        // A medication's name: its popup. Change → Add Medications on it;
        // Discontinue / Hold → reload, and the order it started opens.
        Future<void> openMedication(BuildContext context, PocMedicationData med) async {
          final result = await showDialog<MedicationPopupResult>(
            context: context,
            builder: (_) => MedicationTabletPopup(med: med, ptId: ptId),
          );
          if (result == null || !context.mounted) return;
          if (result.change) {
            await addMedications(context, change: med.id);
            return;
          }
          ctl.reload();
          if (result.orderFormId > 0) await openOrder(context, result.orderFormId);
        }

        return _MedicationOpener(
          open: openMedication,
          child: LayoutBuilder(builder: (context, c) {
          final stacked = c.maxWidth < 720;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Medications',
                    style: PatientsFormsHeadData.customTextStyle(context)
                        .copyWith(fontStyle: FontStyle.italic)),
                const SizedBox(height: AppSize.s4),
                if (b.meds.updatedAt.isNotEmpty)
                  Text('Updated at ${pocDateTime(b.meds.updatedAt)}',
                      style: PatientsFormsSubData.customTextStyle(context)
                          .copyWith(fontSize: FontSize.s12)),
                const SizedBox(height: AppSize.s20),
                _AllergiesAndActions(
                  stacked: stacked,
                  allergies: b.allergies,
                  onPrint: () => printMedicationProfile(
                      context, _report(context, b, medications)),
                  onDownload: () => downloadMedicationProfile(
                      context, _report(context, b, medications)),
                  onAddMedication: () => addMedications(context),
                  onEditAllergies: () async {
                    await showDialog(
                      context: context,
                      builder: (_) => PocAllergiesPopup(ptId: ptId, openOrderForm: openOrder),
                    );
                    ctl.reload();
                  },
                ),
                const SizedBox(height: AppSize.s16),
                if (medications.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppPadding.p16),
                    child: Text('No active medications for this patient.',
                        style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
                  )
                else if (stacked)
                  _MedicationCards(medications: medications)
                else
                  _MedicationsTable(medications: medications),
              ],
            ),
          );
        }),
        );
      },
    );
  }
}

// ── Allergies + action links + send / print / download ──────────────────────
class _AllergiesAndActions extends StatelessWidget {
  final bool stacked;
  final List<PocAllergyData> allergies;
  final VoidCallback onEditAllergies;
  final VoidCallback onAddMedication;
  final VoidCallback onPrint;
  final VoidCallback onDownload;
  const _AllergiesAndActions({
    required this.onPrint,
    required this.onDownload,
    required this.stacked,
    required this.allergies,
    required this.onEditAllergies,
    required this.onAddMedication,
  });

  @override
  Widget build(BuildContext context) {
    final allergyColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Allergies & Adverse Reactions',
                style: emrT(FontSize.s13, FontWeight.w600, EmrC.ink)),
            const SizedBox(width: AppSize.s8),
            InkWell(
              onTap: onEditAllergies,
              child: Icon(Icons.edit_outlined,
                  size: AppSize.s16, color: ColorManager.blueprime),
            ),
          ],
        ),
        const SizedBox(height: AppSize.s6),
        if (allergies.isEmpty)
          Text('No allergies recorded',
              style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
        for (final a in allergies)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSize.s2),
            child: Text('•  ${a.text}',
                style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
          ),
      ],
    );

    final links = Wrap(
      spacing: AppSize.s16,
      runSpacing: AppSize.s8,
      children: [
        _LinkButton(
          label: 'Add Medications',
          onTap: onAddMedication,
        ),
        _LinkButton(
          label: 'Discontinued Medications',
          onTap: () => showDialog(
              context: context,
              builder: (_) => DiscontinuedMedicationPopup(ptId: PocScope.ptIdOf(context))),
        ),
        _LinkButton(
          label: 'Check for Drug Interactions',
          onTap: () => showDialog(
              context: context,
              builder: (_) => DrugInteractionPopup(ptId: PocScope.ptIdOf(context))),
        ),
      ],
    );

    // Print / Download build the PDF from this list (medication_profile_pdf.dart).
    // TODO: Send has no action yet ("send" is undefined on the backend).
    final icons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconAction(
            svgAsset: 'assets/svg/poc_send_icon.svg',
            tooltip: 'Send',
            onTap: () {}),
        _IconAction(icon: Icons.print_outlined, tooltip: 'Print', onTap: onPrint),
        _IconAction(
            icon: Icons.file_download_outlined,
            tooltip: 'Download',
            onTap: onDownload),
      ],
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          allergyColumn,
          const SizedBox(height: AppSize.s14),
          links,
          const SizedBox(height: AppSize.s8),
          icons,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 4, child: allergyColumn),
        Expanded(flex: 7, child: links),
        const SizedBox(width: AppSize.s12),
        icons,
      ],
    );
  }
}

class _LinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _LinkButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          label,
          style: emrT(FontSize.s12, FontWeight.w600, ColorManager.bluebottom)
              .copyWith(
            decoration: TextDecoration.underline,
            decorationColor: ColorManager.bluebottom,
          ),
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData? icon;
  /// SVG drawn instead of [icon] (keeps its own colours), e.g. the Send icon.
  final String? svgAsset;
  final String tooltip;
  final VoidCallback onTap;
  const _IconAction(
      {this.icon, this.svgAsset, required this.tooltip, required this.onTap})
      : assert(icon != null || svgAsset != null);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSize.s6),
        child: Padding(
          padding: const EdgeInsets.all(AppPadding.p8),
          child: svgAsset != null
              ? SizedBox.square(
                  dimension: IconSize.I22,
                  child: Center(
                    child: SvgPicture.asset(svgAsset!,
                        width: 19, height: 19),
                  ),
                )
              : Icon(icon, size: IconSize.I22, color: EmrC.ink2),
        ),
      ),
    );
  }
}

// ── Table (wide) ──────────────────────────────────────────────────────────────
const _flexName = 26, _flexDose = 12, _flexFreq = 16, _flexRoute = 13, _flexInstr = 25;
const double _barWidth = 30; // side tag column
const double _infoWidth = 48;

TextStyle get _cell => emrT(FontSize.s12, FontWeight.w500, EmrC.ink);

class _MedicationsTable extends StatelessWidget {
  final List<MedicationItem> medications;
  const _MedicationsTable({required this.medications});

  @override
  Widget build(BuildContext context) {
    final head = emrT(FontSize.s13, FontWeight.w600, EmrC.ink);
    Widget h(String t, int flex, {bool center = true}) => Expanded(
          flex: flex,
          child: Text(t,
              style: head,
              textAlign: center ? TextAlign.center : TextAlign.start),
        );
    return Column(
      children: [
        Container(
          color: kPocHeaderBg,
          padding: const EdgeInsets.symmetric(vertical: AppPadding.p12),
          child: Row(
            children: [
              const SizedBox(width: _barWidth),
              h('Medication', _flexName, center: false),
              h('Dose', _flexDose),
              h('Frequency', _flexFreq),
              h('Route', _flexRoute),
              h('Special Instructions', _flexInstr),
              const SizedBox(width: _infoWidth),
            ],
          ),
        ),
        const SizedBox(height: AppSize.s12),
        for (int i = 0; i < medications.length; i++)
          _MedicationRow(
              item: medications[i], last: i == medications.length - 1),
      ],
    );
  }
}

class _MedicationRow extends StatelessWidget {
  final MedicationItem item;
  final bool last;
  const _MedicationRow({required this.item, required this.last});

  @override
  Widget build(BuildContext context) {
    Widget c(String t, int flex) => Expanded(
          flex: flex,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppPadding.p6),
              child: Text(t, style: _cell, textAlign: TextAlign.center),
            ),
          ),
        );
    final hasPills = item.isHighRisk || item.isPrn || item.isOnHold;
    return Container(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: EmrC.line, width: 1.2)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _barWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: MedicationTagBar(tag: item.tag)),
              ),
            ),
            Expanded(
              flex: _flexName,
              child: Padding(
                padding: EdgeInsets.only(
                    top: hasPills ? AppPadding.p8 : AppPadding.p20,
                    bottom: AppPadding.p20,
                    right: AppPadding.p8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (hasPills) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: MedicationPills(item: item),
                      ),
                      const SizedBox(height: AppSize.s6),
                    ],
                    _MedName(item.name, med: item.data),
                  ],
                ),
              ),
            ),
            c(item.dose, _flexDose),
            c(item.frequency, _flexFreq),
            c(item.route, _flexRoute),
            Expanded(
              flex: _flexInstr,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppPadding.p8, vertical: AppPadding.p8),
                  child: Text(item.specialInstructions,
                      style: _cell, textAlign: TextAlign.center),
                ),
              ),
            ),
            SizedBox(width: _infoWidth, child: Center(child: _InfoIcon(item))),
          ],
        ),
      ),
    );
  }
}

// ── Cards (narrow) ────────────────────────────────────────────────────────────
class _MedicationCards extends StatelessWidget {
  final List<MedicationItem> medications;
  const _MedicationCards({required this.medications});

  @override
  Widget build(BuildContext context) {
    Widget kv(String k, String v) => Text.rich(TextSpan(children: [
          TextSpan(
              text: '$k: ',
              style: emrT(FontSize.s12, FontWeight.w600, EmrC.ink)),
          TextSpan(
              text: v, style: emrT(FontSize.s12, FontWeight.w400, EmrC.ink2)),
        ]));
    return Column(
      children: [
        for (final m in medications)
          Container(
            margin: const EdgeInsets.only(bottom: AppSize.s10),
            decoration: emrCardDecoration(),
            clipBehavior: Clip.antiAlias,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MedicationTagBar(tag: m.tag, fill: true),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(AppPadding.p12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _MedName(m.name, med: m.data)),
                              _InfoIcon(m),
                            ],
                          ),
                          if (m.isHighRisk || m.isPrn || m.isOnHold) ...[
                            const SizedBox(height: AppSize.s6),
                            MedicationPills(item: m),
                          ],
                          const SizedBox(height: AppSize.s8),
                          Wrap(
                            spacing: AppSize.s16,
                            runSpacing: AppSize.s4,
                            children: [
                              kv('Dose', m.dose),
                              kv('Frequency', m.frequency),
                              kv('Route', m.route),
                            ],
                          ),
                          if (m.specialInstructions != 'n/a') ...[
                            const SizedBox(height: AppSize.s6),
                            kv('Special Instructions', m.specialInstructions),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ── Shared bits ───────────────────────────────────────────────────────────────
class _MedName extends StatelessWidget {
  final String name;
  final PocMedicationData? med;
  const _MedName(this.name, {this.med});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          final m = med;
          final opener = _MedicationOpener.of(context);
          if (m != null && opener != null) opener.open(context, m);
        },
        child: Text(name,
            style: emrT(FontSize.s12, FontWeight.w500, ColorManager.bluebottom)),
      ),
    );
  }
}

class _InfoIcon extends StatelessWidget {
  final MedicationItem item;
  const _InfoIcon(this.item);

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Details',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => showPocDetailsDialog(
            context,
            rows: [
              MapEntry('Medication', item.name),
              MapEntry('Dose', item.dose),
              MapEntry('Frequency', item.frequency),
              MapEntry('Route', item.route),
              MapEntry('Special Instructions', item.specialInstructions),
            ],
          ),
          child: Icon(Icons.info_outline,
              size: IconSize.I18, color: ColorManager.blueprime),
        ),
      );
}

/// The thin coloured bar with the rotated status word (New / Existing / Changed).
class MedicationTagBar extends StatelessWidget {
  final MedicationTag tag;
  /// true stretches to the row height (cards); false is a fixed-height bar.
  final bool fill;
  const MedicationTagBar({super.key, required this.tag, this.fill = false});

  static ({String label, Color bg, Color fg}) look(MedicationTag t) =>
      switch (t) {
        MedicationTag.new_ =>
          (label: 'New', bg: const Color(0xFF9ED8A3), fg: const Color(0xFF1E5B2A)),
        MedicationTag.existing =>
          (label: 'Existing', bg: const Color(0xFFB9DDF0), fg: const Color(0xFF1F5F7E)),
        MedicationTag.changed =>
          (label: 'Changed', bg: const Color(0xFFD9B8E3), fg: const Color(0xFF5B2A6B)),
        MedicationTag.none =>
          (label: '', bg: Colors.transparent, fg: Colors.transparent),
      };

  @override
  Widget build(BuildContext context) {
    if (tag == MedicationTag.none) return const SizedBox(width: AppSize.s16);
    final l = look(tag);
    return Container(
      width: AppSize.s16,
      height: fill ? null : 52,
      constraints: const BoxConstraints(minHeight: 40),
      color: l.bg,
      alignment: Alignment.center,
      child: RotatedBox(
        quarterTurns: 3,
        child: Text(l.label,
            maxLines: 1,
            style: emrT(FontSize.s11, FontWeight.w700, l.fg)),
      ),
    );
  }
}

/// "On Hold", "PRN" and "High Risk" pills shown above a medication's name.
class MedicationPills extends StatelessWidget {
  final MedicationItem item;
  const MedicationPills({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSize.s4,
      runSpacing: AppSize.s4,
      children: [
        if (item.isOnHold) const EmrChip('On Hold', Color(0xFFD97706), filled: true),
        if (item.isPrn) const EmrChip('PRN', Color(0xFFC9BE3B), filled: true),
        if (item.isHighRisk)
          const EmrChip('High Risk', Color(0xFF8B1414), filled: true),
      ],
    );
  }
}
