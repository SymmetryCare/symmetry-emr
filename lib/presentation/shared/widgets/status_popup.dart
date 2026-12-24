import 'dart:async';

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';

/// The app's font, the same one main.dart sets on the theme ([AppFont]), so
/// popup text renders exactly like the rest of the app even where the popup
/// isn't under that theme.
const String _appFont = AppFont.family;

/// What a [StatusPopup] reports. Sets the colour, icon, default title and
/// whether it closes by itself.
enum StatusKind { success, warning, error, info }

/// The one look every result popup in EMR shares (success, error, "please
/// check" and info). The older names — AddSuccessPopup, AddErrorPopup,
/// AddFailePopup, EditSuccessPopup, DeleteSuccessPopup, EMRFailedPopup… —
/// are thin wrappers around this, so their call sites did not change.
///
/// Layout matches [PatientMoveResultPopup]: a tinted ring with an icon that
/// pops in, a title, the message, one button. Success closes after 3 s and
/// a warning after 5 s (a bar at the bottom shows the time left; hovering
/// pauses it). An error stays until it is closed, so there is time to read it.
///
/// The message is tidied by [polishPopupMessage]: Title Case becomes a
/// sentence, "Thank You." and "????" go, and for warnings and errors text
/// written for developers (SQL, field names, "Bad Request") is replaced
/// with a plain sentence.
class StatusPopup extends StatefulWidget {
  final StatusKind kind;
  final String? title;
  final String message;
  final String? buttonText;

  /// null = the default for [kind]; Duration.zero = never.
  final Duration? autoClose;

  /// Shown as a bullet list under the message, as given: not tidied like
  /// the message, so a long list (e.g. unanswered questions) is never
  /// mistaken for developer text.
  final List<String> items;

  const StatusPopup({
    super.key,
    required this.kind,
    required this.message,
    this.title,
    this.buttonText,
    this.autoClose,
    this.items = const [],
  });

  /// Success. The title is guessed from the message ("Zone Added
  /// Successfully" → "Added") unless one is given.
  const StatusPopup.success(String message, {Key? key, String? title})
      : this(key: key, kind: StatusKind.success, message: message, title: title);

  /// Something failed. Stays open until closed.
  const StatusPopup.error(String message, {Key? key, String? title})
      : this(key: key, kind: StatusKind.error, message: message, title: title);

  /// Input to fix before trying again, e.g. "Please select a zone first."
  const StatusPopup.warning(String message, {Key? key, String? title})
      : this(key: key, kind: StatusKind.warning, message: message, title: title);

  /// An error-style message that might be either: a validation sentence
  /// ("Please select…", "File is too large") shows as a warning, anything
  /// else as an error. This is what AddErrorPopup uses, since callers pass
  /// both kinds through it.
  factory StatusPopup.problem(String message, {Key? key, String? title}) =>
      StatusPopup(
        key: key,
        kind: looksLikeValidation(message) ? StatusKind.warning : StatusKind.error,
        message: message,
        title: title,
      );

  @override
  State<StatusPopup> createState() => _StatusPopupState();
}

class _Palette {
  final Color accent;
  final Color tint;
  final Color text;
  final IconData icon;
  const _Palette(this.accent, this.tint, this.text, this.icon);
}

const _title = Color(0xFF2B2B2B);
const _body = Color(0xFF686464);
const _line = Color(0xFFE3E6EA);

_Palette _paletteFor(StatusKind kind) {
  switch (kind) {
    case StatusKind.success:
      return const _Palette(Color(0xFF1FA855), Color(0xFFE8F6EE), Color(0xFF13773B), Icons.check_rounded);
    case StatusKind.warning:
      return const _Palette(Color(0xFFF79009), Color(0xFFFEF4E6), Color(0xFFB54708), Icons.priority_high_rounded);
    case StatusKind.error:
      return const _Palette(Color(0xFFE5372B), Color(0xFFFDECEA), Color(0xFFB42318), Icons.close_rounded);
    case StatusKind.info:
      return const _Palette(Color(0xFF1696C8), Color(0xFFE7F5FB), Color(0xFF0F6E94), Icons.info_outline_rounded);
  }
}

