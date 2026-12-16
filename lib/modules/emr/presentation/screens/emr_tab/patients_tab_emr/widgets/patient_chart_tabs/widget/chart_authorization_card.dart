import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// One insurance authorization shown on the Patient Chart page, from
/// `GET /patient-authorization/patient/{patientId}` (Billing's
/// authorizations, or the referral's (RIS) first one while Billing has none).
class ChartAuthorization {
  final int number;
  final String addedAt; // e.g. "2/15/2025, 8:17 AM"
  final String addedBy; // e.g. "Henry, Rebecca"; empty when unknown
  final String lastUpdated; // e.g. "12/10/2026"; empty when unknown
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
    this.lastUpdated = '',
    required this.effectiveStart,
    required this.effectiveEnd,
    required this.authorized,
    required this.used,
    required this.remaining,
    this.isActive = false,
  });

  String get effectiveLabel =>
      'Effective: ${_fmt(effectiveStart)} - ${_fmt(effectiveEnd)}';

  String get addedLabel =>
      addedBy.trim().isEmpty ? 'Added $addedAt' : 'Added $addedAt By $addedBy';

  /// Chronological: earliest effective start first; authorizations with the
  /// same start in the order they were added (by number).
  static int chronological(ChartAuthorization a, ChartAuthorization b) {
    final byStart = a.effectiveStart.compareTo(b.effectiveStart);
    return byStart != 0 ? byStart : a.number.compareTo(b.number);
  }

  /// In effect on [today] and with visits left: not expired, not used up,
  /// and already started.
  bool isCurrentOn(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    return remaining > 0 && !effectiveEnd.isBefore(day) && !effectiveStart.isAfter(day);
  }

  /// One row of the API. Null when its dates are missing.
  static ChartAuthorization? fromJson(Map<String, dynamic> j, {bool isActive = false}) {
    final start = _day(j['effective_start']);
    final end = _day(j['effective_end']);
    if (start == null || end == null) return null;
    final createdAt = _instant(j['created_at']);
    final updatedAt = _instant(j['updated_at']) ?? createdAt;
    final by = j['created_by'];
    final authorized = _int(j['visits_authorized']);
    final used = _int(j['visits_used']);
    return ChartAuthorization(
      number: _int(j['authorization_no']),
      addedAt: createdAt == null ? kEmptyValue : _addedFormat.format(createdAt),
      addedBy: by is Map ? (by['name'] ?? '').toString() : '',
      lastUpdated: updatedAt == null ? '' : _fmt(updatedAt),
      effectiveStart: start,
      effectiveEnd: end,
      authorized: authorized,
      used: used,
      remaining: j['visits_remaining'] == null ? (authorized - used).clamp(0, authorized) : _int(j['visits_remaining']),
      isActive: isActive,
    );
  }

  static int _int(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  /// "2026-11-15" -> 15 Nov 2026 (a date, no time zone).
  static DateTime? _day(Object? v) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch('${v ?? ''}');
    if (m == null) return null;
    return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  /// A real instant (created / updated time), shown in the device's time.
  static DateTime? _instant(Object? v) => DateTime.tryParse('${v ?? ''}')?.toLocal();

  static final DateFormat _addedFormat = DateFormat('M/d/yyyy, h:mm a');

  static String _fmt(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}/${d.year}';
}

/// The patient's authorizations for the chart page: the ones in effect
/// (Active Authorization) and the rest (View Old Auth).
class ChartAuthorizations {
  final List<ChartAuthorization> active;
  final List<ChartAuthorization> old;
  const ChartAuthorizations({this.active = const [], this.old = const []});

  static const empty = ChartAuthorizations();

  /// The API answer `{active, active_all, upcoming, old}`. Only ones in
  /// effect on [today] with visits left are active; an expired or used-up
  /// one goes to old even if the server judged it for an earlier episode.
  /// Upcoming ones are in neither.
  factory ChartAuthorizations.fromApi(Object? data, DateTime today) {
    if (data is! Map) return empty;
    List<ChartAuthorization> rows(Object? list, {bool isActive = false}) => [
          if (list is List)
            for (final r in list)
              if (r is Map)
                if (ChartAuthorization.fromJson(Map<String, dynamic>.from(r), isActive: isActive) case final a?) a,
        ];
    final inEffect = rows(data['active_all'] ?? [if (data['active'] != null) data['active']], isActive: true);
    final active = inEffect.where((a) => a.isCurrentOn(today)).toList()
      ..sort(ChartAuthorization.chronological);
    final old = [
      for (final a in inEffect)
        if (!a.isCurrentOn(today)) a.asOld(),
      ...rows(data['old']),
    ]..sort((a, b) => b.number.compareTo(a.number));
    return ChartAuthorizations(active: active, old: old);
  }
}

extension on ChartAuthorization {
  ChartAuthorization asOld() => ChartAuthorization(
        number: number,
        addedAt: addedAt,
        addedBy: addedBy,
        lastUpdated: lastUpdated,
        effectiveStart: effectiveStart,
        effectiveEnd: effectiveEnd,
        authorized: authorized,
        used: used,
        remaining: remaining,
      );
}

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
                    auth.addedLabel,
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
                  if (auth.lastUpdated.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Last updated: ${auth.lastUpdated}',
                      style: TextStyle(
                        fontSize: FontSize.s10,
                        color: ColorManager.mediumgrey,
                      ),
                    ),
                  ],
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
