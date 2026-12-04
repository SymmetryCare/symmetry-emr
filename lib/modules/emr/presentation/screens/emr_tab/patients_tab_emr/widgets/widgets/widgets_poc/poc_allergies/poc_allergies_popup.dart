import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

/// Plan of Care → Edit Allergies dialog. Current allergies come from
/// GET /patient-allergies, a removed one is ended with DELETE, a new one is
/// saved with POST. Run Interactions calls GET /patient-medications/interactions.
class PocAllergiesPopup extends StatefulWidget {
  final int ptId;
  const PocAllergiesPopup({super.key, required this.ptId});

  @override
  State<PocAllergiesPopup> createState() => _PocAllergiesPopupState();
}

class _PocAllergiesPopupState extends State<PocAllergiesPopup> {
  final TextEditingController _allergyController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _reactionController = TextEditingController();
  DateTime? _date;

  List<PocAllergyData> _allergies = const [];
  bool _loading = true;
  String? _loadError;
  bool _busy = false;
  final Set<int> _selected = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final list = await getPocAllergies(context, widget.ptId);
      if (!mounted) return;
      setState(() {
        _allergies = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  /// Saves the form as a new allergy; returns false when it failed.
  Future<bool> _save() async {
    final allergen = _allergyController.text.trim();
    if (allergen.isEmpty) {
      showPocSnack(context, 'Enter the allergy.');
      return false;
    }
    setState(() => _busy = true);
    try {
      await createPocAllergy(
        context,
        ptId: widget.ptId,
        allergen: allergen,
        reaction: _reactionController.text.trim(),
        startDate: _date == null ? '' : DateFormat('yyyy-MM-dd').format(_date!),
      );
      if (mounted) setState(() => _busy = false);
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showPocSnack(context, e.toString());
      }
      return false;
    }
  }

  Future<void> _saveAndClose() async {
    if (await _save() && mounted) Navigator.pop(context, true);
  }

  Future<void> _saveAndAdd() async {
    if (!await _save() || !mounted) return;
    _allergyController.clear();
    _reactionController.clear();
    setState(() {
      _date = null;
      _dateController.clear();
    });
    await _refresh();
  }

  Future<void> _remove(PocAllergyData a) async {
    setState(() => _busy = true);
    try {
      await removePocAllergy(context, a.allergyId);
      _selected.remove(a.allergyId);
      if (mounted) setState(() => _busy = false);
      await _refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showPocSnack(context, e.toString());
      }
    }
  }

