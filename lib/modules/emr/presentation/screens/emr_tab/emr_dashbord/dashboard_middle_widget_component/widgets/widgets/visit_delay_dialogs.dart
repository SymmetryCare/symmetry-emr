import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';

import '../open_visit_form.dart';

/// Asks why a visit approved outside its requested dates is delayed. Returns
/// the reason, or null when cancelled (nothing is approved then).
Future<String?> askVisitDelayReason(
  BuildContext context, {
  required String requested,
  required String approvedFor,
}) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DelayReasonDialog(requested: requested, approvedFor: approvedFor),
    );

class _DelayReasonDialog extends StatefulWidget {
  const _DelayReasonDialog({required this.requested, required this.approvedFor});
  final String requested;
  final String approvedFor;

  @override
  State<_DelayReasonDialog> createState() => _DelayReasonDialogState();
}

class _DelayReasonDialogState extends State<_DelayReasonDialog> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _continue() {
    final text = _reason.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Explain why the visit is delayed.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return _Frame(
      title: 'Visit Delayed',
      body: [
        Text(
          'The visit was requested for ${widget.requested}, and you are approving it for '
          '${widget.approvedFor}. Explain why it is delayed. A Physician Order will be '
          'created with this reason; you can fill it in now or finish it later.',
          style: emrT(12.5, FontWeight.w400, EmrC.ink2),
        ),
        const SizedBox(height: 14),
        Text('Reason for the delay', style: emrT(12, FontWeight.w600, EmrC.ink2)),
        const SizedBox(height: 6),
        TextField(
          key: const ValueKey('visit-delay-reason'),
          controller: _reason,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          style: emrT(12.5),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            hintText: 'e.g. Patient was in the hospital until 12/18',
            hintStyle: emrT(12, FontWeight.w400, EmrC.ink3),
            counterText: '',
            isDense: true,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, style: emrT(12, FontWeight.w500, const Color(0xFFD93025))),
        ],
      ],
      actions: [
        _button('Cancel', outlined: true, onPressed: () => Navigator.of(context).pop()),
        _button('Approve & Create Order', onPressed: _continue),
      ],
    );
  }
}

/// After a delayed visit is approved: its Physician Order exists (a draft
/// of the clinician's). Fill In Now opens it; Save for Later leaves it in
/// the patient's forms to finish later.
Future<void> showDelayOrderCreated(
  BuildContext context, {
  required int patientFormId,
  required int patientId,
}) async {
  final fillNow = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => _Frame(
      title: 'Physician Order Created',
      body: [
        Text(
          'The visit is approved, and a Physician Order was created with the reason for '
          'the delay. Fill it in now, or save it and complete it later from the '
          "patient's Patient Forms.",
          style: emrT(12.5, FontWeight.w400, EmrC.ink2),
        ),
      ],
      actions: [
        _button('Save for Later', outlined: true, onPressed: () => Navigator.of(dialogContext).pop(false)),
        _button('Fill In Now', onPressed: () => Navigator.of(dialogContext).pop(true)),
      ],
    ),
  );
  if (fillNow == true && context.mounted) {
    await openVisitForm(context, patientFormId: patientFormId, patientId: patientId);
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.title, required this.body, required this.actions});
  final String title;
  final List<Widget> body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: SizedBox(
        width: 460,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: EmrC.brand,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Text(title, style: emrT(14, FontWeight.w600, Colors.white)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
            child: Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 8, children: actions),
          ),
        ]),
      ),
    );
  }
}

Widget _button(String label, {required VoidCallback onPressed, bool outlined = false}) {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const padding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  return outlined
      ? OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: EmrC.brand,
            side: const BorderSide(color: EmrC.brand),
            padding: padding,
            shape: shape,
          ),
          child: Text(label, style: emrT(12.5, FontWeight.w600, EmrC.brand)),
        )
      : ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(backgroundColor: EmrC.brand, elevation: 0, padding: padding, shape: shape),
          child: Text(label, style: emrT(12.5, FontWeight.w600, Colors.white)),
        );
}
