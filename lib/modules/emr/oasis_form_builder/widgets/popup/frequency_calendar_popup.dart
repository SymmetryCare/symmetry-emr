import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/calender_map_tab_manager/calender_map_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/emr_miss_visit_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/data/patient_form_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/patient_calendar_popup.dart';

import 'frequency_calendar_rules.dart';
import 'lupa_load.dart';

/// The patient form a form screen shows, for options that need its patient
/// (a Physician Order's "Edit Frequencies" opens the patient's calendar).
class FormPatientScope extends InheritedWidget {
  const FormPatientScope({
    super.key,
    required this.patientFormId,
    this.formId,
    this.commentsOpen = false,
    required super.child,
  });

  final int patientFormId;
  final int? formId;
  final bool commentsOpen;

  static bool constrainControlsForComments(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormPatientScope>()
              ?.commentsOpen == true &&
          usesAnchoredMenus(context);

  static int? formIdOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormPatientScope>()?.formId;

  static bool usesAnchoredMenus(BuildContext context) => const {
        5, // OASIS Transfer/Death
        14, 15, 16, 17, // OASIS Discharge (Non-Visit)
        18, 19, 20, 21, 22, // Discipline Discharge Summary (Non-Visit)
        23, // Aide Care Plan
        35, // Care Coordination Note
        66, // Infection Control Report
        68, // Patient Incident Report
        70, // Physician DME Request
        73, // Physician Order
        76, // Supervisory Visit
      }.contains(formIdOf(context));

  /// The patient form around [context], or null outside a saved form.
  static int? of(BuildContext context) {
    final id = context
        .dependOnInheritedWidgetOfExactType<FormPatientScope>()
        ?.patientFormId;
    return id != null && id > 0 ? id : null;
  }

  @override
  bool updateShouldNotify(FormPatientScope oldWidget) =>
      oldWidget.patientFormId != patientFormId ||
      oldWidget.formId != formId ||
      oldWidget.commentsOpen != commentsOpen;
}

/// "Edit Frequencies": the patient's calendar (all clinicians' visits), with
/// the newly scheduled visit in [detail] ("Visit scheduled for 12/22/2026")
/// highlighted. Visits can be moved there. Returns false when the patient
/// can't be found.
Future<bool> openFrequencyCalendar(BuildContext context,
    {required int patientFormId, String detail = ''}) async {
  PatientByPtIdFormModel? form;
  try {
    // Returns null (not a model) when the form can't be loaded.
    form = await getPatientFormByPatientID(context,
        patientFormId: patientFormId);
  } catch (_) {}
  final patientId = form?.patientId ?? 0;
  if (form == null || patientId <= 0 || !context.mounted) return false;
  final p = form.referralData;
  await showEmrCardDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (_) => PatientCalendarPopup(
      patientId: patientId,
      patientName: '${p.patientFirstname} ${p.patientLastname}'.trim(),
      imgUrl: p.patientImageUrl,
      // Opens on the new visit's day; no due / closest-visit tiles (7.3.6).
      dueDate: scheduledDateIn(detail) ?? ClinicTime.today(),
      showDueTiles: false,
      loadLupa: (context) => loadPatientLupa(context, patientId),
      loadVisits: (context, from, to) => getPatientCalendarVisits(
        context: context,
        patientId: patientId,
        dateFrom: ClinicTime.ymd(from),
        dateTo: ClinicTime.ymd(to),
      ),
      moveVisit: (context, visit, start, end, reasonId) async {
        final result = await moveVisit(
          context,
          visit.visitId!,
          from: ClinicTime.toWire(start),
          to: ClinicTime.toWire(end),
          reasonId: reasonId,
        );
        return result.success ? null : result.message;
      },
      assignToMe: (context, visit) async {
        final result = await assignVisitToMe(context, visit.visitId!);
        return result.success ? null : result.message;
      },
      loadReasons: (context) async => [
        for (final r in await getRescheduleReasonList(context))
          (id: r.rescheduleReasonId, label: r.reason),
      ],
    ),
  );
  return true;
}
