import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_manage_dialog.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_orders.dart';

/// How a checklist section lays out its categories.
enum PocChecklistLayout {
  /// One table with the items of every category (Nutritional Requirements).
  single,

  /// One red-headed section per category (DME / Supplies).
  sections,

  /// One red header over a table per category (Rehab Potential, Discharge).
  multi,
}

/// A Plan of Care checklist section backed by
/// `GET/PATCH /plan-of-care/patient/{id}/sections/{sectionKey}` and the option
/// master `GET /plan-of-care/options/{sectionKey}`. The "+" opens the manage
/// dialog; the choices are saved when it closes, and what changed needs a
/// Physician Order ([PocOrderBar]).
class PocChecklist extends StatefulWidget {
  /// Backend key, e.g. `safety-measures`.
  final String sectionKey;
  final PocChecklistLayout layout;

  /// Red header of a [single] / [multi] section ("SAFETY MEASURES").
  final String label;

  /// Table title of a [single] section (also the empty [multi] one).
  final String title;
  final String manageTitle;

  /// categoryKey -> (red header, table title) for the [sections] layout.
  final Map<String, (String, String)> categoryLabels;

  final bool showTickedUnderCategory;

  /// Options in the left column of the dialog, per categoryKey.
  final Map<String, int> columnBreaks;

  const PocChecklist({
    super.key,
    required this.sectionKey,
    required this.label,
    required this.title,
    required this.manageTitle,
    this.layout = PocChecklistLayout.single,
    this.categoryLabels = const {},
    this.showTickedUnderCategory = true,
    this.columnBreaks = const {},
  });

  @override
  State<PocChecklist> createState() => _PocChecklistState();
}

class _CategoryDraft {
  final PocOptionCategory category;
  final PocManageCategory manage;
  final Map<String, int> optionIdOf;
  final Set<String> initial;
  _CategoryDraft(this.category, this.manage, this.optionIdOf, this.initial);

  Set<String> signature() => {
        for (final k in manage.selected) '$k|${manage.values[k] ?? ''}',
      };

  bool get changed {
    final now = signature();
    return now.length != initial.length || !now.containsAll(initial);
  }

  Map<String, dynamic> payload() => {
        'categoryKey': category.categoryKey,
        'items': [
          for (final k in manage.selected)
            if (optionIdOf.containsKey(k))
              {
                'optionId': optionIdOf[k],
                if (PocManageCategory.hasBlank(k)) 'value': manage.values[k] ?? '',
              }
            else
              {'customText': k},
        ],
      };
}

class _PocChecklistState extends State<PocChecklist> {
  PocSectionOptions? _options;
  bool _opening = false;

  bool get _isDmeSupplies => widget.sectionKey == 'dme-supplies';

