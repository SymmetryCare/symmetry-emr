import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/drug_interaction_rules.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/physician_order/physician_order_screen.dart'
    show openPhysicianOrderForm;
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/todays_visit_popups/start_patient_visit.dart';

// Colours from the ProHealth "Drug Interactions" design.
const _kCardBorder = Color(0xFFE4E4E4);
const _kDuplicate = Color(0xFF2E6DA4);
const _kAllergy = Color(0xFFD32F2F);
const _kModerate = Color(0xFFB45F06);
const _kMinor = Color(0xFF575757);

Color _colorOf(InteractionGroup g) => switch (g) {
      InteractionGroup.contraindicated ||
      InteractionGroup.severe ||
      InteractionGroup.allergy =>
        _kAllergy,
      InteractionGroup.duplicate => _kDuplicate,
      InteractionGroup.moderate || InteractionGroup.other => _kModerate,
      InteractionGroup.minor => _kMinor,
    };

// Text styles shared with the other medication popups (details, Hold,
// Discontinue): 12 px, labels w600 dark grey, values grey.
TextStyle get _kLabelStyle => TextStyle(
    fontSize: FontSize.s12,
    fontWeight: FontWeight.w600,
    color: ColorManager.darkgrey);
TextStyle get _kValueStyle =>
    TextStyle(fontSize: FontSize.s12, color: ColorManager.grey);

/// Medications → "Check for Drug Interactions": what the check found
/// (GET /patient-medications/interactions), grouped by how serious it is. A
/// group's heading closes it; an interaction opens its full text, with Create
/// Order to the Physician Order screen.
class DrugInteractionPopup extends StatefulWidget {
  const DrugInteractionPopup({super.key, required this.ptId});

  final int ptId;

  @override
  State<DrugInteractionPopup> createState() => _DrugInteractionPopupState();
}

class _DrugInteractionPopupState extends State<DrugInteractionPopup> {
  late Future<PocInteractionCheck> _check;

  /// The groups the user closed; every group starts open.
  final _closed = <InteractionGroup>{};

  /// The interactions whose full text is open.
  final _open = <PocInteraction>{};

  @override
  void initState() {
    super.initState();
    _check = getPocInteractions(context, widget.ptId);
  }

