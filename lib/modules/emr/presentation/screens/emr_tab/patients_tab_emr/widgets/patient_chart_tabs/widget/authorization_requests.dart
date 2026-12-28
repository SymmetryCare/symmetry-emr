import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

import 'authorization_request_data.dart';

export 'authorization_request_data.dart';

// Task 3.4 on the Patient Chart: the extra visits waiting for Billing
// (see authorization_request_data.dart), with Approve and Deny.

typedef AuthorizationRequestsLoader = Future<List<AuthorizationRequestRow>> Function(
    BuildContext context, int patientId);

Future<List<AuthorizationRequestRow>> loadAuthorizationRequests(BuildContext context, int patientId) async {
  final r = await Api(context).get(path: '/authorization-requests?status=PENDING&patientId=$patientId');
  return authorizationRequestsFromApi(r.data);
}

/// Approves request [id]; null once saved, else the error to show.
Future<String?> approveAuthorizationRequest(
  BuildContext context,
  int id, {
  required String referenceNumber,
  required int visits,
  required DateTime from,
  required DateTime to,
}) async {
  try {
    await Api(context).post(path: '/authorization-requests/$id/approve', data: {
      if (referenceNumber.trim().isNotEmpty) 'referenceNumber': referenceNumber.trim(),
      'visitsAuthorized': visits,
      'effectiveFrom': apiDay(from),
      'effectiveTo': apiDay(to),
    });
    return null;
  } catch (e) {
    return friendlyApiError(e, statusMessages: const {403: 'Only Billing or an admin can approve an authorization.'});
  }
}

/// Denies request [id]; null once saved, else the error to show.
Future<String?> denyAuthorizationRequest(BuildContext context, int id, String note) async {
  try {
    await Api(context).post(path: '/authorization-requests/$id/deny', data: {
      if (note.trim().isNotEmpty) 'note': note.trim(),
    });
    return null;
  } catch (e) {
    return friendlyApiError(e, statusMessages: const {403: 'Only Billing or an admin can deny an authorization.'});
  }
}

/// "Waiting for Authorization" on the Patient Chart page, under Active
/// Authorization. Shows nothing while there is no open request.
class ChartAuthorizationRequests extends StatefulWidget {
  final int patientId;

  /// Fixed rows instead of loading (tests, previews).
  final List<AuthorizationRequestRow>? rows;

  /// Replaces the API loader (tests).
  final AuthorizationRequestsLoader? load;

  /// After a request is approved (the authorizations change).
  final VoidCallback? onApproved;

  const ChartAuthorizationRequests({super.key, required this.patientId, this.rows, this.load, this.onApproved});

  @override
  State<ChartAuthorizationRequests> createState() => _ChartAuthorizationRequestsState();
}

class _ChartAuthorizationRequestsState extends State<ChartAuthorizationRequests> {
  List<AuthorizationRequestRow> _rows = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant ChartAuthorizationRequests old) {
    super.didUpdateWidget(old);
    if (old.patientId != widget.patientId) _load();
  }

  Future<void> _load() async {
    if (widget.rows != null || widget.patientId <= 0) return;
    final request = ++_request;
    List<AuthorizationRequestRow> rows;
    try {
      rows = await (widget.load ?? loadAuthorizationRequests)(context, widget.patientId);
    } catch (e) {
      // An older backend without the route, or no access: nothing to show.
      debugPrint('ChartAuthorizationRequests: load failed — $e');
      rows = const [];
    }
    if (!mounted || request != _request) return;
    setState(() => _rows = rows);
  }

  Future<void> _approve(AuthorizationRequestRow row) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (_) => _ApproveDialog(row: row),
    );
    if (approved != true || !mounted) return;
    widget.onApproved?.call();
    await _load();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => const StatusPopup.success('Authorization saved. The visits inside it were added to the calendar.'),
    );
  }

  Future<void> _deny(AuthorizationRequestRow row) async {
    final denied = await showDialog<bool>(
      context: context,
      builder: (_) => _DenyDialog(row: row),
    );
    if (denied == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows ?? _rows;
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSize.s30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Waiting for Authorization:',
            style: TextStyle(
              fontSize: FontSize.s14,
              fontWeight: FontWeight.w700,
              color: ColorManager.darkgrey,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: AppSize.s6),
          Text(
            'Visits the order asked for beyond the authorization. They are off the calendar until Billing approves.',
            style: TextStyle(fontSize: FontSize.s10, color: ColorManager.mediumgrey),
          ),
          for (final row in rows) ...[
            const SizedBox(height: AppSize.s12),
            _RequestCard(row: row, onApprove: () => _approve(row), onDeny: () => _deny(row)),
          ],
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AuthorizationRequestRow row;
  final VoidCallback onApprove;
  final VoidCallback onDeny;
  const _RequestCard({required this.row, required this.onApprove, required this.onDeny});

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(fontSize: FontSize.s10, color: ColorManager.mediumgrey);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 3, color: const Color(0xFFF59E0B)),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    row.title,
                    style: TextStyle(fontSize: FontSize.s11, fontWeight: FontWeight.w600, color: ColorManager.darkgrey),
                  ),
                  const SizedBox(height: 4),
                  if (row.dates.isNotEmpty) Text(row.datesLabel, style: small),
                  const SizedBox(height: 2),
                  Text(row.countsLabel, style: small.copyWith(fontStyle: FontStyle.italic)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Button(text: 'Approve', color: ColorManager.bluebottom, onTap: onApprove),
              const SizedBox(height: 6),
              _Button(text: 'Deny', color: const Color(0xFFE53935), onTap: onDeny),
            ],
          ),
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback? onTap;
  const _Button({required this.text, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 1,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(72, 0),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(text, style: const TextStyle(fontSize: FontSize.s10, fontWeight: FontWeight.w600)),
      );
}

