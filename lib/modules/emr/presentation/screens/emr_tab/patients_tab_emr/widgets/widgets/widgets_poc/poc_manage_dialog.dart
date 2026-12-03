import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

// Colours from the ProHealth "Manage …" dialog designs.
const _kText = Color(0xFF5D5959);
const _kMuted = Color(0xFFB5B3B3);
const _kHint = Color(0xFFABABAB);
const _kLine = Color(0xFFEDEDED);
const _kDivider = Color(0xFFD4D4D4);
const _kPanel = Color(0xFFFAFAFA);
const _kBadge = Color(0xFFCFECF5);
const _kCheck = Color(0xFF008DBE);

/// One category on the left of a [PocManageDialog] ("SN Rehab Potential"…)
/// with its options and which of them start ticked.
class PocManageCategory {
  final String name;
  final List<String> options;
  final Set<String> selected;

  /// How many options go in the left column (default: half, rounded up).
  final int? columnBreak;

  /// Values typed into blank options ("Increase fluids to __ per day").
  final Map<String, String> values;

  PocManageCategory({
    required this.name,
    required List<String> options,
    Set<String> selected = const {},
    Map<String, String> values = const {},
    this.columnBreak,
  })  : options = List.of(options),
        selected = Set.of(selected),
        values = Map.of(values);

  static final _blank = RegExp(r'_{2,}');

  /// True when the option has a blank to fill in ("__ Calorie ADA").
  static bool hasBlank(String option) => _blank.hasMatch(option);

  /// The option with its blank filled in, when a value was given.
  String display(String option) {
    final v = values[option];
    return v == null || v.isEmpty ? option : option.replaceFirst(_blank, v);
  }
}

/// The Plan of Care "Manage …" dialog: categories (radio + ticked count) on
/// the left; search, two-column checkboxes and a custom-text field on the
/// right. Ticking an option with a blank ("__ Calorie ADA") asks for its
/// value. Used by every Plan of Care "+" popup except Allergies and the
/// Eligibility / Diagnosis ones, which have their own forms.
/// TODO(backend): no save API yet — choices live only while it is open.
class PocManageDialog extends StatefulWidget {
  final String title;
  final List<PocManageCategory> categories;

  /// Label above the custom-text field ("Custom"); null shows none.
  final String? customLabel;
  final String customHint;

  /// List the ticked options under the selected category on the left.
  final bool showTickedUnderCategory;

  const PocManageDialog({
    super.key,
    required this.title,
    required this.categories,
    this.customLabel,
    this.customHint = 'Enter here to add new customize text',
    this.showTickedUnderCategory = true,
  });

  @override
  State<PocManageDialog> createState() => _PocManageDialogState();
}

