import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/dashboard_notification_tab.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/new_visit_request_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/new_visit_request_data.dart';

// The red bell's popup. Its look follows the design screenshot: a white card
// under the bell, one row per notification with a tinted round icon, the
// message and date in the notification's colour (patient names in bold), a
// small X, and the row's action button(s) on the right.

enum _NotifType { approval, warning, rejected, authorized, correction, hha, declined, visitRequest, reassigned }

_NotifType _typeFromString(String type) {
  switch (type.toLowerCase()) {
    case 'approval':               return _NotifType.approval;
    case 'oasis_correction':       return _NotifType.warning;
    case 'rejected':               return _NotifType.rejected;
    case 'authorized':             return _NotifType.authorized;
    case 'correction':             return _NotifType.correction;
    case 'lupa_risk':              return _NotifType.hha;
    case 'declined':               return _NotifType.declined;
    case 'visit_request_received': return _NotifType.visitRequest;
    case 'visit_reassigned':       return _NotifType.reassigned;
    default:                       return _NotifType.approval;
  }
}

/// The one button a row shows, as in the design. Visit requests show
/// Accept + Decline instead; a rejected request shows none.
String? _actionLabelFromType(_NotifType type) {
  switch (type) {
    case _NotifType.approval:   return 'Call Patient';
    case _NotifType.warning:    return 'Create Order';
    case _NotifType.authorized: return 'Patient Schedule';
    case _NotifType.correction: return 'Correct';
    case _NotifType.hha:        return 'Patient Schedule';
    case _NotifType.declined:   return 'My Schedule';
    case _NotifType.rejected:
    case _NotifType.reassigned:
    case _NotifType.visitRequest:
      return null;
  }
}

bool _showAcceptDecline(_NotifType type) => type == _NotifType.visitRequest;

// ── Colours (sampled from the design) ─────────────────────────────────────────
class _NotifPalette {
  static const Color maroon = Color(0xFF7A0407);
  static const Color maroonBg = Color(0xFFE9C9C9);
  static const Color green = Color(0xFF007318);
  static const Color greenBg = Color(0xFFC3E1C6);
  static const Color grey = Color(0xFF5D5959);
  static const Color greyBg = Color(0xFFF2F2F2);
  static const Color orange = Color(0xFFF78C26);
  static const Color orangeBg = Color(0xFFFEE7D2);

  static const Color button = Color(0xFF29A7D1);
  static const Color buttonBorder = Color(0xFF39ACD4);
  static const Color dismiss = Color(0xFF666363);
  static const Color divider = Color(0xFFE4E4E4);
}

class _Tone {
  final Color text;
  final Color bg;
  const _Tone(this.text, this.bg);

  static const maroon = _Tone(_NotifPalette.maroon, _NotifPalette.maroonBg);
  static const green = _Tone(_NotifPalette.green, _NotifPalette.greenBg);
  static const grey = _Tone(_NotifPalette.grey, _NotifPalette.greyBg);
  static const orange = _Tone(_NotifPalette.orange, _NotifPalette.orangeBg);
}

/// The server's colour when it sends one we know, else the design's colour
/// for that kind of notification.
_Tone _toneFor(_NotifType type, String serverColor) {
  switch (serverColor.trim().toUpperCase()) {
    case 'RED':    return _Tone.maroon;
    case 'GREEN':  return _Tone.green;
    case 'YELLOW':
    case 'ORANGE': return _Tone.orange;
    case 'GREY':
    case 'GRAY':   return _Tone.grey;
  }
  switch (type) {
    case _NotifType.approval:
    case _NotifType.declined:
    case _NotifType.visitRequest:
      return _Tone.maroon;
    case _NotifType.warning:
      return _Tone.green;
    case _NotifType.rejected:
      return _Tone.grey;
    case _NotifType.authorized:
    case _NotifType.correction:
    case _NotifType.hha:
    case _NotifType.reassigned:
      return _Tone.orange;
  }
}

IconData _iconFor(_NotifType type) {
  switch (type) {
    case _NotifType.approval:     return Icons.thumb_up;
    case _NotifType.warning:      return Icons.event;
    case _NotifType.rejected:     return Icons.close;
    case _NotifType.authorized:   return Icons.done_all;
    case _NotifType.correction:   return Icons.edit_outlined;
    case _NotifType.hha:          return Icons.priority_high;
    case _NotifType.declined:     return Icons.thumb_down_alt_outlined;
    case _NotifType.visitRequest: return Icons.add;
    case _NotifType.reassigned:   return Icons.swap_horiz;
  }
}