/// Billing's new authorization: reference number, visits and dates.
class _ApproveDialog extends StatefulWidget {
  final AuthorizationRequestRow row;
  const _ApproveDialog({required this.row});

  @override
  State<_ApproveDialog> createState() => _ApproveDialogState();
}

class _ApproveDialogState extends State<_ApproveDialog> {
  final _reference = TextEditingController();
  late final _visits = TextEditingController(text: '${widget.row.requestedVisits}');
  late DateTime? _from = widget.row.dates.isEmpty ? null : widget.row.dates.first;
  late DateTime? _to = widget.row.dates.isEmpty ? null : widget.row.dates.last;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _reference.dispose();
    _visits.dispose();
    super.dispose();
  }

  Future<void> _pick(bool start) async {
    final current = (start ? _from : _to) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(current.year - 2),
      lastDate: DateTime(current.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() => start ? _from = picked : _to = picked);
  }

  Future<void> _save() async {
    final problem = approveProblem(visits: _visits.text, from: _from, to: _to);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await approveAuthorizationRequest(
      context,
      widget.row.id,
      referenceNumber: _reference.text,
      visits: int.parse(_visits.text.trim()),
      from: _from!,
      to: _to!,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  Widget _dateButton(String label, DateTime? value, bool start) => Expanded(
        child: OutlinedButton(
          onPressed: _saving ? null : () => _pick(start),
          child: Text(value == null ? label : '$label ${usDate(value)}', style: const TextStyle(fontSize: FontSize.s11)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Approve ${widget.row.discipline} authorization', style: const TextStyle(fontSize: FontSize.s16)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Requested: ${widget.row.datesLabel}', style: TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey)),
            const SizedBox(height: 12),
            TextField(
              controller: _reference,
              decoration: const InputDecoration(labelText: 'Authorization / reference number', isDense: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _visits,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Visits authorized', isDense: true),
            ),
            const SizedBox(height: 12),
            Row(children: [_dateButton('From', _from, true), const SizedBox(width: 8), _dateButton('To', _to, false)]),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(fontSize: FontSize.s11, color: Color(0xFFE53935))),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Approve'),
        ),
      ],
    );
  }
}

/// The payer refused: an optional note, then the visits are not plotted.
class _DenyDialog extends StatefulWidget {
  final AuthorizationRequestRow row;
  const _DenyDialog({required this.row});

  @override
  State<_DenyDialog> createState() => _DenyDialogState();
}

class _DenyDialogState extends State<_DenyDialog> {
  final _note = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await denyAuthorizationRequest(context, widget.row.id, _note.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Deny ${widget.row.title}', style: const TextStyle(fontSize: FontSize.s16)),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('These visits will not be added to the calendar.',
                style: TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey)),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Note (optional)', isDense: true),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(fontSize: FontSize.s11, color: Color(0xFFE53935))),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white),
          child: Text(_saving ? 'Saving…' : 'Deny'),
        ),
      ],
    );
  }
}
