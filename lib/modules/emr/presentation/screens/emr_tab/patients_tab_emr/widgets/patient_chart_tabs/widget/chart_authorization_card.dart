import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';

/// One insurance authorization shown on the Patient Chart page.
///
/// TODO(backend): map from the patient authorization API requested in
/// docs/patient-chart-authorization-backend-api.md. Expected fields:
/// authorization number, created at (with timezone), created by,
/// effective start / end date, authorized / used / remaining visit counts,
/// and whether it is the active one.
class ChartAuthorization {
  final int number;
  final String addedAt; // e.g. "2/15/2025, 8:17:00 AM PST"
  final String addedBy; // e.g. "Henry, Rebecca"
  final DateTime effectiveStart;
  final DateTime effectiveEnd;
  final int authorized;
  final int used;
  final int remaining;
  final bool isActive;

  const ChartAuthorization({
    required this.number,
    required this.addedAt,
    required this.addedBy,
    required this.effectiveStart,
    required this.effectiveEnd,
    required this.authorized,
    required this.used,
    required this.remaining,
    this.isActive = false,
  });

  String get effectiveLabel =>
      'Effective: ${_fmt(effectiveStart)} - ${_fmt(effectiveEnd)}';

  static String _fmt(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}/${d.year}';
}

/// Static sample data until the API is wired.
/// TODO(backend): remove once authorizations come from the API.
final ChartAuthorization sampleActiveAuthorization = ChartAuthorization(
  number: 2,
  addedAt: '2/15/2025, 8:17:00 AM PST',
  addedBy: 'Henry, Rebecca',
  effectiveStart: DateTime(2025, 2, 15),
  effectiveEnd: DateTime(2025, 7, 5),
  authorized: 5,
  used: 1,
  remaining: 4,
  isActive: true,
);

/// TODO(backend): remove once old authorizations come from the API.
final List<ChartAuthorization> sampleOldAuthorizations = [
  ChartAuthorization(
    number: 1,
    addedAt: '1/26/2025, 8:17:00 AM PST',
    addedBy: 'Henry, Rebecca',
    effectiveStart: DateTime(2025, 1, 5),
    effectiveEnd: DateTime(2025, 7, 5),
    authorized: 5,
    used: 5,
    remaining: 5,
  ),
];

/// Authorization row: coloured bar (green = active, red = old), title,
/// "Added … By …", effective dates, and Authorized / Used / Remaining.
class ChartAuthorizationCard extends StatelessWidget {
  final ChartAuthorization auth;

  /// Shown under the count columns (used for "View Old Auth").
  final Widget? trailing;

  const ChartAuthorizationCard({super.key, required this.auth, this.trailing});

  @override
  Widget build(BuildContext context) {
    final barColor =
        auth.isActive ? const Color(0xFF2E8B3E) : const Color(0xFFE53935);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 3, color: barColor),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Authorization #${auth.number}',
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Added ${auth.addedAt} By ${auth.addedBy}',
                    style: TextStyle(
                      fontSize: FontSize.s10,
                      fontStyle: FontStyle.italic,
                      color: ColorManager.mediumgrey.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    auth.effectiveLabel,
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.darkgrey,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _CountColumn(header: 'Authorized', value: auth.authorized),
                    _CountColumn(header: 'Used', value: auth.used),
                    _CountColumn(header: 'Remaining', value: auth.remaining),
                  ],
                ),
                if (trailing != null) ...[
                  const SizedBox(height: 12),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountColumn extends StatelessWidget {
  final String header;
  final int value;
  const _CountColumn({required this.header, required this.value});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: FontSize.s11,
      fontWeight: FontWeight.w500,
      color: ColorManager.mediumgrey,
    );
    return SizedBox(
      width: 66,
      child: Column(
        children: [
          Text(header, style: style),
          const SizedBox(height: 8),
          Text('$value', style: style),
        ],
      ),
    );
  }
}
