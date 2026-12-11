import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/alert_manager/alert_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';

/// One alert line in Visit Details ("Visit Alert :" + its text).
class VisitDetailsAlert {
  final VisitAlertKind kind;
  final ClinicianAlertData data;
  const VisitDetailsAlert(this.kind, this.data);
}

/// The patient's open alerts that show on [visitId] (see [alertShownOnVisit]),
/// Patient, Visit and Discipline alerts in that order.
List<VisitDetailsAlert> visitDetailsAlerts(
  Map<VisitAlertKind, List<ClinicianAlertData>> byKind,
  int? visitId,
) =>
    [
      for (final k in VisitAlertKind.values)
        for (final a in byKind[k] ?? const <ClinicianAlertData>[])
          if (alertShownOnVisit(k, a, visitId)) VisitDetailsAlert(k, a),
    ];

/// "Alerts" block of the Visit Details screens (dashboard and calendar):
/// the patient's open alerts for this visit, from the alerts API, with the
/// Add Alert button. An alert added here is saved for the patient, so it
/// also shows on the visit's row in Today's Visits (its dot and flip card)
/// and in the patient's Alerts tab.
class VisitDetailsAlertsSection extends StatefulWidget {
  final int? visitId;

  /// The visit's patient; alerts load once it is known (> 0).
  final int? patientId;
  final int? episodeId;

  /// Disciplines (employee type ids) of the visit's clinicians: the one a
  /// new discipline alert is about unless another is picked.
  final List<int> disciplineIds;

  /// Overrides the API in tests.
  final Future<List<ClinicianAlertData>?> Function(VisitAlertKind kind)? loadAlerts;

  const VisitDetailsAlertsSection({
    super.key,
    this.visitId,
    this.patientId,
    this.episodeId,
    this.disciplineIds = const [],
    this.loadAlerts,
  });

  @override
  State<VisitDetailsAlertsSection> createState() => _VisitDetailsAlertsSectionState();
}

class _VisitDetailsAlertsSectionState extends State<VisitDetailsAlertsSection> {
  List<VisitDetailsAlert> _alerts = const [];
  bool _loading = true;
  bool _failed = false;

  bool get _hasPatient => (widget.patientId ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant VisitDetailsAlertsSection old) {
    super.didUpdateWidget(old);
    if (old.patientId != widget.patientId || old.visitId != widget.visitId) _load();
  }

  Future<void> _load() async {
    if (!_hasPatient) return; // the screen is still loading the visit
    setState(() {
      _loading = true;
      _failed = false;
    });
    const kinds = VisitAlertKind.values;
    final results = await Future.wait(kinds.map((k) =>
        widget.loadAlerts?.call(k) ??
        getAlertsByPatient(
          context: context,
          patientId: widget.patientId!,
          alertType: k.apiType,
          includeResolved: false,
        )));
    if (!mounted) return;
    final byKind = <VisitAlertKind, List<ClinicianAlertData>>{
      for (var i = 0; i < kinds.length; i++)
        if (results[i] != null) kinds[i]: results[i]!,
    };
    setState(() {
      _alerts = visitDetailsAlerts(byKind, widget.visitId);
      _loading = false;
      _failed = byKind.length < kinds.length && _alerts.isEmpty;
    });
  }

  Future<void> _addAlert() async {
    final savedKind = await showDialog<VisitAlertKind>(
      context: context,
      builder: (_) => AddVisitAlertDialog(
        patientId: widget.patientId!,
        visitId: widget.visitId,
        episodeId: widget.episodeId,
        disciplineIds: widget.disciplineIds,
      ),
    );
    if (savedKind != null && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Alerts', style: emrT(12, FontWeight.w600)),
        const Spacer(),
        ElevatedButton(
          onPressed: _hasPatient ? _addAlert : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: EmrC.brand,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Add Alert', style: emrT(12, FontWeight.w600, Colors.white)),
            const SizedBox(width: 10),
            const Icon(Icons.add, size: 18),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      if (_loading)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text('Loading alerts…', style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
        )
      else if (_failed)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(children: [
            Text("Couldn't load the alerts.", style: emrT(11.5, FontWeight.w400, EmrC.ink2)),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ]),
        )
      else if (_alerts.isEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text('No alerts for this visit.', style: emrT(11.5, FontWeight.w400, EmrC.ink3)),
        )
      else
        for (final a in _alerts) _alertLine(a),
    ]);
  }

  Widget _alertLine(VisitDetailsAlert a) {
    final heading = a.data.alertHeading.trim();
    final body = a.data.alertBody.trim();
    final priority = (a.data.priority ?? '').trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.circle, size: 8, color: a.kind.color),
          const SizedBox(width: 6),
          Text('${a.kind.label} :', style: emrT(12, FontWeight.w600)),
          if (priority.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(priority, style: emrT(10.5, FontWeight.w600, _priorityColor(priority))),
          ],
        ]),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (heading.isNotEmpty && body.isNotEmpty && heading != body)
              Text(heading, style: emrT(11.5, FontWeight.w600, EmrC.ink)),
            Text(body.isNotEmpty ? body : heading, style: emrT(11.5, FontWeight.w400, EmrC.ink2)),
          ]),
        ),
      ]),
    );
  }
}