class _PocManageDialogState extends State<PocManageDialog> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _custom = TextEditingController();
  final ScrollController _scroll = ScrollController();
  int _current = 0;

  // Kept from the first build so a rebuild of the parent can't reset ticks.
  late final List<PocManageCategory> _cats = widget.categories;

  PocManageCategory get _cat => _cats[_current];

  @override
  void dispose() {
    _search.dispose();
    _custom.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _toggle(String option) async {
    final cat = _cat;
    if (cat.selected.contains(option)) {
      setState(() => cat.selected.remove(option));
      return;
    }
    if (PocManageCategory.hasBlank(option)) {
      final value = await _askValue(option, cat.values[option]);
      if (!mounted || value == null) return;
      cat.values[option] = value;
    }
    setState(() => cat.selected.add(option));
  }

  /// Asks for the value of a blank option; null when cancelled.
  Future<String?> _askValue(String option, String? current) {
    final controller = TextEditingController(text: current ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SizedBox(
          width: 380,
          child: Padding(
            padding: const EdgeInsets.all(AppPadding.p20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option,
                    style: const TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: _kText)),
                const SizedBox(height: AppSize.s12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
                  style: const TextStyle(fontSize: FontSize.s12, color: _kText),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Enter value',
                    hintStyle:
                        const TextStyle(fontSize: FontSize.s11, color: _kHint),
                    enabledBorder: const UnderlineInputBorder(
                        borderSide: BorderSide(color: _kHint)),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(
                            color: ColorManager.blueprime, width: 1.5)),
                  ),
                ),
                const SizedBox(height: AppSize.s20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CustomButtonTransparent(
                      text: 'Cancel',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    const SizedBox(width: AppSize.s12),
                    CustomElevatedButton(
                      text: 'Save',
                      width: 100,
                      onPressed: () =>
                          Navigator.pop(ctx, controller.text.trim()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  void _addCustom() {
    final text = _custom.text.trim();
    if (text.isEmpty) return;
    setState(() {
      if (!_cat.options.contains(text)) _cat.options.add(text);
      _cat.selected.add(text);
    });
    _custom.clear();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final hPad = size.width > 1100 ? AppPadding.p150 : AppPadding.p20;
    final narrow = size.width < 760;
    // DialogueTemplateNoButtons scrolls its body, so give it a fixed height
    // (dialog padding + title bar ≈ 200 px).
    final bodyHeight = (size.height - 200).clamp(260.0, 900.0);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppPadding.p30),
      child: DialogueTemplateNoButtons(
        width: double.infinity,
        height: double.infinity,
        title: widget.title,
        body: [
          SizedBox(
            height: bodyHeight,
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 170, child: _categories()),
                      const SizedBox(height: AppSize.s12),
                      Expanded(child: _content()),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 165, child: _categories()),
                      Container(
                        width: 1.5,
                        margin: const EdgeInsets.only(
                            left: AppPadding.p16, right: AppPadding.p20),
                        color: _kDivider,
                      ),
                      Expanded(child: _content()),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // ── Left: categories ──────────────────────────────────────────────────────
  Widget _categories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Categories',
            style: TextStyle(
                fontSize: FontSize.s11,
                fontWeight: FontWeight.w700,
                color: ColorManager.blueprime)),
        const SizedBox(height: AppSize.s20),
        Expanded(
          child: Container(
            color: _kPanel,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (int i = 0; i < _cats.length; i++)
                  _categoryRow(i),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryRow(int i) {
    final c = _cats[i];
    final sel = i == _current;
    final ticked = c.options.where(c.selected.contains).toList();
    return InkWell(
      onTap: () => setState(() {
        _current = i;
        _search.clear();
      }),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
            AppPadding.p6, AppPadding.p12, AppPadding.p4, AppPadding.p10),
        decoration: BoxDecoration(
          color: sel ? Colors.white : _kPanel,
          border: const Border(bottom: BorderSide(color: _kLine)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: sel ? Colors.black : _kMuted, width: 1.5),
                  ),
                  child: sel
                      ? Container(
                          width: 6.5,
                          height: 6.5,
                          decoration: const BoxDecoration(
                              color: Colors.black, shape: BoxShape.circle),
                        )
                      : null,
                ),
                const SizedBox(width: AppSize.s8),
                Expanded(
                  child: Text(c.name,
                      style: TextStyle(
                          fontSize: FontSize.s10,
                          fontWeight: FontWeight.w600,
                          color: sel ? _kText : _kMuted)),
                ),
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? _kBadge : _kBadge.withValues(alpha: .45),
                    shape: BoxShape.circle,
                  ),
                  child: Text(c.selected.length.toString().padLeft(2, '0'),
                      style: TextStyle(
                          fontSize: FontSize.s9,
                          fontWeight: FontWeight.w600,
                          color: sel ? _kText : _kMuted)),
                ),
              ],
            ),
            if (sel && widget.showTickedUnderCategory && ticked.isNotEmpty) ...[
              const SizedBox(height: AppSize.s8),
              for (final t in ticked)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSize.s6),
                  child: PocCheck(
                      label: c.display(t),
                      value: true,
                      small: true,
                      onTap: () => _toggle(t)),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Right: search, checkbox grid, custom text ─────────────────────────────
  Widget _content() {
    final q = _search.text.trim().toLowerCase();
    final options = q.isEmpty
        ? _cat.options
        : _cat.options.where((o) => o.toLowerCase().contains(q)).toList();
    final split = q.isEmpty
        ? (_cat.columnBreak ?? (options.length + 1) ~/ 2)
        : (options.length + 1) ~/ 2;
    final left = options.take(split.clamp(0, options.length)).toList();
    final right = options.skip(split.clamp(0, options.length)).toList();

    Widget column(List<String> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final o in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSize.s20),
                child: PocCheck(
                  label: _cat.display(o),
                  value: _cat.selected.contains(o),
                  onTap: () => _toggle(o),
                ),
              ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CustomSearchFieldSM(
            searchController: _search,
            width: 156,
            onPressed: () => setState(() {}),
          ),
        ),
        const SizedBox(height: AppSize.s20),
        Expanded(
          child: Scrollbar(
            controller: _scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.only(right: AppPadding.p20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(builder: (context, c) {
                    if (c.maxWidth < 360) return column(options);
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: column(left)),
                        const SizedBox(width: AppSize.s16),
                        Expanded(child: column(right)),
                      ],
                    );
                  }),
                  if (widget.customLabel != null) ...[
                    const SizedBox(height: AppSize.s4),
                    Text(widget.customLabel!,
                        style: const TextStyle(
                            fontSize: FontSize.s9,
                            fontWeight: FontWeight.w600,
                            color: _kText)),
                  ],
                  TextField(
                    controller: _custom,
                    onSubmitted: (_) => _addCustom(),
                    style: const TextStyle(fontSize: FontSize.s10, color: _kText),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.customHint,
                      hintStyle:
                          const TextStyle(fontSize: FontSize.s10, color: _kHint),
                      contentPadding: const EdgeInsets.fromLTRB(
                          AppPadding.p10, AppPadding.p10, 0, AppPadding.p8),
                      enabledBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: _kHint)),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(
                              color: ColorManager.blueprime, width: 1.5)),
                      suffixIcon: IconButton(
                        tooltip: 'Add',
                        onPressed: _addCustom,
                        icon: Icon(Icons.add,
                            size: 16, color: ColorManager.blueprime),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Square blue checkbox with a bold label (Plan of Care dialogs).
class PocCheck extends StatelessWidget {
  final String label;
  final bool value;
  final bool small;
  final VoidCallback onTap;

  const PocCheck({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final box = small ? 12.0 : 14.0;
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Container(
              width: box,
              height: box,
              decoration: BoxDecoration(
                color: value ? _kCheck : Colors.white,
                border: Border.all(color: _kCheck, width: 1.6),
                borderRadius: BorderRadius.circular(1.5),
              ),
              child: value
                  ? Icon(Icons.check, size: box - 3, color: Colors.white)
                  : null,
            ),
          ),
          SizedBox(width: small ? AppSize.s8 : AppSize.s14),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 210),
              child: Text(label,
                  style: TextStyle(
                      fontSize: small ? FontSize.s10 : FontSize.s11,
                      fontWeight: FontWeight.w600,
                      color: _kText)),
            ),
          ),
        ],
      ),
    );
  }
}
