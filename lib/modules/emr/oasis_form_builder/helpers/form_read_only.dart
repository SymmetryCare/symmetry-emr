import 'package:flutter/material.dart';

/// The statuses in which a note is still Pending for its clinician: not
/// submitted yet, or sent back to them for correction.
const editableFormStatuses = {
  'PENDING',
  'ASSIGNED_TO_CLINICIAN',
  'SENT_FOR_CORRECTION',
  'CODER_SENT_FOR_CORRECTION',
};

/// A document can be edited only by the clinician who created it, and only
/// while it is still Pending. Everyone else opens it to view.
bool canEditForm({
  required String status,
  required int ownerEmployeeId,
  required int myEmployeeId,
}) =>
    myEmployeeId > 0 &&
    ownerEmployeeId == myEmployeeId &&
    editableFormStatuses.contains(status.trim().toUpperCase());

/// Why a document opens view-only (the "View Only" tooltip); null when it
/// can be edited.
String? viewOnlyReason({
  required String status,
  required int ownerEmployeeId,
  required int myEmployeeId,
  String ownerName = '',
}) {
  if (canEditForm(status: status, ownerEmployeeId: ownerEmployeeId, myEmployeeId: myEmployeeId)) return null;
  if (myEmployeeId <= 0 || ownerEmployeeId != myEmployeeId) {
    final who = ownerName.trim().isEmpty ? 'another clinician' : ownerName.trim();
    return 'This document was created by $who.';
  }
  return 'This document is no longer Pending.';
}

/// Tells the form screens below it that the open document is view-only.
class FormReadOnly extends InheritedWidget {
  /// Why it is view-only; null when it can be edited.
  final String? reason;

  const FormReadOnly({super.key, required this.reason, required super.child});

  static String? reasonOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormReadOnly>()?.reason;

  static bool of(BuildContext context) => reasonOf(context) != null;

  @override
  bool updateShouldNotify(FormReadOnly oldWidget) => oldWidget.reason != reason;
}

/// The rows of a form section, untouchable when the document is view-only.
/// Each row is locked on its own, so the list around them still scrolls.
List<Widget> lockedForView(BuildContext context, List<Widget> rows) {
  if (!FormReadOnly.of(context)) return rows;
  return [for (final row in rows) IgnorePointer(child: row)];
}

/// Shown above a view-only document, in place of Submit / Restart: just
/// "View Only" (hover for why). The form itself cannot be changed.
class FormViewOnlyBanner extends StatelessWidget {
  const FormViewOnlyBanner({super.key});

  static const label = 'View Only';

  @override
  Widget build(BuildContext context) {
    final reason = FormReadOnly.reasonOf(context);
    if (reason == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      child: Align(
        alignment: Alignment.centerRight,
        child: Tooltip(
          message: reason,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F2F2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFD0D0D0)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 14, color: Color(0xFF6B6B6B)),
                SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF6B6B6B)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
