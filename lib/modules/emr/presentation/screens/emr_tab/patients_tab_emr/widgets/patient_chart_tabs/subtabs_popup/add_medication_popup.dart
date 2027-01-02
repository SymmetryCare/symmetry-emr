import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/dose_types.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/pending_order_dialog.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

// ── Reusable TextField ────────────────────────────────────────────────────────
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffixIcon;
  final FocusNode? focusNode;

  /// Text and hint size; 11 unless a popup needs to match 12 px labels.
  final double fontSize;

  /// For a narrow pick-only field: less space at the sides, [suffixIcon] at
  /// its own width (48 px otherwise), and no text selection.
  final bool compactSuffix;

  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.readOnly = false,
    this.onTap,
    this.suffixIcon,
    this.focusNode,
    this.fontSize = FontSize.s11,
    this.compactSuffix = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        readOnly: readOnly,
        enableInteractiveSelection: compactSuffix ? false : null,
        onTap: onTap,
        style: TextStyle(
          fontSize: fontSize,
          color: ColorManager.darkgrey,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: fontSize,
            color: ColorManager.mediumgrey,
          ),
          suffixIcon: suffixIcon,
          suffixIconConstraints: compactSuffix
              ? const BoxConstraints(minWidth: AppSize.s18, minHeight: AppSize.s30)
              : null,
          contentPadding: EdgeInsets.symmetric(
            horizontal: compactSuffix ? 4 : AppPadding.p8,
            vertical: AppPadding.p8,
          ),
          constraints: const BoxConstraints(
            minHeight: AppSize.s35,
            maxHeight: AppSize.s35,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSize.s4),
            borderSide: BorderSide(color: ColorManager.grey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSize.s4),
            borderSide: BorderSide(color: ColorManager.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSize.s4),
            borderSide: BorderSide(color: ColorManager.grey),
          ),
        ),
      ),
    );
  }
}

// ── Main Popup ────────────────────────────────────────────────────────────────
/// The calls that write medications and their order; replaced in tests.
class MedicationWrites {
  const MedicationWrites();

  Future<int?> create(BuildContext context, Map<String, dynamic> body) =>
      createPocMedication(context, body);

  Future<void> update(BuildContext context, int id, Map<String, dynamic> body) =>
      updatePocMedication(context, id, body);

  Future<PocMedicationData?> discontinue(BuildContext context, int id, String date) =>
      discontinuePocMedication(context, id, date: date);

  Future<int> order(BuildContext context,
          {required int ptId, required List<int> medicationIds, int? combineWith}) =>
      createPocMedicationsOrderForm(context,
          ptId: ptId, medicationIds: medicationIds, combineWith: combineWith);
}

/// Plan of Care → Medications → Add Medications. Existing / New add a
/// medication (POST /patient-medications); Changed changes the one ticked
/// current medication (PATCH /patient-medications/:id); Discontinue stops it
/// (POST /patient-medications/:id/discontinue).
///
/// Save keeps the popup open. What needs an order (New, Discontinue, and a
/// changed name, dose or frequency) only waits on the left, ticked, with
/// *Needs Order: nothing is written until Create Order, which saves the
/// ticked ones, starts ONE Physician Order for them and opens it. The popup
/// can be closed at any time; it first warns about what would be lost.
/// An Existing medication, or a change that needs no order, is written on
/// Save. From a Physician Order everything is: that order is being written.
/// Pops `true` when anything was written, so the list behind it reloads.
class AddMedicationPopup extends StatefulWidget {
  final int ptId;

  /// Replaces the drug search API in tests.
  @visibleForTesting
  final Future<List<DrugOption>> Function(String q)? searchDrugs;

  /// Replaces GET /drugs/dose-types in tests.
  @visibleForTesting
  final Future<List<DoseType>> Function()? loadDoseTypes;

  /// Replaces the current medications + their orders APIs in tests.
  @visibleForTesting
  final Future<(PocMedicationList, List<dynamic>)> Function()? loadCurrent;

  /// Opens on this medication as Changed (a medication's popup → Change).
  final int? changeMedicationId;

  /// Opens the Physician Order form Create Order started (its patientFormId).
  final Future<void> Function(BuildContext context, int patientFormId)? openOrderForm;

  /// Opened from a Physician Order ("Edit Medications" under Order Type):
  /// that order is the one being written, so there is no Create Order and
  /// closing always goes back to it.
  final bool fromOrder;

  /// From a Physician Order: that order's patientFormId. What is added,
  /// changed or discontinued here and needs an order is written in it (5.2.7).
  final int? orderFormId;

  /// From a Physician Order: the order's new medication note (medication
  /// lines + drug interactions) for its S-BAR, after each write.
  final void Function(String note)? onOrderNote;

  /// Replaces the write-in-the-order API in tests.
  @visibleForTesting
  final Future<String> Function(int orderFormId, List<int> medicationIds)? writeInOrder;

  /// Replaces GET /physician-orders/pending in tests (Create Order, 5.3.1).
  @visibleForTesting
  final Future<PendingPhysicianOrder?> Function()? findPendingOrder;

  @visibleForTesting
  final MedicationWrites writes;

  const AddMedicationPopup({super.key, required this.ptId, this.writes = const MedicationWrites(), this.searchDrugs, this.loadDoseTypes, this.openOrderForm, this.changeMedicationId, this.fromOrder = false, this.orderFormId, this.onOrderNote, this.writeInOrder, this.findPendingOrder, this.loadCurrent});

  @override
  State<AddMedicationPopup> createState() => _AddMedicationPopupState();
}

/// Width of the Edit and Delete icon columns of a Current Medications row.
const double _kRowIconSlot = 22;

class _AddMedicationPopupState extends State<AddMedicationPopup> {
  MedicationStatusType _selectedStatus = MedicationStatusType.existing;

  /// The patient's medications as the backend has them.
  List<PocMedicationData> _server = const [];

  /// Waiting for Create Order, by medication id (below 0: a new one).
  final Map<int, MedicationDraft> _drafts = {};
  int _nextDraftId = -1;

  /// What the list shows: [_server] with the drafts in place.
  List<PocMedicationData> _current = const [];
  Map<int, MedicationOrderInfo> _orders = const {};
  /// Ordered with Create Order in this popup.
  final Set<int> _orderedHere = {};

