import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/allergy_order_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/pending_order_dialog.dart';

/// Create Order with no allergy added, changed or removed since its order.
const String kNoAllergyChanges =
    'No allergy changes to order: add, change or remove an allergy first.';

/// Width of the Edit and Delete icon columns of a Current Allergies row.
const double _kRowIconSlot = 22;

/// Asked before an allergy is removed. One with a physician order is ended
/// (it stays in history and its removal needs an order); one never ordered
/// is deleted for good.
String removeAllergyQuestion(String allergen, {required bool ordered}) => ordered
    ? 'Remove $allergen? It has a physician order, so it is ended today, stays in the allergy history, and its removal needs an order.'
    : 'Delete $allergen? It has no physician order, so it is deleted for good.';

/// Tooltip on the locked allergy name while editing one.
const String kAllergyNameLocked = 'To change the allergy, remove it and add the new one.';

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
  final Future<int> Function(int? combineWith, List<int> allergyIds)? createOrder;
  @visibleForTesting
  final Future<String> Function(int patientFormId)? writeInOrder;

  /// Replace the allergies list / save APIs in tests.
  @visibleForTesting
  final Future<List<PocAllergyData>> Function()? loadAllergies;
  @visibleForTesting
  final Future<void> Function(String allergen, String reaction, String startDate)? saveAllergy;
  @visibleForTesting
  final Future<void> Function(int allergyId, String reaction, String startDate)? updateAllergy;
  @visibleForTesting
  final Future<void> Function(int allergyId)? removeAllergy;
  @visibleForTesting
  final Future<AllergyOrderStatus> Function()? loadOrderStatus;

  const PocAllergiesPopup(
      {super.key,
      required this.ptId,
      this.patientFormId,
      this.onOrderNote,
      this.openOrderForm,
      this.loadAllergies,
      this.saveAllergy,
      this.updateAllergy,
      this.removeAllergy,
      this.loadOrderStatus,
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

  /// The allergy being edited (its form is filled, its name locked); null
  /// while adding a new one.
  PocAllergyData? _editing;

  /// Which allergies need an order and each other one's latest order (the
  /// line under each allergy, like Add Medications).
  AllergyOrderStatus _status = const AllergyOrderStatus();

  /// Ticked for Create Order.
  final Set<int> _ticked = {};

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
      final status = await _loadStatus();
      if (!mounted) return;
      setState(() {
        _allergies = list;
        _status = status;
        // A ticked allergy that is gone (removed and ordered) is unticked.
        final listed = {for (final a in list) a.allergyId, for (final n in status.removedNeedingOrder) n.allergyId};
        _ticked.removeWhere((id) => !listed.contains(id));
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

  /// The order status; without it the allergies show no order line.
  Future<AllergyOrderStatus> _loadStatus() async {
    try {
      if (widget.loadOrderStatus != null) return await widget.loadOrderStatus!();
      if (widget.loadAllergies != null) return const AllergyOrderStatus(); // a test
      return await getAllergyOrderStatus(context, widget.ptId);
    } catch (_) {
      return const AllergyOrderStatus();
    }
  }

  /// Saves the form as a new allergy; returns false when it failed.
  Future<bool> _save() async {
    final allergen = _allergyController.text.trim();
    if (allergen.isEmpty) {
      showPocSnack(context, 'Enter the allergy.');
      return false;
    }
    final editing = _editing;
    if (editing != null && _reactionController.text.trim().isEmpty) {
      showPocSnack(context, 'Enter the reaction.');
      return false;
    }
    setState(() => _busy = true);
    try {
      final reaction = _reactionController.text.trim();
      final startDate = _date == null ? '' : DateFormat('yyyy-MM-dd').format(_date!);
      if (editing != null) {
        // Only the reaction and start date change; the name stays.
        await (widget.updateAllergy?.call(editing.allergyId, reaction, startDate) ??
            updatePocAllergy(context, editing.allergyId,
                reaction: reaction, startDate: startDate, patientFormId: widget.patientFormId));
      } else if (widget.saveAllergy != null) {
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
    _clearForm();
    await _refresh();
  }

  void _clearForm() {
    _allergyController.clear();
    _reactionController.clear();
    setState(() {
      _editing = null;
      _date = null;
      _dateController.clear();
    });
  }

  /// Edit: fills the form with [a]; its name is locked, the reaction and start
  /// date can change.
  void _openForEdit(PocAllergyData a) {
    final start = DateTime.tryParse(a.startDate);
    setState(() {
      _editing = a;
      _allergyController.text = a.allergen;
      _reactionController.text = a.reaction;
      _date = start;
      _dateController.text = start == null
          ? ''
          : '${start.month.toString().padLeft(2, '0')}/${start.day.toString().padLeft(2, '0')}/${start.year}';
    });
  }

  /// Delete: asks first, then ends the allergy (it stays in history).
  Future<void> _confirmRemove(PocAllergyData a) async {
    if (_busy) return;
    final ordered = _status.hasOrder(a.allergyId);
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ordered ? 'Remove allergy?' : 'Delete allergy?'),
        content: Text(removeAllergyQuestion(a.allergen, ordered: ordered)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ordered ? 'Remove' : 'Delete', style: TextStyle(color: ColorManager.red))),
        ],
      ),
    );
    if (sure == true && mounted) await _remove(a);
  }

  Future<void> _remove(PocAllergyData a) async {
    setState(() => _busy = true);
    try {
      await (widget.removeAllergy?.call(a.allergyId) ??
          removePocAllergy(context, a.allergyId, patientFormId: widget.patientFormId));
      if (_editing?.allergyId == a.allergyId) _clearForm();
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
    final pick = allergiesToOrderFrom(_ticked, _status);
    if (pick.problem != null) {
      showPocSnack(context, pick.problem!);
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
      final formId = await (widget.createOrder?.call(combineWith, pick.ids) ??
          createPocAllergyOrderForm(context, ptId: widget.ptId, combineWith: combineWith, allergyIds: pick.ids));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _ticked.removeAll(pick.ids);
      });
      await _refresh();
      if (!mounted) return;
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

            const sidebarWidth = 220.0;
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
                      fontSize: FontSize.s12, color: ColorManager.red)),
            ),
          )
        else if (_allergies.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: Text('No allergies recorded',
                style: TextStyle(
                    fontSize: FontSize.s12, color: ColorManager.darkgrey)),
          ),
        ..._allergies.map((allergy) => _allergyRow(
              id: allergy.allergyId,
              name: allergy.allergen,
              reaction: allergy.reaction,
              editing: _editing?.allergyId == allergy.allergyId,
              onEdit: allergy.isNkfa ? null : () => _openForEdit(allergy),
              onDelete: () => _confirmRemove(allergy),
            )),
        // Removed allergies whose removal still needs an order: listed so
        // they can be ticked (like a medication discontinued in Add Medications).
        ..._status.removedNeedingOrder.map((n) => _allergyRow(
              id: n.allergyId,
              name: n.allergen,
              reaction: n.reaction,
              removed: true,
            )),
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
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  /// One Current Allergies row: checkbox (for Create Order), name and
  /// reaction, Edit and Delete on the right in their own columns, and under
  /// it the order line: "Order created … View Order" or "*Needs Order".
  Widget _allergyRow({
    required int id,
    required String name,
    required String reaction,
    bool editing = false,
    bool removed = false,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final order = _status.ordered[id];
    final needs = _status.needs(id);
    final open = widget.openOrderForm;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppPadding.p10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: AppSize.s14,
                height: AppSize.s14,
                child: Checkbox(
                  key: Key('allergy-tick-$id'),
                  value: _ticked.contains(id),
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => v == true ? _ticked.add(id) : _ticked.remove(id)),
                  activeColor: ColorManager.blueprime,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(color: ColorManager.blueprime, width: 1.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.s2)),
                ),
              ),
              const SizedBox(width: AppSize.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: editing ? ColorManager.blueprime : ColorManager.darkgrey,
                        decoration: removed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (removed || reaction.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppPadding.p4),
                        child: Text(
                          removed ? 'Removed' : reaction,
                          style: TextStyle(
                            fontSize: FontSize.s12,
                            color: ColorManager.darkgrey,
                            fontStyle: removed ? FontStyle.italic : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Edit and Delete on the right, each in its own column so they
              // line up down the list (like Add Medications). No Known
              // Allergies cannot be edited, only removed; a removed one has neither.
              SizedBox(
                width: _kRowIconSlot,
                child: onEdit == null
                    ? null
                    : Tooltip(
                        message: 'Edit',
                        child: InkWell(
                          key: Key('allergy-edit-$id'),
                          onTap: _busy ? null : onEdit,
                          child: Icon(Icons.edit_outlined, size: AppSize.s14, color: ColorManager.blueprime),
                        ),
                      ),
              ),
              SizedBox(
                width: _kRowIconSlot,
                child: onDelete == null
                    ? null
                    : Tooltip(
                        message: 'Remove',
                        child: InkWell(
                          key: Key('allergy-delete-$id'),
                          onTap: _busy ? null : onDelete,
                          child: Icon(Icons.delete_outline, size: AppSize.s14, color: ColorManager.red),
                        ),
                      ),
              ),
            ],
          ),
          if (needs)
            Padding(
              padding: const EdgeInsets.only(left: AppSize.s22, top: AppSize.s2),
              child: Text(
                '*Needs Order',
                style: TextStyle(fontSize: FontSize.s12, color: ColorManager.red, fontStyle: FontStyle.italic),
              ),
            )
          else if (order != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSize.s22, top: AppSize.s2),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSize.s6,
                children: [
                  Icon(Icons.check_circle, size: AppSize.s12, color: ColorManager.greenDark),
                  Text(order.label,
                      style: TextStyle(
                          fontSize: FontSize.s12, color: ColorManager.greenDark, fontStyle: FontStyle.italic)),
                  if (open != null)
                    InkWell(
                      key: Key('allergy-view-order-$id'),
                      onTap: () => open(context, order.patientFormId),
                      child: Text('View Order',
                          style: TextStyle(
                              fontSize: FontSize.s12,
                              color: ColorManager.blueprime,
                              decoration: TextDecoration.underline)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAllergyForm(BuildContext context) {
    final editing = _editing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editing != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppPadding.p10),
            child: Row(
              children: [
                Expanded(
                  child: Text('Editing ${editing.allergen}: change its reaction or start date.',
                      style: TextStyle(fontSize: FontSize.s12, color: ColorManager.blueprime)),
                ),
                InkWell(
                  key: const Key('allergy-edit-done'),
                  onTap: _busy ? null : _clearForm,
                  child: Text('Add new instead',
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          color: ColorManager.blueprime,
                          decoration: TextDecoration.underline)),
                ),
              ],
            ),
          ),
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
        if (_editing != null) return const <String>[];
        try {
          return await searchPocAllergens(context, value.text.trim());
        } catch (_) {
          return const <String>[];
        }
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => _editing != null
          // Editing an allergy: its name stays. A different allergy is
          // Remove this one and add the new one.
          ? Tooltip(
              message: kAllergyNameLocked,
              child: TextField(
                key: const Key('allergy-name-locked'),
                controller: controller,
                readOnly: true,
                style: TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey),
                decoration: _inputDecoration('').copyWith(
                  suffixIcon: Icon(Icons.lock_outline, size: AppSize.s14, color: ColorManager.mediumgrey),
                  suffixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 20),
                ),
              ),
            )
          : TextField(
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
                              fontSize: FontSize.s12, color: ColorManager.darkgrey)),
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
      TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey),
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
              fontSize: FontSize.s12,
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
