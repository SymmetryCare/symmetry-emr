// Physician Order → Order Type → "Add a New Discipline".
//
// 1. The Add popup: the patient's care team (clinician, discipline,
//    frequency) and a dropdown of the other disciplines, all from the server.
//    Picking one enables "Add Discipline", which puts it in the list; Submit
//    is enabled once at least one was added.
// 2. Submit opens the episode calendar (new_discipline_calendar.dart) with
//    the patient's visits, where the new disciplines' visits are planned.
//    Save there ticks the option.

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';

import 'new_discipline_api.dart';
import 'new_discipline_calendar.dart';
import 'new_discipline_data.dart';
import 'new_discipline_widgets.dart';

/// Where the flow loads from, by Physician Order (patient form id). Tests
/// replace it with a fake.
NewDisciplineSource Function(int patientFormId) newDisciplineSourceFor =
    (id) => ApiNewDisciplineSource(id);

/// What each Physician Order saved, by patient form, so "View Disciplines"
/// opens it again. In memory; the order's text is what the form saves.
final _savedOrders = <int, NewDisciplineOrder>{};

NewDisciplineOrder? savedNewDisciplineOrder(int orderKey) =>
    _savedOrders[orderKey];

/// Forgets the order (the option was unticked).
void clearNewDisciplineOrder(int orderKey) => _savedOrders.remove(orderKey);

/// The whole flow: Add popup → calendar. Returns the saved order, or null
/// when the popup or the calendar was closed without saving.
Future<NewDisciplineOrder?> openAddNewDiscipline(BuildContext context,
    {int orderKey = 0}) async {
  final source = newDisciplineSourceFor(orderKey);
  final saved = _savedOrders[orderKey];
  final picked = await showDialog<AddDisciplineResult>(
    context: context,
    builder: (_) => AddDisciplinePopup(
      source: source,
      initialAdded: saved?.added ?? const [],
    ),
  );
  if (picked == null || picked.added.isEmpty || !context.mounted) return null;

  final order = await Navigator.of(context).push<NewDisciplineOrder>(
    MaterialPageRoute(
      builder: (_) => NewDisciplineCalendarScreen(
        source: source,
        setup: picked.setup,
        added: picked.added,
        // Visits planned last time for disciplines still on the list (once
        // the server scheduled them they load from the server instead).
        planned: [
          if (saved != null && !saved.scheduled)
            for (final v in saved.newVisits)
              if (picked.added.contains(v.discipline)) v,
        ],
      ),
    ),
  );
  if (order != null) _savedOrders[orderKey] = order;
  return order;
}

/// The Add popup's Submit: what was loaded and what was added.
class AddDisciplineResult {
  final NewDisciplineSetup setup;
  final List<String> added;
  const AddDisciplineResult(this.setup, this.added);
}

class AddDisciplinePopup extends StatefulWidget {
  const AddDisciplinePopup({
    super.key,
    required this.source,
    this.initialAdded = const [],
  });

  final NewDisciplineSource source;
  final List<String> initialAdded;

  @override
  State<AddDisciplinePopup> createState() => _AddDisciplinePopupState();
}

