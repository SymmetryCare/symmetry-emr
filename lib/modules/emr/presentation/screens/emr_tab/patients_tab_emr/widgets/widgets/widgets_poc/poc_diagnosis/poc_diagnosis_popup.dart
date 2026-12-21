import 'dart:async';

import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

// Colours sampled from the ProHealth "Update Diagnosis Codes" design.
const _kText = Color(0xFF5D5959);
const _kSoft = Color(0xFF8A8787);
const _kLine = Color(0xFFE6E6E6);
const _kFieldBorder = Color(0xFFC9C9C9);
const _kSearchBg = Color(0xFFF7F7F7);
const _kGreen = Color(0xFF008E4D);
const _kMaroon = Color(0xFF9D1335);

/// Where a diagnosis came from: shown as the small badge ($P / IQ) and its
/// tooltip. Unknown tags get a neutral colour; no tag shows no badge.
class _DiagnosisSource {
  final String tag;
  final Color color;
  final String detail;
  const _DiagnosisSource(this.tag, this.color, this.detail);

  factory _DiagnosisSource.of(String tag, String detail) {
    final color = switch (tag) {
      '\$P' => _kGreen,
      'IQ' => _kMaroon,
      _ => _kSoft,
    };
    return _DiagnosisSource(tag, color, detail);
  }
}

class _DiagnosisItem {
  final String description;
  final String icdCode;
  int controlRating;
  final _DiagnosisSource source;

  _DiagnosisItem({
    required this.description,
    required this.icdCode,
    required this.controlRating,
    required this.source,
  });

  factory _DiagnosisItem.from(PocDiagnosisData d) => _DiagnosisItem(
        description: d.description,
        icdCode: d.code,
        controlRating: d.rating,
        source: _DiagnosisSource.of(d.sourceTag, d.sourceDetail),
      );
}

/// Plan of Care → Diagnosis "+" dialog: ICD-10 search on the left
/// (GET /diagnosis-master/search), primary (M1021) and secondary (M1023)
/// diagnoses on the right. Click a search result to add it as secondary (or
/// as primary when there is none); drag the handle to reorder; the cross
/// removes. Insert saves with PATCH /plan-of-care/patient/{id}/diagnoses and
/// pops the saved [PocDiagnoses].
class PocDiagnosisPopup extends StatefulWidget {
  final int ptId;
  final PocDiagnoses initial;
  const PocDiagnosisPopup({super.key, required this.ptId, required this.initial});

  @override
  State<PocDiagnosisPopup> createState() => _PocDiagnosisPopupState();
}

