import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/care_analysis_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/care_analysis_model.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// Care Analysis popup opened from the "Care Analysis" button in the
/// EMR -> Patients -> patient details header. Data comes from
/// GET /care-analysis/patient/:patientId; null values show as unavailable and
/// rule-based values carry an "Estimated" tag.
class PatientsCareAnalysisPopup extends StatefulWidget {
  final int patientId;
  final int? episodeId;
  final int? chartId;
  const PatientsCareAnalysisPopup({
    super.key,
    required this.patientId,
    this.episodeId,
    this.chartId,
  });

  @override
  State<PatientsCareAnalysisPopup> createState() =>
      _PatientsCareAnalysisPopupState();
}

class _PatientsCareAnalysisPopupState extends State<PatientsCareAnalysisPopup> {
  static const double _kDialogWidth = 812;
  static const double _kContentWidth = 768;

  // Cached future so rebuilds do not refetch.
  late Future<CareAnalysisData> _future;

  @override
  void initState() {
    super.initState();
    _future = getCareAnalysis(
      context,
      ptId: widget.patientId,
      episodeId: widget.episodeId,
      chartId: widget.chartId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _kDialogWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _TitleBar(title: 'Care Analysis'),
            Flexible(
              child: FutureBuilder<CareAnalysisData>(
                future: _future,
                builder: (context, snapshot) {
                  return EmrLoadSwitch(
                    loading: snapshot.connectionState == ConnectionState.waiting,
                    skeleton: const SizedBox(height: 360, child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 5, padding: EdgeInsets.fromLTRB(22, 26, 22, 18))),
                    builder: (context) {
                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: Center(child: Text('Failed to load care analysis')),
                    );
                  }
                  final data = snapshot.data!;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (data.statusMessage != null &&
                            data.statusMessage!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Text(
                              data.statusMessage!,
                              style: const TextStyle(
                                  fontSize: 11, color: _CaColors.text),
                            ),
                          ),
                        if (data.estimated.isNotEmpty)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: Row(
                              children: [
                                _EstimatedTag(),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Calculated with rule-based PDGM and outcome estimates from the diagnoses and OASIS answers, not the CMS grouper. Use for planning, not billing.',
                                    style: TextStyle(fontSize: 11, color: _CaColors.text),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: _kContentWidth,
                            child: _CareAnalysisBody(data: data),
                          ),
                        ),
                      ],
                    ),
                  );
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Palette (taken from the Care Analysis design) ────────────────────────────
class _CaColors {
  static const Color headerBlue = Color(0xFF0B7AB5);
  static const Color border = Color(0xFFC9C9C9);
  static const Color label = Color(0xFF3B3B3B);
  static const Color text = Color(0xFF4A4A4A);
  static const Color high = Color(0xFF4CAF50);
  static const Color medium = Color(0xFFFFD166);
  static const Color low = Color(0xFFF26B6B);
  static const Color divider = Color(0xFFD6D6D6);
  static const Color estimated = Color(0xFFB26A00);
  static const Color estimatedBg = Color(0xFFFFF3E0);
}

/// Small "Estimated" chip for rule-based values.
class _EstimatedTag extends StatelessWidget {
  const _EstimatedTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _CaColors.estimatedBg,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: _CaColors.estimated.withValues(alpha: 0.5)),
      ),
      child: const Text(
        'Estimated',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: _CaColors.estimated,
        ),
      ),
    );
  }
}

class _TitleBar extends StatelessWidget {
  final String title;
  const _TitleBar({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      color: _CaColors.headerBlue,
      padding: const EdgeInsets.only(left: 22, right: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          IconButton(
            splashRadius: 18,
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }
}

class _CareAnalysisBody extends StatelessWidget {
  final CareAnalysisData data;
  const _CareAnalysisBody({required this.data});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left: PGDM / VBP / Other
          Container(
            width: 155,
            margin: const EdgeInsets.only(right: 17),
            decoration: const BoxDecoration(
              border: Border(
                right: BorderSide(color: _CaColors.divider, width: 1),
              ),
            ),
            child: _LeftPanel(data: data),
          ),
          // Right: ADL + Outcomes, then Frequency Guidance
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 347, child: _AdlSection(data: data)),
                    const SizedBox(width: 17),
                    SizedBox(width: 229, child: _OutcomesSection(data: data)),
                  ],
                ),
                const SizedBox(height: 22),
                const Divider(
                    height: 1, thickness: 1, color: _CaColors.divider),
                const SizedBox(height: 10),
                _FrequencySection(data: data),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const String _na = kEmptyValue;

String _cap(String? v) {
  if (v == null || v.isEmpty) return _na;
  return v[0].toUpperCase() + v.substring(1);
}

// -- Left panel ---------------------------------------------------------------
class _LeftPanel extends StatelessWidget {
  final CareAnalysisData data;
  const _LeftPanel({required this.data});

