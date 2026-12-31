import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

// ── Data: GET /scheduling-requests/clinician-options?visitId= ───────────────

class RequestDiscipline {
  final int employeeTypeId;
  final String abbreviation;
  const RequestDiscipline(this.employeeTypeId, this.abbreviation);
}

class RequestClinician {
  final int employeeId;
  final String name;
  final int employeeTypeId;
  const RequestClinician(this.employeeId, this.name, this.employeeTypeId);
}

/// Who can take a visit, and the request already waiting on the office (if any).
class ClinicianRequestOptions {
  final int? employeeTypeId; // the visit's discipline
  final List<RequestDiscipline> disciplines;
  final List<RequestClinician> clinicians;
  final String? openRequestFor; // clinician named in an open request

  const ClinicianRequestOptions({
    required this.employeeTypeId,
    required this.disciplines,
    required this.clinicians,
    this.openRequestFor,
  });

  static int? _int(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');

  factory ClinicianRequestOptions.fromJson(Map<String, dynamic> j) {
    final open = j['openRequest'];
    return ClinicianRequestOptions(
      employeeTypeId: _int(j['employeeTypeId']),
      disciplines: [
        for (final d in (j['disciplines'] as List? ?? const []))
          if (d is Map && _int(d['employeeTypeId']) != null)
            RequestDiscipline(_int(d['employeeTypeId'])!, '${d['abbreviation'] ?? ''}'),
      ],
      clinicians: [
        for (final c in (j['clinicians'] as List? ?? const []))
          if (c is Map && _int(c['employeeId']) != null && _int(c['employeeTypeId']) != null)
            RequestClinician(_int(c['employeeId'])!, '${c['name'] ?? ''}', _int(c['employeeTypeId'])!),
      ],
      openRequestFor: open is Map ? open['requestedClinicianName']?.toString() : null,
    );
  }
}

/// The server's message for a failed call, else [fallback].
String _messageOf(Object error, String fallback) {
  if (error is DioException) {
    final data = error.response?.data;
    final m = data is Map ? data['message'] : null;
    if (m is String && m.trim().isNotEmpty) return m;
    if (m is List && m.isNotEmpty) return m.join('\n');
  }
  return fallback;
}

Future<ClinicianRequestOptions> getClinicianRequestOptions(BuildContext context, int visitId) async {
  final res = await Api(context).get(path: '/scheduling-requests/clinician-options?visitId=$visitId');
  if (res.statusCode == 200 && res.data is Map) {
    return ClinicianRequestOptions.fromJson((res.data as Map).cast<String, dynamic>());
  }
  throw StateError('Could not load clinicians (${res.statusCode}).');
}

/// Sends the request to RIS → Requests. Throws with the server's message.
/// True when the visit was moved at once: a scheduler (or admin) moves it
/// without approval (client call 30 Dec); the physician order stays as is.
Future<bool> sendClinicianRequest(
  BuildContext context, {
  required int visitId,
  required int employeeTypeId,
  required int clinicianId,
  required bool allFutureVisits,
  required String reason,
}) async {
  final res = await Api(context).post(path: '/scheduling-requests/clinician-change', data: {
    'visitId': visitId,
    'employeeTypeId': employeeTypeId,
    'clinicianId': clinicianId,
    'scope': allFutureVisits ? 'all_future' : 'this_visit',
    'reason': reason,
  });
  final code = res.statusCode ?? 0;
  if (code < 200 || code >= 300) {
    final data = res.data;
    throw StateError(data is Map && data['message'] is String ? data['message'] as String : 'Request failed ($code).');
  }
  final data = res.data;
  return data is Map && data['applied'] == true;
}

// ── UI ───────────────────────────────────────────────────────────────────────

/// Outlined "Request for Clinician" button of the Visit Details screens.
/// [discipline] preselects the discipline (the visit's / selected tab's).
class RequestClinicianButton extends StatelessWidget {
  final int visitId;
  final String? discipline;
  const RequestClinicianButton({super.key, required this.visitId, this.discipline});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        // 1: sent to the office; 2: moved at once (scheduler).
        final sent = await showDialog<int>(
          context: context,
          builder: (_) => RequestClinicianDialog(visitId: visitId, initialDiscipline: discipline),
        );
        if (sent != null && context.mounted) {
          await showDialog(
            context: context,
            builder: (_) => sent == 2
                ? const StatusPopup.success(
                    'The visit was moved to the new clinician. The physician order is not changed.',
                    title: 'Visit Moved',
                  )
                : const StatusPopup.success(
                    'Your request for a clinician has been sent to the office.',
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

/// "Request for Clinician" form: discipline, clinician of that discipline,
/// request type (This visit only / All future visits) and reason. Both lists
/// come from the office's clinicians; Save sends the request to RIS →
/// Requests and pops `true`.
class RequestClinicianDialog extends StatefulWidget {
  final int visitId;
  final String? initialDiscipline;
  const RequestClinicianDialog({super.key, required this.visitId, this.initialDiscipline});

  @override
  State<RequestClinicianDialog> createState() => _RequestClinicianDialogState();
}

enum _RequestType { thisVisit, futureVisits }

class _RequestClinicianDialogState extends State<RequestClinicianDialog> {
  ClinicianRequestOptions? _options;
  String? _loadError;
  int? _discipline; // employeeTypeId
  int? _clinician; // employeeId
  _RequestType? _type;
  final _reason = TextEditingController();
  bool _tried = false; // Save pressed once: show what is missing
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loadError = null;
      _options = null;
    });
    try {
      final o = await getClinicianRequestOptions(context, widget.visitId);
      if (!mounted) return;
      final wanted = widget.initialDiscipline?.toUpperCase();
      final byName = o.disciplines.where((d) => d.abbreviation.toUpperCase() == wanted).firstOrNull;
      final byVisit = o.disciplines.where((d) => d.employeeTypeId == o.employeeTypeId).firstOrNull;
      setState(() {
        _options = o;
        _discipline = (byName ?? byVisit ?? o.disciplines.firstOrNull)?.employeeTypeId;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = _messageOf(e, 'Could not load clinicians. Please try again.'));
    }
  }

  List<RequestClinician> get _clinicians =>
      (_options?.clinicians ?? const []).where((c) => c.employeeTypeId == _discipline).toList();

  Future<void> _save() async {
    if (_saving) return;
    if (_discipline == null || _clinician == null || _type == null || _reason.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final moved = await sendClinicianRequest(
        context,
        visitId: widget.visitId,
        employeeTypeId: _discipline!,
        clinicianId: _clinician!,
        allFutureVisits: _type == _RequestType.futureVisits,
        reason: _reason.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(moved ? 2 : 1);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = _messageOf(e, e is StateError ? e.message : 'Could not send the request. Please try again.');
        });
      }
    }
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
    required int? value,
    required List<(int, String)> items,
    required ValueChanged<int?> onChanged,
    String? error,
    String hint = 'Select',
  }) {
    return DropdownButtonFormField<int>(
      key: ValueKey('${items.map((i) => i.$1).join(',')}-$value'),
      initialValue: items.any((i) => i.$1 == value) ? value : null,
      isExpanded: true,
      icon: const Icon(Icons.arrow_drop_down, color: EmrC.ink),
      hint: Text(hint, style: emrT(12, FontWeight.w400, EmrC.ink3)),
      style: emrT(12.5),
      decoration: _boxDecoration(error: error),
      borderRadius: BorderRadius.circular(8),
      items: [
        for (final i in items)
          DropdownMenuItem(value: i.$1, child: Text(i.$2, style: emrT(12.5), overflow: TextOverflow.ellipsis)),
      ],
      onChanged: _saving ? null : onChanged,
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

  Widget _form() {
    final o = _options!;
    final clinicians = _clinicians;
    final missingClinician = _tried && _clinician == null;
    final missingType = _tried && _type == null;
    final missingReason = _tried && _reason.text.trim().isEmpty;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (o.openRequestFor != null && o.openRequestFor!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text(
            'A request for ${o.openRequestFor} is already waiting on the office. Saving replaces it.',
            style: emrT(11.5, FontWeight.w400, EmrC.ink2),
          ),
        ),
      // Discipline first (left), then the clinician of that discipline (right).
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Select Discipline'),
            _dropdown(
              value: _discipline,
              items: [for (final d in o.disciplines) (d.employeeTypeId, d.abbreviation)],
              error: _tried && _discipline == null ? 'Please select a discipline' : null,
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
              items: [for (final c in clinicians) (c.employeeId, c.name)],
              hint: clinicians.isEmpty ? 'No clinicians available' : 'Select',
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
        maxLength: 500,
        enabled: !_saving,
        style: emrT(12.5),
        onChanged: (_) {
          if (_tried) setState(() {});
        },
        decoration: _boxDecoration(
          hint: 'Enter Text',
          error: missingReason ? 'Please enter a reason' : null,
        ).copyWith(counterText: ''),
      ),
      if (_saveError != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(_saveError!, style: emrT(11.5, FontWeight.w500, EmrC.missed)),
        ),
    ]);
  }

  Widget _body() {
    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(children: [
          Text(_loadError!, textAlign: TextAlign.center, style: emrT(12.5, FontWeight.w400, EmrC.missed)),
          const SizedBox(height: 10),
          TextButton(onPressed: _load, child: Text('Retry', style: emrT(12.5, FontWeight.w600, EmrC.brand))),
        ]),
      );
    }
    if (_options == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: EmrC.brand)),
      );
    }
    return _form();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _options != null && _loadError == null;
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
                onPressed: _saving ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 6),
              child: _body(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(
                width: 120,
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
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
                  onPressed: ready && !_saving ? _save : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: EmrC.brand,
                    disabledBackgroundColor: EmrC.brand.withValues(alpha: 0.5),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  child: _saving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text('Save', style: emrT(12.5, FontWeight.w600, Colors.white)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
