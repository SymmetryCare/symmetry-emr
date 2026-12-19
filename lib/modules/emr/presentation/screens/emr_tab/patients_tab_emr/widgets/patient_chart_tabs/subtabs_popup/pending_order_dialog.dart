import 'package:flutter/material.dart';

/// Create Order when the patient already has a pending Physician Order
/// (5.3.1): write the medications in that order, or start a new one.
enum PendingOrderChoice { combine, createNew }

/// 2026-12-11 -> 12/11/2026 (left as it is when it is not a date).
String pendingOrderUsDate(String iso) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(iso.trim());
  return m == null ? iso : '${m[2]}/${m[3]}/${m[1]}';
}

/// The question the dialog asks.
String pendingOrderQuestion(String isoDate) =>
    'You already have a pending physician order dated ${pendingOrderUsDate(isoDate)}. '
    'Combine with that order or create a new order?';

/// Why Combine is off for an order from another day.
const String kOtherDayOrderNote =
    'That order is from another day, so it stays separate: create a new order.';

/// Asks Combine or Create new order. Combine is the default (fewer orders),
/// but only an order started today can be combined. Null when closed.
Future<PendingOrderChoice?> askPendingOrder(BuildContext context,
    {required String date, required bool sameDay}) {
  return showDialog<PendingOrderChoice>(
    context: context,
    builder: (_) => PendingOrderDialog(date: date, sameDay: sameDay),
  );
}

class PendingOrderDialog extends StatelessWidget {
  const PendingOrderDialog({super.key, required this.date, required this.sameDay});

  /// YYYY-MM-DD, the day the pending order was started.
  final String date;

  /// Started today: only then can it be combined.
  final bool sameDay;

  @override
  Widget build(BuildContext context) {
    final createNew = TextButton(
      autofocus: !sameDay,
      onPressed: () => Navigator.pop(context, PendingOrderChoice.createNew),
      child: const Text('Create new order'),
    );
    final combine = FilledButton(
      autofocus: sameDay,
      onPressed: sameDay ? () => Navigator.pop(context, PendingOrderChoice.combine) : null,
      child: const Text('Combine'),
    );
    return AlertDialog(
      title: Row(
        children: [
          const Expanded(child: Text('Pending physician order')),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pendingOrderQuestion(date)),
            if (!sameDay) ...[
              const SizedBox(height: 10),
              Text(kOtherDayOrderNote,
                  style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
            ],
          ],
        ),
      ),
      actions: [createNew, combine],
    );
  }
}
