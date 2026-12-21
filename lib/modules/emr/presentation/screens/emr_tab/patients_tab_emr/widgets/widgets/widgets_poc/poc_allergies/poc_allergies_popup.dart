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
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/pending_order_dialog.dart';

/// Create Order with no allergy added, changed or removed since its order.
const String kNoAllergyChanges =
    'No allergy changes to order: add, change or remove an allergy first.';

/// Plan of Care → Edit Allergies dialog. Current allergies come from
/// GET /patient-allergies, a removed one is ended with DELETE, a new one is
/// saved with POST. A new allergy changes the Plan of Care, so Create Order
/// (6.1) makes a Physician Order for the allergy changes, like Add
/// Medications: its S-BAR has the brief, the allergy and the medications it
/// conflicts with. Opened from an order, they are written in THAT order.
class PocAllergiesPopup extends StatefulWidget {
  final int ptId;

  /// Opened from a Physician Order (Plan of Care → Allergies): the allergies
  /// added or removed here are that order's, so deleting it takes them back,
  /// and they are written in it (never a second order).
  final int? patientFormId;

  /// Opened from an order: its S-BAR gets this allergy note (6.4).
  final void Function(String note)? onOrderNote;

  /// Create Order opens the Physician Order it started.
  final Future<void> Function(BuildContext context, int patientFormId)? openOrderForm;

  /// Replace the order APIs in tests.
  @visibleForTesting
  final Future<PendingPhysicianOrder?> Function()? findPendingOrder;
  @visibleForTesting
  final Future<int> Function(int? combineWith)? createOrder;
  @visibleForTesting
  final Future<String> Function(int patientFormId)? writeInOrder;

  /// Replace the allergies list / save APIs in tests.
  @visibleForTesting
  final Future<List<PocAllergyData>> Function()? loadAllergies;
  @visibleForTesting
  final Future<void> Function(String allergen, String reaction, String startDate)? saveAllergy;

  const PocAllergiesPopup(
      {super.key,
      required this.ptId,
      this.patientFormId,
      this.onOrderNote,
      this.openOrderForm,
      this.loadAllergies,
      this.saveAllergy,
      this.findPendingOrder,
      this.createOrder,
      this.writeInOrder});

  @override
  State<PocAllergiesPopup> createState() => _PocAllergiesPopupState();
}

class _PocAllergiesPopupState extends State<PocAllergiesPopup> {
  final TextEditingController _allergyController = TextEditingController();
  final FocusNode _allergyFocus = FocusNode();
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
      final load = widget.loadAllergies ??
          () => getPocAllergies(context, widget.ptId);
      final list = await load();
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
      final reaction = _reactionController.text.trim();
      final startDate = _date == null ? '' : DateFormat('yyyy-MM-dd').format(_date!);
      if (widget.saveAllergy != null) {
        await widget.saveAllergy!(allergen, reaction, startDate);
      } else {
        await createPocAllergy(
          context,
          ptId: widget.ptId,
          allergen: allergen,
          reaction: reaction,
          startDate: startDate,
          patientFormId: widget.patientFormId,
        );
      }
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