  Future<void> _runInteractions() async {
    try {
      final found = await getPocInteractions(context, widget.ptId);
      if (!mounted) return;
      await showPocItemDetails(
        context,
        rows: found.isEmpty
            ? [const MapEntry('Interactions', 'No interactions or allergy conflicts found.')]
            : [
                for (final i in found)
                  MapEntry(
                    i.title.isEmpty ? i.type : i.title,
                    [i.drugA, i.drugB, i.label, i.detail]
                        .where((t) => t.isNotEmpty)
                        .join(' / '),
                  ),
              ],
      );
    } catch (e) {
      if (mounted) showPocSnack(context, e.toString());
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateController.text =
        '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  @override
  void dispose() {
    _allergyController.dispose();
    _dateController.dispose();
    _reactionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p150, vertical: AppPadding.p60),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        title: "Edit Allergies",
        body: [
          SizedBox(
            height:
            MediaQuery.of(context).size.height - (AppPadding.p80 * 2) - 160,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── LEFT: Current Allergies sidebar ─────────
                      SizedBox(
                        width: 200,
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current Allergies:',
                                style: TextStyle(
                                  fontSize: FontSize.s12,
                                  fontWeight: FontWeight.w700,
                                  color: ColorManager.darkgrey,
                                ),
                              ),
                              const SizedBox(height: AppSize.s12),

                              // Allergy items
                              if (_loading)
                                const EmrPanelShimmer(
                                  kind: EmrSkeleton.paragraph,
                                  count: 4,
                                  height: 100,
                                  padding: EdgeInsets.symmetric(vertical: AppPadding.p10),
                                )
                              else if (_loadError != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: AppPadding.p10),
                                  child: InkWell(
                                    onTap: _refresh,
                                    child: Text('$_loadError Tap to retry.',
                                        style: TextStyle(
                                            fontSize: FontSize.s11,
                                            color: ColorManager.red)),
                                  ),
                                )
                              else if (_allergies.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: AppPadding.p10),
                                  child: Text('No allergies recorded',
                                      style: TextStyle(
                                          fontSize: FontSize.s11,
                                          color: ColorManager.darkgrey)),
                                ),
                              ..._allergies.map((allergy) => Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppPadding.p10),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    _CheckboxRow(
                                      label: allergy.allergen,
                                      value: _selected.contains(allergy.allergyId),
                                      onChanged: (val) => setState(() {
                                        if (val ?? false) {
                                          _selected.add(allergy.allergyId);
                                        } else {
                                          _selected.remove(allergy.allergyId);
                                        }
                                      }),
                                    ),
                                    if (allergy.reaction.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            left: AppPadding.p24,
                                            top: AppPadding.p4),
                                        child: Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                allergy.reaction,
                                                style: TextStyle(
                                                  fontSize: FontSize.s11,
                                                  color: ColorManager.darkgrey,
                                                ),
                                              ),
                                            ),
                                            if (_selected.contains(allergy.allergyId)) ...[
                                              const SizedBox(width: AppSize.s8),
                                              InkWell(
                                                onTap: _busy ? null : () => _remove(allergy),
                                                child: Icon(
                                                  Icons.delete_outline,
                                                  size: AppSize.s14,
                                                  color: ColorManager.grey,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      )
                                    else if (_selected.contains(allergy.allergyId))
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            left: AppPadding.p24,
                                            top: AppPadding.p4),
                                        child: InkWell(
                                          onTap: _busy ? null : () => _remove(allergy),
                                          child: Icon(
                                            Icons.delete_outline,
                                            size: AppSize.s14,
                                            color: ColorManager.grey,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              )),

                              const SizedBox(height: AppSize.s8),

                              // Run Interactions button
                              ElevatedButton(
                                onPressed: _runInteractions,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: ColorManager.blueprime,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: AppPadding.p16,
                                      vertical: AppPadding.p10),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(AppSize.s20)),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'Run Interactions',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: FontSize.s11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Vertical divider
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(
                            horizontal: AppPadding.p16),
                        color: Colors.grey.shade300,
                      ),

                      // ── RIGHT: Form fields ──────────────────────
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: AppPadding.p10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Allergy field
                              _FormField(
                                label: 'Allergy*',
                                child: TextField(
                                  controller: _allergyController,
                                  style: TextStyle(
                                    fontSize: FontSize.s12,
                                    color: ColorManager.darkgrey,
                                  ),
                                  decoration: _inputDecoration(
                                      'type allergy and select from list'),
                                ),
                              ),

                              const SizedBox(height: AppSize.s16),

                              // Start Date field
                              _FormField(
                                label: 'Start Date*',
                                child: TextField(
                                  controller: _dateController,
                                  readOnly: true,
                                  onTap: _pickDate,
                                  style: TextStyle(
                                    fontSize: FontSize.s12,
                                    color: ColorManager.mediumgrey,
                                  ),
                                  decoration: _inputDecoration('mm/dd/yyyy')
                                      .copyWith(
                                    suffixIcon: Icon(Icons.calendar_today_outlined,
                                        size: AppSize.s16,
                                        color: ColorManager.blueprime),
                                  ),
                                ),
                              ),

                              const SizedBox(height: AppSize.s16),

                              // Reaction field
                              _FormField(
                                label: 'Reaction*',
                                child: TextField(
                                  controller: _reactionController,
                                  style: TextStyle(
                                    fontSize: FontSize.s12,
                                    color: ColorManager.darkgrey,
                                  ),
                                  decoration: _inputDecoration('enter text'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Bottom action buttons ─────────────────────────
                Padding(
                  padding:
                  const EdgeInsets.symmetric(vertical: AppPadding.p12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _OutlinedPillButton(
                        label: 'Cancel',
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: AppSize.s10),
                      _FilledPillButton(
                        label: _busy ? 'Saving...' : 'Save',
                        onTap: _busy ? () {} : _saveAndClose,
                      ),
                      const SizedBox(width: AppSize.s10),
                      _FilledPillButton(
                        label: 'Save & Add Additional',
                        onTap: _busy ? () {} : _saveAndAdd,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
      TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p10, vertical: AppPadding.p10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSize.s6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSize.s6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSize.s6),
        borderSide: BorderSide(color: ColorManager.blueprime, width: 1.5),
      ),
    );
  }
}

// ── Form Field (label + input row) ───────────────────────────────────────────
class _FormField extends StatelessWidget {
  final String label;
  final Widget child;

  const _FormField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              fontSize: FontSize.s11,
              fontWeight: FontWeight.w600,
              color: ColorManager.darkgrey,
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

// ── Checkbox Row ─────────────────────────────────────────────────────────────
class _CheckboxRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;

  const _CheckboxRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Container(
            width: AppSize.s16,
            height: AppSize.s16,
            decoration: BoxDecoration(
              color: value ? ColorManager.blueprime : Colors.white,
              borderRadius: BorderRadius.circular(AppSize.s3),
              border: Border.all(
                color: value ? ColorManager.blueprime : Colors.grey.shade400,
                width: 1.5,
              ),
            ),
            child: value
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: AppSize.s10),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s12,
                fontWeight: FontWeight.w600,
                color: ColorManager.darkgrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Pill Buttons ─────────────────────────────────────────────────────────────
class _OutlinedPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlinedPillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: ColorManager.blueprime),
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p20, vertical: AppPadding.p8),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.s20)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: ColorManager.blueprime,
          fontSize: FontSize.s12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FilledPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FilledPillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: ColorManager.blueprime,
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p20, vertical: AppPadding.p10),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.s20)),
        elevation: 0,
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: FontSize.s12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}