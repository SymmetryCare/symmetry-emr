part of '../late_documentation_view.dart';

class _LateList extends StatelessWidget {
  const _LateList({
    required this.rows,
    required this.scale,
    required this.controller,
    required this.details,
    required this.pending,
    required this.dueLabel,
    required this.empty,
    required this.sort,
    required this.onSort,
    this.onOpenPatient,
    this.onOpenForm,
  });

  List<int> get _flex =>
      pending ? const [26, 22, 12, 22, 18] : const [27, 18, 18, 17, 20];
  static const _headings = [
    'Patient Name',
    'Form Name',
    'Form Date',
    'Insurance',
    '% Complete'
  ];

  /// Every heading sorts on click (▲ / ▼ / off): its tooltip words.
  static const _hints = [
    EmrSortableHeading.textHints,
    EmrSortableHeading.textHints,
    ('oldest first', 'newest first'),
    EmrSortableHeading.textHints,
    EmrSortableHeading.numberHints,
  ];
  final EmrColumnSort? sort;
  final ValueChanged<int> onSort;
  final List<_LateRow> rows;
  final double scale;
  final ScrollController controller;
  final _LoadDetails details;
  final bool pending;
  final String? Function(DateTime?) dueLabel;
  final String empty;
  final ValueChanged<SummaryVisit>? onOpenPatient;
  final ValueChanged<SummaryVisit>? onOpenForm;

  String get _kindKey => pending ? 'pending' : 'late';

  Widget _columns(List<Widget> cells) => Row(
        children: [
          for (var i = 0; i < _flex.length; i++)
            Expanded(flex: _flex[i], child: Center(child: cells[i])),
        ],
      );

  Widget _text(String text) => Text(
        text.isEmpty ? '—' : text,
        textAlign: TextAlign.center,
        style: _label(9 * scale, weight: FontWeight.w600),
      );

  @override
  Widget build(BuildContext context) {
    final gutter = EmrScrollbar.gutter(scale);
    return LayoutBuilder(
      builder: (_, constraints) {
        final width = math.max(constraints.maxWidth, 570 * scale);
        final table = SizedBox(
          width: width,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.only(right: gutter),
                child: Container(
                  constraints: BoxConstraints(minHeight: 33 * scale),
                  decoration: BoxDecoration(
                      color: _headerFill,
                      borderRadius: BorderRadius.circular(4)),
                  child: _columns([
                    for (var i = 0; i < _headings.length; i++)
                      EmrSortableHeading(
                        label: _headings[i],
                        style: _label(10 * scale, weight: FontWeight.w600),
                        ascending: sort?.on(i),
                        iconSize: 13 * scale,
                        ascendingHint: _hints[i].$1,
                        descendingHint: _hints[i].$2,
                        onTap: () => onSort(i),
                      ),
                  ]),
                ),
              ),
              SizedBox(height: 18 * scale),
              Expanded(
                child: rows.isEmpty
                    ? EmrEmptyState(empty, icon: Icons.description_outlined)
                    : EmrScrollbar(
                        controller: controller,
                        scale: scale,
                        child: ListView.builder(
                          controller: controller,
                          padding: EdgeInsets.only(right: gutter),
                          itemCount: rows.length,
                          itemBuilder: (_, index) {
                            final row = rows[index];
                            final visit = row.visit;
                            return FutureBuilder<
                                Map<int, PendingVisitItemData>>(
                              key: ValueKey('$_kindKey-row-${visit.rowKey}'),
                              future: details(visit),
                              builder: (_, snapshot) {
                                final detail = row.matchDetails(snapshot.data);
                                final due = dueLabel(visit.dueAt);
                                final date = _text(visit.documentDate == null
                                    ? ''
                                    : _dateFormat
                                        .format(visit.documentDate!));
                                // The patient cell opens the chart; the
                                // rest of the row opens the visit note.
                                final patient = EmrPatientLink(
                                  onTap: onOpenPatient == null
                                      ? null
                                      : () => onOpenPatient!(visit),
                                  child: _LatePatient(
                                      row: row, detail: detail, scale: scale),
                                );
                                final tile = Container(
                                  constraints: BoxConstraints(
                                      minHeight: 89 * scale),
                                  decoration: const BoxDecoration(
                                      border: Border(
                                          bottom: BorderSide(color: _rule))),
                                  child: _columns([
                                    patient,
                                    _text(visit.visitType),
                                    due == null
                                        ? date
                                        : Tooltip(message: due, child: date),
                                    _text(row.insurance),
                                    _LateProgress(
                                      percent: visit.completionPercentage ??
                                          detail?.reportedCompletionPercentage,
                                      size: 51 * scale,
                                      pending: pending,
                                      onTap: onOpenForm == null
                                          ? null
                                          : () => onOpenForm!(visit),
                                    ),
                                  ]),
                                );
                                // Was: EmrNoteFlip (row flipped to its
                                // note), removed 12/09. Yellow / red as the
                                // billing deadline for the insurance nears.
                                return EmrDocRow(
                                  urgency: visit.billingUrgency,
                                  onTap: onOpenForm == null
                                      ? null
                                      : () => onOpenForm!(visit),
                                  child: tile,
                                );
                              },
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
        return width == constraints.maxWidth
            ? table
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: table,
              );
      },
    );
  }
}

class _LatePatient extends StatelessWidget {
  const _LatePatient(
      {required this.row, required this.detail, required this.scale});
  final _LateRow row;
  final PendingVisitItemData? detail;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final dob = ClinicTime.parse(row.patient?.dob);
    final now = ClinicTime.today();
    final age = dob == null || dob.isAfter(now)
        ? null
        : now.year -
            dob.year -
            (DateTime(now.year, dob.month, dob.day).isAfter(now) ? 1 : 0);
    final diagnosis =
        row.diagnosis.isEmpty ? detail?.primaryDiagnosis ?? '' : row.diagnosis;
    return Padding(
      padding:
          EdgeInsets.symmetric(horizontal: 17 * scale, vertical: 8 * scale),
      child: Row(
        children: [
          _LateAvatar(name: row.name, url: row.imgUrl, radius: 20 * scale),
          SizedBox(width: 14 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(row.name,
                    style: _label(10 * scale, weight: FontWeight.w600)),
                if (row.mrn.isNotEmpty && row.mrn != '0')
                  Text('MRN: ${row.mrn}', style: _label(9 * scale)),
                if (dob != null)
                  Text(
                      '${_dateFormat.format(dob)}${age == null ? '' : ' | ${age}y'}',
                      style: _label(9 * scale)),
                if (diagnosis.isNotEmpty)
                  Text(diagnosis,
                      style: _label(9 * scale, weight: FontWeight.w300)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