  List<String> _periodLines(CareAnalysisPeriod p) {
    final source = (p.admissionSource == null || p.timing == null)
        ? _na
        : '${_cap(p.admissionSource)} ${_cap(p.timing)}';
    final lupa = p.lupaThreshold == null ? _na : '${p.lupaThreshold} visits';
    return [
      'HHRG - ${p.hhrg ?? _na}',
      'LUPA - $lupa',
      source,
      'Clinical Group - ${p.clinicalGroupLabel ?? _na}',
      'Functional Impairment - ${_cap(p.functionalImpairment)}',
      'Comorbidity Adj - ${_cap(p.comorbidityAdjustment)}',
    ];
  }

  String _num(double? v) => v == null ? _na : v.toString();

  @override
  Widget build(BuildContext context) {
    final periods = data.pdgmPeriods;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('PDGM Details:', estimated: data.isEstimated('pdgm')),
        const SizedBox(height: 14),
        if (periods == null || periods.isEmpty)
          const _DetailText('Not available', indent: true)
        else
          for (final p in periods) ...[
            _DetailText('Period ${p.periodNumber}'),
            const SizedBox(height: 8),
            ..._periodLines(p).map((t) => _DetailText(t, indent: true)),
            const SizedBox(height: 14),
          ],
        const SizedBox(height: 2),
        _SectionLabel('VBP Details:', estimated: data.isEstimated('vbp')),
        const SizedBox(height: 10),
        if (!data.hasVbp)
          const _DetailText('Not available', indent: true)
        else ...[
          _DetailText(
              'DFS ${data.isEstimated('vbp') ? 'Projected' : 'Actual'} - ${_num(data.dfsActual)}',
              indent: true),
          _DetailText('DFS Expected - ${_num(data.dfsExpected)}', indent: true),
        ],
        const SizedBox(height: 16),
        _SectionLabel('Other:',
            estimated: data.isEstimated('other.timelyInitiationOfCare')),
        const SizedBox(height: 10),
        _DetailText(
          data.tioc == null
              ? 'TIOC - $_na'
              : 'TIOC - ${data.tioc!.met ? 'met' : 'not met'}',
          indent: true,
        ),
      ],
    );
  }
}

// -- Predicted ADL Improvement --------------------------------------------------
class _AdlSection extends StatelessWidget {
  final CareAnalysisData data;
  const _AdlSection({required this.data});

  @override
  Widget build(BuildContext context) {
    // Probabilities need the outcome model; fall back to the real starting
    // scores (no probability) when the model has not produced rows.
    final rows = data.adlImprovement ?? data.adlStartingScores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Predicted ADL Improvement',
            estimated: data.adlImprovement != null &&
                data.isEstimated('adlImprovement')),
        const SizedBox(height: 10),
        if (rows == null || rows.isEmpty)
          const _DetailText('Not available')
        else
          _CaTable(
            columnWidths: const [1.4, 0.85, 1.35],
            headers: const [
              _HeaderCell('OASIS Item'),
              _HeaderCell('Starting Score', center: true),
              _HeaderCell('Probability of Improvement', center: true),
            ],
            rows: [
              for (final r in rows)
                [
                  _TextCell('${r.oasisItem} ${r.label}'.trim()),
                  _TextCell(r.startingScore?.toString() ?? 'NA',
                      center: true, bold: true),
                  _LevelCell(_cap(r.probability)),
                ],
            ],
          ),
      ],
    );
  }
}

// -- Predicted Outcomes ---------------------------------------------------------
class _OutcomesSection extends StatelessWidget {
  final CareAnalysisData data;
  const _OutcomesSection({required this.data});

  Widget _table(String header, List<CareOutcomeRow> rows) {
    return _CaTable(
      columnWidths: const [1, 1.05],
      headers: [
        _HeaderCell(header),
        const _HeaderCell('Probability of Outcome', center: true),
      ],
      rows: [
        for (final r in rows)
          [_TextCell(r.label, bold: true), _LevelCell(_cap(r.probability))],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final end = data.endOfEpisode;
    final during = data.duringEpisode;
    final hasEnd = end != null && end.isNotEmpty;
    final hasDuring = during != null && during.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Predicted Outcomes',
            estimated: data.isEstimated('predictedOutcomes')),
        const SizedBox(height: 10),
        if (!hasEnd && !hasDuring)
          const _DetailText('Not available')
        else ...[
          if (hasEnd) _table('End of Episode', end),
          if (hasEnd && hasDuring) const SizedBox(height: 16),
          if (hasDuring) _table('During Episode', during),
        ],
      ],
    );
  }
}

// -- Frequency Guidance ---------------------------------------------------------
class _FrequencySection extends StatelessWidget {
  final CareAnalysisData data;
  const _FrequencySection({required this.data});

