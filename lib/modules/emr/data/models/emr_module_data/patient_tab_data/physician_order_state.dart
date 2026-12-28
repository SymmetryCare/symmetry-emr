// Where each Physician Order is (GET /physician-orders/deletable), so the
// Physician Orders list tells an order still to send from one that is with
// the physician. Pure (no widgets, no API) so it can be tested on the VM.

/// The backend's OrderFormState.
enum PhysicianOrderState { notSent, sentForSignature, signed, rejected, submitted }

PhysicianOrderState? physicianOrderStateFrom(Object? raw) => switch ('$raw') {
      'not_sent' => PhysicianOrderState.notSent,
      'sent_for_signature' => PhysicianOrderState.sentForSignature,
      'signed' => PhysicianOrderState.signed,
      'rejected' => PhysicianOrderState.rejected,
      'submitted' => PhysicianOrderState.submitted,
      _ => null,
    };

/// The orders the signed-in user can delete, and where each order is.
class PhysicianOrdersAccess {
  const PhysicianOrdersAccess({this.deletable = const {}, this.states = const {}, this.verbal = const {}});

  final Set<int> deletable;

  /// The verbal orders (patientFormIds), shown with a "VO ✓" tag: they count
  /// as signed (task 3.2). Empty from an older backend.
  final Set<int> verbal;

  /// By patientFormId. Empty from a backend that does not send states yet.
  final Map<int, PhysicianOrderState> states;

  factory PhysicianOrdersAccess.fromJson(Object? data) {
    if (data is! Map) return const PhysicianOrdersAccess();
    final ids = data['patientFormIds'];
    final raw = data['states'];
    final verbal = data['verbalOrders'];
    return PhysicianOrdersAccess(
      verbal: {
        if (verbal is List)
          for (final e in verbal)
            if (e is num) e.toInt(),
      },
      deletable: {
        if (ids is List)
          for (final e in ids)
            if (e is num) e.toInt(),
      },
      states: {
        if (raw is Map)
          for (final e in raw.entries)
            if (int.tryParse('${e.key}') case final id?)
              if (physicianOrderStateFrom(e.value) case final s?) id: s,
      },
    );
  }
}

enum OrderBadgeTone { waiting, done, rejected }

/// The badge an order gets for where it is with the physician; null when it
/// has none (not sent, or only submitted): the row keeps Pending / Completed.
({String label, String tooltip, OrderBadgeTone tone})? physicianOrderBadge(PhysicianOrderState? state) =>
    switch (state) {
      PhysicianOrderState.sentForSignature => (
          label: 'Sent for signature',
          tooltip: 'Waiting on the physician\'s signature. It can no longer be deleted.',
          tone: OrderBadgeTone.waiting,
        ),
      PhysicianOrderState.signed => (
          label: 'Signed',
          tooltip: 'Signed by the physician.',
          tone: OrderBadgeTone.done,
        ),
      PhysicianOrderState.rejected => (
          label: 'Rejected',
          tooltip: 'Rejected by the physician.',
          tone: OrderBadgeTone.rejected,
        ),
      _ => null,
    };

/// The badge of an order not completed yet: "Draft" while it is only saved
/// (autosave or Save, task 4.1), "Submitted" once submitted. Orders no longer
/// show "Pending".
({String label, String tooltip}) unfinishedOrderBadge(PhysicianOrderState? state) => switch (state) {
      PhysicianOrderState.submitted => (
          label: 'Submitted',
          tooltip: kSubmittedOrderTooltip,
        ),
      _ => (
          label: 'Draft',
          tooltip: 'Saved, not submitted yet. Not sent for signature.',
        ),
    };

/// The tooltip on an order's Pending badge, saying whether it was sent.
String? pendingOrderTooltip(PhysicianOrderState? state) => switch (state) {
      PhysicianOrderState.notSent => 'Not sent for signature yet.',
      PhysicianOrderState.submitted => kSubmittedOrderTooltip,
      _ => null,
    };

/// A submitted order waits for QA; it can be deleted until QA approves it.
const String kSubmittedOrderTooltip = 'Submitted, waiting for QA. It can be deleted until QA approves it.';
