import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_initial_contact_data/intro_call_transcript_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_scrollbar.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

/// Patient Profile → Initial Contact → Intro Call Details: the RIS intro call
/// as text, laid out like RIS's Transcripts tab (staff on the left, the
/// patient on the right). Read-only.
class IntroCallDetailsPopup extends StatefulWidget {
  /// Loads the transcript; called again by Try again and Refresh.
  final Future<IntroCallTranscriptData> Function() load;

  const IntroCallDetailsPopup({super.key, required this.load});

  @override
  State<IntroCallDetailsPopup> createState() => _IntroCallDetailsPopupState();
}

class _IntroCallDetailsPopupState extends State<IntroCallDetailsPopup> {
  late Future<IntroCallTranscriptData> _future = widget.load();
  final _scroll = ScrollController();

  void _reload() => setState(() {
        _future = widget.load();
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: 620,
      height: 560,
      title: 'Intro Call Details',
      body: const [],
      expandedBody: FutureBuilder<IntroCallTranscriptData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const EmrPanelShimmer(
              key: ValueKey('intro-call-loading'),
              kind: EmrSkeleton.rows,
              count: 5,
            );
          }
          if (snapshot.hasError) {
            return _Notice(
              icon: Icons.error_outline_rounded,
              title: "Couldn't load the transcript",
              message: friendlyApiError(snapshot.error!),
              action: 'Try again',
              onAction: _reload,
            );
          }
          final data = snapshot.data ?? IntroCallTranscriptData.none;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_summary(data).isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(30, 16, 30, 12),
                  child: Text(
                    _summary(data),
                    style: _style(FontSize.s13, FontWeight.w600, ColorManager.mediumgrey),
                  ),
                ),
                const Divider(height: 1),
              ],
              Expanded(child: _content(data)),
            ],
          );
        },
      ),
    );
  }

  Widget _content(IntroCallTranscriptData data) {
    switch (data.status) {
      case IntroCallTranscriptStatus.processing:
        return _Notice(
          icon: Icons.hourglass_empty_rounded,
          title: 'Transcript in progress',
          message: 'The intro call is still being turned into text. Check again in a few minutes.',
          action: 'Refresh',
          onAction: _reload,
        );
      case IntroCallTranscriptStatus.failed:
        return const _Notice(
          icon: Icons.error_outline_rounded,
          title: 'No transcript',
          message: 'The intro call could not be turned into text.',
        );
      case IntroCallTranscriptStatus.notRecorded:
        return const _Notice(
          icon: Icons.speaker_notes_off_outlined,
          title: 'No transcript',
          message: 'There is no intro call transcript for this patient.',
        );
      case IntroCallTranscriptStatus.ready:
        return EmrScrollbar(
          controller: _scroll,
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(30, 16, 30, 24),
            itemCount: data.messages.length,
            itemBuilder: (_, i) => _MessageRow(message: data.messages[i]),
          ),
        );
    }
  }

  /// "Dec 18, 2026, 2:05 PM · 12 min · Rebecca Henry", without what is unknown.
  static String _summary(IntroCallTranscriptData d) {
    final started = d.startedAt;
    final seconds = d.durationSeconds ?? 0;
    return [
      if (started != null) '${usDateText(started)}, ${ClinicTime.time12(started)}',
      if (seconds > 0) seconds < 60 ? '$seconds sec' : '${(seconds / 60).round()} min',
      if (d.staffName.isNotEmpty) d.staffName,
    ].join('  ·  ');
  }
}

TextStyle _style(double size, FontWeight weight, Color color, {double? height}) =>
    TextStyle(fontSize: size, fontWeight: weight, color: color, height: height);

class _MessageRow extends StatelessWidget {
  final IntroCallMessage message;
  const _MessageRow({required this.message});

  @override
  Widget build(BuildContext context) {
    final staff = message.isStaff;
    final name = message.speakerName.isNotEmpty ? message.speakerName : (staff ? 'Staff' : 'Patient');
    final time = message.spokenAt == null ? '' : '  ${ClinicTime.time12(message.spokenAt)}';
    return Align(
      alignment: staff ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: staff ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text('$name$time', style: _style(FontSize.s12, FontWeight.w500, ColorManager.mediumgrey)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: staff ? const Color(0xFFF1F3F5) : ColorManager.SMFBlue,
                  // The square corner points at the speaker, as in RIS.
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(staff ? 0 : 10),
                    topRight: Radius.circular(staff ? 10 : 0),
                    bottomLeft: const Radius.circular(10),
                    bottomRight: const Radius.circular(10),
                  ),
                ),
                child: Text(
                  message.text,
                  style: _style(FontSize.s14, FontWeight.w500, const Color(0xFF2B2B2B), height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nothing to read: why, and a button when trying again can help.
class _Notice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  const _Notice({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: ColorManager.bluebottom),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: _style(FontSize.s16, FontWeight.w700, const Color(0xFF2B2B2B)),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _style(FontSize.s14, FontWeight.w500, ColorManager.mediumgrey, height: 1.45),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: ColorManager.blueprime,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(action!, style: _style(FontSize.s14, FontWeight.w700, ColorManager.white)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