/// "April 25, 2022 | 12:24 PM"; the raw text if it is not a date.
String _formatNotifDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return DateFormat('MMMM d, yyyy | h:mm a').format(parsed.toLocal());
}

/// Words drawn in bold inside the message: any name the server sends in the
/// notification's data (patientName, clinician_name, …).
List<String> _boldWords(Map<String, dynamic>? data) {
  if (data == null) return const [];
  final words = <String>[];
  data.forEach((key, value) {
    if (value is String && value.trim().length > 1 && key.toLowerCase().contains('name')) {
      words.add(value.trim());
    }
  });
  // Longest first, so "Richard Miller" wins over "Richard".
  words.sort((a, b) => b.length.compareTo(a.length));
  return words;
}

/// The message as spans: text between ** ** and the [bold] words in bold.
List<TextSpan> _messageSpans(String message, List<String> bold) {
  const boldStyle = TextStyle(fontWeight: FontWeight.w700);
  final spans = <TextSpan>[];
  final parts = message.split('**');
  for (var i = 0; i < parts.length; i++) {
    final part = parts[i];
    if (part.isEmpty) continue;
    if (i.isOdd) {
      spans.add(TextSpan(text: part, style: boldStyle));
      continue;
    }
    if (bold.isEmpty) {
      spans.add(TextSpan(text: part));
      continue;
    }
    final pattern = RegExp(bold.map(RegExp.escape).join('|'));
    var at = 0;
    for (final m in pattern.allMatches(part)) {
      if (m.start > at) spans.add(TextSpan(text: part.substring(at, m.start)));
      spans.add(TextSpan(text: m.group(0), style: boldStyle));
      at = m.end;
    }
    if (at < part.length) spans.add(TextSpan(text: part.substring(at)));
  }
  return spans;
}

// ── Panel ─────────────────────────────────────────────────────────────────────
class EMRNotificationPanel extends StatefulWidget {
  final VoidCallback onClose;

  /// Called when notifications were marked read or a request was answered,
  /// so the bell's count can refresh.
  final VoidCallback? onUnreadChanged;

  /// Accept / Decline on a visit request: open the New Visit Request card's
  /// Approve / Reject popup, then call `answered`. Passed in so this panel
  /// does not pull those (web-only) screens into its tests.
  final void Function(BuildContext context, RequestVisitData request, VoidCallback answered)? onAcceptRequest;
  final void Function(BuildContext context, RequestVisitData request, VoidCallback answered)? onDeclineRequest;

  /// Shows these instead of calling the API (tests and design checks).
  @visibleForTesting
  final List<NotificationData>? debugNotifications;

  /// With [debugNotifications]: the visit requests still waiting for an answer.
  @visibleForTesting
  final List<RequestVisitData>? debugPendingRequests;

  const EMRNotificationPanel({
    super.key,
    required this.onClose,
    this.onUnreadChanged,
    this.onAcceptRequest,
    this.onDeclineRequest,
    this.debugNotifications,
    this.debugPendingRequests,
  });

  @override
  State<EMRNotificationPanel> createState() => _EMRNotificationPanelState();
}

class _EMRNotificationPanelState extends State<EMRNotificationPanel> {
  List<NotificationData> _notifications = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  int _page = 1;
  int _totalPages = 1;

  /// Marked read in this panel (the list's isRead is what the server sent).
  final Set<int> _readIds = {};