  /// The order that still covers [m]: the backend's order dates, plus what
  /// was changed or ordered in this popup (see [orderCovering]).
  MedicationOrderInfo? _covering(PocMedicationData m) =>
      orderCovering(m, _orders, changedHere: _changedHere, orderedHere: _orderedHere);

  /// Whether [m] shows Needs order.
  bool _needsOrder(PocMedicationData m) =>
      medicationNeedsOrder(m, _orders, changedHere: _changedHere, orderedHere: _orderedHere);
  final Set<int> _checked = {};
  bool _loadingCurrent = true;
  bool _changeOpened = false;
  String? _loadError;

  bool _saving = false;
  bool _savedAny = false;

  /// Medications added, changed or discontinued in this popup, and written.
  final Set<int> _touched = {};

  /// [_touched], and the ones still waiting for Create Order.
  Set<int> get _changedHere => {..._touched, ..._drafts.keys};

  /// Medications discontinued in this popup, kept on the list for their order.
  final Map<int, PocMedicationData> _discontinuedNow = {};

  /// The form as it was last cleared or filled in from a medication.
  String _formStart = '';

  String get _formNow => [
        for (final c in [
          _medicationController,
          _startDateController,
          _endDateController,
          _doseController,
          _doseTypeController,
          _frequencyController,
          _indicationController,
          _specialInstructionsController,
        ])
          c.text.trim(),
        _purposeChecked,
        _directionsChecked,
        _sideEffectsChecked,
      ].join('\n');

  bool get _formTyped => _formNow != _formStart;

  /// What closing now would lose; null when nothing.
  String? get _leaveWarning {
    final noOrder = widget.fromOrder
        ? const <int>{}
        : medicationsToWarnAbout(_server, _orders,
                changedHere: _touched, orderedHere: _orderedHere)
            .where((id) => _touched.contains(id) && !_orderedHere.contains(id))
            .toSet();
    return leaveMedicationsWarning(
      drafts: _drafts.values,
      typed: _formTyped,
      savedNoOrder: [for (final m in _server) if (noOrder.contains(m.id)) m.name],
    );
  }

  /// The ticked medication whose name is locked: Changed / Discontinue edit
  /// that medication, and a different drug or strength is a new one (5.1.3).
  bool get _nameLocked =>
      (_selectedStatus == MedicationStatusType.changed ||
          _selectedStatus == MedicationStatusType.discontinued) &&
      _singleChecked != null;

  bool _asking = false;

