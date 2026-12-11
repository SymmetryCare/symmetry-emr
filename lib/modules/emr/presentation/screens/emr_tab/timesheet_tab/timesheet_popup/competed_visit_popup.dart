import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/timesheet_tab_manager/timesheet_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/timesheet_tab_data/timesheet_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

class CompletedVisitsPopup extends StatelessWidget {
  final String date;
  const CompletedVisitsPopup({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtonsColoum(
      width: 450,
      height: 350,
      title: 'Completed Visits',
      body: [CompletedVisitsList(date: date)],
    );
  }
}

/// A day's completed visits (loading, empty state and rows). Used by
/// [CompletedVisitsPopup] and the Completed tab of the Timesheet day popup.
class CompletedVisitsList extends StatefulWidget {
  /// The day, as yyyy-MM-dd.
  final String date;

  /// Loads the visits; defaults to the timesheet API. Tests pass a fake.
  final Future<List<CompletedVisitsPopupData>> Function(
      BuildContext context, String date)? loader;

  const CompletedVisitsList({super.key, required this.date, this.loader});

  @override
  State<CompletedVisitsList> createState() => _CompletedVisitsListState();
}

class _CompletedVisitsListState extends State<CompletedVisitsList>
    with AutomaticKeepAliveClientMixin {
  List<CompletedVisitsPopupData>? _visits;

  // Kept alive so switching tabs doesn't reload the list.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data =
        await (widget.loader ?? getCompletedVisitsPopup)(context, widget.date);
    if (!mounted) return;
    setState(() => _visits = data);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final visits = _visits;
    return EmrLoadSwitch(
      loading: visits == null,
      skeleton: const SizedBox(height: 200, child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 3, padding: EdgeInsets.zero)),
      builder: (context) {
        if (visits!.isEmpty) {
          return const SizedBox(
            height: 200,
            child: Center(
              child: Text(
                'No completed visits!',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          );
        }
        return SizedBox(
          height: 260,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: ListView.builder(
              itemCount: visits.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppPadding.p10),
                child: _CompletedVisitRow(
                  visitNumber: i + 1,
                  data: visits[i],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Single completed visit row ────────────────────────────────────────────────

class _CompletedVisitRow extends StatelessWidget {
  final int visitNumber;
  final CompletedVisitsPopupData data;

  const _CompletedVisitRow({
    required this.visitNumber,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final initials = data.patientName.trim().split(' ').length >= 2
        ? '${data.patientName.trim().split(' ').first[0]}${data.patientName.trim().split(' ').last[0]}'
        .toUpperCase()
        : data.patientName.trim().isNotEmpty
        ? data.patientName.trim()[0].toUpperCase()
        : '?';

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade300, width: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [

          // ── Colored left border indicator ─────────────────────────────────
          Container(
            width: 18,
            height: 80,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: ColorManager.incidentskin,
              borderRadius: BorderRadius.circular(2),
            ),
            alignment: Alignment.center,
            child: RotatedBox(
              quarterTurns: 3,
              child: SizedBox(
                width: 76,
                child: _VisitTypeLabel(text: data.visitTypeName),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // ── Avatar ────────────────────────────────────────────────────────
          EmrAvatar(url: data.patientImgUrl, name: data.patientName, radius: 18),
          const SizedBox(width: 10),

          // ── Visit number + name + visit type ──────────────────────────────
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visit $visitNumber',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.patientName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${data.visitTypeName} Visit',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),

          // ── Amount ────────────────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Text(
              data.visitCharge != null
                  ? '\$${data.visitCharge!.toStringAsFixed(0)}'
                  : '-',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF43A047),
              ),
            ),
          ),

          // ── Date + Time ───────────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today,
                        size: 11, color: Colors.blue.shade400),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        data.visitDate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.blue.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${data.timeFrom}–${data.timeTo}',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.blue.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // ── Circular progress ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(right: AppPadding.p5),
            child: _CircularProgressBadge(percent: data.completionPercentage),
          ),
        ],
      ),
    );
  }
}

// ── Auto-fit visit type label: full text if it fits in 1 line, else initials ──

class _VisitTypeLabel extends StatelessWidget {
  final String text;

  const _VisitTypeLabel({required this.text});

  String get _initials {
    final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    return words.map((w) => w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 9,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      letterSpacing: 0.5,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);

        final fits = !painter.didExceedMaxLines;

        return Text(
          fits ? text : _initials,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        );
      },
    );
  }
}

// ── Circular progress badge ───────────────────────────────────────────────────

class _CircularProgressBadge extends StatelessWidget {
  final int percent;

  const _CircularProgressBadge({required this.percent});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: percent / 100,
            strokeWidth: 5.5,
            backgroundColor: Colors.grey.shade200,
            valueColor: const AlwaysStoppedAnimation<Color>(
              Color(0xFF43A047),
            ),
          ),
          Center(
            child: Text(
              '$percent%',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Color(0xFF43A047),
              ),
            ),
          ),
        ],
      ),
    );
  }
}