  @override
  Widget build(BuildContext context) {
    final periods = data.frequencyGuidance;
    if (periods == null || periods.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel('Frequency Guidance'),
          SizedBox(height: 10),
          _DetailText('Not available'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Frequency Guidance',
            estimated: data.isEstimated('frequencyGuidance')),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(left: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final period in periods) ...[
                _periodRow(period),
                const SizedBox(height: 14),
              ],
              const _FrequencyLegend(),
            ],
          ),
        ),
      ],
    );
  }

  /// Disciplines are laid out three per table, two tables per row.
  Widget _periodRow(CareFrequencyPeriod period) {
    final title = 'If LOS is ${period.lengthOfStay}';
    final tables = <Widget>[];
    for (var i = 0; i < period.disciplines.length; i += 3) {
      final chunk = period.disciplines.skip(i).take(3).toList();
      if (tables.isNotEmpty) tables.add(const SizedBox(width: 11));
      tables.add(_FrequencyTable(title: title, rows: chunk));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: tables,
    );
  }
}

class _FrequencyTable extends StatelessWidget {
  final String title;
  final List<CareDisciplineVisits> rows;

  const _FrequencyTable({required this.title, required this.rows});

  Widget _value(CareDisciplineVisits d) {
    if (d.predictedVisits != null && d.predictedVisits!.isNotEmpty) {
      return _TextCell(d.predictedVisits!, center: true, bold: true);
    }
    switch (d.likelihood) {
      case 'moderate':
        return const _ChecksCell(1);
      case 'high':
        return const _ChecksCell(2);
      case 'none':
        return const _TextCell('Not likely', center: true);
      default:
        return const _TextCell(_na, center: true, bold: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 229,
      child: _CaTable(
        columnWidths: const [1, 1.05],
        headers: [
          _HeaderCell(title, center: true),
          const _HeaderCell('Predicted Visits', center: true),
        ],
        rows: [
          for (final r in rows)
            [
              _TextCell(r.discipline, center: true, bold: true),
              _value(r),
            ],
        ],
      ),
    );
  }
}

class _FrequencyLegend extends StatelessWidget {
  const _FrequencyLegend();

  static const TextStyle _style = TextStyle(fontSize: 10, color: _CaColors.text);

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 6),
      child: Wrap(
        spacing: 26,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check, size: 18, color: _CaColors.headerBlue),
              SizedBox(width: 8),
              Text('Moderate likelihood of at least one of this type of visit', style: _style),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check, size: 18, color: _CaColors.headerBlue),
              Icon(Icons.check, size: 18, color: _CaColors.headerBlue),
              SizedBox(width: 8),
              Text('High likelihood of at least one of this type of visit', style: _style),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Table building blocks ────────────────────────────────────────────────────
class _CaTable extends StatelessWidget {
  final List<double> columnWidths;
  final List<Widget> headers;
  final List<List<Widget>> rows;

  const _CaTable({
    required this.columnWidths,
    required this.headers,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: {
        for (var i = 0; i < columnWidths.length; i++)
          i: FlexColumnWidth(columnWidths[i]),
      },
      border: const TableBorder(
        left: BorderSide(color: _CaColors.border),
        right: BorderSide(color: _CaColors.border),
        bottom: BorderSide(color: _CaColors.border),
        horizontalInside: BorderSide(color: _CaColors.border),
        verticalInside: BorderSide(color: _CaColors.border),
      ),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: const BoxDecoration(color: _CaColors.headerBlue),
          children: headers,
        ),
        for (final r in rows)
          TableRow(
            decoration: const BoxDecoration(color: Colors.white),
            children: r,
          ),
      ],
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  final bool center;
  const _HeaderCell(this.text, {this.center = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      alignment: center ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      color: _CaColors.headerBlue,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: center ? Alignment.center : Alignment.centerLeft,
        child: Text(
        text,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      ),
    );
  }
}

class _TextCell extends StatelessWidget {
  final String text;
  final bool center;
  final bool bold;
  const _TextCell(this.text, {this.center = false, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      alignment: center ? Alignment.center : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: center ? Alignment.center : Alignment.centerLeft,
        child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: _CaColors.label,
        ),
      ),
      ),
    );
  }
}

class _LevelCell extends StatelessWidget {
  final String level;
  const _LevelCell(this.level);

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (level.toLowerCase()) {
      'high' => (_CaColors.high, Colors.white),
      'medium' => (_CaColors.medium, const Color(0xFF5A4500)),
      'low' => (_CaColors.low, Colors.white),
      _ => (const Color(0xFFE0E0E0), _CaColors.label),
    };
    return Container(
      height: 22,
      color: bg,
      alignment: Alignment.center,
      child: Text(
        level,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _ChecksCell extends StatelessWidget {
  final int count;
  const _ChecksCell(this.count);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          count,
          (_) => const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Icon(Icons.check, size: 18, color: _CaColors.headerBlue),
          ),
        ),
      ),
    );
  }
}

// ── Text helpers ─────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String text;
  final bool estimated;
  const _SectionLabel(this.text, {this.estimated = false});

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: _CaColors.label,
      ),
    );
    if (!estimated) return label;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [label, const _EstimatedTag()],
    );
  }
}

class _DetailText extends StatelessWidget {
  final String text;
  final bool indent;
  const _DetailText(this.text, {this.indent = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent ? 10 : 0, bottom: 7),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10.5, color: _CaColors.text),
      ),
    );
  }
}
