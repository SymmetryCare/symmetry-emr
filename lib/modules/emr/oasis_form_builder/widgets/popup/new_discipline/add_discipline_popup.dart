// Physician Order → Order Type → "Add a New Discipline".
//
// 1. The Add popup: the care team's disciplines, a dropdown of the others.
//    Picking one enables "Add Discipline", which puts it in the list; Submit
//    is enabled once at least one was added.
// 2. Submit opens the episode calendar (new_discipline_calendar.dart), where
//    the new disciplines' visits are placed. Save there ticks the option.
//
// Static UI: TODO(backend) load the care team and save the order.

import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';

import 'new_discipline_calendar.dart';
import 'new_discipline_data.dart';
import 'new_discipline_widgets.dart';

/// What each Physician Order saved, by patient form (0 = a form not saved
/// yet), so "View Disciplines" opens it again. Kept in memory only.
final _savedOrders = <int, NewDisciplineOrder>{};

NewDisciplineOrder? savedNewDisciplineOrder(int orderKey) =>
    _savedOrders[orderKey];

/// Forgets the order (the option was unticked).
void clearNewDisciplineOrder(int orderKey) => _savedOrders.remove(orderKey);

/// The whole flow: Add popup → calendar. Returns the saved order, or null
/// when the popup or the calendar was closed without saving.
Future<NewDisciplineOrder?> openAddNewDiscipline(BuildContext context,
    {int orderKey = 0}) async {
  final saved = _savedOrders[orderKey];
  final added = await showDialog<List<String>>(
    context: context,
    builder: (_) => AddDisciplinePopup(
      existing: kSampleExistingDisciplines,
      initialAdded: saved?.added ?? const [],
    ),
  );
  if (added == null || added.isEmpty || !context.mounted) return null;

  final sample = sampleEpisode(ClinicTime.today());
  final existingCodes = kSampleExistingDisciplines.map((d) => d.code);
  final episode = saved?.episode ?? sample.episode;
  // Visits of a discipline taken off the list go with it.
  final visits = saved == null
      ? sample.visits
      : saved.visits
          .where((v) =>
              existingCodes.contains(v.discipline) || added.contains(v.discipline))
          .toList();

  final order = await Navigator.of(context).push<NewDisciplineOrder>(
    MaterialPageRoute(
      builder: (_) => NewDisciplineCalendarScreen(
        episode: episode,
        visits: visits,
        added: added,
        existing: kSampleExistingDisciplines,
      ),
    ),
  );
  if (order != null) _savedOrders[orderKey] = order;
  return order;
}

class AddDisciplinePopup extends StatefulWidget {
  const AddDisciplinePopup({
    super.key,
    required this.existing,
    this.initialAdded = const [],
  });

  final List<ExistingDiscipline> existing;
  final List<String> initialAdded;

  @override
  State<AddDisciplinePopup> createState() => _AddDisciplinePopupState();
}

class _AddDisciplinePopupState extends State<AddDisciplinePopup> {
  late final List<String> _added = [...widget.initialAdded];
  String? _picked;

  List<String> get _options => availableDisciplines(
      widget.existing.map((d) => d.code), _added);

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
    final maxListHeight = MediaQuery.sizeOf(context).height * .4;
    return DialogueTemplate(
      width: 440,
      title: 'Add',
      isScrollable: true,
      footerPadding: const EdgeInsets.only(bottom: 22, top: 4),
      body: [
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Existing Disciplines:', style: ndLabel()),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxListHeight),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final d in widget.existing)
                        _row(
                          avatar: NdDisciplineAvatar(code: d.code, name: d.clinician),
                          title: d.clinician,
                          trailing: Text(d.frequency,
                              style: ndValue().copyWith(fontStyle: FontStyle.italic)),
                        ),
                      for (final code in _added)
                        _row(
                          avatar: NdDisciplineAvatar(code: code),
                          title: kOrderDisciplines[code] ?? code,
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
                items: _options,
                hint: _options.isEmpty
                    ? 'Every discipline is on the list'
                    : 'Select discipline',
                labelOf: (c) => '$c - ${kOrderDisciplines[c]}',
                onChanged: (v) => setState(() => _picked = v),
              ),
            ],
          ),
        ),
      ],
      bottomButtons: NdSolidPill(
        key: const ValueKey('ndSubmit'),
        text: 'Submit',
        enabled: _added.isNotEmpty,
        onPressed: () => Navigator.of(context).pop(List<String>.of(_added)),
      ),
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
