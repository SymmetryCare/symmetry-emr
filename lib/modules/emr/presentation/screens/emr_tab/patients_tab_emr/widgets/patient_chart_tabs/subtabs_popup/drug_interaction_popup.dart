import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
const _kModerate = Color(0xFFF7941D);

/// One interaction card: a coloured heading, "drug A with drug B", and a
/// "Label - detail" line.
class _Interaction {
  final String heading;
  final Color color;
  final String drugA;
  final String drugB;
  final String label;
  final String detail;
  const _Interaction(
      this.heading, this.color, this.drugA, this.drugB, this.label, this.detail);

  String get asText => '$heading\n$drugA with $drugB\n$label - $detail';
}

/// Medications → "Check for Drug Interactions" dialog.
/// TODO(backend): load the interactions for the patient's medication list.
class DrugInteractionPopup extends StatelessWidget {
  const DrugInteractionPopup({super.key});

  static const _interactions = [
    _Interaction(
      'Duplicate Therapy:',
      _kDuplicate,
      'Hydrocodone/Acetaminophen 5 mg/325 mg tablet',
      'Acetaminophen 650 mg tablet',
      'Potential Abuse',
      'No Abuse/Dependency Potential',
    ),
    _Interaction(
      'Moderate Interaction:',
      _kModerate,
      'Metformin 500 mg tablet',
      'Lisinopril 10 mg tablet',
      'Action',
      'Assess the risk to the patient and take action as needed',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width - 32).clamp(320.0, 830.0);
    final height = (size.height - 32).clamp(300.0, 436.0);

    return DialogueTemplate(
      width: width,
      height: height,
      title: 'Drug Interactions',
      isScrollable: true,
      body: [
        for (int i = 0; i < _interactions.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSize.s12),
          _InteractionCard(item: _interactions[i]),
        ],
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
              Clipboard.setData(ClipboardData(
                  text: _interactions.map((e) => e.asText).join('\n\n')));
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
  }
}

class _InteractionCard extends StatelessWidget {
  final _Interaction item;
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
            child: Text(item.heading,
                style: TextStyle(
                    fontSize: FontSize.s10,
                    fontWeight: FontWeight.w700,
                    color: item.color)),
          ),
          const SizedBox(height: AppSize.s30),
          Center(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: FontSize.s10, color: _kSoft),
                children: [
                  TextSpan(text: item.drugA, style: bold),
                  const TextSpan(text: ' with '),
                  TextSpan(text: item.drugB, style: bold),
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
