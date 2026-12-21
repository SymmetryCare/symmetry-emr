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
  bool _selectedOptionsExpanded = false;

  // Kept from the first build so a rebuild of the parent can't reset ticks.
  late final List<PocManageCategory> _cats = widget.categories;

  PocManageCategory get _cat => _cats[_current];

  bool get _isFunctionalLimitations =>
      widget.title == 'Manage Functional Limitations';

  bool get _isPrognosis => widget.title == 'Manage Prognosis';

  bool get _isSafetyMeasures => widget.title == 'Manage Safety Measures';

  bool get _usesBorderedOptions =>
      _isPrognosis ||
      _isSafetyMeasures ||
      widget.title == 'Manage Activities Permitted';

  static const _optionSpacing = 12.0;
  static const _prognosisOrder = ['excellent', 'fair', 'good', 'guarded', 'poor'];

  static const _compactDialogTitles = {
    'Manage Functional Limitations',
    'Manage Activities Permitted',
    'Manage Mental Status',
    'Manage Prognosis',
    'Manage Advance Directives',
    'Manage Rehab Potential',
    'Manage Discharge Planning',
  };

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
                        const TextStyle(fontSize: FontSize.s12, color: _kHint),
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
    final hPad = _usesBorderedOptions
        ? 0.0
        : (size.width > 1100 ? AppPadding.p150 : AppPadding.p20);
    final narrow = size.width < (_isPrognosis ? 820 : 760);
    final compact =
        _isSafetyMeasures || _compactDialogTitles.contains(widget.title);
    final maxBodyHeight = compact ? (narrow ? 540.0 : 368.0) : 900.0;
    final bodyHeight = (size.height - 200).clamp(260.0, maxBodyHeight);
    final categoryPanel = _categories(compact);
    final contentPanel = _content(compact);
    final sidebarWidth = _usesBorderedOptions ? 185.0 : 165.0;
    const dividerWidth = AppPadding.p16 + 1.5 + AppPadding.p20;

    final Widget body;
    if (narrow) {
      body = Column(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? 0 : 170,
              maxHeight: 170,
            ),
            child: categoryPanel,
          ),
          const SizedBox(height: AppSize.s12),
          Flexible(
            fit: compact ? FlexFit.loose : FlexFit.tight,
            child: contentPanel,
          ),
        ],
      );
    } else {
      final row = Row(
        crossAxisAlignment:
            compact ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: sidebarWidth, child: categoryPanel),
          if (compact)
            const SizedBox(width: dividerWidth)
          else
            Container(
              width: 1.5,
              margin: const EdgeInsets.only(
                  left: AppPadding.p16, right: AppPadding.p20),
              color: _kDivider,
            ),
          Expanded(child: contentPanel),
        ],
      );
      body = compact
          ? Stack(
              children: [
                row,
                Positioned(
                  left: sidebarWidth + AppPadding.p16,
                  top: 0,
                  bottom: 0,
                  width: 1.5,
                  child: const ColoredBox(color: _kDivider),
                ),
              ],
            )
          : row;
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppPadding.p30),
      child: DialogueTemplateNoButtons(
        width: _usesBorderedOptions ? 784.0 : double.infinity,
        height: double.infinity,
        fitContent: compact,
        bodyPadding: _usesBorderedOptions
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 22)
            : EdgeInsets.fromLTRB(
                AppPadding.p30,
                AppPadding.p18,
                AppPadding.p30,
                compact ? 34 : AppPadding.p18,
              ),
        title: widget.title,
        body: [
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: compact ? 0 : bodyHeight,
              maxHeight: bodyHeight,
            ),
            child: body,
          ),
        ],
      ),
    );
  }

  // ── Left: categories ──────────────────────────────────────────────────────
  Widget _categories(bool compact) {
    return Column(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Categories',
            style: TextStyle(
                fontSize: FontSize.s12,
                fontWeight: FontWeight.w700,
                color: ColorManager.blueprime)),
        const SizedBox(height: AppSize.s20),
        Flexible(
          fit: compact ? FlexFit.loose : FlexFit.tight,
          child: Container(
            color: _kPanel,
            child: ListView(
              shrinkWrap: compact,
              padding: EdgeInsets.zero,
              children: [
                for (int i = 0; i < _cats.length; i++)
                  _categoryRow(i, compact && !_isSafetyMeasures),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryRow(int i, bool collapsible) {
    final c = _cats[i];
    final sel = i == _current;
    final ticked = c.options.where(c.selected.contains).toList();
    final expanded = sel && _selectedOptionsExpanded;
    final showTicked =
        collapsible ? expanded : sel && widget.showTickedUnderCategory;
    final indicator = Container(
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
    );
    final indicatorButton = InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() {
        if (!sel) {
          _current = i;
          _search.clear();
        }
        _selectedOptionsExpanded = !expanded;
      }),
      child: indicator,
    );
    return InkWell(
      onTap: () => setState(() {
        if (collapsible && !sel) _selectedOptionsExpanded = false;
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
                if (!collapsible)
                  indicator
                else if (_isFunctionalLimitations)
                  Tooltip(
                    message: expanded
                        ? 'Collapse selected options'
                        : 'Expand selected options',
                    child: indicatorButton,
                  )
                else
                  indicatorButton,
                const SizedBox(width: AppSize.s8),
                Expanded(
                  child: Text(c.name,
                      style: TextStyle(
                          fontSize: FontSize.s12,
                          fontWeight: FontWeight.w600,
                          color: sel ? _kText : _kMuted)),
                ),
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? _kBadge : _kBadge.withValues(alpha: .45),
                    shape: BoxShape.circle,
                  ),
                  child: Text(c.selected.length.toString().padLeft(2, '0'),
                      style: TextStyle(
                          fontSize: FontSize.s11,
                          fontWeight: FontWeight.w600,
                          color: sel ? _kText : _kMuted)),
                ),
              ],
            ),
            if (showTicked && ticked.isNotEmpty) ...[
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
  Widget _borderedOption(String option) => PocCheck(
        label: _cat.display(option),
        value: _cat.selected.contains(option),
        onTap: () => _toggle(option),
        bordered: true,
      );

  Widget _prognosisOptions(List<String> options) {
    String normalized(String option) => option.trim().toLowerCase();

    final ordered = [
      for (final label in _prognosisOrder)
        ...options.where((option) => normalized(option) == label),
      ...options.where((option) => !_prognosisOrder.contains(normalized(option))),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const minOptionWidth = 104.0;
        final columns = ((constraints.maxWidth + _optionSpacing) ~/
                (minOptionWidth + _optionSpacing))
            .clamp(1, 4);
        final optionWidth =
            (constraints.maxWidth - _optionSpacing * (columns - 1)) / columns;
        return Wrap(
          spacing: _optionSpacing,
          runSpacing: _optionSpacing,
          children: [
            for (final option in ordered)
              SizedBox(
                width: optionWidth,
                child: _borderedOption(option),
              ),
          ],
        );
      },
    );
  }

  Widget _content(bool compact) {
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
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: CustomSearchFieldSM(
            searchController: _search,
            width: _usesBorderedOptions ? 174 : 156,
            onPressed: () => setState(() {}),
          ),
        ),
        SizedBox(height: _usesBorderedOptions ? AppSize.s14 : AppSize.s20),
        Flexible(
          fit: compact ? FlexFit.loose : FlexFit.tight,
          child: Scrollbar(
            controller: _scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.only(
                right: _usesBorderedOptions ? AppPadding.p12 : AppPadding.p20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_usesBorderedOptions) ...[
                    if (_isPrognosis)
                      _prognosisOptions(options)
                    else
                      Wrap(
                        spacing: _optionSpacing,
                        runSpacing: _optionSpacing,
                        children: options.map(_borderedOption).toList(),
                      ),
                    const SizedBox(height: AppSize.s10),
                  ] else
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
                            fontSize: FontSize.s11,
                            fontWeight: FontWeight.w600,
                            color: _kText)),
                  ],
                  TextField(
                    controller: _custom,
                    onSubmitted: (_) => _addCustom(),
                    style: const TextStyle(fontSize: FontSize.s12, color: _kText),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.customHint,
                      hintStyle:
                          const TextStyle(fontSize: FontSize.s12, color: _kHint),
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
  final bool bordered;
  final VoidCallback onTap;

  const PocCheck({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.small = false,
    this.bordered = false,
  });

  @override
  Widget build(BuildContext context) {
    final box = small ? 12.0 : 14.0;
    final borderRadius = bordered ? BorderRadius.circular(8) : null;
    final check = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          bordered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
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
        SizedBox(width: small || bordered ? AppSize.s8 : AppSize.s14),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 210),
            child: Text(label,
                style: TextStyle(
                    fontSize: small ? FontSize.s11 : FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
          ),
        ),
      ],
    );
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: bordered
          ? Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                border: Border.all(color: _kLine),
              ),
              child: Align(widthFactor: 1, child: check),
            )
          : check,
    );
  }
}
