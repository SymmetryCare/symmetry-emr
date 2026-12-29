import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_rules.dart';

/// The "i" of a medication (Plan of Care and the chart's Medications tab):
/// opens its information sheet.
class MedicationInfoButton extends StatelessWidget {
  const MedicationInfoButton({super.key, required this.medicationId, required this.name});

  final int medicationId;
  final String name;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Medication information',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => MedicationInformationPopup(medicationId: medicationId, name: name),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppPadding.p4),
            child: Icon(Icons.info_outline, size: IconSize.I18, color: ColorManager.blueprime),
          ),
        ),
      );
}

/// What a medication is for, its brand names and when to talk to a doctor: the
/// sheet clinicians teach from (GET /patient-medications/:id/information).
class MedicationInformationPopup extends StatefulWidget {
  const MedicationInformationPopup({super.key, required this.medicationId, required this.name});

  final int medicationId;
  final String name;

  @override
  State<MedicationInformationPopup> createState() => _MedicationInformationPopupState();
}

class _MedicationInformationPopupState extends State<MedicationInformationPopup> {
  final _scroll = ScrollController();
  late Future<MedicationInformation> _info;

  @override
  void initState() {
    super.initState();
    _info = getMedicationInformation(context, widget.medicationId);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static TextStyle get _text => emrT(FontSize.s13, FontWeight.w400, EmrC.ink2).copyWith(height: 1.45);
  static TextStyle get _heading => emrT(FontSize.s13, FontWeight.w700, EmrC.ink);

  Widget _message(String text, {bool retry = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppPadding.p30),
        child: Column(children: [
          Text(text, textAlign: TextAlign.center, style: _text),
          if (retry) ...[
            const SizedBox(height: AppSize.s8),
            TextButton(
              onPressed: () => setState(() {
                _info = getMedicationInformation(context, widget.medicationId);
              }),
              child: const Text('Try again'),
            ),
          ],
        ]),
      );

  Widget _sheet(MedicationInformation info) {
    final source = medicationSourceLine(info);
    final small = emrT(FontSize.s11, FontWeight.w400, EmrC.ink3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (info.brandNames.isNotEmpty)
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Brand names: ', style: _heading),
            TextSpan(text: info.brandNames.join(', '), style: _text),
          ])),
        if (info.imageUrl.isNotEmpty)
          // Nothing is shown when the picture cannot be loaded.
          Image.network(
            info.imageUrl,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            frameBuilder: (_, child, frame, sync) => frame == null && !sync
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: AppPadding.p12),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 160), child: child),
                  ),
          ),
        if (info.boxedWarning.isNotEmpty) ...[
          const SizedBox(height: AppSize.s14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppPadding.p12),
            decoration: BoxDecoration(
              border: Border.all(color: EmrC.missed, width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Boxed warning', style: _heading.copyWith(color: EmrC.missed)),
              const SizedBox(height: AppSize.s4),
              Text(info.boxedWarning, style: _text),
            ]),
          ),
        ],
        for (final s in info.sections) ...[
          const SizedBox(height: AppSize.s14),
          if (s.title.isNotEmpty) ...[
            Text(s.title, style: _heading),
            const SizedBox(height: AppSize.s4),
          ],
          Text(s.text, style: _text),
        ],
        if (source.isNotEmpty || info.disclaimer.isNotEmpty) ...[
          const SizedBox(height: AppSize.s16),
          const Divider(height: 1, color: EmrC.line),
          const SizedBox(height: AppSize.s8),
          if (source.isNotEmpty) Text(source, style: small),
          if (info.disclaimer.isNotEmpty) Text(info.disclaimer, style: small),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return DialogueTemplate(
      width: math.min(size.width - 32, AppSize.s700),
      title: 'Medication Information',
      body: [
        SizedBox(
          width: double.infinity,
          child: Text(widget.name, style: emrT(FontSize.s16, FontWeight.w700, EmrC.ink)),
        ),
        const SizedBox(height: AppSize.s10),
        ConstrainedBox(
          // The rest is the title bar, the name, Close and the margins.
          constraints: BoxConstraints(maxHeight: (size.height - 300).clamp(120.0, 520.0)),
          child: EmrScrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.only(right: EmrScrollbar.gutter(1)),
              child: SizedBox(
                width: double.infinity,
                child: FutureBuilder<MedicationInformation>(
                  future: _info,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(AppPadding.p30),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snap.hasError) return _message('${snap.error}', retry: true);
                    final info = snap.requireData;
                    final message = medicationSheetMessage(info);
                    return message == null ? _sheet(info) : _message(message);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
      bottomButtons: CustomElevatedButton(
        text: 'Close',
        width: AppSize.s100,
        height: AppSize.s35,
        paddingVertical: 0,
        paddingHorizontal: 0,
        onPressed: () => Navigator.pop(context),
      ),
    );
  }
}