  void _toggle<T>(Set<T> set, T value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  Widget _groups(List<PocInteraction> found) {
    final groups = groupInteractions(found);
    final allClosed = groups.keys.every(_closed.contains);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: ColorManager.blueprime),
            onPressed: () => setState(() =>
                allClosed ? _closed.clear() : _closed.addAll(groups.keys)),
            child: Text(allClosed ? 'Expand all' : 'Collapse all'),
          ),
        ),
        for (final MapEntry(key: g, value: list) in groups.entries) ...[
          _GroupHeading(
            group: g,
            count: list.length,
            open: !_closed.contains(g),
            onTap: () => _toggle(_closed, g),
          ),
          if (!_closed.contains(g))
            for (final i in list) ...[
              const SizedBox(height: AppSize.s8),
              _InteractionCard(
                item: i,
                open: _open.contains(i),
                onTap: () => _toggle(_open, i),
              ),
            ],
          const SizedBox(height: AppSize.s12),
        ],
      ],
    );
  }

  Widget _warning(PocInteractionCheck check) {
    final color = check.status == InteractionCheckStatus.unavailable ? _kAllergy : _kModerate;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSize.s12),
      padding: const EdgeInsets.all(AppPadding.p12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.warning_amber_rounded, size: IconSize.I18, color: color),
        const SizedBox(width: AppSize.s8),
        Expanded(child: Text(interactionWarning(check), style: _kLabelStyle)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width - 32).clamp(320.0, 830.0);
    final height = (size.height - 32).clamp(300.0, 600.0);
    final note = TextStyle(fontSize: FontSize.s11, color: ColorManager.grey);

    return FutureBuilder<PocInteractionCheck>(
      future: _check,
      builder: (context, snap) {
        final loaded = snap.connectionState == ConnectionState.done;
        final check = loaded ? snap.data : null;
        final List<Widget> content;
        if (!loaded) {
          content = const [
            Padding(
              padding: EdgeInsets.all(AppPadding.p20),
              child: Center(child: CircularProgressIndicator()),
            ),
          ];
        } else if (check == null) {
          content = [
            Text('${snap.error}', style: TextStyle(fontSize: FontSize.s12, color: ColorManager.red)),
            TextButton(
              onPressed: () => setState(() {
                _check = getPocInteractions(context, widget.ptId);
              }),
              child: const Text('Try again'),
            ),
          ];
        } else {
          final none = noInteractionsText(check);
          content = [
            if (check.status != InteractionCheckStatus.complete) _warning(check),
            if (check.interactions.isNotEmpty)
              _groups(check.interactions)
            else if (none.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(AppPadding.p20),
                child: Center(child: Text(none, style: _kValueStyle)),
              ),
            // Left-aligned with the cards (the template centres its body).
            SizedBox(
              width: double.infinity,
              child: Text(interactionNote(check), style: note),
            ),
          ];
        }
        return DialogueTemplate(
          width: width,
          height: height,
          title: 'Drug Interactions',
          isScrollable: true,
          body: content,
          bottomButtons: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App's standard buttons (14 px bold), as in the other
              // medication popups.
              CustomButtonTransparent(
                text: 'Copy Interactions',
                width: 160,
                height: AppSize.s35,
                onPressed: () {
                  if (check == null) return;
                  Clipboard.setData(ClipboardData(text: interactionsText(check)));
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    const SnackBar(content: Text('Interactions copied')),
                  );
                },
              ),
              const SizedBox(width: AppSize.s12),
              CustomElevatedButton(
                text: 'Done',
                width: AppSize.s100,
                height: AppSize.s35,
                paddingVertical: 0,
                paddingHorizontal: 0,
                // Done → Start Visit for this patient (ProHealth design); the
                // interactions stay open underneath.
                onPressed: () => showStartPatientVisit(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Moderate (2)" with an arrow; a tap closes or opens the group.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading(
      {required this.group, required this.count, required this.open, required this.onTap});
  final InteractionGroup group;
  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _colorOf(group);
    return Material(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppPadding.p12, vertical: AppPadding.p8),
          child: Row(children: [
            Expanded(
              child: Text('${group.label} ($count)',
                  style: TextStyle(
                      fontSize: FontSize.s13, fontWeight: FontWeight.w700, color: color)),
            ),
            Icon(open ? Icons.expand_less : Icons.expand_more, size: IconSize.I22, color: color),
          ]),
        ),
      ),
    );
  }
}

/// The two drugs and what is wrong; a tap opens the full text and Create Order.
class _InteractionCard extends StatelessWidget {
  final PocInteraction item;
  final bool open;
  final VoidCallback onTap;
  const _InteractionCard({required this.item, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final summary = interactionSummary(item);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: _kCardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p16, vertical: AppPadding.p12),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(style: _kValueStyle, children: [
                      TextSpan(text: item.drugA, style: _kLabelStyle),
                      if (item.drugB.trim().isNotEmpty) ...[
                        const TextSpan(text: ' with '),
                        TextSpan(text: item.drugB, style: _kLabelStyle),
                      ],
                    ])),
                    if (summary.isNotEmpty) ...[
                      const SizedBox(height: AppSize.s4),
                      Text(summary, style: _kValueStyle),
                    ],
                  ]),
                ),
                Icon(open ? Icons.expand_less : Icons.expand_more,
                    size: IconSize.I22, color: ColorManager.grey),
              ]),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppPadding.p16, AppPadding.p8, AppPadding.p16, AppPadding.p8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final d in interactionDetails(item)) ...[
                  // Selectable: clinicians quote it in their notes.
                  SelectableText.rich(TextSpan(style: _kValueStyle, children: [
                    if (d.title.isNotEmpty) TextSpan(text: '${d.title}: ', style: _kLabelStyle),
                    TextSpan(text: d.text),
                  ])),
                  const SizedBox(height: AppSize.s8),
                ],
                TextButton(
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero, foregroundColor: ColorManager.blueprime),
                  onPressed: () => openPhysicianOrderForm(context),
                  child: const Text('Create Order'),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}