Color _priorityColor(String priority) => switch (priority.toLowerCase()) {
      'high' => const Color(0xFFD93025),
      'medium' => const Color(0xFFE37400),
      _ => const Color(0xFF188038),
    };

/// Used when GET /alert/categories fails; the backend accepts these.
const List<String> _fallbackCategories = [
  'Safety',
  'Medication',
  'Infection Control',
  'Vitals',
  'Social',
  'Legal',
  'Nutrition',
];
const List<String> _priorities = ['High', 'Medium', 'Low'];

/// Shared Add Alert form. A visit passed by Visit Details is fixed. From
/// Patient Chart, the user can pick a visit and start on the active alert kind.
/// Returns the saved alert kind.
class AddVisitAlertDialog extends StatefulWidget {
  final int patientId;
  final int? visitId;
  final int? episodeId;
  final List<int> disciplineIds;
  final VisitAlertKind? initialKind;

  const AddVisitAlertDialog({
    super.key,
    required this.patientId,
    this.visitId,
    this.episodeId,
    this.disciplineIds = const [],
    this.initialKind,
  });

  @override
  State<AddVisitAlertDialog> createState() => _AddVisitAlertDialogState();
}

class _AddVisitAlertDialogState extends State<AddVisitAlertDialog> {
  late VisitAlertKind _kind;
  String _priority = 'Medium';
  String? _category;
  List<String> _categories = _fallbackCategories;
  List<AlertVisitTarget>? _visits;
  List<AlertDisciplineTarget> _disciplines = const [];
  bool _loadingTargets = true;
  int? _selectedVisitId;
  int? _disciplineId;
  final _heading = TextEditingController();
  final _text = TextEditingController();
  bool _saving = false;
  String? _error;

