import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

import '../open_visit_form.dart';

// Both dialogs use the app's popup frame, text and buttons: the same as the
// Approve / Reject / Missed Visit popups they open from.

/// Asks why a visit approved outside its requested dates is delayed. Returns
/// the reason, or null when cancelled (nothing is approved then).
Future<String?> askVisitDelayReason(
  BuildContext context, {
  required String requested,
  required String approvedFor,
}) =>
    showEmrCardDialog<String>(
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
    return DialogueTemplate(
      width: 400,
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: AppPadding.p18),
      title: 'Visit Delayed',
      body: [
        Text(
          'The visit was requested for ${widget.requested}, and you are approving it for '
          '${widget.approvedFor}. Explain why it is delayed. A Physician Order will be '
          'created with this reason; you can fill it in now or finish it later.',
          textAlign: TextAlign.center,
          style: EmrAppText.value,
        ),
        const SizedBox(height: AppSize.s20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reason for the delay', style: EmrAppText.label),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('visit-delay-reason'),
                controller: _reason,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                style: EmrAppText.value,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: emrFieldDecoration('e.g. Patient was in the hospital until 12/18'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(_error!, style: CommonErrorMsg.customTextStyle(context)),
                ),
            ],
          ),
        ),
      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(
            text: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: AppSize.s20),
          CustomElevatedButton(
            width: 230,
            text: 'Approve & Create Order',
            onPressed: _continue,
          ),
        ],
      ),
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
  final fillNow = await showEmrCardDialog<bool>(
    context: context,
    builder: (dialogContext) => DialogueTemplate(
      width: 400,
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: AppPadding.p18),
      title: 'Physician Order Created',
      body: [
        Text(
          'The visit is approved, and a Physician Order was created with the reason for '
          'the delay. Fill it in now, or save it and complete it later from the '
          "patient's Patient Forms.",
          textAlign: TextAlign.center,
          style: EmrAppText.value,
        ),
      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(
            width: 160,
            text: 'Save for Later',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          const SizedBox(width: AppSize.s20),
          CustomElevatedButton(
            width: 160,
            text: 'Fill In Now',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    ),
  );
  if (fillNow == true && context.mounted) {
    await openVisitForm(context, patientFormId: patientFormId, patientId: patientId);
  }
}