  /// Cancel, X, Esc or a click outside: closes the popup, first warning about
  /// what would be lost. Not while it is saving.
  Future<void> _tryClose() async {
    if (_asking || _saving) return;
    final warning = _leaveWarning;
    if (warning != null) {
      _asking = true;
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => ConfirmPopup(
          title: 'Leave without saving?',
          message: warning,
          confirmText: 'Leave',
          cancelText: 'Stay',
          danger: true,
          onConfirm: () => Navigator.of(ctx).pop(true),
        ),
      );
      _asking = false;
      if (leave != true || !mounted) return;
    }
    Navigator.pop(context, _savedAny);
  }
  String? _message;
  bool _messageIsError = false;

  final TextEditingController _medicationController = TextEditingController();

  /// Current Medications scrolls on its own; Create Order stays under it.
  final ScrollController _currentScroll = ScrollController();
  final FocusNode _medicationFocus = FocusNode();
  final GlobalKey _medicationFieldKey = GlobalKey();
  bool _medicationListLoading = false;
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _doseController = TextEditingController();
  final GlobalKey _doseTypeFieldKey = GlobalKey();
  final TextEditingController _doseTypeController = TextEditingController();
  DoseType? _pickedDoseType;

  /// The dose type; setting it also shows it in its field.
  DoseType? get _doseType => _pickedDoseType;
  set _doseType(DoseType? type) {
    _pickedDoseType = type;
    _doseTypeController.text = type?.label ?? '';
  }

  /// Every dose type, for a medication that is not in the medication list.
  List<DoseType> _allDoseTypes = kDoseTypes;

  /// Whether the backend takes the dose's amount and type (it answered
  /// GET /drugs/dose-types); one that does not takes the dose as text only.
  bool _doseFields = false;

  /// The medication picked from the list, until its name is edited.
  DrugOption? _picked;

  /// What the dose type dropdown offers: the dose types of the medication
  /// being changed or picked, else all of them.
  List<DoseType> get _doseTypes {
    final own = _nameLocked ? _singleChecked!.doseTypes : _picked?.doseTypes ?? const <DoseType>[];
    return own.isEmpty ? _allDoseTypes : own;
  }
  final TextEditingController _frequencyController = TextEditingController();
  final GlobalKey _frequencyFieldKey = GlobalKey();
  final TextEditingController _indicationController = TextEditingController();
  final TextEditingController _specialInstructionsController =
  TextEditingController();

  bool _purposeChecked = false;
  bool _directionsChecked = false;
  bool _sideEffectsChecked = false;

  @override
  void initState() {
    super.initState();
    _medicationController.addListener(_onMedicationText);
    _formStart = _formNow;
    _loadCurrent();
    _loadDoseTypes();
  }

  Future<void> _loadDoseTypes() async {
    try {
      final all = await (widget.loadDoseTypes?.call() ?? getPocDoseTypes(context));
      if (!mounted || all.isEmpty) return;
      setState(() {
        _allDoseTypes = all;
        _doseFields = true;
      });
    } catch (_) {
      // Not on this backend yet: the built-in list, and the dose as text.
    }
  }

  /// A picked medication whose name is then edited is another medication:
  /// its dose type goes too.
  void _onMedicationText() {
    final picked = _picked;
    if (picked == null || _medicationController.text == picked.name) return;
    setState(() {
      _picked = null;
      _doseType = null;
    });
  }

  /// [drug] was picked from the list: only its dose types are offered, and
  /// the only one is filled in.
  void _onDrugPicked(DrugOption drug) => setState(() {
        _picked = drug;
        final types = _doseTypes;
        if (!types.contains(_doseType)) _doseType = types.length == 1 ? types.first : null;
      });

  @override
  void dispose() {
    _medicationController.dispose();
    _currentScroll.dispose();
    _medicationFocus.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _doseController.dispose();
    _doseTypeController.dispose();
    _frequencyController.dispose();
    _indicationController.dispose();
    _specialInstructionsController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    setState(() {
      _loadingCurrent = true;
      _loadError = null;
    });
    try {
      final results = widget.loadCurrent != null
          ? await widget.loadCurrent!().then((r) => [r.$1, r.$2])
          : await Future.wait([
              getPocMedications(context, widget.ptId),
              getPocOrders(context, widget.ptId),
            ]);
      if (!mounted) return;
      _server = currentMedications((results[0] as PocMedicationList).data,
          keep: _discontinuedNow);
      final meds = withDrafts(_server, _drafts);
      setState(() {
        _current = meds;
        _orders = medicationOrdersFrom(results[1] as List<dynamic>);
        _checked.removeWhere((id) => !meds.any((m) => m.id == id));
        // What was just added, changed or discontinued is ticked for its order.
        _checked.addAll([
          for (final id in medicationsNeedingOrder(meds, _orders,
              changedHere: _changedHere, orderedHere: _orderedHere))
            if (_changedHere.contains(id)) id
        ]);
        _loadingCurrent = false;
        // Opened from a medication's Change: Changed, on that medication.
        final change = widget.changeMedicationId;
        if (!_changeOpened && change != null && meds.any((m) => m.id == change)) {
          _changeOpened = true;
          _selectedStatus = MedicationStatusType.changed;
          _checked
            ..clear()
            ..add(change);
          _prefillFromChecked();
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCurrent = false;
        _loadError = '$e';
      });
    }
  }

  /// The one ticked medication, when exactly one is ticked.
  PocMedicationData? get _singleChecked {
    if (_checked.length != 1) return null;
    final id = _checked.first;
    for (final m in _current) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Changed / Discontinue: the form starts from the ticked medication.
  void _prefillFromChecked() {
    final m = _singleChecked;
    if ((_selectedStatus != MedicationStatusType.changed &&
            _selectedStatus != MedicationStatusType.discontinued) ||
        m == null) {
      return;
    }
    _picked = null;
    _medicationController.text = m.name;
    // A dose that is not one amount and one type stays in the box as it is.
    final dose = parseDose(m.dose);
    _doseType = m.doseType ?? dose?.type;
    _doseController.text = m.doseType != null && m.doseAmount.isNotEmpty
        ? m.doseAmount
        : dose?.amount ?? m.dose;
    _frequencyController.text = m.frequency;
    _indicationController.text = m.indication;
    _specialInstructionsController.text = m.specialInstructions;
    _startDateController.text = usFromIsoDate(m.startDate);
    _endDateController.clear();
    _formStart = _formNow;
  }

  void _clearForm() {
    _picked = null;
    _doseType = null;
    for (final c in [
      _medicationController,
      _startDateController,
      _endDateController,
      _doseController,
      _frequencyController,
      _indicationController,
      _specialInstructionsController,
    ]) {
      c.clear();
    }
    _purposeChecked = false;
    _directionsChecked = false;
    _sideEffectsChecked = false;
    _formStart = _formNow;
  }

  MedicationForm get _form => MedicationForm(
        name: _medicationController.text,
        startDate: _startDateController.text,
        endDate: _endDateController.text,
        dose: _doseController.text,
        doseType: _doseType,
        doseTypes: _doseTypes,
        frequency: _frequencyController.text,
        indication: _indicationController.text,
        specialInstructions: _specialInstructionsController.text,
        purpose: _purposeChecked,
        directions: _directionsChecked,
        sideEffects: _sideEffectsChecked,
      );

  /// Under a medication that has an order: "Order created 12/18/2026" and,
  /// when its order form is known, "View Order" to open it.
  Widget _orderedTag(MedicationOrderInfo order) {
    final open = widget.openOrderForm;
    final formId = order.patientFormId;
    return Padding(
      padding: const EdgeInsets.only(left: AppSize.s20, top: AppSize.s2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSize.s6,
        children: [
          Icon(Icons.check_circle, size: AppSize.s10, color: ColorManager.greenDark),
          Text(order.label,
              style: TextStyle(
                  fontSize: FontSize.s9,
                  color: ColorManager.greenDark,
                  fontStyle: FontStyle.italic)),
          if (open != null && formId != null)
            InkWell(
              onTap: () => open(context, formId),
              child: Text('View Order',
                  style: TextStyle(
                      fontSize: FontSize.s9,
                      color: ColorManager.blueprime,
                      decoration: TextDecoration.underline)),
            ),
        ],
      ),
    );
  }

  void _say(String text, {bool error = false}) => setState(() {
        _message = text;
        _messageIsError = error;
      });

  /// Save: what needs an order waits in the list for Create Order; the rest
  /// (Existing, a change that needs no order, and everything from a Physician
  /// Order) is written now. The form is cleared for the next one and the
  /// popup stays open ([close] is kept for the buttons).
  Future<void> _save({required bool close}) async {
    if (_saving) return;
    final discontinuing = _selectedStatus == MedicationStatusType.discontinued;
    final changing = _selectedStatus == MedicationStatusType.changed || discontinuing
        ? _singleChecked
        : null;
    final draft = changing == null ? null : _drafts[changing.id];
    // The medication as the backend has it: none for a new one still waiting.
    final saved = changing == null
        ? null
        : _server.where((m) => m.id == changing.id).firstOrNull;
    if (draft != null && draft.isNew && discontinuing) {
      _removeDraft(draft); // Never saved: nothing to discontinue.
      return;
    }
    if (draft?.kind == MedicationStatusType.discontinued && !discontinuing) {
      _say('${changing!.name} is being discontinued. Undo that first to change it.',
          error: true);
      return;
    }
    final form = _form;
    final status =
        draft != null && draft.isNew ? MedicationStatusType.new_ : _selectedStatus;
    final problem = medicationFormError(form, status,
        changingId: changing?.id, savedDose: saved?.dose ?? changing?.dose);
    if (problem != null) {
      _say(problem, error: true);
      return;
    }
    final Map<String, dynamic> body = discontinuing
        ? {'date': isoFromUsDate(form.endDate)!}
        : mergeDraftBody(
            draft?.body,
            medicationBody(form, status,
                ptId: widget.ptId,
                savedDose: saved?.dose,
                doseFields: _doseFields,
                rxcui: _picked?.rxcui));
    final orderedChange = discontinuing ||
        (saved == null
            ? status != MedicationStatusType.existing
            : changeNeedsOrder(saved, form));
    if (!widget.fromOrder && orderedChange) {
      final id = changing?.id ?? _nextDraftId--;
      _addDraft(MedicationDraft(
        kind: discontinuing
            ? MedicationStatusType.discontinued
            : saved == null
                ? MedicationStatusType.new_
                : MedicationStatusType.changed,
        shown: discontinuing
            ? discontinuedMedication(saved!)
            : draftMedication(form,
                id: id,
                pocStatus: saved == null ? 'new' : 'changed',
                base: changing,
                savedDose: saved?.dose),
        body: body,
      ));
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      if (discontinuing) {
        await _writeDiscontinue(saved!, body['date'] as String);
      } else if (saved != null) {
        await widget.writes.update(context, saved.id, body);
        // Changed back to what it was: it no longer waits for an order.
        _drafts.remove(saved.id);
        if (orderedChange) _markWritten(saved.id);
      } else {
        final id = await widget.writes.create(context, body);
        if (id != null) _touched.add(id);
      }
      _savedAny = true;
      if (!mounted) return;
      setState(() {
        _clearForm();
        _checked.clear();
        _saving = false;
      });
      _say(savedMedicationMessage(
          discontinued: discontinuing,
          changed: changing != null,
          existing: _selectedStatus == MedicationStatusType.existing,
          fromOrder: widget.fromOrder,
          changeNeedsOrder: saved == null || orderedChange));
      await _loadCurrent();
      if (widget.fromOrder) await _writeInOrder();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _say('$e', error: true);
    }
  }

  void _markWritten(int id) {
    _touched.add(id);
    _orderedHere.remove(id);
  }

  Future<void> _writeDiscontinue(PocMedicationData m, String date) async {
    final stopped = await widget.writes.discontinue(context, m.id, date);
    _discontinuedNow[m.id] = stopped ?? discontinuedMedication(m);
    _markWritten(m.id);
  }

  /// Puts [draft] in the list, ticked for Create Order with the others.
  void _addDraft(MedicationDraft draft) {
    setState(() {
      _drafts[draft.shown.id] = draft;
      _orderedHere.remove(draft.shown.id);
      _current = withDrafts(_server, _drafts);
      _clearForm();
      _checked
        ..clear()
        ..addAll([
          for (final id in medicationsNeedingOrder(_current, _orders,
              changedHere: _changedHere, orderedHere: _orderedHere))
            if (_changedHere.contains(id)) id
        ]);
    });
    _say(draftMedicationMessage(draft));
  }

  /// Takes back what was done to one medication, before its order is made.
  void _removeDraft(MedicationDraft draft) {
    final id = draft.shown.id;
    setState(() {
      if (_checked.length == 1 && _checked.contains(id)) _clearForm();
      _drafts.remove(id);
      _checked.remove(id);
      _current = withDrafts(_server, _drafts);
    });
    _say(draft.isNew ? '${draft.shown.name} removed.' : '${draft.shown.name} is back as it was.');
  }

  /// Writes [draft] to the patient; the medication's id.
  Future<int> _writeDraft(MedicationDraft draft) async {
    final m = draft.shown;
    var id = m.id;
    try {
      switch (draft.kind) {
        case MedicationStatusType.discontinued:
          await _writeDiscontinue(
              _server.firstWhere((e) => e.id == id), draft.body['date'] as String);
        case MedicationStatusType.changed:
          await widget.writes.update(context, id, draft.body);
          _markWritten(id);
        default:
          final created = await widget.writes.create(context, draft.body);
          if (created != null) {
            id = created;
            _markWritten(id);
          }
      }
    } catch (e) {
      throw '${m.name} could not be saved. $e';
    }
    _savedAny = true;
    _drafts.remove(m.id);
    _checked.remove(m.id);
    if (id < 0) throw '${m.name} was saved. Tick it and click Create Order again.';
    _checked.add(id);
    return id;
  }

  /// From a Physician Order: the medications added, changed or discontinued
  /// here that need an order are written in THAT order (never a second one),
  /// and its S-BAR gets the new medication note (5.2.7).
  Future<void> _writeInOrder() async {
    final formId = widget.orderFormId;
    if (formId == null || formId <= 0) return;
    final ids = [
      for (final id in medicationsNeedingOrder(_current, _orders,
          changedHere: _changedHere, orderedHere: _orderedHere))
        if (_touched.contains(id)) id
    ];
    if (ids.isEmpty) return;
    try {
      final write = widget.writeInOrder ??
          (int form, List<int> meds) => addMedicationsToPhysicianOrder(context,
              patientFormId: form, medicationIds: meds);
      final note = await write(formId, ids);
      if (!mounted) return;
      setState(() => _orderedHere.addAll(ids));
      if (note.isNotEmpty) widget.onOrderNote?.call(note);
    } catch (e) {
      if (!mounted) return;
      _say('$e', error: true);
    }
  }

  /// Saves the ticked medications still waiting, starts ONE Physician Order
  /// for the ticked ones that have none yet, and opens it to review and sign.
  Future<void> _createOrders() async {
    if (_saving) return;
    final picked = [for (final m in _current) if (_checked.contains(m.id)) m];
    if (picked.isEmpty) {
      _say('Tick the medications to order.', error: true);
      return;
    }
    final toOrder = [for (final m in picked) if (_covering(m) == null) m];
    final had = [for (final m in picked) if (_covering(m) != null) m];
    if (toOrder.isEmpty) {
      _say(alreadyOrderedMessage(had, _orders), error: true);
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    // A pending order already: Combine with it (today's only) or a new one (5.3.1).
    PendingPhysicianOrder? pending;
    try {
      pending = await (widget.findPendingOrder?.call() ??
          getPendingPhysicianOrder(context, widget.ptId));
    } catch (_) {
      pending = null; // Cannot check: a new order, as before.
    }
    if (!mounted) return;
    int? combineWith;
    if (pending != null) {
      final choice = await askPendingOrder(context, date: pending.date, sameDay: pending.sameDay);
      if (!mounted) return;
      if (choice == null) {
        setState(() => _saving = false);
        return;
      }
      if (choice == PendingOrderChoice.combine) combineWith = pending.patientFormId;
    }
    var wrote = false;
    try {
      // The ticked ones are saved now, then ordered.
      final ids = <int>[];
      for (final m in toOrder) {
        final draft = _drafts[m.id];
        if (draft != null) wrote = true;
        ids.add(draft == null ? m.id : await _writeDraft(draft));
        if (!mounted) return;
      }
      final formId = await widget.writes.order(context,
          ptId: widget.ptId, medicationIds: ids, combineWith: combineWith);
      if (!mounted) return;
      setState(() {
        _orderedHere.addAll(ids);
        _saving = false;
        _checked.clear();
      });
      _say('${combineWith != null ? 'Added to the pending Physician Order of ${pendingOrderUsDate(pending!.date)}' : 'Physician Order created'}. '
          'It is in the chart under Physician Orders'
          '${had.isEmpty ? '' : '; ${alreadyOrderedMessage(had, _orders)}'}');
      await _loadCurrent();
      final open = widget.openOrderForm;
      if (open != null && formId > 0 && mounted) await open(context, formId);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _say('$e', error: true);
      // Some may be saved by now: show them as they are, ticked to try again.
      if (wrote) await _loadCurrent();
    }
  }

  /// The pencil on a medication: opens it on the right to edit (5.1.2).
  void _openForEdit(PocMedicationData m) => setState(() {
        _selectedStatus = MedicationStatusType.changed;
        _message = null;
        _checked
          ..clear()
          ..add(m.id);
        _prefillFromChecked();
      });

  /// Trash on a new medication with no order: deletes one added by mistake
  /// (5.1.5). Once it has an order the way out is Discontinue.
  Future<void> _deleteMedication(PocMedicationData m) async {
    if (_saving) return;
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete medication?'),
        content: Text('Delete ${m.name}? Use this only for a medication added '
            'by mistake; it is removed from the list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Delete', style: TextStyle(color: ColorManager.red))),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await deletePocMedication(context, m.id);
      _savedAny = true;
      _touched.remove(m.id);
      if (!mounted) return;
      setState(() {
        if (_checked.remove(m.id)) _clearForm();
        _saving = false;
      });
      _say('${m.name} deleted.');
      await _loadCurrent();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _say('$e', error: true);
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text =
      '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}';
    }
  }

  Widget _currentMedicationsList() {
    if (_loadingCurrent) {
      return const Padding(
        padding: EdgeInsets.all(AppPadding.p10),
        child: SizedBox(
            width: AppSize.s20,
            height: AppSize.s20,
            child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_loadError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_loadError!,
              style: TextStyle(fontSize: FontSize.s11, color: ColorManager.red)),
          TextButton(onPressed: _loadCurrent, child: const Text('Try again')),
        ],
      );
    }
    if (_current.isEmpty) {
      return Text('No current medications.',
          style: TextStyle(fontSize: FontSize.s12, color: ColorManager.mediumgrey));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final m in _current)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSize.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: AppSize.s14,
                      height: AppSize.s14,
                      child: Checkbox(
                        value: _checked.contains(m.id),
                        onChanged: (val) => setState(() {
                          if (val == true) {
                            _checked.add(m.id);
                          } else {
                            _checked.remove(m.id);
                          }
                          _prefillFromChecked();
                        }),
                        focusColor: ColorManager.transparentColor,
                        hoverColor: ColorManager.transparentColor,
                        activeColor: ColorManager.blueprime,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        side: BorderSide(color: ColorManager.blueprime, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSize.s2),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSize.s5),
                    Expanded(
                      child: Text(
                        [m.name, m.dose].where((s) => s.trim().isNotEmpty).join(' '),
                        style: TextStyle(
                          fontSize: FontSize.s12,
                          color: ColorManager.mediumgrey,
                        ),
                      ),
                    ),
                    // Edit and Delete on the right, each in its own column so
                    // they line up down the list (a row without one keeps the
                    // space), clear of the scrollbar.
                    SizedBox(
                      width: _kRowIconSlot,
                      child: m.status == 'discontinued'
                          ? null
                          : Tooltip(
                              message: 'Edit',
                              child: InkWell(
                                key: Key('med-open-${m.id}'),
                                onTap: () => _openForEdit(m),
                                child: Icon(Icons.edit_outlined,
                                    size: AppSize.s14, color: ColorManager.blueprime),
                              ),
                            ),
                    ),
                    SizedBox(
                      width: _kRowIconSlot,
                      child: _drafts[m.id] != null
                          ? Tooltip(
                              message: _drafts[m.id]!.isNew ? 'Remove' : 'Undo this change',
                              child: InkWell(
                                key: Key('med-undo-${m.id}'),
                                onTap: _saving ? null : () => _removeDraft(_drafts[m.id]!),
                                child: Icon(
                                    _drafts[m.id]!.isNew ? Icons.delete_outline : Icons.undo,
                                    size: AppSize.s14,
                                    color: ColorManager.red),
                              ),
                            )
                          : canDeleteMedication(m, _orders)
                          ? Tooltip(
                              message: 'Delete (added by mistake)',
                              child: InkWell(
                                key: Key('med-delete-${m.id}'),
                                onTap: () => _deleteMedication(m),
                                child: Icon(Icons.delete_outline,
                                    size: AppSize.s14, color: ColorManager.red),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: AppSize.s12),
                  ],
                ),
                if (_covering(m) != null)
                  _orderedTag(_covering(m)!)
                else if (_needsOrder(m))
                  Padding(
                    padding: const EdgeInsets.only(left: AppSize.s20, top: AppSize.s2),
                    child: Text(
                      _drafts[m.id] == null ? '*Needs Order' : '*Needs Order (not saved yet)',
                      style: TextStyle(
                        fontSize: FontSize.s9,
                        color: ColorManager.red,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<List<DrugOption>> _searchDrugs(String q) =>
      widget.searchDrugs?.call(q) ?? searchPocDrugs(context, q);

  /// Arrow tap: fetches the medication list for what is typed (all of it when
  /// nothing is) and shows it under the field. The as-you-type list only
  /// refreshes when the text changes, so the arrow opens its own menu.
  Future<void> _openMedicationList() async {
    if (_medicationListLoading) return;
    _medicationListLoading = true;
    _medicationFocus.unfocus(); // closes the as-you-type list, if open
    final q = _medicationController.text.trim();
    List<DrugOption> drugs;
    try {
      drugs = await _searchDrugs(q);
    } catch (_) {
      drugs = const [];
    }
    _medicationListLoading = false;
    if (!mounted) return;
    final box = _medicationFieldKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.attached) return;
    final below = Rect.fromPoints(
      box.localToGlobal(Offset(0, box.size.height), ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final itemStyle = TextStyle(fontSize: FontSize.s11, color: ColorManager.darkgrey);
    final picked = await showMenu<DrugOption>(
      context: context,
      position: RelativeRect.fromRect(below, Offset.zero & overlay.size),
      constraints: BoxConstraints(
          minWidth: box.size.width, maxWidth: box.size.width, maxHeight: 220),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.s4)),
      color: ColorManager.white,
      elevation: 4,
      menuPadding: EdgeInsets.zero,
      items: drugs.isEmpty
          ? [
              PopupMenuItem<DrugOption>(
                enabled: false,
                height: 32,
                child: Text(
                    q.isEmpty ? 'Type a medication name to search' : 'No matching medications',
                    style: itemStyle.copyWith(color: ColorManager.mediumgrey)),
              ),
            ]
          : [
              for (final d in drugs)
                PopupMenuItem<DrugOption>(
                  value: d,
                  height: 32,
                  child: Text(d.name, style: itemStyle),
                ),
            ],
    );
    if (picked == null || !mounted) return;
    _medicationController.value = TextEditingValue(
      text: picked.name,
      selection: TextSelection.collapsed(offset: picked.name.length),
    );
    _onDrugPicked(picked);
  }

  /// Medication name, with the medication list offered as you type.
  Widget _medicationField() {
    return RawAutocomplete<DrugOption>(
      displayStringForOption: (d) => d.name,
      onSelected: _onDrugPicked,
      textEditingController: _medicationController,
      focusNode: _medicationFocus,
      optionsBuilder: (value) async {
        final q = value.text.trim();
        if (q.length < 2) return const <DrugOption>[];
        try {
          return await _searchDrugs(q);
        } catch (_) {
          return const <DrugOption>[];
        }
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmit) => KeyedSubtree(
        key: _medicationFieldKey,
        child: _nameLocked
            // Editing a medication: its name stays. A different drug or
            // strength is Discontinue this one and add a new one (5.1.3).
            ? Tooltip(
                message: 'To change the medication, discontinue it and add the new one.',
                child: AppTextField(
                  controller: controller,
                  readOnly: true,
                  hint: 'type medication and select from list',
                  suffixIcon: Icon(Icons.lock_outline,
                      size: AppSize.s14, color: ColorManager.mediumgrey),
                ),
              )
            : AppTextField(
                controller: controller,
                focusNode: focusNode,
                hint: 'type medication and select from list',
                // Down arrow: shows this is a pick-from-list field; tap opens the list.
                suffixIcon: InkWell(
                  onTap: _openMedicationList,
                  child: Icon(
                    Icons.arrow_drop_down,
                    size: AppSize.s18,
                    color: ColorManager.darkgrey,
                  ),
                ),
              ),
      ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(AppSize.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380, maxHeight: 220),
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
                      child: Text(o.name,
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

  /// Frequency: pick-only dropdown (same box look as the other fields). A
  /// Changed medication saved earlier as free text keeps showing that text
  /// until another frequency is picked.
  Widget _frequencyField() {
    return KeyedSubtree(
      key: _frequencyFieldKey,
      child: AppTextField(
        controller: _frequencyController,
        hint: 'select frequency',
        readOnly: true,
        onTap: _openFrequencyList,
        suffixIcon: InkWell(
          onTap: _openFrequencyList,
          child: Icon(
            Icons.arrow_drop_down,
            size: AppSize.s18,
            color: ColorManager.darkgrey,
          ),
        ),
      ),
    );
  }

  /// Dose: a small box for the amount and, next to it, a pick-only dropdown
  /// with the dose types of the medication.
  Widget _doseField() {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: AppTextField(controller: _doseController, hint: 'e.g. 1'),
        ),
        const SizedBox(width: AppSize.s6),
        Expanded(
          flex: 7,
          child: KeyedSubtree(
            key: _doseTypeFieldKey,
            child: AppTextField(
              controller: _doseTypeController,
              hint: 'type',
              readOnly: true,
              onTap: _openDoseTypeList,
              compactSuffix: true,
              suffixIcon: InkWell(
                onTap: _openDoseTypeList,
                child: Icon(
                  Icons.arrow_drop_down,
                  size: AppSize.s18,
                  color: ColorManager.darkgrey,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openDoseTypeList() async {
    final picked = await _pickFromList<DoseType>(
      fieldKey: _doseTypeFieldKey,
      options: _doseTypes,
      current: _doseType,
      label: (t) => t.label,
      minWidth: 110,
    );
    if (picked == null || !mounted) return;
    setState(() => _doseType = picked);
  }

  Future<void> _openFrequencyList() async {
    final picked = await _pickFromList<String>(
      fieldKey: _frequencyFieldKey,
      options: kMedicationFrequencies,
      current: _frequencyController.text.trim(),
      label: (f) => f,
    );
    if (picked == null || !mounted) return;
    setState(() => _frequencyController.text = picked);
  }

  /// The menu of a pick-only field, right under it and as wide as it is (at
  /// least [minWidth]), with [current] marked.
  Future<T?> _pickFromList<T>({
    required GlobalKey fieldKey,
    required List<T> options,
    required T? current,
    required String Function(T) label,
    double minWidth = 0,
  }) async {
    final box = fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.attached) return null;
    final below = Rect.fromPoints(
      box.localToGlobal(Offset(0, box.size.height), ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final width = box.size.width < minWidth ? minWidth : box.size.width;
    final itemStyle = TextStyle(fontSize: FontSize.s11, color: ColorManager.darkgrey);
    return showMenu<T>(
      context: context,
      position: RelativeRect.fromRect(below, Offset.zero & overlay.size),
      constraints: BoxConstraints(minWidth: width, maxWidth: width, maxHeight: 340),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.s4)),
      color: ColorManager.white,
      elevation: 4,
      menuPadding: EdgeInsets.zero,
      initialValue: options.contains(current) ? current : null,
      items: [
        for (final f in options)
          PopupMenuItem<T>(
            value: f,
            height: 32,
            child: Text(
              label(f),
              style: f == current
                  ? itemStyle.copyWith(
                      fontWeight: FontWeight.w600, color: ColorManager.blueprime)
                  : itemStyle,
            ),
          ),
      ],
    );
  }

  static const double _kDesignWidth = 855;

  /// Nothing can be clicked while saving. Kept open in a narrow window (it
  /// holds something not saved), the popup scrolls sideways.
  Widget _frame(Widget child) => AbsorbPointer(
        absorbing: _saving,
        child: LayoutBuilder(builder: (context, c) {
          const least = _kDesignWidth - AppPadding.p40 * 2;
          final narrow = c.maxWidth < least;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: narrow ? null : const NeverScrollableScrollPhysics(),
            child: SizedBox(
                width: narrow ? least : c.maxWidth, height: c.maxHeight, child: child),
          );
        }),
      );

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    // Too narrow for the popup: it closes, unless that would lose something.
    if (screenWidth < _kDesignWidth && !_saving && !_asking && _leaveWarning == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && Navigator.canPop(context)) {
          Navigator.pop(context, _savedAny);
        }
      });
    }
    return PopScope(
      // Outside tap / Esc / back: the same as Cancel.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tryClose();
      },
      child: Dialog(
      insetPadding: const EdgeInsets.symmetric(
          horizontal: AppPadding.p40, vertical: AppPadding.p20),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.s8)),
      child: Container(
        width: 1000,
        height: 560,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSize.s8),
        ),
        child: _frame(Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Title Bar ──────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppSize.s8),
                  topRight: Radius.circular(AppSize.s8),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p16, vertical: AppPadding.p10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Medications',
                    style: PopupBlueBarText.customTextStyle(context),
                  ),
                  InkWell(
                    splashColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    onTap: _tryClose,
                    child: const Icon(Icons.close,
                        color: Colors.white, size: AppSize.s18),
                  ),
                ],
              ),
            ),

            // ── Body ───────────────────────────────────────────
            // The panels share the dialog's height: the medications list
            // scrolls inside the left one, so Create Order is always shown.
            Expanded(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppPadding.p16,
                      AppPadding.p16 + AppSize.s10, AppPadding.p16, AppPadding.p16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ── LEFT PANEL: the patient's current medications ──
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Current Medications:',
                                    style: TextStyle(
                                      fontSize: FontSize.s12,
                                      fontWeight: FontWeight.w600,
                                      color: ColorManager.darkgrey,
                                    ),
                                  ),
                                  const SizedBox(height: AppSize.s20),
                                  Expanded(
                                    child: EmrScrollbar(
                                      controller: _currentScroll,
                                      child: SingleChildScrollView(
                                        controller: _currentScroll,
                                        // The compact checkboxes draw a little
                                        // outside their box; keep it unclipped.
                                        padding: EdgeInsets.fromLTRB(AppSize.s4,
                                            AppSize.s2, EmrScrollbar.gutter(1), AppSize.s2),
                                        child: _currentMedicationsList(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSize.s16),
                                  // From a Physician Order: that order is
                                  // the one being written, no second one.
                                  if (widget.fromOrder)
                                    Text(kFromOrderNote,
                                        style: TextStyle(
                                            fontSize: FontSize.s11,
                                            fontStyle: FontStyle.italic,
                                            color: ColorManager.mediumgrey))
                                  else
                                    Center(
                                      child: CustomElevatedButton(
                                        onPressed: _createOrders,
                                        child: const Text('Create Order'),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            // ── VERTICAL DIVIDER ──────────────────
                            Container(
                              width: 1,
                              color: ColorManager.grey,
                              margin: const EdgeInsets.symmetric(
                                  horizontal: AppPadding.p14),
                            ),

                            // ── RIGHT PANEL ───────────────────────
                            Expanded(
                              flex: 7,
                              child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // ── Medication row ──────────────
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        width: AppSize.s80,
                                        child: Text('Medication*',
                                            style: MedicationTextConst.customTextStyle()),
                                      ),
                                      const SizedBox(width: AppSize.s6),
                                      SizedBox(width: 380, child: _medicationField()),
                                    ],
                                  ),
                                  const SizedBox(height: AppSize.s10),

                                  // ── Radio + Fields section ──────
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final (i, opt) in const [
                                            ('Existing', MedicationStatusType.existing),
                                            ('New', MedicationStatusType.new_),
                                            ('Changed', MedicationStatusType.changed),
                                            ('Discontinue', MedicationStatusType.discontinued),
                                          ].indexed) ...[
                                            if (i > 0) const SizedBox(height: AppSize.s8),
                                            SizedBox(
                                              height: AppSize.s35,
                                              child: _RadioOption(
                                                label: opt.$1,
                                                value: opt.$2,
                                                groupValue: _selectedStatus,
                                                onChanged: (v) => setState(() {
                                                  _selectedStatus = v!;
                                                  _message = null;
                                                  _prefillFromChecked();
                                                }),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(width: AppSize.s30),
                                      Expanded(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            // Row 1: Start Date + Dose
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                SizedBox(
                                                  width: AppSize.s60,
                                                  child: Text('Start Date*',
                                                      style: MedicationTextConst.customTextStyle()),
                                                ),
                                                const SizedBox(width: AppSize.s6),
                                                Expanded(
                                                  child: AppTextField(
                                                    controller: _startDateController,
                                                    hint: 'mm/dd/yyyy',
                                                    readOnly: true,
                                                    onTap: () => _pickDate(_startDateController),
                                                    suffixIcon: Icon(
                                                      Icons.calendar_month_outlined,
                                                      size: AppSize.s13,
                                                      color: ColorManager.blueprime,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: AppSize.s10),
                                                SizedBox(
                                                  width: AppSize.s80,
                                                  child: Text('Dose*',
                                                      style: MedicationTextConst.customTextStyle()),
                                                ),
                                                const SizedBox(width: AppSize.s6),
                                                Expanded(child: _doseField()),
                                              ],
                                            ),
                                            const SizedBox(height: AppSize.s8),
                                            // Row 2: End Date + Frequency
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                SizedBox(
                                                  width: AppSize.s60,
                                                  child: Text('End Date',
                                                      style: MedicationTextConst.customTextStyle()),
                                                ),
                                                const SizedBox(width: AppSize.s6),
                                                Expanded(
                                                  child: AppTextField(
                                                    controller: _endDateController,
                                                    hint: 'mm/dd/yyyy',
                                                    readOnly: true,
                                                    onTap: () => _pickDate(_endDateController),
                                                    suffixIcon: Icon(
                                                      Icons.calendar_month_outlined,
                                                      size: AppSize.s13,
                                                      color: ColorManager.blueprime,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: AppSize.s10),
                                                SizedBox(
                                                  width: AppSize.s80,
                                                  child: Text('Frequency*',
                                                      style: MedicationTextConst.customTextStyle()),
                                                ),
                                                const SizedBox(width: AppSize.s6),
                                                Expanded(child: _frequencyField()),
                                              ],
                                            ),
                                            const SizedBox(height: AppSize.s35 + AppSize.s8),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSize.s10),

                                  // ── Indication ──────────────────
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      const Expanded(flex: 2, child: SizedBox()),
                                      SizedBox(
                                        width: 130,
                                        child: Text('Indication*',
                                            style: MedicationTextConst.customTextStyle()),
                                      ),
                                      const SizedBox(width: AppSize.s6),
                                      Expanded(
                                        flex: 4,
                                        child: AppTextField(
                                          controller: _indicationController,
                                          hint: 'enter text',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSize.s8),
                                  // ── Special Instructions ─────────
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      const Expanded(flex: 2, child: SizedBox()),
                                      SizedBox(
                                        width: 130,
                                        child: Text('Special Instructions',
                                            style: MedicationTextConst.customTextStyle()),
                                      ),
                                      const SizedBox(width: AppSize.s6),
                                      Expanded(
                                        flex: 4,
                                        child: AppTextField(
                                          controller: _specialInstructionsController,
                                          hint: 'enter text',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSize.s15),

                                  // ── Medication Understanding ──────
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Medication Understanding:',
                                          style: MedicationTextConst.customTextStyle()),
                                      const SizedBox(width: AppSize.s6),
                                      _CheckboxLabel(
                                        label: 'Purpose',
                                        value: _purposeChecked,
                                        onChanged: (v) => setState(() => _purposeChecked = v!),
                                      ),
                                      const SizedBox(width: AppSize.s16),
                                      _CheckboxLabel(
                                        label: 'Directions For Use',
                                        value: _directionsChecked,
                                        onChanged: (v) => setState(() => _directionsChecked = v!),
                                      ),
                                      const SizedBox(width: AppSize.s16),
                                      _CheckboxLabel(
                                        label: 'Side Effects/Interactions',
                                        value: _sideEffectsChecked,
                                        onChanged: (v) => setState(() => _sideEffectsChecked = v!),
                                      ),
                                      const SizedBox(width: AppSize.s16),
                                    ],
                                  ),

                                  const SizedBox(height: AppSize.s20),
                                  // ── Result / problem of the last action ──
                                  SizedBox(
                                    height: AppSize.s40,
                                    child: Center(
                                      child: _saving
                                          ? const SizedBox(
                                              width: AppSize.s20,
                                              height: AppSize.s20,
                                              child: CircularProgressIndicator(strokeWidth: 2))
                                          : Text(
                                              _message ?? '',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: FontSize.s11,
                                                fontWeight: FontWeight.w600,
                                                color: _messageIsError
                                                    ? ColorManager.red
                                                    : ColorManager.green,
                                              ),
                                            ),
                                    ),
                                  ),

                                  // ── Bottom Buttons ───────────────
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CustomButtonTransparent(
                                          text: "Cancel",
                                          onPressed: _tryClose),
                                      const SizedBox(width: AppSize.s10),
                                      CustomElevatedButton(
                                          onPressed: () => _save(close: true), text: "Save"),
                                      const SizedBox(width: AppSize.s10),
                                      CustomElevatedButton(
                                          width: 200,
                                          onPressed: () => _save(close: false),
                                          text: "Save & Add Additional"),
                                    ],
                                  ),

                                  const SizedBox(height: AppSize.s30),

                                  // ── Legend ───────────────────────
                                  Center(
                                    child: RichText(
                                      text: TextSpan(
                                        style: TextStyle(
                                            fontSize: FontSize.s10,
                                            color: ColorManager.grey),
                                        children: [
                                          TextSpan(
                                            text: 'Existing',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: ColorManager.darkgrey),
                                          ),
                                          const TextSpan(
                                              text: ' – Medication added >30 days ago  '),
                                          TextSpan(
                                            text: 'New',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: ColorManager.darkgrey),
                                          ),
                                          const TextSpan(
                                              text: ' – Medication added within last 60 days  '),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSize.s10),
                                  Center(
                                    child: RichText(
                                      text: TextSpan(
                                        style: TextStyle(
                                            fontSize: FontSize.s10,
                                            color: ColorManager.grey),
                                        children: [
                                          TextSpan(
                                            text: 'Changed',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: ColorManager.darkgrey),
                                          ),
                                          const TextSpan(
                                              text: ' – Medication changed within last 60 days'),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              ),
                            ),
                          ],
                        ),
              ),
            ),
          ],
        )),
      ),
    ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _RadioOption extends StatelessWidget {
  final String label;
  final MedicationStatusType value;
  final MedicationStatusType groupValue;
  final ValueChanged<MedicationStatusType?> onChanged;

  const _RadioOption({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: AppSize.s16,
          height: AppSize.s16,
          child: Radio<MedicationStatusType>(
            value: value,
            groupValue: groupValue,
            onChanged: onChanged,
            activeColor: ColorManager.blueprime,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
        const SizedBox(width: AppSize.s8),
        Text(label, style: MedicationTextConst.customTextStyle()),
      ],
    );
  }
}

class _CheckboxLabel extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;

  const _CheckboxLabel({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: AppSize.s14,
          height: AppSize.s14,
          child: Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: ColorManager.blueprime,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            side: BorderSide(color: ColorManager.blueprime, width: 1.2),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSize.s2)),
          ),
        ),
        const SizedBox(width: AppSize.s10),
        Text(label, style: MedicationTextConst.customTextStyle()),
      ],
    );
  }
}

class MedicationTextConst {
  static TextStyle customTextStyle() {
    return TextStyle(
      fontSize: FontSize.s12,
      fontWeight: FontWeight.w600,
      color: ColorManager.darkgrey,
    );
  }
}
