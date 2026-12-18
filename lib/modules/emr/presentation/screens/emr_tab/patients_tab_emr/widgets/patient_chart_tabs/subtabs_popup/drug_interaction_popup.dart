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
const _kText = Color(0xFF575757);
const _kSoft = Color(0xFF838080);
const _kCardBorder = Color(0xFFE4E4E4);
const _kDuplicate = Color(0xFF2E6DA4);
const _kAllergy = Color(0xFFD32F2F);

/// Medications → "Check for Drug Interactions": the patient's duplicate
/// therapy and allergy matches (GET /patient-medications/interactions).
class DrugInteractionPopup extends StatefulWidget {
  const DrugInteractionPopup({super.key, required this.ptId});

  final int ptId;

  @override
  State<DrugInteractionPopup> createState() => _DrugInteractionPopupState();
}

class _DrugInteractionPopupState extends State<DrugInteractionPopup> {
  late Future<List<PocInteraction>> _found;

  @override
  void initState() {
    super.initState();
    _found = getPocInteractions(context, widget.ptId);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width - 32).clamp(320.0, 830.0);
    final height = (size.height - 32).clamp(300.0, 436.0);
    const note = TextStyle(fontSize: FontSize.s10, color: _kSoft);

    return FutureBuilder<List<PocInteraction>>(
      future: _found,
      builder: (context, snap) {
        final found = snap.data ?? const <PocInteraction>[];
        final Widget content;
        if (snap.connectionState != ConnectionState.done) {
          content = const Padding(
            padding: EdgeInsets.all(AppPadding.p20),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (snap.hasError) {
          content = Column(children: [
            Text('${snap.error}', style: TextStyle(fontSize: FontSize.s11, color: ColorManager.red)),
            TextButton(
              onPressed: () => setState(() => _found = getPocInteractions(context, widget.ptId)),
              child: const Text('Try again'),
            ),
          ]);
        } else if (found.isEmpty) {
          content = const Padding(
            padding: EdgeInsets.all(AppPadding.p20),
            child: Center(child: Text(kNoInteractions, style: TextStyle(fontSize: FontSize.s12, color: _kText))),
          );
        } else {
          content = Column(children: [
            for (int i = 0; i < found.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSize.s12),
              _InteractionCard(item: found[i]),
            ],
          ]);
        }
        return DialogueTemplate(
          width: width,
          height: height,
          title: 'Drug Interactions',
          isScrollable: true,
          body: [
            content,
            const SizedBox(height: AppSize.s12),
            const Text(kInteractionScope, style: note),
          ],
          bottomButtons: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomButtonTransparent(
                text: 'Copy Interactions',
                width: 112,
                height: 24,
                verticalPadding: 0,
                borderRadius: 20,
                style: TextStyle(
                  fontSize: FontSize.s9,
                  fontWeight: FontWeight.w600,
                  color: ColorManager.bluebottom,
                ),
                onPressed: () {
                  if (snap.connectionState != ConnectionState.done || snap.hasError) return;
                  Clipboard.setData(ClipboardData(text: interactionsText(found)));
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    const SnackBar(content: Text('Interactions copied')),
                  );
                },
              ),
              const SizedBox(width: AppSize.s14),
              CustomElevatedButton(
                text: 'Done',
                width: 64,
                height: 24,
                borderRadius: 20,
                paddingVertical: 0,
                paddingHorizontal: 0,
                style: const TextStyle(
                  fontSize: FontSize.s9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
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

class _InteractionCard extends StatelessWidget {
  final PocInteraction item;
  const _InteractionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w600, color: _kText);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p14, AppPadding.p16, AppPadding.p14, AppPadding.p14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Heading and the "Label - detail" line open the Physician Order
          // screen, like the medication name in Discontinued Medications.
          _OpensPhysicianOrder(
            child: Text(interactionHeading(item),
                style: TextStyle(
                    fontSize: FontSize.s10,
                    fontWeight: FontWeight.w700,
                    color: item.type == 'allergy' ? _kAllergy : _kDuplicate)),
          ),
          const SizedBox(height: AppSize.s30),
          Center(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: FontSize.s10, color: _kSoft),
                children: [
                  TextSpan(text: item.drugA, style: bold),
                  if (item.drugB.trim().isNotEmpty) ...[
                    const TextSpan(text: ' with '),
                    TextSpan(text: item.drugB, style: bold),
                  ],
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSize.s30),
          _OpensPhysicianOrder(
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.only(left: AppPadding.p20),
                child: Text.rich(
                  TextSpan(
                    style: const TextStyle(fontSize: FontSize.s9, color: _kSoft),
                    children: [
                      TextSpan(text: item.label, style: bold),
                      TextSpan(text: ' - ${item.detail}'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clickable area (hand cursor) that opens the Physician Order screen.
class _OpensPhysicianOrder extends StatelessWidget {
  final Widget child;
  const _OpensPhysicianOrder({required this.child});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openPhysicianOrderForm(context),
        child: child,
      ),
    );
  }
}
