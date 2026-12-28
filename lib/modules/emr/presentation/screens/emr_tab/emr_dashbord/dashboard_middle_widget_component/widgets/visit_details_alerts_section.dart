import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/alert_manager/alert_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// One alert line in Visit Details ("Visit Alert :" + its text).
class VisitDetailsAlert {
  final VisitAlertKind kind;
  final ClinicianAlertData data;
  const VisitDetailsAlert(this.kind, this.data);
}

/// The patient's alerts about [visitId] (see [alertOnVisit]): the ones not
/// reviewed first (Patient, Visit and Discipline alerts in that order, newest
/// first), then the reviewed ones as history, latest reviewed first.
List<VisitDetailsAlert> visitDetailsAlerts(
  Map<VisitAlertKind, List<ClinicianAlertData>> byKind,
  int? visitId,
) {
  final about = [
    for (final k in VisitAlertKind.values)
      for (final a in alertHistory(byKind[k] ?? const <ClinicianAlertData>[]))
        if (alertOnVisit(k, a, visitId)) VisitDetailsAlert(k, a),
  ];
  final reviewed = [for (final a in about) if (a.data.alertResolve) a];
  final order = {
    for (final (i, a) in alertHistory([for (final r in reviewed) r.data]).indexed)
      a.alertId: i,
  };
  reviewed.sort((a, b) => order[a.data.alertId]!.compareTo(order[b.data.alertId]!));
  return [for (final a in about) if (!a.data.alertResolve) a, ...reviewed];
}

/// "Reviewed" on an alert someone reviewed; who and when on hover. Visit
/// Details and the patient's Alerts screen.
class AlertReviewedBadge extends StatelessWidget {
  final ClinicianAlertData alert;
  const AlertReviewedBadge({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final at = DateTime.tryParse(alert.resolvedAt ?? '')?.toLocal();
    final by = alert.resolvedBy?.fullName.trim() ?? '';
    final tip = [
      'Reviewed',
      if (by.isNotEmpty) 'by $by',
      if (at != null) 'on ${DateFormat('MM/dd/yyyy h:mm a').format(at)}',
    ].join(' ');
    const green = Color(0xFF2E7D32);
    return Tooltip(
      message: tip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, size: 12, color: green),
            const SizedBox(width: 4),
            Text('Reviewed', style: emrT(10, FontWeight.w600, green)),
          ],
        ),
      ),
    );
  }
}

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

  /// Overrides the delete API in tests: whether the alert was deleted.
  final Future<bool> Function(ClinicianAlertData alert)? deleteAlertOverride;

  const VisitDetailsAlertsSection({
    super.key,
    this.visitId,
    this.patientId,
    this.episodeId,
    this.disciplineIds = const [],
    this.loadAlerts,
    this.deleteAlertOverride,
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
          // Reviewed ones too: they stay below the open ones as history.
          includeResolved: true,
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

  /// Delete (with a confirm): the alert goes for everyone, reviewed or not.
  Future<void> _deleteAlert(ClinicianAlertData alert) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Delete alert?',
        message: 'This alert will be removed for this patient.',
        confirmText: 'Delete',
        danger: true,
        onCancel: () => Navigator.pop(dialogContext, false),
        onConfirm: () => Navigator.pop(dialogContext, true),
      ),
    );
    if (confirm != true || !mounted) return;
    final override = widget.deleteAlertOverride;
    if (override != null) {
      if (await override(alert) && mounted) {
        setState(() => _alerts = [for (final a in _alerts) if (a.data.alertId != alert.alertId) a]);
      }
      return;
    }
    final result = await deleteAlert(context: context, alertId: alert.alertId);
    if (!mounted) return;
    if (!result.success) {
      await showDialog<void>(
        context: context,
        builder: (_) => StatusPopup.error(result.message, title: "Couldn't delete alert"),
      );
      return;
    }
    _load();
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
    final reviewed = a.data.alertResolve;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.circle, size: 8, color: reviewed ? EmrC.ink3 : a.kind.color),
          const SizedBox(width: 6),
          Text('${a.kind.label} :', style: emrT(12, FontWeight.w600)),
          if (priority.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(priority, style: emrT(10.5, FontWeight.w600, _priorityColor(priority))),
          ],
          if (reviewed) ...[
            const SizedBox(width: 10),
            AlertReviewedBadge(alert: a.data),
          ],
          const Spacer(),
          IconButton(
            tooltip: 'Delete',
            onPressed: () => _deleteAlert(a.data),
            icon: const Icon(Icons.delete_outline, size: 18, color: EmrC.ink3),
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(),
            splashRadius: 16,
          ),
        ]),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (a.data.headingToShow != null)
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

/// Shared Add Alert form: only the alert type and the alert text (plus the
/// visit or discipline a visit / discipline alert is about). A visit passed by Visit Details is fixed. From
/// Patient Chart, the user can pick a visit and start on the active alert kind.
/// With [alert], only the existing alert text can be edited.
/// Returns the saved alert kind.
class AddVisitAlertDialog extends StatefulWidget {
  final int patientId;
  final int? visitId;
  final int? episodeId;
  final List<int> disciplineIds;
  final VisitAlertKind? initialKind;
  final ClinicianAlertData? alert;

  const AddVisitAlertDialog({
    super.key,
    required this.patientId,
    this.visitId,
    this.episodeId,
    this.disciplineIds = const [],
    this.initialKind,
    this.alert,
  });

  @override
  State<AddVisitAlertDialog> createState() => _AddVisitAlertDialogState();
}

