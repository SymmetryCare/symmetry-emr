import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Disciplines offered in "Select Discipline".
const List<String> kRequestDisciplines = ['RN', 'LVN', 'PT', 'PTA', 'OT', 'COTA', 'ST', 'HHA', 'MSW'];

/// Sample clinicians per discipline until the backend is wired.
///
/// TODO(backend): load the clinicians of the chosen discipline (and office)
/// and send the request (visit, clinician, discipline, this visit only /
/// all future visits, reason). There is no API for it yet, so Save only
/// shows the "Request Sent" popup.
const Map<String, List<String>> kSampleRequestClinicians = {
  'RN': ['John Bark', 'Jerry Price', 'Sarah Lee'],
  'LVN': ['Maria Gomez', 'Kevin Brown'],
  'PT': ['Wiley Carter', 'Emma Davis', 'Noah Wilson'],
  'PTA': ['Jackie Ross', 'Liam Moore'],
  'OT': ['Olivia Taylor', 'Mason Clark'],
  'COTA': ['Ava Lewis'],
  'ST': ['Sophia Walker', 'Ethan Hall'],
  'HHA': ['Isabella Young', 'Lucas King'],
  'MSW': ['Mia Wright'],
};

/// Outlined "Request for Clinician" button of the Visit Details screens.
/// [discipline] preselects the discipline (the visit's / selected tab's).
class RequestClinicianButton extends StatelessWidget {
  final String? discipline;
  const RequestClinicianButton({super.key, this.discipline});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        final sent = await showDialog<bool>(
          context: context,
          builder: (_) => RequestClinicianDialog(initialDiscipline: discipline),
        );
        if (sent == true && context.mounted) {
          await showDialog(
            context: context,
            builder: (_) => const StatusPopup.success(
              'Your request for a clinician has been sent.',
              title: 'Request Sent',
            ),
          );
        }
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: EmrC.brand,
        backgroundColor: Colors.white,
        side: const BorderSide(color: EmrC.brand),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text('Request for Clinician', style: emrT(12, FontWeight.w500, EmrC.brand)),
    );
  }
}

/// "Request for Clinician" form: clinician, discipline, request type
/// (This visit only / All future visits) and reason. Pops `true` on Save.
class RequestClinicianDialog extends StatefulWidget {
  final String? initialDiscipline;
  const RequestClinicianDialog({super.key, this.initialDiscipline});

  @override
  State<RequestClinicianDialog> createState() => _RequestClinicianDialogState();
}

enum _RequestType { thisVisit, futureVisits }

class _RequestClinicianDialogState extends State<RequestClinicianDialog> {
  late String _discipline;
  String? _clinician;
  _RequestType? _type;
  final _reason = TextEditingController();
  bool _tried = false; // Save pressed once: show what is missing

  @override
  void initState() {
    super.initState();
    final d = widget.initialDiscipline?.toUpperCase();
    _discipline = kRequestDisciplines.contains(d) ? d! : 'PT';
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  List<String> get _clinicians => kSampleRequestClinicians[_discipline] ?? const [];

  void _save() {
    if (_clinician == null || _type == null || _reason.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(true);
  }

  InputDecoration _boxDecoration({String? hint, String? error}) => InputDecoration(
        hintText: hint,
        hintStyle: emrT(12, FontWeight.w400, EmrC.ink3),
        errorText: error,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.brand),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.missed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: EmrC.missed),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: emrT(12.5, FontWeight.w600, EmrC.ink)),
      );

  Widget _dropdown({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? error,
  }) {
    return DropdownButtonFormField<String>(
      key: ValueKey('${items.join()}-$value'),
      initialValue: value,
      isExpanded: true,
      icon: const Icon(Icons.arrow_drop_down, color: EmrC.ink),
      hint: Text('Select', style: emrT(12, FontWeight.w400, EmrC.ink3)),
      style: emrT(12.5),
      decoration: _boxDecoration(error: error),
      borderRadius: BorderRadius.circular(8),
      items: [
        for (final i in items) DropdownMenuItem(value: i, child: Text(i, style: emrT(12.5))),
      ],
      onChanged: onChanged,
    );
  }

  Widget _typeBox(_RequestType type, String text) {
    final checked = _type == type;
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => setState(() => _type = checked ? null : type),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 28,
          height: 28,
          child: Checkbox(
            value: checked,
            activeColor: EmrC.brand,
            side: BorderSide(color: _tried && _type == null ? EmrC.missed : EmrC.ink2, width: 1.2),
            onChanged: (_) => setState(() => _type = checked ? null : type),
          ),
        ),
        const SizedBox(width: 4),
        Text(text, style: emrT(12.5, FontWeight.w400, EmrC.ink)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missingClinician = _tried && _clinician == null;
    final missingType = _tried && _type == null;
    final missingReason = _tried && _reason.text.trim().isEmpty;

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
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
            child: Row(children: [
              Text('Request for Clinician', style: emrT(14, FontWeight.w600, Colors.white)),
              const Spacer(),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Discipline first (left), then the clinician of that
              // discipline (right).
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Select Discipline'),
                    _dropdown(
                      value: _discipline,
                      items: kRequestDisciplines,
                      onChanged: (v) => setState(() {
                        if (v == null || v == _discipline) return;
                        _discipline = v;
                        _clinician = null; // clinicians depend on discipline
                      }),
                    ),
                  ]),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Select Clinician'),
                    _dropdown(
                      value: _clinician,
                      items: _clinicians,
                      error: missingClinician ? 'Please select a clinician' : null,
                      onChanged: (v) => setState(() => _clinician = v),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              _label('Request Type'),
              Wrap(spacing: 16, runSpacing: 4, children: [
                _typeBox(_RequestType.thisVisit, 'This visit only'),
                _typeBox(_RequestType.futureVisits, 'All future visits'),
              ]),
              if (missingType)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text('Please select a request type', style: emrT(11, FontWeight.w400, EmrC.missed)),
                ),
              const SizedBox(height: 16),
              _label('Reason'),
              TextField(
                controller: _reason,
                minLines: 1,
                maxLines: 3,
                style: emrT(12.5),
                onChanged: (_) {
                  if (_tried) setState(() {});
                },
                decoration: _boxDecoration(
                  hint: 'Enter Text',
                  error: missingReason ? 'Please enter a reason' : null,
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(
                width: 120,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EmrC.brand,
                    side: const BorderSide(color: EmrC.brand),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: Text('Cancel', style: emrT(12.5, FontWeight.w600, EmrC.brand)),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 120,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EmrC.brand,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: Text('Save', style: emrT(12.5, FontWeight.w600, Colors.white)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
