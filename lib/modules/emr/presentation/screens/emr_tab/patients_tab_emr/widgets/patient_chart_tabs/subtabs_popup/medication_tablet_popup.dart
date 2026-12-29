import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/discontinue_madication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/hold_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/hold_medication_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/medication_information_rules.dart';


/// What the medication popup closed with: Change (open Add Medications on
/// this medication), or discontinued with the Physician Order it started.
class MedicationPopupResult {
  const MedicationPopupResult.change() : change = true, orderFormId = 0;
  const MedicationPopupResult.discontinued(this.orderFormId) : change = false;

  /// Held or resumed (and the Physician Order a Hold started, 0: none).
  const MedicationPopupResult.saved(this.orderFormId) : change = false;

  final bool change;

  /// The Physician Order form a Discontinue started (0: none started).
  final int orderFormId;
}

/// Plan of Care → Medications → a medication's name: its details, and Hold
/// (or Resume when on hold) / Change / Discontinue. Hold saves the hold and
/// starts ONE Physician Order for it, like Discontinue
/// (POST /patient-medications/:id/hold, /resume).
/// Discontinue stops it on the date picked and starts
/// ONE Physician Order for it (POST /patient-medications/:id/discontinue,
/// POST /physician-orders/medications).
/// Its classification and teaching come from the drug database
/// (GET /patient-medications/:id/information).
class MedicationTabletPopup extends StatefulWidget {
  const MedicationTabletPopup({super.key, required this.med, required this.ptId, this.readOnly = false});

  final PocMedicationData med;
  final int ptId;

  /// The chart's Medications tab: details only, no Hold / Change / Discontinue.
  final bool readOnly;

  @override
  State<MedicationTabletPopup> createState() => _MedicationTabletPopupState();
}

class _MedicationTabletPopupState extends State<MedicationTabletPopup> {
  bool _busy = false;
  String? _error;
  final _scroll = ScrollController();
  late Future<MedicationInformation> _info;