class _AddDisciplinePopupState extends State<AddDisciplinePopup> {
  late final List<String> _added = [...widget.initialAdded];
  String? _picked;
  NewDisciplineSetup? _setup;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final setup = await widget.source.loadSetup(context);
      if (!mounted) return;
      setState(() {
        _setup = setup;
        _loading = false;
        // Drop anything added earlier that is now on the care team.
        _added.removeWhere((c) => setup.careTeam.any((d) => d.code == c));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is String ? e : 'The care team could not be loaded.';
        _loading = false;
      });
    }
  }

  List<DisciplineOption> get _options => _setup == null
      ? const []
      : availableDisciplines(
          _setup!.options, _setup!.careTeam.map((d) => d.code), _added);

  void _add() {
    final code = _picked;
    if (code == null) return;
    setState(() {
      _added.add(code);
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final setup = _setup;
    return DialogueTemplate(
      width: 440,
      title: 'Add',
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: 22, top: 4),
      body: [
        SizedBox(
          width: double.infinity,
          child: _loading
              ? _loadingBody()
              : setup == null
                  ? _errorBody()
                  : _body(setup),
        ),
      ],
      bottomButtons: NdSolidPill(
        key: const ValueKey('ndSubmit'),
        text: 'Submit',
        enabled: setup != null && _added.isNotEmpty,
        onPressed: () => Navigator.of(context)
            .pop(AddDisciplineResult(setup!, List<String>.of(_added))),
      ),
    );
  }

  Widget _loadingBody() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Existing Disciplines:', style: ndLabel()),
          const SizedBox(height: 8),
          for (var i = 0; i < 3; i++) const NdRowSkeleton(),
          const SizedBox(height: 12),
        ],
      );

  Widget _errorBody() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: ColorManager.red, size: 28),
            const SizedBox(height: 8),
            Text(_error ?? 'Something went wrong.',
                textAlign: TextAlign.center, style: ndValue()),
            const SizedBox(height: 12),
            NdOutlinePill(
                key: const ValueKey('ndRetry'), text: 'Try again', onPressed: _load),
          ],
        ),
      );

  Widget _body(NewDisciplineSetup setup) {
    final maxListHeight = MediaQuery.sizeOf(context).height * .4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Existing Disciplines:', style: ndLabel()),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxListHeight),
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (setup.careTeam.isEmpty && _added.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text('No disciplines on the care team yet.',
                        style: ndValue(ColorManager.mediumgrey)),
                  ),
                for (final d in setup.careTeam)
                  _row(
                    avatar: NdDisciplineAvatar(
                        code: d.code, name: d.clinician, imgUrl: d.imgUrl),
                    title: d.clinician.isEmpty
                        ? setup.nameOf(d.code)
                        : d.clinician,
                    subtitle: d.clinician.isEmpty ? 'No clinician assigned' : null,
                    trailing: Text(d.frequency,
                        style: ndValue().copyWith(fontStyle: FontStyle.italic)),
                  ),
                for (final code in _added)
                  _row(
                    avatar: NdDisciplineAvatar(code: code),
                    title: setup.nameOf(code),
                    subtitle: 'New discipline · no clinician yet',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _newTag(),
                        IconButton(
                          tooltip: 'Remove',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setState(() => _added.remove(code)),
                          icon: Icon(Icons.close,
                              size: 16, color: ColorManager.mediumgrey),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: NdOutlinePill(
            key: const ValueKey('ndAddDiscipline'),
            text: 'Add Discipline',
            width: 120,
            onPressed: _picked == null ? null : _add,
          ),
        ),
        const SizedBox(height: 18),
        Text('Add Discipline', style: ndLabel()),
        const SizedBox(height: 6),
        NdDropdown(
          key: const ValueKey('ndDisciplineDropdown'),
          value: _picked,
          items: [for (final o in _options) o.code],
          hint: _options.isEmpty
              ? 'Every discipline is on the list'
              : 'Select discipline',
          labelOf: (c) => '$c - ${setup.nameOf(c)}',
          onChanged: (v) => setState(() => _picked = v),
        ),
      ],
    );
  }

  Widget _row({
    required Widget avatar,
    required String title,
    String? subtitle,
    required Widget trailing,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE3E3E3))),
        ),
        child: Row(
          children: [
            avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: ndValue().copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null)
                    Text(subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: FontSize.s10,
                            color: ColorManager.mediumgrey)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      );

  Widget _newTag() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: ColorManager.blueprime.withAlpha(30),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('New',
            style: TextStyle(
                fontSize: FontSize.s10,
                fontWeight: FontWeight.w600,
                color: ColorManager.blueprime)),
      );
}