  /// Save and Save & Add Additional: the allergy is added to Current
  /// Allergies on the left, the form is cleared for the next one, and the
  /// popup stays open (client, Dec 18 2026: Save must not close it). Cancel
  /// or X closes it.
  Future<void> _saveAndAdd() async {
    if (!await _save() || !mounted) return;
    await _writeInOrder();
    if (!mounted) return;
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
      await removePocAllergy(context, a.allergyId, patientFormId: widget.patientFormId);
      _selected.remove(a.allergyId);
      if (mounted) setState(() => _busy = false);
      await _writeInOrder();
      await _refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showPocSnack(context, e.toString());
      }
    }
  }

  int? get _orderFormId {
    final id = widget.patientFormId;
    return id != null && id > 0 ? id : null;
  }

  /// Opened from an order: the allergy changes are written in it and its
  /// S-BAR gets the new allergy part. Returns the note ('' for none).
  Future<String> _writeInOrder() async {
    final formId = _orderFormId;
    if (formId == null) return '';
    try {
      final note = await (widget.writeInOrder?.call(formId) ??
          addAllergiesToPhysicianOrder(context, patientFormId: formId));
      if (note.isNotEmpty) widget.onOrderNote?.call(note);
      return note;
    } catch (e) {
      if (mounted) showPocSnack(context, e.toString());
      return '';
    }
  }

  /// Create Order (6.1): one Physician Order for the allergy changes; with a
  /// pending order, Combine (today's) or Create new order (5.3.1). Opened
  /// from an order, they are written in that order.
  Future<void> _createOrder() async {
    if (_busy) return;
    if (_orderFormId != null) {
      setState(() => _busy = true);
      final note = await _writeInOrder();
      if (!mounted) return;
      setState(() => _busy = false);
      showPocSnack(context, note.isEmpty ? kNoAllergyChanges : 'Written in this Physician Order.',
          error: note.isEmpty);
      return;
    }
    setState(() => _busy = true);
    PendingPhysicianOrder? pending;
    try {
      pending = await (widget.findPendingOrder?.call() ??
          getPendingPhysicianOrder(context, widget.ptId));
    } catch (_) {
      pending = null; // Cannot check: a new order.
    }
    if (!mounted) return;
    int? combineWith;
    if (pending != null) {
      final choice = await askPendingOrder(context, date: pending.date, sameDay: pending.sameDay);
      if (!mounted) return;
      if (choice == null) {
        setState(() => _busy = false);
        return;
      }
      if (choice == PendingOrderChoice.combine) combineWith = pending.patientFormId;
    }
    try {
      final formId = await (widget.createOrder?.call(combineWith) ??
          createPocAllergyOrderForm(context, ptId: widget.ptId, combineWith: combineWith));
      if (!mounted) return;
      setState(() => _busy = false);
      showPocSnack(
          context,
          combineWith != null
              ? 'Added to the pending Physician Order of ${pendingOrderUsDate(pending!.date)}.'
              : 'Physician Order created. It is in the chart under Physician Orders.',
          error: false);
      final open = widget.openOrderForm;
      if (open != null && formId > 0) await open(context, formId);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showPocSnack(context, e.toString());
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
    _allergyFocus.dispose();
    _dateController.dispose();
    _reactionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: 850,
      height: double.infinity,
      fitContent: true,
      bodyPadding: const EdgeInsets.all(AppPadding.p24),
      title: "Edit Allergies",
      body: [
        LayoutBuilder(
          builder: (context, constraints) {
            final currentAllergies = _buildCurrentAllergies();
            final form = _buildAllergyForm(context);
            if (constraints.maxWidth < 580) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  currentAllergies,
                  const SizedBox(height: AppSize.s16),
                  form,
                ],
              );
            }

            const sidebarWidth = 170.0;
            const dividerWidth = 40.0;
            return Stack(
              children: [
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: sidebarWidth,
                  width: dividerWidth,
                  child: VerticalDivider(
                    thickness: 1,
                    color: Colors.grey.shade300,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: sidebarWidth, child: currentAllergies),
                    const SizedBox(width: dividerWidth),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 490),
                          child: form,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCurrentAllergies() {
    return Column(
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
                      fontSize: FontSize.s11, color: ColorManager.red)),
            ),
          )
        else if (_allergies.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: Text('No allergies recorded',
                style: TextStyle(
                    fontSize: FontSize.s11, color: ColorManager.darkgrey)),
          ),
        ..._allergies.map((allergy) {
          final selected = _selected.contains(allergy.allergyId);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CheckboxRow(
                  label: allergy.allergen,
                  value: selected,
                  onChanged: (val) => setState(() {
                    if (val ?? false) {
                      _selected.add(allergy.allergyId);
                    } else {
                      _selected.remove(allergy.allergyId);
                    }
                  }),
                ),
                if (allergy.reaction.isNotEmpty || selected)
                  Padding(
                    padding: const EdgeInsets.only(
                        left: AppPadding.p24, top: AppPadding.p4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            allergy.reaction,
                            style: TextStyle(
                              fontSize: FontSize.s11,
                              color: ColorManager.darkgrey,
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: AppSize.s8),
                          InkWell(
                            onTap: _busy ? null : () => _remove(allergy),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.delete_outline,
                                size: AppSize.s18,
                                color: ColorManager.grey,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: AppSize.s8),
        ElevatedButton(
          onPressed: _busy ? null : _createOrder,
          style: ElevatedButton.styleFrom(
            backgroundColor: ColorManager.blueprime,
            padding: const EdgeInsets.symmetric(
                horizontal: AppPadding.p16, vertical: AppPadding.p10),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSize.s20)),
            elevation: 0,
          ),
          child: const Text(
            'Create Order',
            style: TextStyle(
              color: Colors.white,
              fontSize: FontSize.s11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAllergyForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FormField(
          label: 'Allergy*',
          child: _allergyField(),
        ),
        const SizedBox(height: AppSize.s12),
        _FormField(
          label: 'Start Date*',
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 152,
              child: TextField(
                controller: _dateController,
                readOnly: true,
                onTap: _pickDate,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  color: ColorManager.mediumgrey,
                ),
                decoration: _inputDecoration('mm/dd/yyyy').copyWith(
                  suffixIconConstraints: const BoxConstraints(minWidth: 34),
                  suffixIcon: Icon(Icons.calendar_today_outlined,
                      size: AppSize.s16, color: ColorManager.blueprime),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSize.s12),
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
        const SizedBox(height: 40),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSize.s8,
          runSpacing: AppSize.s8,
          children: [
            _OutlinedPillButton(
              label: 'Cancel',
              onTap: () => Navigator.pop(context),
            ),
            _FilledPillButton(
              label: _busy ? 'Saving...' : 'Save',
              onTap: _busy ? () {} : _saveAndAdd,
            ),
            _FilledPillButton(
              label: 'Save & Add Additional',
              onTap: _busy ? () {} : _saveAndAdd,
            ),
          ],
        ),
      ],
    );
  }

  /// Allergy: common allergens and those used in this agency, filtered as
  /// you type (the whole list on focus or the arrow); any other can be typed.
  Widget _allergyField() {
    return RawAutocomplete<String>(
      textEditingController: _allergyController,
      focusNode: _allergyFocus,
      optionsBuilder: (value) async {
        try {
          return await searchPocAllergens(context, value.text.trim());
        } catch (_) {
          return const <String>[];
        }
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextField(
        controller: controller,
        focusNode: focusNode,
        style: TextStyle(
          fontSize: FontSize.s12,
          color: ColorManager.darkgrey,
        ),
        decoration: _inputDecoration('type allergy and select from list').copyWith(
          suffixIcon: InkWell(
            onTap: () {
              if (focusNode.hasFocus) focusNode.unfocus();
              focusNode.requestFocus();
            },
            child: Icon(Icons.arrow_drop_down,
                size: AppSize.s18, color: ColorManager.darkgrey),
          ),
          suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 20),
        ),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(AppSize.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 220),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in options)
                  InkWell(
                    onTap: () => onSelected(o),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppPadding.p10, vertical: AppPadding.p8),
                      child: Text(o,
                          style: TextStyle(
                              fontSize: FontSize.s11, color: ColorManager.darkgrey)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      isDense: true,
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