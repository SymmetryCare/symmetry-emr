import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';

/// One alert line in Visit Details ("Visit Alert :" + its text).
class VisitDetailsAlert {
  final VisitAlertKind kind;
  final String text;
  const VisitDetailsAlert(this.kind, this.text);
}

/// Sample alerts shown until the backend is wired.
///
/// TODO(backend): load the visit's patient / visit / discipline alerts
/// (`getAlertsByPatient`, visit alerts filtered to this visit) and save new
/// ones with `createAlert`. Until then this section is static.
const List<VisitDetailsAlert> kSampleVisitDetailsAlerts = [
  VisitDetailsAlert(VisitAlertKind.visit, 'Gate code is 156234#. Call the patient when you are on your way.'),
  VisitDetailsAlert(VisitAlertKind.patient, 'Do not ring the doorbell, please knock. Dog in the backyard.'),
];

/// "Alerts" block of the Visit Details screens (dashboard and calendar),
/// with the Add Alert button. Clinicians and the office can both add alerts.
/// Static for now: added alerts live on screen only, kept per visit for the
/// session.
class VisitDetailsAlertsSection extends StatefulWidget {
  final int? visitId;
  const VisitDetailsAlertsSection({super.key, this.visitId});

  @override
  State<VisitDetailsAlertsSection> createState() => _VisitDetailsAlertsSectionState();
}

class _VisitDetailsAlertsSectionState extends State<VisitDetailsAlertsSection> {
  /// Alerts added on screen, by visit, so they are still there when the visit
  /// is opened again this session.
  static final Map<int?, List<VisitDetailsAlert>> _added = {};

  List<VisitDetailsAlert> get _alerts => [
        ...?_added[widget.visitId],
        ...kSampleVisitDetailsAlerts,
      ];

  Future<void> _addAlert() async {
    final alert = await showDialog<VisitDetailsAlert>(
      context: context,
      builder: (_) => const AddVisitAlertDialog(),
    );
    if (alert == null || !mounted) return;
    setState(() => (_added[widget.visitId] ??= []).insert(0, alert));
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Alerts', style: emrT(12, FontWeight.w600)),
        const Spacer(),
        ElevatedButton(
          onPressed: _addAlert,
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
      for (final a in _alerts) ...[
        Row(children: [
          Icon(Icons.circle, size: 8, color: a.kind.color),
          const SizedBox(width: 6),
          Text('${a.kind.label} :', style: emrT(12, FontWeight.w600)),
        ]),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Text(a.text, style: emrT(11.5, FontWeight.w400, EmrC.ink2)),
        ),
        const SizedBox(height: 14),
      ],
    ]);
  }
}

/// Add Alert form: type (Patient / Visit / Discipline) and the alert text.
/// Returns the new alert; nothing is sent to the server yet.
class AddVisitAlertDialog extends StatefulWidget {
  const AddVisitAlertDialog({super.key});

  @override
  State<AddVisitAlertDialog> createState() => _AddVisitAlertDialogState();
}

class _AddVisitAlertDialogState extends State<AddVisitAlertDialog> {
  VisitAlertKind _kind = VisitAlertKind.visit;
  final _text = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop(VisitDetailsAlert(_kind, text));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        width: 440,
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
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Alert Type', style: emrT(12, FontWeight.w600, EmrC.ink2)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in VisitAlertKind.values)
                  ChoiceChip(
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                    showCheckmark: false,
                    avatar: Icon(Icons.circle, size: 9, color: k.color),
                    label: Text(k.label),
                    labelStyle: emrT(12, FontWeight.w500, _kind == k ? EmrC.brand : EmrC.ink2),
                    backgroundColor: Colors.white,
                    selectedColor: EmrC.brand.withOpacity(0.08),
                    side: BorderSide(color: _kind == k ? EmrC.brand : EmrC.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
              ]),
              const SizedBox(height: 16),
              Text('Alert', style: emrT(12, FontWeight.w600, EmrC.ink2)),
              const SizedBox(height: 8),
              TextField(
                controller: _text,
                autofocus: true,
                minLines: 3,
                maxLines: 5,
                style: emrT(12.5),
                onChanged: (_) {
                  if (_showError) setState(() => _showError = false);
                },
                decoration: InputDecoration(
                  hintText: 'e.g. Gate code is 1234, call before arrival',
                  hintStyle: emrT(12, FontWeight.w400, EmrC.ink3),
                  errorText: _showError ? 'Please enter the alert' : null,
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
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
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
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: EmrC.brand,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Add', style: emrT(12.5, FontWeight.w600, Colors.white)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