class _PocDiagnosisPopupState extends State<PocDiagnosisPopup> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  int _searchSeq = 0;
  List<(String, String)> _results = const [];
  bool _searching = false;
  String? _searchError;
  bool _saving = false;

  late _DiagnosisItem? _primary =
      widget.initial.primary == null ? null : _DiagnosisItem.from(widget.initial.primary!);
  late final List<_DiagnosisItem> _secondary = [
    for (final d in widget.initial.secondary) _DiagnosisItem.from(d),
  ];

  void _onSearchChanged() {
    _debounce?.cancel();
    final q = _searchController.text.trim();
    if (q.length < 2) {
      _searchSeq++;
      setState(() {
        _results = const [];
        _searching = false;
        _searchError = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    final seq = ++_searchSeq;
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final r = await searchPocIcd(context, q);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = [for (final e in r) (e.description, e.code)];
        _searching = false;
      });
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = const [];
        _searching = false;
        _searchError = e.toString();
      });
    }
  }

  bool _has(String code) =>
      _primary?.icdCode.toUpperCase() == code.toUpperCase() ||
      _secondary.any((d) => d.icdCode.toUpperCase() == code.toUpperCase());

  void _addDiagnosis((String, String) r) {
    if (_has(r.$2)) {
      showPocSnack(context, '${r.$2} is already in the list.');
      return;
    }
    final item = _DiagnosisItem(
      description: r.$1,
      icdCode: r.$2,
      controlRating: 0,
      source: _DiagnosisSource.of('', ''),
    );
    setState(() {
      if (_primary == null) {
        _primary = item;
      } else {
        _secondary.add(item);
      }
    });
  }

  Future<void> _insert() async {
    final primary = _primary;
    if (primary == null) {
      showPocSnack(context, 'A primary diagnosis is required.');
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await savePocDiagnoses(context, widget.ptId, {
        'primary': {
          'icd10Code': primary.icdCode,
          'symptomControlRating': primary.controlRating,
        },
        'secondary': [
          for (final d in _secondary)
            {'icd10Code': d.icdCode, 'symptomControlRating': d.controlRating},
        ],
      });
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPocSnack(context, e.toString());
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const searchWidth = 220.0;
    const dividerWidth = 24.0;
    const twoColumnWidth = 720.0;
    final form = _DiagnosisForm(
      primary: _primary,
      secondary: _secondary,
      onRating: (item, v) => setState(() => item.controlRating = v),
      onRemove: (item) => setState(() => _secondary.remove(item)),
      onReorder: (oldIndex, newIndex) => setState(() {
        if (newIndex > oldIndex) newIndex -= 1;
        _secondary.insert(newIndex, _secondary.removeAt(oldIndex));
      }),
    );

    return DialogueTemplate(
      width: 1040,
      isScrollable: true,
      title: 'Update Diagnosis Codes',
      footerPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      body: [
        LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < twoColumnWidth;
            final search = _SearchPanel(
              controller: _searchController,
              results: _results,
              searching: _searching,
              error: _searchError,
              query: _searchController.text.trim(),
              onPick: _addDiagnosis,
              maxResultsHeight: narrow ? 128 : 380,
            );
            if (narrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  search,
                  const Divider(height: AppSize.s20, color: _kLine),
                  if (constraints.maxWidth < 390)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: 390, child: form),
                    )
                  else
                    form,
                ],
              );
            }

            final minBodyHeight =
                (MediaQuery.sizeOf(context).height - 176).clamp(0.0, 480.0);
            return ConstrainedBox(
              constraints: BoxConstraints(minHeight: minBodyHeight),
              child: Stack(
                children: [
                  const Positioned(
                    left: searchWidth,
                    top: 40,
                    bottom: 0,
                    width: dividerWidth,
                    child: VerticalDivider(thickness: 1.5, color: _kLine),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: searchWidth, child: search),
                      const SizedBox(width: dividerWidth),
                      Expanded(child: form),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
      bottomButtons: LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.only(
            left: constraints.maxWidth < twoColumnWidth
                ? 0
                : searchWidth + dividerWidth,
          ),
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSize.s10,
              runSpacing: AppSize.s8,
              children: [
                SizedBox(
                  height: 32,
                  child: CustomButtonTransparent(
                    text: 'Cancel',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                CustomElevatedButton(
                  width: 116,
                  height: 32,
                  paddingVertical: 4,
                  text: _saving ? 'Saving...' : 'Insert',
                  onPressed: _saving ? () {} : _insert,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Left: search + results ───────────────────────────────────────────────────
class _SearchPanel extends StatelessWidget {
  final TextEditingController controller;
  final List<(String, String)> results;
  final bool searching;
  final String? error;
  final String query;
  final double maxResultsHeight;
  final ValueChanged<(String, String)> onPick;

  const _SearchPanel({
    required this.controller,
    required this.results,
    required this.searching,
    required this.error,
    required this.query,
    required this.maxResultsHeight,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 26,
          padding: const EdgeInsets.only(left: AppPadding.p12, right: AppPadding.p4),
          decoration: BoxDecoration(
            color: _kSearchBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  style: const TextStyle(fontSize: FontSize.s12, color: _kText),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Search',
                    hintStyle: TextStyle(fontSize: FontSize.s12, color: _kSoft),
                  ),
                ),
              ),
              const Icon(Icons.search, size: 17, color: _kText),
              Icon(Icons.arrow_drop_down,
                  size: IconSize.I22, color: ColorManager.blueprime),
            ],
          ),
        ),
        const SizedBox(height: AppSize.s16),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxResultsHeight),
          child: results.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(left: AppPadding.p8),
                  child: Text(
                      searching
                          ? 'Searching...'
                          : error ??
                              (query.length < 2
                                  ? 'Type at least 2 characters to search'
                                  : 'No matching codes'),
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          color: error != null ? ColorManager.red : _kSoft)),
                )
              : ListView.builder(
                  primary: false,
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(left: AppPadding.p8),
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final r = results[i];
                    return InkWell(
                      onTap: () => onPick(r),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppPadding.p6),
                        child: Text.rich(
                          TextSpan(
                            style: const TextStyle(
                                fontSize: FontSize.s12, color: _kSoft, height: 1.4),
                            children: [
                              TextSpan(text: '${r.$1} ('),
                              TextSpan(
                                text: r.$2,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, color: _kText),
                              ),
                              const TextSpan(text: ')'),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ── Right: column headers + primary / secondary rows ────────────────────────
const double _kHandleW = 32;
const double _kCodeW = 90;
const double _kRatingW = 90;
const double _kColumnGap = 12;
const double _kTailW = 80; // badge + info + close

class _DiagnosisForm extends StatelessWidget {
  final _DiagnosisItem? primary;
  final List<_DiagnosisItem> secondary;
  final void Function(_DiagnosisItem, int) onRating;
  final ValueChanged<_DiagnosisItem> onRemove;
  final ReorderCallback onReorder;

  const _DiagnosisForm({
    required this.primary,
    required this.secondary,
    required this.onRating,
    required this.onRemove,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    const colTitle = TextStyle(
        fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: _kText);
    const colNote = TextStyle(fontSize: FontSize.s12, color: _kText, height: 1.3);
    const colSub = TextStyle(fontSize: FontSize.s12, color: _kText);
    const section = TextStyle(
        fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: _kText);

    Widget headerCol(String title, String note, String sub) => Column(
          children: [
            const SizedBox(height: AppSize.s4),
            Text(title, style: colTitle),
            const SizedBox(height: AppSize.s16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 205),
              child: Text(note, textAlign: TextAlign.center, style: colNote),
            ),
            const SizedBox(height: AppSize.s12),
            Text(sub, textAlign: TextAlign.center, style: colSub),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: _kHandleW),
            Expanded(
              child: headerCol(
                'Column 1',
                'Diagnosis (Sequencing of diagnosis should reflect the seriousness of each condition and support the disciplines and services provided.)',
                'Descriptions',
              ),
            ),
            const SizedBox(width: _kColumnGap),
            SizedBox(
              width: _kCodeW + _kRatingW + _kColumnGap,
              child: headerCol(
                'Column 2',
                'ICD-10-C M and symptom control rating for each condition. Note that the sequencing of these rating may not match the sequencing of the diagnoses.',
                'ICD-10-CM/Symptom Control Rating',
              ),
            ),
            const SizedBox(
              width: _kTailW,
              child: Padding(
                padding: EdgeInsets.only(top: 36),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text('\$',
                      style: TextStyle(
                          fontSize: FontSize.s16,
                          fontWeight: FontWeight.w700,
                          color: _kGreen)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSize.s12),
        const Text('(M1021) Primary Diagnosis', style: section),
        const SizedBox(height: AppSize.s8),
        if (primary == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppPadding.p8),
            child: Text('Pick a diagnosis from the search results.',
                style: TextStyle(fontSize: FontSize.s12, color: _kSoft)),
          )
        else
          _DiagnosisRow(
            item: primary!,
            bold: true,
            onRating: (v) => onRating(primary!, v),
          ),
        const SizedBox(height: AppSize.s12),
        const Text('(M1023) Secondary Diagnosis', style: section),
        const SizedBox(height: AppSize.s8),
        ReorderableListView(
          shrinkWrap: true,
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorder: onReorder,
          children: [
            for (int i = 0; i < secondary.length; i++)
              _DiagnosisRow(
                key: ObjectKey(secondary[i]),
                item: secondary[i],
                dragIndex: i,
                onRating: (v) => onRating(secondary[i], v),
                onRemove: () => onRemove(secondary[i]),
              ),
          ],
        ),
      ],
    );
  }
}

class _DiagnosisRow extends StatelessWidget {
  final _DiagnosisItem item;
  final bool bold;
  final int? dragIndex;
  final ValueChanged<int> onRating;
  final VoidCallback? onRemove;

  const _DiagnosisRow({
    super.key,
    required this.item,
    required this.onRating,
    this.bold = false,
    this.dragIndex,
    this.onRemove,
  });

  BoxDecoration get _field => BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _kFieldBorder),
        borderRadius: BorderRadius.circular(8),
      );

  @override
  Widget build(BuildContext context) {
    Widget handle = SizedBox(
      width: _kHandleW,
      child: Icon(Icons.menu, size: IconSize.I22, color: ColorManager.blueprime),
    );
    if (dragIndex != null) {
      handle = ReorderableDragStartListener(
        index: dragIndex!,
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: handle),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _kLine)),
      ),
      child: Row(
        children: [
          handle,
          // Description
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 28),
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p10, vertical: AppPadding.p2),
              decoration: _field,
              alignment: Alignment.centerLeft,
              child: Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  color: _kText,
                ),
              ),
            ),
          ),
          const SizedBox(width: _kColumnGap),
          // ICD-10 code
          Container(
            width: _kCodeW,
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12),
            decoration: _field,
            alignment: Alignment.centerLeft,
            child: Text(item.icdCode,
                style: const TextStyle(fontSize: FontSize.s12, color: _kText)),
          ),
          const SizedBox(width: _kColumnGap),
          // Symptom control rating (OASIS 0–4)
          Container(
            width: _kRatingW,
            height: 28,
            padding: const EdgeInsets.only(left: AppPadding.p12, right: AppPadding.p4),
            decoration: _field,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: item.controlRating,
                isExpanded: true,
                isDense: true,
                icon: const Icon(Icons.arrow_drop_down,
                    size: IconSize.I24, color: Colors.black87),
                style: const TextStyle(fontSize: FontSize.s12, color: _kText),
                items: [
                  for (int v = 0; v <= 4; v++)
                    DropdownMenuItem(value: v, child: Text('$v')),
                ],
                onChanged: (v) {
                  if (v != null) onRating(v);
                },
              ),
            ),
          ),
          SizedBox(
            width: _kTailW,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (item.source.tag.isNotEmpty) ...[
                Tooltip(
                  message: item.source.detail,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: _kFieldBorder),
                    boxShadow: const [
                      BoxShadow(color: Color(0x1F000000), blurRadius: 4, offset: Offset(0, 2)),
                    ],
                  ),
                  textStyle: const TextStyle(fontSize: FontSize.s12, color: _kText),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppPadding.p12, vertical: AppPadding.p8),
                  child: Container(
                    width: 24,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: item.source.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(item.source.tag,
                        style: const TextStyle(
                            fontSize: FontSize.s11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
                const SizedBox(width: AppSize.s8),
                ],
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => showPocDetailsDialog(
                    context,
                    rows: [
                      MapEntry('Description', item.description),
                      MapEntry('ICD Code', item.icdCode),
                      MapEntry('Control Rating', '${item.controlRating}'),
                      if (item.source.tag.isNotEmpty)
                        MapEntry('Source', '${item.source.tag} - ${item.source.detail}'),
                    ],
                  ),
                  child: const Icon(Icons.info_outline,
                      size: IconSize.I18, color: _kText),
                ),
                const SizedBox(width: AppSize.s8),
                InkWell(
                  onTap: onRemove,
                  child: Icon(Icons.close,
                      size: IconSize.I18, color: ColorManager.red),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