  Future<void> _openManage(
    int ptId,
    PocSectionData data,
    PocLoaderController<PocSectionData> ctl,
  ) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      _options ??= await getPocSectionOptions(context, widget.sectionKey);
    } catch (e) {
      if (mounted) {
        setState(() => _opening = false);
        showPocSnack(context, e.toString());
      }
      return;
    }
    if (!mounted) return;
    setState(() => _opening = false);

    final drafts = _drafts(_options!, data);
    await showDialog<void>(
      context: context,
      builder: (_) => PocManageDialog(
        title: _isDmeSupplies ? 'Manage Supplies' : widget.manageTitle,
        showTickedUnderCategory: widget.showTickedUnderCategory,
        categories: [for (final d in drafts) d.manage],
      ),
    );
    if (!mounted) return;

    final changed = [for (final d in drafts) if (d.changed) d];
    if (changed.isEmpty) return;
    try {
      final saved = await savePocSection(
        context,
        ptId,
        widget.sectionKey,
        [for (final d in changed) d.payload()],
      );
      ctl.set(saved);
      if (mounted) PocOrderScope.read(context)?.saved(widget.sectionKey);
    } catch (e) {
      if (!mounted) return;
      showPocSnack(context, e.toString());
      ctl.reload();
    }
  }

  List<_CategoryDraft> _drafts(PocSectionOptions options, PocSectionData data) {
    final drafts = <_CategoryDraft>[];
    for (final cat in options.categories) {
      final items = data.categories
          .where((c) => c.categoryKey == cat.categoryKey)
          .expand((c) => c.items)
          .toList();

      final labels = [for (final o in cat.options) o.label];
      final optionIdOf = {for (final o in cat.options) o.label: o.optionId};
      final byId = {for (final o in cat.options) o.optionId: o};
      final selected = <String>{};
      final values = <String, String>{};

      for (final it in items) {
        String key;
        if (it.optionId != null && byId.containsKey(it.optionId)) {
          final o = byId[it.optionId]!;
          key = o.label;
          if (o.hasBlank) values[key] = it.value ?? '';
        } else if (it.optionId != null) {
          // An option the agency has since retired: keep it ticked as is.
          key = it.label;
          optionIdOf[key] = it.optionId!;
          if (!labels.contains(key)) labels.add(key);
        } else {
          key = it.label; // custom text
          if (!labels.contains(key)) labels.add(key);
        }
        selected.add(key);
      }

      final manage = PocManageCategory(
        name: cat.name,
        options: labels,
        selected: selected,
        values: values,
        columnBreak: widget.columnBreaks[cat.categoryKey],
      );
      final draft = _CategoryDraft(cat, manage, optionIdOf, {});
      draft.initial.addAll(draft.signature());
      drafts.add(draft);
    }
    return drafts;
  }

  List<PocDateRow> _rows(Iterable<PocItem> items) => [
        for (final i in items)
          PocDateRow(i.label, pocDate(i.startDate),
              data: i,
              below: PocOrderLine(section: widget.sectionKey, itemKey: '${i.itemId}')),
      ];

  void _info(BuildContext context, PocDateRow row) {
    final item = row.data;
    if (item is! PocItem) return;
    showPocItemDetails(
      context,
      rows: [
        MapEntry('Details', item.label),
        MapEntry('Effective', pocDate(item.startDate)),
        if (item.source.formName.isNotEmpty) MapEntry('Form', item.source.formName),
        if (item.source.clinicianName.isNotEmpty)
          MapEntry(
              'Clinician',
              item.source.discipline.isEmpty
                  ? item.source.clinicianName
                  : '${item.source.clinicianName} (${item.source.discipline})'),
      ],
      history: () => getPocItemHistory(context, item.itemId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ptId = PocScope.ptIdOf(context);
    return PocLoader<PocSectionData>(
      load: (c) => getPocSection(c, ptId, widget.sectionKey),
      builder: (context, data, ctl) {
        void add() => _openManage(ptId, data, ctl);
        void info(PocDateRow r) => _info(context, r);

        final List<PocTableSection> sections;
        switch (widget.layout) {
          case PocChecklistLayout.single:
            sections = [
              PocTableSection(
                label: widget.label,
                title: widget.title,
                rows: _rows(data.categories.expand((c) => c.items)),
                onInfo: info,
                onAdd: add,
              ),
            ];
          case PocChecklistLayout.sections:
            sections = [
              for (final c in data.categories)
                PocTableSection(
                  label: widget.categoryLabels[c.categoryKey]?.$1 ?? c.name.toUpperCase(),
                  title: widget.categoryLabels[c.categoryKey]?.$2 ?? c.name,
                  rows: _rows(c.items),
                  onInfo: info,
                  onAdd: _isDmeSupplies && c.categoryKey == 'dme' ? null : add,
                ),
            ];
          case PocChecklistLayout.multi:
            final filled = [for (final c in data.categories) if (c.items.isNotEmpty) c];
            sections = [
              PocTableSection.multi(
                label: widget.label,
                tables: filled.isEmpty
                    ? [PocTableData(widget.title, const [])]
                    : [
                        for (final c in filled)
                          PocTableData(c.name, _rows(c.items), onInfo: info),
                      ],
                onAdd: add,
              ),
            ];
        }
        return Stack(
          children: [
            PocSectionsPage(sections: sections),
            if (_opening)
              const Positioned(
                  top: 12, right: 24, child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
          ],
        );
      },
    );
  }
}
