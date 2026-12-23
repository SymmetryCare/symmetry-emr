import 'package:flutter/material.dart' show DateUtils;
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/calender_map_data/calender_map_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/order_sbar_note.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';

/// Recert/DC Decisions lists a patient once their recert visit is due within
/// this many days (client call 22 Dec 2026, task 1.1.1). The dashboard
/// summary only returns the next 7 days (backend RECERT_WINDOW_DAYS); days
/// 8 to 14 come from the clinician's calendar, which is loaded 14 days ahead.
const int kRecertListDays = 14;

/// Days before the episode end its recert window opens, so the window is the
/// last 5 days of the episode (task 1.1.2; backend RECERT_WINDOW_LEAD_DAYS).
const int kRecertWindowLeadDays = 4;

/// The recert window: the last days of the episode, both ends included.
typedef RecertWindow = ({DateTime from, DateTime to});

/// The recert window from the server's dates, else the last 5 days of the
/// episode ending [episodeEnd]. Null when neither is known.
RecertWindow? recertWindowFor({
  DateTime? windowFrom,
  DateTime? windowTo,
  DateTime? episodeEnd,
}) {
  final to = windowTo ?? episodeEnd;
  final from =
      windowFrom ?? to?.subtract(const Duration(days: kRecertWindowLeadDays));
  if (from == null || to == null) return null;
  return (from: from, to: to);
}

/// The patient's visit that already covers the recert (task 1.1.4/1.1.5): not
/// missed, on a day inside [window], and of [discipline] when it is known (a
/// visit whose discipline is unknown counts too). Null when there is none:
/// the clinician is then asked to move a visit into the window or to order
/// more visits.
///
/// TODO(visit type rules): Jackie's visit type rules will say which
/// discipline does the recert visit; until then it is the recert visit's own.
ClinicianCalendarVisitData? visitInRecertWindow(
  Iterable<ClinicianCalendarVisitData> visits,
  RecertWindow window, {
  String? discipline,
}) {
  String norm(String? s) => (s ?? '').trim().toUpperCase();
  final wanted = norm(discipline);
  final first = DateUtils.dateOnly(window.from);
  final last = DateUtils.dateOnly(window.to);
  for (final visit in visits) {
    if (visit.isVisitMissed == true) continue;
    final start = ClinicTime.parse(visit.visiteDateTimeFrom);
    if (start == null) continue;
    final day = DateUtils.dateOnly(start);
    if (day.isBefore(first) || day.isAfter(last)) continue;
    final own = norm(visit.discipline);
    if (wanted.isNotEmpty && own.isNotEmpty && own != wanted) continue;
    return visit;
  }
  return null;
}

/// The S-BAR part of a Physician Order started from the recert prompt: asks
/// the physician for a visit in the recert window so the recertification can
/// be done (client call 22 Dec 2026). [discipline] is RN, PT, ... or empty;
/// [window] the window as shown ("02/01/2027 - 02/05/2027").
String recertVisitNote({
  required String patientName,
  required String discipline,
  required String window,
  String skilledNeed = '',
}) {
  final who = patientName.trim().isEmpty ? 'The patient' : patientName.trim();
  final need = skilledNeed.trim();
  final visit = discipline.trim().isEmpty ? 'visit' : '${discipline.trim()} visit';
  return [
    kRecertVisitNoteHeading,
    '$who is due for recertification'
        '${need.isEmpty ? '' : ' (skilled need: $need)'}. '
        'No $visit is scheduled in the recert window ($window), the last '
        '5 days of the episode.',
    'Requesting 1 additional $visit in the recert window so the '
        'recertification can be completed.',
  ].join('\n');
}

/// The Physician Order form in the clinician's Patient Forms menu, started
/// from the recert prompt to ask for more visits. Null when the menu has none.
int? physicianOrderFormIdIn(NewFormsMenu menu) {
  for (final column in menu.columns) {
    for (final entry in column) {
      final label = entry.label.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
      if (label.contains('physicianorder')) return entry.formId;
    }
  }
  return null;
}
