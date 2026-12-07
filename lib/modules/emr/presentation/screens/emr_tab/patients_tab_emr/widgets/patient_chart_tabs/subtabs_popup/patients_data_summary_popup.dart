import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/api/api_error_message.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/ai_summary/ai_summary_data.dart';

/// Gets the summary; [refresh] asks the server for a newly written one.
typedef AiSummaryLoader = Future<AiSummaryData> Function(bool refresh);

/// "AI Summary" dialog: the patient behind a New Visit Request's "i", or a
/// document / form of the patient chart. The summary is written by AI on the
/// server and sorted into categories.
class PatientsDataSummaryPopup extends StatefulWidget {
  final String title;
  final AiSummaryLoader load;

  /// "Open patient chart". Returns why the chart could not be opened, or null.
  final Future<String?> Function()? onOpenChart;

  const PatientsDataSummaryPopup({
    super.key,
    this.title = 'AI Summary',
    required this.load,
    this.onOpenChart,
  });

  @override
  State<PatientsDataSummaryPopup> createState() => _PatientsDataSummaryPopupState();
}

class _PatientsDataSummaryPopupState extends State<PatientsDataSummaryPopup> {
  AiSummaryData? _data;
  String? _error;
  bool _loading = true;
  bool _opening = false;
  String? _chartError;

  @override
  void initState() {
    super.initState();
    _load(false);
  }

  Future<void> _load(bool refresh) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.load(refresh);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyApiError(e, fallback: 'Could not get the AI summary. Please try again.');
        _loading = false;
      });
    }
  }

  Future<void> _openChart() async {
    final open = widget.onOpenChart;
    if (open == null || _opening) return;
    setState(() {
      _opening = true;
      _chartError = null;
    });
    final error = await open();
    if (!mounted) return;
    setState(() {
      _opening = false;
      _chartError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(12);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Container(
          decoration: BoxDecoration(
            color: ColorManager.white,
            borderRadius: const BorderRadius.all(radius),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Blue title bar ──
              Container(
                height: 40,
                padding: const EdgeInsets.only(left: 16, right: 4),
                decoration: BoxDecoration(
                  color: ColorManager.bluebottom,
                  borderRadius: const BorderRadius.only(topLeft: radius, topRight: radius),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(widget.title, style: PopupBlueBarText.customTextStyle(context))),
                    IconButton(
                      tooltip: 'Write a new summary',
                      splashRadius: 18,
                      icon: Icon(Icons.refresh, color: ColorManager.white, size: 20),
                      onPressed: _loading ? null : () => _load(true),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      splashRadius: 18,
                      icon: Icon(Icons.close, color: ColorManager.white, size: 22),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              Flexible(
                child: ScrollConfiguration(
                  behavior: const ScrollBehavior().copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                    child: _body(),
                  ),
                ),
              ),

              if (_chartError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                  child: Text(_chartError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: FontSize.s12, color: ColorManager.red, fontWeight: FontWeight.w600)),
                ),

              // ── Buttons ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 82,
                      height: 28,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          side: BorderSide(color: ColorManager.bluebottom),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Back',
                            style: TextStyle(
                                fontSize: FontSize.s12, fontWeight: FontWeight.w700, color: ColorManager.bluebottom)),
                      ),
                    ),
                    if (widget.onOpenChart != null) ...[
                      const SizedBox(width: 12),
                      SizedBox(
                        height: 28,
                        child: ElevatedButton.icon(
                          onPressed: _opening ? null : _openChart,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorManager.bluebottom,
                            foregroundColor: ColorManager.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: _opening
                              ? const SizedBox(
                                  width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.open_in_new, size: 14),
                          label: const Text('Open patient chart',
                              style: TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Column(children: [
          SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: ColorManager.bluebottom)),
          const SizedBox(height: 14),
          Text('Writing the AI summary…', style: _text(FontWeight.w700)),
          const SizedBox(height: 4),
          Text('This can take up to a minute.', style: _text(FontWeight.w400, ColorManager.faintgrey)),
        ]),
      );
    }
    final data = _data;
    if (_error != null || data == null || !data.available || data.isEmpty) {
      final message = _error ?? data?.reason ?? 'The AI did not return a summary.';
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(children: [
          Icon(_error != null ? Icons.cloud_off_outlined : Icons.info_outline, size: 30, color: ColorManager.faintgrey),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: _text(FontWeight.w600)),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => _load(true),
            icon: Icon(Icons.refresh, size: 16, color: ColorManager.bluebottom),
            label: Text('Try again',
                style: TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w700, color: ColorManager.bluebottom)),
          ),
        ]),
      );
    }

    final when = data.generatedAt == null ? '' : ' on ${DateFormat('MM/dd/yyyy hh:mm a').format(data.generatedAt!)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.title.isNotEmpty && data.title != widget.title)
          Text(data.title, style: _text(FontWeight.w700, ColorManager.black, FontSize.s14)),
        if (data.subtitle != null) Text(data.subtitle!, style: _text(FontWeight.w500, ColorManager.faintgrey)),
        if (data.overview != null) ...[
          const SizedBox(height: 10),
          Text(data.overview!, style: _text(FontWeight.w500, ColorManager.mediumgrey).copyWith(height: 1.35)),
        ],
        for (final s in data.sections) ...[
          const SizedBox(height: 14),
          Text(s.heading, style: _text(FontWeight.w700, ColorManager.bluebottom, FontSize.s13)),
          const SizedBox(height: 4),
          for (final p in s.points)
            Padding(
              padding: const EdgeInsets.only(top: 3, left: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('•  ', style: _text(FontWeight.w700, ColorManager.bluebottom)),
                Expanded(child: Text(p, style: _text(FontWeight.w500, ColorManager.mediumgrey).copyWith(height: 1.3))),
              ]),
            ),
        ],
        const SizedBox(height: 16),
        Text('Written by AI from the chart$when. Check it against the chart before acting on it.',
            style: _text(FontWeight.w400, ColorManager.faintgrey, FontSize.s10).copyWith(fontStyle: FontStyle.italic)),
      ],
    );
  }

  TextStyle _text(FontWeight weight, [Color? color, double? size]) => TextStyle(
        fontSize: size ?? FontSize.s12,
        fontWeight: weight,
        color: color ?? ColorManager.mediumgrey,
        decoration: TextDecoration.none,
      );
}