  /// The clinician's visit requests still waiting for an answer, by visit:
  /// Accept / Decline show only on a request that is still one.
  Map<int, RequestVisitData> _pending = {};

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final debug = widget.debugNotifications;
    if (debug != null) {
      _notifications = List.of(debug);
      _pending = {for (final v in widget.debugPendingRequests ?? const <RequestVisitData>[]) v.visitId: v};
      _isLoading = false;
    } else {
      _loadNotifications();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100 &&
        !_isLoadingMore &&
        _page < _totalPages) {
      _loadMoreNotifications();
    }
  }

  // @@@ initial / refresh load — always resets to page 1
  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _page = 1;
      _notifications = [];
    });

    try {
      final data = await getNotificationData(context);
      if (!mounted) return;
      await _loadPending(data);
      if (!mounted) return;
      setState(() {
        _notifications = data;
        // @@@ set _totalPages here when your API returns it
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load notifications';
        _isLoading = false;
      });
    }
  }

  // @@@ separate method for load-more to avoid flag conflicts
  Future<void> _loadMoreNotifications() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _page + 1;
      final data = await getNotificationData(context); // @@@ pass nextPage when API supports it
      if (!mounted) return;
      setState(() {
        _notifications.addAll(data);
        _page = nextPage;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

  void _dismiss(int index) => setState(() => _notifications.removeAt(index));

  bool _isUnread(NotificationData n) => !n.isRead && !_readIds.contains(n.notificationId);

  int? _visitIdOf(NotificationData n) => int.tryParse('${n.data?['visitId'] ?? ''}');

  /// A visit request this clinician can still accept or decline. A "Visit
  /// Assigned" one (already accepted for them) never is.
  RequestVisitData? _openRequest(NotificationData n) {
    if (_typeFromString(n.type) != _NotifType.visitRequest) return null;
    final visitId = _visitIdOf(n);
    return visitId == null ? null : _pending[visitId];
  }

  /// Which of [notifications]' visit requests still wait for an answer:
  /// today's from the New Visit Request list, later days' one by one (that
  /// list is today's only).
  Future<void> _loadPending(List<NotificationData> notifications) async {
    try {
      final clinicianId = await TokenManager.getEmployeeId();
      if (!mounted || clinicianId == 0) return;
      final today = await getRequestVisitList(
        context,
        clinicianId: clinicianId,
        visitStatus: 'pending',
        patientName: 'all',
      );
      if (!mounted) return;
      final pending = {for (final v in today.visits) v.visitId: v};
      final others = {
        for (final n in notifications)
          if (_typeFromString(n.type) == _NotifType.visitRequest)
            if (_visitIdOf(n) case final id? when !pending.containsKey(id)) id,
      };
      final found = await Future.wait([
        for (final id in others) getPendingVisitRequest(context, clinicianId: clinicianId, visitId: id),
      ]);
      if (!mounted) return;
      for (final v in found) {
        if (v != null) pending[v.visitId] = v;
      }
      setState(() => _pending = pending);
    } catch (e) {
      debugPrint('Pending visit requests for notifications failed: $e');
    }
  }

  Future<void> _markRead(NotificationData n) async {
    if (!_isUnread(n)) return;
    setState(() => _readIds.add(n.notificationId));
    final saved = await markNotificationRead(context, n.notificationId);
    if (!mounted) return;
    if (!saved) setState(() => _readIds.remove(n.notificationId));
    widget.onUnreadChanged?.call();
  }

  Future<void> _markAllRead() async {
    final unread = _notifications.where(_isUnread).map((n) => n.notificationId).toList();
    if (unread.isEmpty) return;
    setState(() => _readIds.addAll(unread));
    final saved = await markAllNotificationsRead(context);
    if (!mounted) return;
    if (!saved) setState(() => _readIds.removeAll(unread));
    widget.onUnreadChanged?.call();
  }

  /// After Accept or Decline: the request is answered, so it is read and its
  /// buttons go.
  Future<void> _answered(NotificationData n) async {
    await _markRead(n);
    await _loadPending(_notifications);
  }

  void _accept(NotificationData n, RequestVisitData v) =>
      widget.onAcceptRequest?.call(context, v, () => _answered(n));

  void _decline(NotificationData n, RequestVisitData v) =>
      widget.onDeclineRequest?.call(context, v, () => _answered(n));

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 14, 6),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Notifications',
                    style: TextStyle(
                      fontFamily: AppFont.family,
                      fontSize: FontSize.s14,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ),
                if (_notifications.any(_isUnread))
                  TextButton(
                    onPressed: _markAllRead,
                    style: TextButton.styleFrom(
                      foregroundColor: _NotifPalette.button,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Mark all as read',
                      style: TextStyle(fontFamily: AppFont.family, fontSize: FontSize.s12, fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(width: 6),
                InkWell(
                  splashColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  focusColor: Colors.transparent,
                  onTap: widget.onClose,
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 24, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),

          // ── Body ──────────────────────────────────────────────────
          Flexible(
            child: EmrLoadSwitch(
              loading: _isLoading,
              skeleton: const SizedBox(
                height: 320,
                child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 6),
              ),
              builder: (context) => _error != null
                  ? _NotifMessage(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade300, size: 32),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(
                              fontSize: FontSize.s12,
                              color: _NotifPalette.grey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: _loadNotifications,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : _notifications.isEmpty
                      ? _NotifMessage(
                          child: Text(
                            'No notifications!',
                            style: AllNoDataAvailable.customTextStyle(context),
                          ),
                        )
                      : Scrollbar(
                          controller: _scrollController,
                          child: ListView.separated(
                            controller: _scrollController,
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(20, 0, 18, 8),
                            itemCount: _notifications.length + (_isLoadingMore ? 1 : 0),
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1, thickness: 1, color: _NotifPalette.divider),
                            itemBuilder: (context, index) {
                              if (index == _notifications.length) {
                                return const EmrPanelShimmer(
                                  kind: EmrSkeleton.rows,
                                  count: 1,
                                  height: 72,
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                );
                              }
                              final notif = _notifications[index];
                              final notifType = _typeFromString(notif.type);
                              final request = _openRequest(notif);
                              return _NotifTile(
                                notifType: notifType,
                                tone: _toneFor(notifType, notif.color),
                                message: notif.body.isNotEmpty ? notif.body : notif.title,
                                boldWords: _boldWords(notif.data),
                                createdAt: _formatNotifDate(notif.createdAt),
                                actionLabel: _actionLabelFromType(notifType),
                                showAcceptDecline: _showAcceptDecline(notifType) && request != null,
                                unread: _isUnread(notif),
                                onMarkRead: () => _markRead(notif),
                                onAccept: request == null ? null : () => _accept(notif, request),
                                onDecline: request == null ? null : () => _decline(notif, request),
                                onDismiss: () => _dismiss(index),
                              );
                            },
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Error / empty text, centred in a short area so the popup keeps a size.
class _NotifMessage extends StatelessWidget {
  final Widget child;
  const _NotifMessage({required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 180, child: Center(child: child));
  }
}

// ── Notification Tile ─────────────────────────────────────────────────────────
class _NotifTile extends StatelessWidget {
  final _NotifType notifType;
  final _Tone tone;
  final String message;
  final List<String> boldWords;
  final String createdAt;
  final String? actionLabel;
  final bool showAcceptDecline;
  final VoidCallback onDismiss;

  /// Not read yet: a blue dot and "Mark as read".
  final bool unread;
  final VoidCallback? onMarkRead;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const _NotifTile({
    required this.notifType,
    required this.tone,
    required this.message,
    required this.boldWords,
    required this.createdAt,
    required this.onDismiss,
    this.actionLabel,
    this.showAcceptDecline = false,
    this.unread = false,
    this.onMarkRead,
    this.onAccept,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final hasButtons = actionLabel != null || showAcceptDecline;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Round icon, with a blue dot while unread ────────────
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: tone.bg, shape: BoxShape.circle),
                    child: Icon(_iconFor(notifType), size: 22, color: tone.text),
                  ),
                  if (unread)
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _NotifPalette.button,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),

            // ── Message + date ──────────────────────────────────────
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(children: _messageSpans(message, boldWords)),
                    style: TextStyle(
                      fontFamily: AppFont.family,
                      fontSize: FontSize.s12,
                      fontWeight: FontWeight.w500,
                      color: tone.text,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          createdAt,
                          style: TextStyle(
                            fontFamily: AppFont.family,
                            fontSize: FontSize.s11,
                            fontWeight: FontWeight.w500,
                            color: tone.text,
                          ),
                        ),
                      ),
                      if (unread && onMarkRead != null) ...[
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: onMarkRead,
                          borderRadius: BorderRadius.circular(4),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                            child: Text(
                              'Mark as read',
                              style: TextStyle(
                                fontFamily: AppFont.family,
                                fontSize: FontSize.s11,
                                fontWeight: FontWeight.w600,
                                color: _NotifPalette.button,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // ── X on top, button(s) at the bottom ───────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(Icons.close, size: 16, color: _NotifPalette.dismiss),
                  ),
                ),
                if (hasButtons) ...[
                  const Spacer(),
                  const SizedBox(height: 8),
                  if (showAcceptDecline)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _NotifButton(label: 'Accept', width: 52, onPressed: onAccept ?? () {}),
                        const SizedBox(width: 6),
                        _NotifButton(label: 'Decline', width: 52, onPressed: onDecline ?? () {}),
                      ],
                    )
                  else
                    // TODO: open the screen the label names.
                    _NotifButton(label: actionLabel!, onPressed: () {}),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small white button with a light-blue outline, as in the design. All
/// single buttons share one width, like the design's column of buttons.
class _NotifButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final double width;

  const _NotifButton({required this.label, required this.onPressed, this.width = 110});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 26,
      width: width,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(width, 26),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          foregroundColor: _NotifPalette.button,
          backgroundColor: Colors.white,
          side: const BorderSide(color: _NotifPalette.buttonBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontFamily: AppFont.family,
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w500,
            color: _NotifPalette.button,
          ),
        ),
      ),
    );
  }
}
