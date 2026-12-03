import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/discontinued_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/edit_allergies_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_tablet_popup.dart';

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

  const MedicationItem({
    required this.name,
    required this.dose,
    required this.frequency,
    required this.route,
    required this.specialInstructions,
    this.tag = MedicationTag.none,
    this.isHighRisk = false,
    this.isPrn = false,
  });
}

/// Plan of Care → Medications. Allergies, actions, and the medication table
/// (side status bar, PRN / High Risk pills). Static sample rows for now.
class PocMedications extends StatelessWidget {
  const PocMedications({super.key});

  // TODO(backend): load the POC medication list once an endpoint exists.
  static const List<MedicationItem> _medications = [
    MedicationItem(
      name: 'Lisinopril 10 mg tablet',
      dose: '10 mg',
      frequency: 'Daily',
      route: 'Oral',
      specialInstructions: 'n/a',
      tag: MedicationTag.new_,
    ),
    MedicationItem(
      name: 'Metformin 500 mg tablet',
      dose: '500 mg',
      frequency: 'Twice daily with food',
      route: 'Oral',
      specialInstructions: 'n/a',
      tag: MedicationTag.new_,
    ),
    MedicationItem(
      name: 'Atorvastatin 20 mg tablet',
      dose: '20 mg',
      frequency: 'Daily at bedtime',
      route: 'Oral',
      specialInstructions: 'n/a',
      tag: MedicationTag.existing,
    ),
    MedicationItem(
      name: 'Insulin Glargine (Lantus) 100 units/mL',
      dose: '20 units',
      frequency: 'Daily at bedtime',
      route: 'Subcutaneous',
      specialInstructions:
          'Rotate injection sites,check fasting blood glucose daily, report BG <70 mg/dL or >300 mg/dL',
      tag: MedicationTag.existing,
      isHighRisk: true,
    ),
    MedicationItem(
      name: 'Apixaban (Eliquis) 5 mg tablet',
      dose: '5 mg',
      frequency: 'Twice Daily',
      route: 'Oral',
      specialInstructions:
          'Report brushing, bleeding gums, black/tarry stools, avoid NSAIDs unless approved',
      tag: MedicationTag.changed,
      isHighRisk: true,
    ),
    MedicationItem(
      name: 'Hydrocodone/Acetaminophen 5 mg/325 mg tablet',
      dose: '1 tablet',
      frequency: 'Every 6 hours as needed',
      route: 'Oral',
      specialInstructions:
          'Pain >5/10, do not exceed 4000 mg acetaminophen/day',
      tag: MedicationTag.new_,
      isHighRisk: true,
      isPrn: true,
    ),
    MedicationItem(
      name: 'Vitamin D3 1000 IU tablet',
      dose: '1000 IU',
      frequency: 'Daily',
      route: 'Oral',
      specialInstructions: 'n/a',
      tag: MedicationTag.existing,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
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
            Text('Updated at 04/08/2024 | 8:55AM',
                style: PatientsFormsSubData.customTextStyle(context)),
            const SizedBox(height: AppSize.s20),
            _AllergiesAndActions(stacked: stacked),
            const SizedBox(height: AppSize.s16),
            if (stacked)
              _MedicationCards(medications: _medications)
            else
              const _MedicationsTable(medications: _medications),
          ],
        ),
      );
    });
  }
}

// ── Allergies + action links + send / print / download ──────────────────────
class _AllergiesAndActions extends StatelessWidget {
  final bool stacked;
  const _AllergiesAndActions({required this.stacked});

  @override
  Widget build(BuildContext context) {
    final allergies = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Allergies & Adverse Reactions',
                style: emrT(FontSize.s13, FontWeight.w600, EmrC.ink)),
            const SizedBox(width: AppSize.s8),
            InkWell(
              onTap: () => showDialog(
                context: context,
                builder: (_) => const EditAllergiesPopup(),
              ),
              child: Icon(Icons.edit_outlined,
                  size: AppSize.s16, color: ColorManager.blueprime),
            ),
          ],
        ),
        const SizedBox(height: AppSize.s6),
        for (final a in const ['Penicillin – rash', 'No known food or latex allergies'])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSize.s2),
            child: Text('•  $a',
                style: emrT(FontSize.s11, FontWeight.w400, EmrC.ink2)),
          ),
      ],
    );

    final links = Wrap(
      spacing: AppSize.s16,
      runSpacing: AppSize.s8,
      children: [
        _LinkButton(
          label: 'Add Medications',
          onTap: () => showDialog(
              context: context, builder: (_) => const AddMedicationPopup()),
        ),
        _LinkButton(
          label: 'Discontinued Medications',
          onTap: () => showDialog(
              context: context,
              builder: (_) => const DiscontinuedMedicationPopup()),
        ),
        _LinkButton(
          label: 'Check for Drug Interactions',
          onTap: () => showDialog(
              context: context, builder: (_) => const DrugInteractionPopup()),
        ),
      ],
    );

    // TODO: send / print / download have no action yet.
    final icons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconAction(icon: Icons.send_outlined, tooltip: 'Send', onTap: () {}),
        _IconAction(icon: Icons.print_outlined, tooltip: 'Print', onTap: () {}),
        _IconAction(
            icon: Icons.file_download_outlined,
            tooltip: 'Download',
            onTap: () {}),
      ],
    );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          allergies,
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
        Expanded(flex: 4, child: allergies),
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
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _IconAction(
      {required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSize.s6),
        child: Padding(
          padding: const EdgeInsets.all(AppPadding.p8),
          child: Icon(icon, size: IconSize.I22, color: EmrC.ink2),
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
    final hasPills = item.isHighRisk || item.isPrn;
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
                    _MedName(item.name),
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
                              Expanded(child: _MedName(m.name)),
                              _InfoIcon(m),
                            ],
                          ),
                          if (m.isHighRisk || m.isPrn) ...[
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
  const _MedName(this.name);

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => showDialog(
          context: context,
          builder: (_) => const MedicationTabletPopup(),
        ),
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
            style: emrT(FontSize.s9, FontWeight.w700, l.fg)),
      ),
    );
  }
}

/// "PRN" and "High Risk" pills shown above a medication's name.
class MedicationPills extends StatelessWidget {
  final MedicationItem item;
  const MedicationPills({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSize.s4,
      runSpacing: AppSize.s4,
      children: [
        if (item.isPrn) const EmrChip('PRN', Color(0xFFC9BE3B), filled: true),
        if (item.isHighRisk)
          const EmrChip('High Risk', Color(0xFF8B1414), filled: true),
      ],
    );
  }
}
