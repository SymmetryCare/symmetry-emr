import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:flutter/material.dart';

const _blue = Color(0xFF0089B3);
const _ink = Color(0xFF686464);
const _dark = Color(0xFF333333);
const _rule = Color(0xFFE8E8E8);
const _checked = Color(0xFF555555);

/// Form names and insurances picked in the documentation filter panel.
/// An empty set means "all".
class DocFilterSelection {
  const DocFilterSelection({
    this.forms = const {},
    this.insurances = const {},
  });

  final Set<String> forms;
  final Set<String> insurances;

  bool get isEmpty => forms.isEmpty && insurances.isEmpty;

  bool matches({required String form, required String insurance}) =>
      (forms.isEmpty || forms.contains(form)) &&
      (insurances.isEmpty || insurances.contains(insurance));
}

/// Slides the Filters panel in from the right edge of the screen. Every
/// tick applies at once through [onChanged]; there is no Apply button.
Future<void> showDocFilterPanel(
  BuildContext context, {
  required List<String> forms,
  required List<String> insurances,
  required DocFilterSelection selection,
  required ValueChanged<DocFilterSelection> onChanged,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close filters',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    // Same (+1) text size as the dashboard card popup it opens from.
    pageBuilder: (_, __, ___) => EmrCardPopupText(
      child: Align(
        alignment: Alignment.centerRight,
        child: DocFilterPanel(
          forms: forms,
          insurances: insurances,
          selection: selection,
          onChanged: onChanged,
        ),
      ),
    ),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

class DocFilterPanel extends StatefulWidget {
  const DocFilterPanel({
    super.key,
    required this.forms,
    required this.insurances,
    required this.selection,
    required this.onChanged,
  });

  final List<String> forms;
  final List<String> insurances;
  final DocFilterSelection selection;
  final ValueChanged<DocFilterSelection> onChanged;

  @override
  State<DocFilterPanel> createState() => _DocFilterPanelState();
}

class _DocFilterPanelState extends State<DocFilterPanel> {
  late final Set<String> _forms = {...widget.selection.forms};
  late final Set<String> _insurances = {...widget.selection.insurances};
  late bool _formsOpen = _forms.isNotEmpty || _insurances.isEmpty;
  late bool _insurancesOpen = _insurances.isNotEmpty;

  void _changed() {
    setState(() {});
    widget.onChanged(DocFilterSelection(
      forms: {..._forms},
      insurances: {..._insurances},
    ));
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Material(
      color: Colors.white,
      elevation: 12,
      shadowColor: Colors.black38,
      child: SizedBox(
        width: 280,
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 14, 12, 10),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close filters',
                    icon: const Icon(Icons.menu_open, size: 22, color: _ink),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Expanded(
                    child: Text('Filters',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _dark)),
                  ),
                  TextButton(
                    onPressed: _forms.isEmpty && _insurances.isEmpty
                        ? null
                        : () {
                            _forms.clear();
                            _insurances.clear();
                            _changed();
                          },
                    style: TextButton.styleFrom(
                      foregroundColor: _blue,
                      // From the theme, so the button keeps the app font.
                      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .3),
                    ),
                    child: const Text('CLEAR ALL'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: _rule),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _FilterSection(
                    title: 'Form Name',
                    options: widget.forms,
                    picked: _forms,
                    open: _formsOpen,
                    onToggleOpen: () =>
                        setState(() => _formsOpen = !_formsOpen),
                    onChanged: _changed,
                  ),
                  _FilterSection(
                    title: 'Insurance',
                    options: widget.insurances,
                    picked: _insurances,
                    open: _insurancesOpen,
                    onToggleOpen: () =>
                        setState(() => _insurancesOpen = !_insurancesOpen),
                    onChanged: _changed,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSection extends StatefulWidget {
  const _FilterSection({
    required this.title,
    required this.options,
    required this.picked,
    required this.open,
    required this.onToggleOpen,
    required this.onChanged,
  });

  final String title;
  final List<String> options;

  /// Changed in place; [onChanged] tells the panel.
  final Set<String> picked;
  final bool open;
  final VoidCallback onToggleOpen;
  final VoidCallback onChanged;

  @override
  State<_FilterSection> createState() => _FilterSectionState();
}

class _FilterSectionState extends State<_FilterSection> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final option in widget.options)
        if (query.isEmpty || option.toLowerCase().contains(query)) option
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: widget.onToggleOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.picked.isEmpty
                        ? widget.title
                        : '${widget.title} (${widget.picked.length})',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _dark),
                  ),
                ),
                Icon(widget.open ? Icons.expand_less : Icons.expand_more,
                    size: 22, color: _dark),
              ],
            ),
          ),
        ),
        if (widget.open) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 12, color: _dark),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Search',
                hintStyle: TextStyle(fontSize: 12, color: _ink),
                prefixIcon: Icon(Icons.search, size: 18, color: _ink),
                prefixIconConstraints: BoxConstraints(minWidth: 30),
                contentPadding: EdgeInsets.symmetric(vertical: 8),
                enabledBorder:
                    UnderlineInputBorder(borderSide: BorderSide(color: _rule)),
                focusedBorder:
                    UnderlineInputBorder(borderSide: BorderSide(color: _blue)),
              ),
            ),
          ),
          _OptionRow(
            label: 'Clear all',
            labelColor: _blue,
            box: _ClearAllBox(active: widget.picked.isNotEmpty),
            onTap: widget.picked.isEmpty
                ? null
                : () {
                    widget.picked.clear();
                    widget.onChanged();
                  },
          ),
          if (widget.options.isEmpty)
            const _Hint('Nothing to filter yet.')
          else if (shown.isEmpty)
            const _Hint('No matches.')
          else
            for (final option in shown)
              _OptionRow(
                label: option,
                box: _CheckBox(checked: widget.picked.contains(option)),
                onTap: () {
                  if (!widget.picked.remove(option)) widget.picked.add(option);
                  widget.onChanged();
                },
              ),
          const SizedBox(height: 8),
        ],
        const Divider(height: 1, color: _rule),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.box,
    required this.onTap,
    this.labelColor = _ink,
  });

  final String label;
  final Widget box;
  final VoidCallback? onTap;
  final Color labelColor;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 7, 16, 7),
          child: Row(
            children: [
              box,
              const SizedBox(width: 14),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: labelColor)),
              ),
            ],
          ),
        ),
      );
}

class _CheckBox extends StatelessWidget {
  const _CheckBox({required this.checked});
  final bool checked;

  @override
  Widget build(BuildContext context) => Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: checked ? _checked : Colors.white,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: checked ? _checked : _ink, width: 1.4),
        ),
        child: checked
            ? const Icon(Icons.check, size: 13, color: Colors.white)
            : null,
      );
}

/// The blue ✕ box beside "Clear all", greyed out when nothing is picked.
class _ClearAllBox extends StatelessWidget {
  const _ClearAllBox({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: active ? _blue : Colors.white,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
              color: active ? _blue : const Color(0xFFBDBDBD), width: 1.4),
        ),
        child: active
            ? const Icon(Icons.close, size: 13, color: Colors.white)
            : null,
      );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 16, 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12, color: _ink, fontStyle: FontStyle.italic)),
      );
}