  @override
  void initState() {
    super.initState();
    _info = getMedicationInformation(context, widget.med.id);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Classification and Teaching. They load after the rest, which never waits.
  Widget _information() => FutureBuilder<MedicationInformation>(
        future: _info,
        builder: (context, snap) {
          final done = snap.connectionState == ConnectionState.done;
          final info = snap.data;
          String value(String Function(MedicationInformation) of) => !done
              ? 'Loading...'
              : info == null
                  ? 'Could not be loaded'
                  : medicationInfoValue(info, of(info));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(label: 'Classification:', value: value((i) => i.classification)),
              const SizedBox(height: AppSize.s12),
              _DetailRow(label: 'Teaching:', value: value((i) => i.teaching)),
              if (done && snap.hasError)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => setState(() {
                _info = getMedicationInformation(context, widget.med.id);
              }),
                  child: const Text('Try again'),
                ),
            ],
          );
        },
      );

  String _or(String v) => v.trim().isEmpty ? 'N/A' : v.trim();

  /// Hold: the Hold popup's choices, then the Physician Order for the hold.
  Future<void> _hold() async {
    if (_busy) return;
    final request = await showDialog<HoldRequest>(
      context: context,
      builder: (_) => const HoldMedicationPopup(),
    );
    if (request == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await holdPocMedication(context, widget.med.id, request.toJson());
      if (!mounted) return;
      var formId = 0;
      try {
        formId = await createPocMedicationsOrderForm(context,
            ptId: widget.ptId, medicationIds: [widget.med.id]);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'On hold, but the order could not be created: $e';
        });
        return;
      }
      if (!mounted) return;
      Navigator.pop(context, MedicationPopupResult.saved(formId));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  /// Resume: the medication on hold is active again.
  Future<void> _resume() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await resumePocMedication(context, widget.med.id);
      if (!mounted) return;
      Navigator.pop(context, const MedicationPopupResult.saved(0));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  Future<void> _discontinue() async {
    if (_busy) return;
    final date = await showDialog<DateTime>(
      context: context,
      builder: (_) => const DiscontinueMadicationPopup(),
    );
    if (date == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String two(int n) => n.toString().padLeft(2, '0');
    try {
      await discontinuePocMedication(context, widget.med.id,
          date: '${date.year}-${two(date.month)}-${two(date.day)}');
      if (!mounted) return;
      var formId = 0;
      try {
        formId = await createPocMedicationsOrderForm(context,
            ptId: widget.ptId, medicationIds: [widget.med.id]);
      } catch (e) {
        // Discontinued; the order can still be made from Add Medications.
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'Discontinued, but the order could not be created: $e';
        });
        return;
      }
      if (!mounted) return;
      Navigator.pop(context, MedicationPopupResult.discontinued(formId));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.med;
    final tag = medicationTagLabel(m.pocStatus);
    final onHold = m.status == 'on_hold';
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: AppSize.s700,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(AppSize.s8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // Full width, so the details start at the left edge (under the
          // title) instead of being centred.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Blue header ──────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppSize.s8),
                  topRight: Radius.circular(AppSize.s8),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: AppPadding.p5, horizontal: AppPadding.p20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            [m.name, m.dose].where((s) => s.trim().isNotEmpty).join(' '),
                            overflow: TextOverflow.ellipsis,
                            style: PopupBlueBarText.customTextStyle(context),
                          ),
                        ),
                        if (tag.isNotEmpty) ...[
                          const SizedBox(width: AppSize.s10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppPadding.p8, vertical: AppPadding.p2),
                            decoration: BoxDecoration(
                              color: m.pocStatus == 'changed'
                                  ? Colors.orange
                                  : m.pocStatus == 'new'
                                      ? ColorManager.green
                                      : ColorManager.mediumgrey,
                              borderRadius: BorderRadius.circular(AppSize.s4),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: FontSize.s10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: ColorManager.white),
                  ),
                ],
              ),
            ),

            // ── Body ─────────────────────────────────────────────────
            // Scrolls when a long teaching text does not fit.
            Flexible(
              child: EmrScrollbar(
                controller: _scroll,
                child: SingleChildScrollView(
              controller: _scroll,
              // Same 20 px side inset as the header title and the buttons.
              padding: const EdgeInsets.fromLTRB(
                  AppPadding.p20, AppPadding.p20, AppPadding.p20, AppPadding.p24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(label: 'Start Date:', value: _or(usFromIsoDate(m.startDate))),
                  if (m.status == 'discontinued') ...[
                    const SizedBox(height: AppSize.s12),
                    _DetailRow(
                        label: 'Discontinued:',
                        value: [
                          _or(usFromIsoDate(m.discontinuedDate)),
                          if (m.discontinuedReason.trim().isNotEmpty) m.discontinuedReason.trim(),
                        ].join(' - ')),
                  ],
                  if (onHold) ...[
                    const SizedBox(height: AppSize.s12),
                    _DetailRow(label: 'On Hold:', value: _or(holdSummary(m))),
                  ],
                  const SizedBox(height: AppSize.s12),
                  Wrap(
                    spacing: AppSize.s24,
                    runSpacing: AppSize.s8,
                    children: [
                      _InlineDetail(label: 'Dose:', value: _or(m.dose)),
                      _InlineDetail(label: 'Frequency:', value: _or(m.frequency)),
                      _InlineDetail(label: 'Route:', value: _or(m.route)),
                    ],
                  ),
                  const SizedBox(height: AppSize.s12),
                  _DetailRow(label: 'Indication:', value: _or(m.indication)),
                  const SizedBox(height: AppSize.s12),
                  _DetailRow(label: 'Special Instruction:', value: _or(m.specialInstructions)),
                  if (m.isHighRisk || m.isPrn) ...[
                    const SizedBox(height: AppSize.s12),
                    _DetailRow(
                        label: 'Flags:',
                        value: [if (m.isHighRisk) 'High Risk', if (m.isPrn) 'PRN'].join(', ')),
                  ],
                  const SizedBox(height: AppSize.s12),
                  _information(),
                  if (_error != null) ...[
                    const SizedBox(height: AppSize.s16),
                    Text(_error!,
                        style: TextStyle(fontSize: FontSize.s11, color: ColorManager.red)),
                  ],
                ],
              ),
            ),
              ),
            ),

            // ── Bottom buttons ────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(
                  right: AppPadding.p20, bottom: AppPadding.p20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: widget.readOnly
                    ? [
                        CustomElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          text: "Close",
                        ),
                      ]
                    : [
                  CustomElevatedButton(
                    onPressed: () => onHold ? _resume() : _hold(),
                    text: onHold ? "Resume" : "Hold",
                  ),
                  const SizedBox(width: AppSize.s12),
                  CustomElevatedButton(
                    // Add Medications, on this medication as Changed.
                    onPressed: () {
                      if (!_busy) Navigator.pop(context, const MedicationPopupResult.change());
                    },
                    text: "Change",
                  ),
                  const SizedBox(width: AppSize.s12),
                  CustomElevatedButton(
                    onPressed: () => _discontinue(),
                    text: _busy ? "Saving..." : "Discontinue",
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
              color: ColorManager.darkgrey,
            ),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w400,
              color: ColorManager.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineDetail extends StatelessWidget {
  final String label;
  final String value;
  const _InlineDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: ColorManager.darkgrey,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: FontSize.s12,
            color: ColorManager.grey,
          ),
        ),
      ],
    );
  }
}