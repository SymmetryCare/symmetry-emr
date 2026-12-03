import 'package:flutter/material.dart';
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
/// tooltip ("OASIS RN Start of Care -12/05/2025").
class _DiagnosisSource {
  final String tag;
  final Color color;
  final String detail;
  const _DiagnosisSource(this.tag, this.color, this.detail);
}

const _kPayment = _DiagnosisSource('\$P', _kGreen, 'Payment diagnosis');
const _kOasis =
    _DiagnosisSource('IQ', _kMaroon, 'OASIS RN Start of Care -12/05/2025');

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
}

/// Plan of Care → Diagnosis "+" dialog: ICD-10 search on the left, primary
/// (M1021) and secondary (M1023) diagnoses on the right. Click a search
/// result to add it as secondary; drag ☰ to reorder; ✕ removes.
/// Static sample data; Insert has no API yet.
class PocDiagnosisPopup extends StatefulWidget {
  const PocDiagnosisPopup({super.key});

  @override
  State<PocDiagnosisPopup> createState() => _PocDiagnosisPopupState();
}

class _PocDiagnosisPopupState extends State<PocDiagnosisPopup> {
  final TextEditingController _searchController =
      TextEditingController(text: 'G20');

  // TODO(backend): replace with the ICD-10 search API.
  static const List<(String, String)> _allResults = [
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, w/o mention of fluctuations", 'G20.A1'),
    ("Parkinson's Unspecified", 'G20.C'),
    ("Parkinson's disease without dyskinesia, with fluctuations", 'G20.A2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
    ("Parkinson's disease with dyskinesia, with fluctuations", 'G20.B2'),
  ];

  // TODO(backend): load the patient's current POC diagnoses.
  final _DiagnosisItem _primary = _DiagnosisItem(
    description: 'Essential (primary) hypertension',
    icdCode: 'I10',
    controlRating: 1,
    source: _kPayment,
  );

  final List<_DiagnosisItem> _secondary = [
    _DiagnosisItem(description: 'Other Chronic Pain', icdCode: 'G89.29', controlRating: 1, source: _kPayment),
    _DiagnosisItem(description: 'Low back pain, unspecified', icdCode: 'M54.50', controlRating: 1, source: _kPayment),
    _DiagnosisItem(description: 'Type 2 diabetes mellitus without complications', icdCode: 'E11.9', controlRating: 1, source: _kPayment),
    _DiagnosisItem(description: 'Mild cognitive impairment of uncertain or unknown etiology', icdCode: 'G31.84', controlRating: 1, source: _kPayment),
    _DiagnosisItem(description: 'Long-term (current) use of injectable non-insulin antidiabetic drugs', icdCode: 'Z79.85', controlRating: 1, source: _kOasis),
  ];

  List<(String, String)> get _results {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return _allResults;
    return _allResults
        .where((r) =>
            r.$1.toLowerCase().contains(q) || r.$2.toLowerCase().contains(q))
        .toList();
  }

  void _addSecondary((String, String) r) {
    setState(() => _secondary.add(_DiagnosisItem(
          description: r.$1,
          icdCode: r.$2,
          controlRating: 1,
          source: _kPayment,
        )));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final hPad = size.width > 1100 ? AppPadding.p150 : AppPadding.p20;
    final narrow = size.width < 820;
    // DialogueTemplate's body column has no bounded height: size it from the
    // screen (dialog padding + title bar + buttons ≈ 260 px).
    final bodyHeight = (size.height - 260).clamp(300.0, 900.0);

    final search = _SearchPanel(
      controller: _searchController,
      results: _results,
      onChanged: () => setState(() {}),
      onPick: _addSecondary,
    );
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

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppPadding.p16),
      child: DialogueTemplate(
        width: double.infinity,
        height: double.infinity,
        title: 'Update Diagnosis Codes',
        body: [
          SizedBox(
            width: double.infinity,
            height: bodyHeight,
            child: narrow
                ? Column(
                    children: [
                      SizedBox(height: 180, child: search),
                      const Divider(height: AppSize.s20, color: _kLine),
                      Expanded(child: form),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 185, child: search),
                      Container(
                        width: 1.5,
                        margin: const EdgeInsets.only(
                            left: AppPadding.p6, right: AppPadding.p12, top: 40),
                        color: _kLine,
                      ),
                      Expanded(child: form),
                    ],
                  ),
          ),
        ],
        bottomButtons: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomButtonTransparent(
              text: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: AppSize.s12),
            CustomElevatedButton(
              text: 'Insert',
              // TODO(backend): save the diagnosis codes once an endpoint exists.
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Left: search + results ───────────────────────────────────────────────────
class _SearchPanel extends StatelessWidget {
  final TextEditingController controller;
  final List<(String, String)> results;
  final VoidCallback onChanged;
  final ValueChanged<(String, String)> onPick;

  const _SearchPanel({
    required this.controller,
    required this.results,
    required this.onChanged,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 24,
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
                  onChanged: (_) => onChanged(),
                  style: const TextStyle(fontSize: FontSize.s11, color: _kText),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: 'Search',
                    hintStyle: TextStyle(fontSize: FontSize.s11, color: _kSoft),
                  ),
                ),
              ),
              const Icon(Icons.search, size: 17, color: _kText),
              Icon(Icons.arrow_drop_down,
                  size: IconSize.I22, color: ColorManager.blueprime),
            ],
          ),
        ),
        const SizedBox(height: AppSize.s20),
        Expanded(
          child: results.isEmpty
              ? const Padding(
                  padding: EdgeInsets.only(left: AppPadding.p8),
                  child: Text('No matching codes',
                      style: TextStyle(fontSize: FontSize.s10, color: _kSoft)),
                )
              : ListView.builder(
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
                                fontSize: FontSize.s9, color: _kSoft, height: 1.4),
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
const double _kCodeW = 76;
const double _kRatingW = 76;
const double _kTailW = 84; // badge + info + close

class _DiagnosisForm extends StatelessWidget {
  final _DiagnosisItem primary;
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
    const colNote = TextStyle(fontSize: FontSize.s9, color: _kText, height: 1.3);
    const colSub = TextStyle(fontSize: FontSize.s9, color: _kText);
    const section = TextStyle(
        fontSize: FontSize.s11, fontWeight: FontWeight.w600, color: _kText);

    Widget headerCol(String title, String note, String sub) => Column(
          children: [
            const SizedBox(height: AppSize.s4),
            Text(title, style: colTitle),
            const SizedBox(height: AppSize.s20),
            Text(note, textAlign: TextAlign.center, style: colNote),
            const SizedBox(height: AppSize.s16),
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
            const SizedBox(width: AppSize.s16),
            SizedBox(
              width: _kCodeW + _kRatingW + AppSize.s12,
              child: headerCol(
                'Column 2',
                'ICD-10-C M and symptom control rating for each condition. Note that the sequencing of these rating may not match the sequencing of the diagnoses.',
                'ICD-10-CM/Symptom Control Rating',
              ),
            ),
            const SizedBox(
              width: _kTailW,
              child: Padding(
                padding: EdgeInsets.only(top: 44),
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
        const SizedBox(height: AppSize.s16),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('(M1021) Primary Diagnosis', style: section),
                const SizedBox(height: AppSize.s8),
                _DiagnosisRow(
                  item: primary,
                  bold: true,
                  onRating: (v) => onRating(primary, v),
                ),
                const SizedBox(height: AppSize.s16),
                const Text('(M1023) Secondary Diagnosis', style: section),
                const SizedBox(height: AppSize.s8),
                ReorderableListView(
                  shrinkWrap: true,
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
            ),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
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
              constraints: const BoxConstraints(minHeight: 32),
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p12, vertical: AppPadding.p4),
              decoration: _field,
              alignment: Alignment.centerLeft,
              child: Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: FontSize.s10,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  color: _kText,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSize.s16),
          // ICD-10 code
          Container(
            width: _kCodeW,
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12),
            decoration: _field,
            alignment: Alignment.centerLeft,
            child: Text(item.icdCode,
                style: const TextStyle(fontSize: FontSize.s11, color: _kText)),
          ),
          const SizedBox(width: AppSize.s12),
          // Symptom control rating (OASIS 0–4)
          Container(
            width: _kRatingW,
            height: 32,
            padding: const EdgeInsets.only(left: AppPadding.p12, right: AppPadding.p4),
            decoration: _field,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: item.controlRating,
                isExpanded: true,
                isDense: true,
                icon: const Icon(Icons.arrow_drop_down,
                    size: IconSize.I24, color: Colors.black87),
                style: const TextStyle(fontSize: FontSize.s11, color: _kText),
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
                  textStyle: const TextStyle(fontSize: FontSize.s11, color: _kText),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppPadding.p12, vertical: AppPadding.p8),
                  child: Container(
                    width: 20,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: item.source.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(item.source.tag,
                        style: const TextStyle(
                            fontSize: FontSize.s9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                ),
                const SizedBox(width: AppSize.s12),
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => showPocDetailsDialog(
                    context,
                    rows: [
                      MapEntry('Description', item.description),
                      MapEntry('ICD Code', item.icdCode),
                      MapEntry('Control Rating', '${item.controlRating}'),
                      MapEntry('Source', '${item.source.tag} - ${item.source.detail}'),
                    ],
                  ),
                  child: const Icon(Icons.info_outline,
                      size: IconSize.I18, color: _kText),
                ),
                const SizedBox(width: AppSize.s10),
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