  bool get _canPickVisit => widget.initialKind != null && widget.visitId == null;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind ??
        (widget.visitId == null ? VisitAlertKind.patient : VisitAlertKind.visit);
    _loadOptions();
  }

  @override
  void dispose() {
    _heading.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final results = await Future.wait<Object?>([
      getAlertCategories(context: context),
      getAlertTargets(context: context, patientId: widget.patientId),
    ]);
    if (!mounted) return;
    final cats = results[0] as List<AlertCategory>?;
    final targets = results[1] as AlertTargets?;
    setState(() {
      if (cats != null && cats.isNotEmpty) _categories = [for (final c in cats) c.key];
      _visits = targets?.visits;
      _disciplines = targets?.disciplines ?? const [];
      _loadingTargets = false;
      final own = _disciplines.where((d) => widget.disciplineIds.contains(d.disciplineId));
      _disciplineId = (own.firstOrNull ?? _disciplines.firstOrNull)?.disciplineId;
    });
  }

  String? _validate() {
    if (_category == null) return 'Select a category';
    if (_kind == VisitAlertKind.visit &&
        (widget.visitId ?? _selectedVisitId) == null) {
      return 'Pick the visit this alert is about';
    }
    if (_kind == VisitAlertKind.discipline && _disciplineId == null) {
      return 'Pick the discipline this alert is about';
    }
    final heading = _heading.text.trim();
    if (heading.isEmpty) return 'Enter a heading for the alert';
    if (heading.length > 120) return 'The heading can be at most 120 characters';
    final text = _text.text.trim();
    if (text.isEmpty) return 'Enter the alert text';
    if (text.length > 2000) return 'The alert text can be at most 2000 characters';
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final kind = _kind;
    final result = await createAlert(
      context: context,
      patientId: widget.patientId,
      alertType: kind.apiType,
      category: _category!,
      priority: _priority,
      alertHeading: _heading.text.trim(),
      alertBody: _text.text.trim(),
      episodeId: widget.episodeId,
      visitId:
          kind == VisitAlertKind.visit ? widget.visitId ?? _selectedVisitId : null,
      disciplineId: kind == VisitAlertKind.discipline ? _disciplineId : null,
    );
    if (!mounted) return;
    if (!result.success) {
      setState(() {
        _saving = false;
        _error = result.message;
      });
      return;
    }
    // The new alert isn't reviewed: its dot on Today's Visits fills again.
    if (widget.initialKind == null) VisitAlertReviews.reopen(kind);
    Navigator.of(context).pop(kind);
  }

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: emrT(12, FontWeight.w400, EmrC.ink3),
        isDense: true,
        contentPadding: const EdgeInsets.all(12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.brand),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: emrT(12, FontWeight.w600, EmrC.ink2)),
      );

  Widget _chip({required String label, required bool selected, required VoidCallback onTap, Color? dot}) =>
      ChoiceChip(
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        avatar: dot == null ? null : Icon(Icons.circle, size: 9, color: dot),
        label: Text(label),
        labelStyle: emrT(12, FontWeight.w500, selected ? EmrC.brand : EmrC.ink2),
        backgroundColor: Colors.white,
        selectedColor: EmrC.brand.withValues(alpha: 0.08),
        side: BorderSide(color: selected ? EmrC.brand : EmrC.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      );

  Widget _visitPicker() {
    final visits = _visits;
    if (_loadingTargets) {
      return Text('Loading…', style: emrT(12, FontWeight.w400, EmrC.ink3));
    }
    if (visits == null) {
      return Text(
        "Couldn't load this patient's visits.",
        style: emrT(12, FontWeight.w400, EmrC.ink3),
      );
    }
    if (visits.isEmpty) {
      return Text(
        'No visits available for this patient.',
        style: emrT(12, FontWeight.w400, EmrC.ink3),
      );
    }
    return DropdownButtonFormField<int>(
      initialValue: _selectedVisitId,
      isExpanded: true,
      style: emrT(12.5),
      decoration: _decoration('Pick the visit'),
      items: [
        for (final visit in visits)
          DropdownMenuItem(
            value: visit.visitId,
            child: Text(visit.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => setState(() => _selectedVisitId = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kinds = [
      for (final k in VisitAlertKind.values)
        if (k != VisitAlertKind.visit || widget.visitId != null || _canPickVisit)
          k,
    ];
    return Dialog(
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        width: 460,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Header
          Container(
            color: EmrC.brand,
            padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
            child: Row(children: [
              Text('Add Alert', style: emrT(14, FontWeight.w600, Colors.white)),
              const Spacer(),
              IconButton(
                tooltip: 'Close',
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Alert Type'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in kinds)
                    _chip(label: k.label, dot: k.color, selected: _kind == k, onTap: () => setState(() => _kind = k)),
                ]),
                if (_kind == VisitAlertKind.visit && _canPickVisit) ...[
                  const SizedBox(height: 16),
                  _label('Visit'),
                  _visitPicker(),
                ],
                if (_kind == VisitAlertKind.discipline) ...[
                  const SizedBox(height: 16),
                  _label('Discipline'),
                  if (_loadingTargets)
                    Text('Loading…', style: emrT(12, FontWeight.w400, EmrC.ink3))
                  else if (_disciplines.isEmpty)
                    Text('No discipline on this patient\'s care team.', style: emrT(12, FontWeight.w400, EmrC.ink3))
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _disciplineId,
                      isExpanded: true,
                      style: emrT(12.5),
                      decoration: _decoration('Pick the discipline'),
                      items: [
                        for (final d in _disciplines)
                          DropdownMenuItem(
                            value: d.disciplineId,
                            child: Text(d.abbreviation == null || d.abbreviation!.isEmpty
                                ? d.name
                                : '${d.name} (${d.abbreviation})'),
                          ),
                      ],
                      onChanged: (v) => setState(() => _disciplineId = v),
                    ),
                ],
                const SizedBox(height: 16),
                _label('Priority'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final p in _priorities)
                    _chip(
                      label: p,
                      dot: _priorityColor(p),
                      selected: _priority == p,
                      onTap: () => setState(() => _priority = p),
                    ),
                ]),
                const SizedBox(height: 16),
                _label('Category'),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  style: emrT(12.5),
                  decoration: _decoration('Select a category'),
                  items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: 16),
                _label('Heading'),
                TextField(
                  controller: _heading,
                  autofocus: true,
                  maxLength: 120,
                  style: emrT(12.5),
                  decoration: _decoration('e.g. Gate code').copyWith(counterText: ''),
                ),
                const SizedBox(height: 16),
                _label('Alert'),
                TextField(
                  controller: _text,
                  minLines: 3,
                  maxLines: 5,
                  style: emrT(12.5),
                  decoration: _decoration('e.g. Gate code is 1234, call before arrival'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: emrT(12, FontWeight.w500, const Color(0xFFD93025))),
                ],
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: EmrC.brand,
                  side: const BorderSide(color: EmrC.brand),
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Cancel', style: emrT(12.5, FontWeight.w600, EmrC.brand)),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: EmrC.brand,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text('Add', style: emrT(12.5, FontWeight.w600, Colors.white)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
