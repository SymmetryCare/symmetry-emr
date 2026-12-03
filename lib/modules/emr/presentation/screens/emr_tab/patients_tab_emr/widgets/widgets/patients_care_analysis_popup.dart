import 'package:flutter/material.dart';

/// Care Analysis popup opened from the "Care Analysis" button in the
/// EMR → Patients → patient details header.
///
/// TODO(backend): all values below are static sample data from the design.
/// Swap them for the care-analysis API response once it exists.
class PatientsCareAnalysisPopup extends StatelessWidget {
  const PatientsCareAnalysisPopup({super.key});

  static const double _kDialogWidth = 812;
  static const double _kContentWidth = 768;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _kDialogWidth),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TitleBar(title: 'Care Analysis'),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(22, 26, 22, 18),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: _kContentWidth,
                    child: _CareAnalysisBody(),
                  ),
                ),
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
  const _CareAnalysisBody();

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Left: PGDM / VBP / Other ──────────────────────────────────────
          Container(
            width: 155,
            margin: const EdgeInsets.only(right: 17),
            decoration: const BoxDecoration(
              border: Border(
                right: BorderSide(color: _CaColors.divider, width: 1),
              ),
            ),
            child: const _LeftPanel(),
          ),
          // ── Right: ADL + Outcomes, then Frequency Guidance ───────────────
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 347, child: _AdlSection()),
                    SizedBox(width: 17),
                    SizedBox(width: 229, child: _OutcomesSection()),
                  ],
                ),
                SizedBox(height: 22),
                Divider(height: 1, thickness: 1, color: _CaColors.divider),
                SizedBox(height: 10),
                _FrequencySection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Left panel ───────────────────────────────────────────────────────────────
class _LeftPanel extends StatelessWidget {
  const _LeftPanel();

  static const List<String> _period1 = [
    'HHRG - 1IA1',
    'LUPA - 4 visits',
    'Community Early',
    'MMTA - Endocrine',
    'Functional Impairment - Low',
    'Comorbidity Adj - None',
  ];
  static const List<String> _period2 = [
    'HHRG - 3IA1',
    'LUPA - 3 visits',
    'Community Late',
    'MMTA - Endocrine',
    'Functional Impairment - Low',
    'Comorbidity Adj - None',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('PGDM Details:'),
        const SizedBox(height: 14),
        const _DetailText('Period 1'),
        const SizedBox(height: 8),
        ..._period1.map((t) => _DetailText(t, indent: true)),
        const SizedBox(height: 14),
        const _DetailText('Period 2'),
        const SizedBox(height: 8),
        ..._period2.map((t) => _DetailText(t, indent: true)),
        const SizedBox(height: 16),
        const _SectionLabel('VBP Details:'),
        const SizedBox(height: 10),
        const _DetailText('DFS Actual - 44.0', indent: true),
        const _DetailText('DFS Expected - 57.3', indent: true),
        const SizedBox(height: 16),
        const _SectionLabel('Other:'),
        const SizedBox(height: 10),
        const _DetailText('TIOC - met', indent: true),
      ],
    );
  }
}

// ── Predicted ADL Improvement ────────────────────────────────────────────────
class _AdlSection extends StatelessWidget {
  const _AdlSection();

  static const List<(String, String, String)> _rows = [
    ('MB1800 Grooming', '1', 'Low'),
    ('MB1810 UB Dressing', '2', 'High'),
    ('MB1810 LB Dressing', '2', 'High'),
    ('MB1810 Bathing', '3', 'High'),
    ('MB1810 Toilet Transfer', '1', 'High'),
    ('MB1810 Transferring', '2', 'High'),
    ('MB1810 Ambulation', '3', 'High'),
    ('MB1810 Oral Meds', '3', 'High'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionLabel('Predicted ADL Improvement'),
        const SizedBox(height: 10),
        _CaTable(
          columnWidths: const [1.4, 0.85, 1.35],
          headers: const [
            _HeaderCell('OASIS Item'),
            _HeaderCell('Starting Score', center: true),
            _HeaderCell('Probability of Improvement', center: true),
          ],
          rows: [
            for (final r in _rows)
              [
                _TextCell(r.$1),
                _TextCell(r.$2, center: true, bold: true),
                _LevelCell(r.$3),
              ],
          ],
        ),
      ],
    );
  }
}

// ── Predicted Outcomes ───────────────────────────────────────────────────────
class _OutcomesSection extends StatelessWidget {
  const _OutcomesSection();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Predicted Outcomes'),
        SizedBox(height: 10),
        _CaTable(
          columnWidths: [1, 1.05],
          headers: [
            _HeaderCell('End of Episode'),
            _HeaderCell('Probability of Outcome', center: true),
          ],
          rows: [
            [_TextCell('Community Discharge', bold: true), _LevelCell('Medium')],
            [_TextCell('Recertification', bold: true), _LevelCell('Medium')],
          ],
        ),
        SizedBox(height: 16),
        _CaTable(
          columnWidths: [1, 1.05],
          headers: [
            _HeaderCell('During Episode'),
            _HeaderCell('Probability of Outcome', center: true),
          ],
          rows: [
            [_TextCell('Hospitalization', bold: true), _LevelCell('High')],
          ],
        ),
      ],
    );
  }
}

// ── Frequency Guidance ───────────────────────────────────────────────────────
class _FrequencySection extends StatelessWidget {
  const _FrequencySection();

  static const String _losTitle = 'If LOS is 1-30 Days';

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel('Frequency Guidance'),
        SizedBox(height: 10),
        Padding(
          padding: EdgeInsets.only(left: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FrequencyTable(title: _losTitle, rows: [
                    ('SN', '4-6', 0),
                    ('PT', '0-1', 0),
                    ('OT', '0-1', 0),
                  ]),
                  SizedBox(width: 11),
                  _FrequencyTable(title: _losTitle, rows: [
                    ('ST', '', 0),
                    ('MSW', '', 1),
                    ('HHA', '', 0),
                  ]),
                ],
              ),
              SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FrequencyTable(title: _losTitle, rows: [
                    ('SN', '8-11', 0),
                    ('PT', '0-6', 0),
                    ('OT', '0-1', 0),
                  ]),
                  SizedBox(width: 11),
                  _FrequencyTable(title: _losTitle, rows: [
                    ('ST', '', 0),
                    ('MSW', '', 2),
                    ('HHA', '', 1),
                  ]),
                ],
              ),
              SizedBox(height: 10),
              _FrequencyLegend(),
            ],
          ),
        ),
      ],
    );
  }
}

class _FrequencyTable extends StatelessWidget {
  final String title;

  /// (discipline, visit range, check count)
  final List<(String, String, int)> rows;

  const _FrequencyTable({required this.title, required this.rows});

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
              _TextCell(r.$1, center: true, bold: true),
              r.$3 > 0 ? _ChecksCell(r.$3) : _TextCell(r.$2, center: true, bold: true),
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
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: _CaColors.label,
      ),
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