class _StatusPopupState extends State<StatusPopup> with TickerProviderStateMixin {
  late final Duration _autoClose = widget.autoClose ??
      switch (widget.kind) {
        StatusKind.success => const Duration(seconds: 3),
        StatusKind.warning || StatusKind.info => const Duration(seconds: 5),
        StatusKind.error => Duration.zero,
      };
  bool get _timed => _autoClose > Duration.zero;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..forward();
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: _timed ? _autoClose : const Duration(seconds: 1),
  );
  Timer? _timer;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    if (_timed) {
      _countdown.forward();
      _timer = Timer(_autoClose, _close);
    }
  }

  void _close() {
    _timer?.cancel();
    if (_closed || !mounted) return;
    _closed = true;
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.pop();
  }

  void _pause() {
    if (!_timed) return;
    _timer?.cancel();
    _countdown.stop();
  }

  void _resume() {
    if (!_timed || !mounted || _closed) return;
    final left = _autoClose * (1 - _countdown.value);
    _countdown.forward();
    _timer?.cancel();
    _timer = Timer(left, _close);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pop.dispose();
    _countdown.dispose();
    super.dispose();
  }

  TextStyle _style(double size, FontWeight weight, Color color, {double? height}) =>
      TextStyle(
        fontFamily: _appFont,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        decoration: TextDecoration.none,
      );

  @override
  Widget build(BuildContext context) {
    final p = _paletteFor(widget.kind);
    final message = polishPopupMessage(widget.message, kind: widget.kind);
    final title = (widget.title?.trim().isNotEmpty ?? false)
        ? widget.title!.trim()
        : defaultPopupTitle(widget.kind, widget.message);

    return Dialog(
      backgroundColor: ColorManager.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: MouseRegion(
        onEnter: (_) => _pause(),
        onExit: (_) => _resume(),
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: IconButton(
                    tooltip: 'Close',
                    splashRadius: 18,
                    onPressed: _close,
                    icon: const Icon(Icons.close_rounded, size: 20, color: _body),
                  ),
                ),
              ),
              _StatusBadge(palette: p, animation: _pop),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(title, textAlign: TextAlign.center, style: _style(18, FontWeight.w700, _title)),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: widget.items.isEmpty ? 220 : 340),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    children: [
                      SelectableText(
                        message,
                        textAlign: TextAlign.center,
                        style: _style(14, FontWeight.w500, _body, height: 1.45),
                      ),
                      if (widget.items.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        for (final item in widget.items)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 7, right: 8),
                                  child: Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                                  ),
                                ),
                                Expanded(
                                  child: Text(item, style: _style(13, FontWeight.w500, _title, height: 1.4)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: SizedBox(
                  width: double.infinity,
                  height: 40,
                  child: ElevatedButton(
                    autofocus: true,
                    onPressed: _close,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: widget.kind == StatusKind.error ? p.accent : ColorManager.blueprime,
                      foregroundColor: ColorManager.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      widget.buttonText ?? (widget.kind == StatusKind.success ? 'Done' : 'OK'),
                      style: _style(14, FontWeight.w700, ColorManager.white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_timed)
                AnimatedBuilder(
                  animation: _countdown,
                  builder: (_, __) => LinearProgressIndicator(
                    value: 1 - _countdown.value,
                    minHeight: 4,
                    backgroundColor: _line,
                    valueColor: AlwaysStoppedAnimation(p.accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The icon in a tinted ring, popping in with [animation].
class _StatusBadge extends StatelessWidget {
  final _Palette palette;
  final Animation<double> animation;
  final IconData? icon;
  const _StatusBadge({required this.palette, required this.animation, this.icon});

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(shape: BoxShape.circle, color: palette.tint),
        alignment: Alignment.center,
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.accent,
            boxShadow: [
              BoxShadow(color: palette.accent.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6)),
            ],
          ),
          child: Icon(icon ?? palette.icon, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}

// ── Confirm ────────────────────────────────────────────────────────────────

/// Asks before doing something: Delete, Discard changes, Submit…
/// DeletePopup and its siblings wrap this. [danger] makes it red (delete);
/// otherwise it is amber with a blue action button.
class ConfirmPopup extends StatefulWidget {
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final bool danger;
  final bool loading;
  final IconData? icon;

  /// An optional third button between Cancel and the action.
  final String? secondaryText;
  final VoidCallback? onSecondary;

  /// Hides Cancel, for a notice with a single action.
  final bool showCancel;

  const ConfirmPopup({
    super.key,
    required this.title,
    required this.message,
    required this.onConfirm,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    this.onCancel,
    this.danger = false,
    this.loading = false,
    this.icon,
    this.secondaryText,
    this.onSecondary,
    this.showCancel = true,
  });

  @override
  State<ConfirmPopup> createState() => _ConfirmPopupState();
}

class _ConfirmPopupState extends State<ConfirmPopup> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..forward();

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  TextStyle _style(double size, FontWeight weight, Color color, {double? height}) =>
      TextStyle(
        fontFamily: _appFont,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        decoration: TextDecoration.none,
      );

  void _cancel() {
    if (widget.onCancel != null) {
      widget.onCancel!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.danger ? _paletteFor(StatusKind.error) : _paletteFor(StatusKind.warning);
    final actionColor = widget.danger ? p.accent : ColorManager.blueprime;
    final buttons = <Widget>[
      if (widget.showCancel)
        Expanded(
          child: OutlinedButton(
            onPressed: widget.loading ? null : _cancel,
            style: OutlinedButton.styleFrom(
              foregroundColor: _title,
              side: const BorderSide(color: _line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(widget.cancelText, style: _style(14, FontWeight.w700, _title)),
          ),
        ),
      if (widget.secondaryText != null && widget.onSecondary != null)
        Expanded(
          child: OutlinedButton(
            onPressed: widget.loading ? null : widget.onSecondary,
            style: OutlinedButton.styleFrom(
              foregroundColor: ColorManager.bluebottom,
              side: BorderSide(color: ColorManager.blueprime),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(widget.secondaryText!, style: _style(14, FontWeight.w700, ColorManager.bluebottom)),
          ),
        ),
      Expanded(
        child: ElevatedButton(
          autofocus: true,
          onPressed: widget.loading ? null : widget.onConfirm,
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: actionColor,
            disabledBackgroundColor: actionColor.withValues(alpha: 0.6),
            foregroundColor: ColorManager.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: widget.loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(widget.confirmText, style: _style(14, FontWeight.w700, ColorManager.white)),
        ),
      ),
    ];

    return Dialog(
      backgroundColor: ColorManager.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: IconButton(
                  tooltip: 'Close',
                  splashRadius: 18,
                  onPressed: widget.loading ? null : _cancel,
                  icon: const Icon(Icons.close_rounded, size: 20, color: _body),
                ),
              ),
            ),
            _StatusBadge(
              palette: p,
              animation: _pop,
              icon: widget.icon ?? (widget.danger ? Icons.delete_outline_rounded : Icons.help_outline_rounded),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(widget.title, textAlign: TextAlign.center, style: _style(18, FontWeight.w700, _title)),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: _style(14, FontWeight.w500, _body, height: 1.45),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              child: SizedBox(
                height: 40,
                child: Row(
                  children: [
                    for (var i = 0; i < buttons.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      buttons[i],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Wording ─────────────────────────────────────────────────────────────────

final _validation = RegExp(
  r'\b(please|select|enter|fill|required|too large|too big|maximum|max\b|'
  r'must|invalid|no changes|first\b|allow|permission|not supported|'
  r'only|at least|exceeds|limit|choose|missing|empty|no camera|camera access)',
  caseSensitive: false,
);

/// A sentence asking the person to fix their input (warning), as opposed
/// to something that broke (error).
bool looksLikeValidation(String message) {
  final m = message.trim();
  if (m.isEmpty || looksTechnicalMessage(m)) return false;
  if (RegExp(r'\b(failed|could not|couldn.t|unable|went wrong|error)\b', caseSensitive: false)
          .hasMatch(m) &&
      !RegExp(r'^please\b', caseSensitive: false).hasMatch(m)) {
    return false;
  }
  return _validation.hasMatch(m);
}

/// The title a popup gets when the caller gave none.
String defaultPopupTitle(StatusKind kind, String message) {
  final m = message.toLowerCase();
  switch (kind) {
    case StatusKind.success:
      if (RegExp(r'\b(delet|remov)').hasMatch(m)) return 'Deleted';
      if (RegExp(r'\brestor').hasMatch(m)) return 'Restored';
      if (RegExp(r'\bupload').hasMatch(m)) return 'Uploaded';
      if (RegExp(r'\bsent\b|\bsend').hasMatch(m)) return 'Sent';
      if (RegExp(r'\bsubmit').hasMatch(m)) return 'Submitted';
      if (RegExp(r'\b(add|creat)').hasMatch(m)) return 'Added';
      if (RegExp(r'\b(updat|edit|sav|chang)').hasMatch(m)) return 'Saved';
      return 'Success';
    case StatusKind.warning:
      if (RegExp(r'too large|too big|exceeds|maximum size').hasMatch(m)) return 'File too large';
      if (RegExp(r'camera').hasMatch(m)) return 'Camera unavailable';
      if (RegExp(r'no changes').hasMatch(m)) return 'Nothing to save';
      return 'Check the details';
    case StatusKind.error:
      if (RegExp(r'internet|reach the server').hasMatch(m)) return 'No connection';
      if (RegExp(r'session has expired|sign in again').hasMatch(m)) return 'Session expired';
      if (RegExp(r'permission').hasMatch(m)) return 'Not allowed';
      if (RegExp(r'pick (an? )?(image|file|photo)|unable to pick').hasMatch(m)) return "Couldn't add the file";
      if (RegExp(r'upload').hasMatch(m)) return 'Upload failed';
      if (RegExp(r'download').hasMatch(m)) return 'Download failed';
      return 'Something went wrong';
    case StatusKind.info:
      return 'Please note';
  }
}

/// Makes a message fit to show:
///  * empty or (for warnings/errors) developer text → a plain fallback;
///  * "\nThank You.", "!!", "????" and odd spacing removed;
///  * Title Case Like This → a sentence; acronyms (PDF, DC) kept;
///  * ends with a full stop.
/// A message of several lines (e.g. each blocking clinician validation on
/// its own line) keeps its lines and is judged line by line.
String polishPopupMessage(String raw, {StatusKind kind = StatusKind.error}) {
  final fallback = switch (kind) {
    StatusKind.success => 'Your changes have been saved.',
    StatusKind.warning => 'Please check the highlighted details and try again.',
    StatusKind.error => 'Something went wrong. Please try again.',
    StatusKind.info => '',
  };
  final lines = raw
      .replaceAll(RegExp(r'\s*\bthank\s*you\b[.!]*', caseSensitive: false), '')
      .split('\n')
      .where((l) => l.trim().isNotEmpty)
      .toList();
  if (lines.length > 1) {
    final polished = lines.map((l) => polishPopupMessage(l, kind: kind)).toList();
    return polished.contains(fallback) ? fallback : polished.join('\n');
  }
  var t = raw
      .replaceAll(RegExp(r'\s*\bthank\s*you\b[.!]*', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAllMapped(RegExp(r'([!?.])[!?.]+'), (m) => m[1]!)
      .replaceAll(RegExp(r'\s+([.,!?])'), r'$1')
      .trim();
  if (t.isEmpty) return fallback;
  if (kind != StatusKind.success && kind != StatusKind.info && looksTechnicalMessage(t)) {
    return fallback;
  }
  // The generic "Something went wrong!" reads better with a next step.
  if (RegExp(r'^something went wrong[.!]?$', caseSensitive: false).hasMatch(t)) {
    return 'Something went wrong. Please try again.';
  }
  t = _sentenceCase(t);
  if (!RegExp(r'[.!?)]$').hasMatch(t)) t = '$t.';
  return t;
}

/// "Patient Info Updated Successfully" → "Patient info updated successfully".
/// Only when most words are capitalised, so real sentences and names in
/// normal sentences are left alone.
String _sentenceCase(String text) {
  final words = text.split(' ');
  final alpha = words.where((w) => RegExp(r'^[A-Za-z]').hasMatch(w)).toList();
  if (alpha.length < 3) return _capFirst(text);
  final capped = alpha.where((w) => RegExp(r'^[A-Z][a-z]').hasMatch(w)).length;
  if (capped / alpha.length < 0.6) return _capFirst(text);
  var first = true;
  final out = words.map((w) {
    final isAcronym = RegExp(r'^[A-Z0-9]{2,}[^a-z]*$').hasMatch(w);
    final r = (first || isAcronym || !RegExp(r'^[A-Z][a-z]').hasMatch(w))
        ? w
        : w[0].toLowerCase() + w.substring(1);
    if (RegExp(r'[A-Za-z]').hasMatch(w)) first = false;
    return r;
  }).join(' ');
  return _capFirst(out);
}

String _capFirst(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