class _AddVisitAlertDialogState extends State<AddVisitAlertDialog> {
  late VisitAlertKind _kind;
  List<AlertVisitTarget>? _visits;
  List<AlertDisciplineTarget> _disciplines = const [];
  bool _loadingTargets = true;
  int? _selectedVisitId;
  int? _disciplineId;
  final _text = TextEditingController();
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.alert != null;
  bool get _canPickVisit => widget.initialKind != null && widget.visitId == null;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind ??
        (widget.visitId == null ? VisitAlertKind.patient : VisitAlertKind.visit);
    final alert = widget.alert;
    if (alert == null) {
      _loadOptions();
    } else {
      _text.text = alert.alertBody.trim().isNotEmpty
          ? alert.alertBody
          : alert.alertHeading;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final targets =
        await getAlertTargets(context: context, patientId: widget.patientId);
    if (!mounted) return;
    setState(() {
      _visits = targets?.visits;
      _disciplines = targets?.disciplines ?? const [];
      _loadingTargets = false;
      final own = _disciplines.where((d) => widget.disciplineIds.contains(d.disciplineId));
      _disciplineId = (own.firstOrNull ?? _disciplines.firstOrNull)?.disciplineId;
    });
  }

  String? _validate() {
    if (!_isEdit && _kind == VisitAlertKind.visit &&
        (widget.visitId ?? _selectedVisitId) == null) {
      return 'Pick the visit this alert is about';
    }
    if (!_isEdit && _kind == VisitAlertKind.discipline && _disciplineId == null) {
      return 'Pick the discipline this alert is about';
    }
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
    final alert = widget.alert;
    final text = _text.text.trim();
    final result = alert == null
        ? await createAlert(
            context: context,
            patientId: widget.patientId,
            alertType: kind.apiType,
            alertBody: text,
            episodeId: widget.episodeId,
            visitId: kind == VisitAlertKind.visit
                ? widget.visitId ?? _selectedVisitId
                : null,
            disciplineId: kind == VisitAlertKind.discipline ? _disciplineId : null,
          )
        : await patchAlert(
            context: context,
            alertId: alert.alertId,
            updatedAt: alert.updatedAt,
            alertBody: text != alert.alertBody ? text : null,
          );
    if (!mounted) return;
    if (!result.success) {
      setState(() {
        _saving = false;
        _error = result.message;
      });
      return;
    }
    if (alert != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alert updated'),
          backgroundColor: Colors.green,
        ),
      );
    } else if (widget.initialKind == null) {
      // A new alert: its dot on Today's Visits shows again.
      VisitAlertsCleared.reopen(kind);
    }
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

  Widget _chip({required String label, required bool selected, VoidCallback? onTap, Color? dot}) =>
      ChoiceChip(
        selected: selected,
        onSelected: onTap == null ? null : (_) => onTap(),
        showCheckmark: false,
        avatar: dot == null ? null : Icon(Icons.circle, size: 9, color: dot),
        label: Text(label),
        labelStyle: emrT(12, FontWeight.w500, selected ? EmrC.brand : EmrC.ink2),
        backgroundColor: Colors.white,
        selectedColor: EmrC.brand.withValues(alpha: 0.08),
        disabledColor: selected ? EmrC.brand.withValues(alpha: 0.08) : Colors.white,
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

  Widget _readOnlyTarget(ClinicianAlertData alert) {
    final isVisit = _kind == VisitAlertKind.visit;
    final nameParts = isVisit
        ? [alert.visitType, alert.visitTypeName]
        : [alert.discipline, alert.disciplineAbbreviation];
    final name = nameParts
        .whereType<String>()
        .where((part) => !isBlankValue(part))
        .map((part) => part.trim())
        .toSet()
        .join(' · ');
    final id = isVisit ? alert.visitId : alert.disciplineId;
    final fallback = isVisit
        ? orEmpty(alert.visitNumber, fallback: orEmpty(id?.toString()))
        : orEmpty(id?.toString());
    return InputDecorator(
      decoration: _decoration(''),
      child: Text(orEmpty(name, fallback: fallback), style: emrT(12.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final kinds = [
      for (final k in VisitAlertKind.values)
        if (_isEdit || k != VisitAlertKind.visit || widget.visitId != null || _canPickVisit)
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
              Text(_isEdit ? 'Edit Alert' : 'Add Alert', style: emrT(14, FontWeight.w600, Colors.white)),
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
                    _chip(label: k.label, dot: k.color, selected: _kind == k,
                        onTap: _isEdit ? null : () => setState(() => _kind = k)),
                ]),
                if (_kind == VisitAlertKind.visit && (_isEdit || _canPickVisit)) ...[
                  const SizedBox(height: 16),
                  _label('Visit'),
                  if (alert == null) _visitPicker() else _readOnlyTarget(alert),
                ],
                if (_kind == VisitAlertKind.discipline) ...[
                  const SizedBox(height: 16),
                  _label('Discipline'),
                  if (alert != null)
                    _readOnlyTarget(alert)
                  else if (_loadingTargets)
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
                _label('Alert'),
                TextField(
                  controller: _text,
                  enabled: !_isEdit || !_saving,
                  autofocus: true,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 2000,
                  style: emrT(12.5),
                  decoration: _decoration('e.g. Gate code is 1234, call before arrival').copyWith(counterText: ''),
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
                    : Text(_isEdit ? 'Save' : 'Add', style: emrT(12.5, FontWeight.w600, Colors.white)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
