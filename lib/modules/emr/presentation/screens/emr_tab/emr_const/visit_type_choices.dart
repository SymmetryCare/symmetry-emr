import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visist_type_data.dart';

/// Orders and reports kept in the visit type list (Physician Order, Physician DME Request,
/// DME Request, Incident Report). They are forms, not visits.
final RegExp _orderType = RegExp(
  r'physician\s+(dme\s+)?(order|request)|\bdme\s+request\b|incident\s+report',
  caseSensitive: false,
);

/// Notes that are not a visit (Care Coordination Note, "... (Non-Visit)", Care Plan).
final RegExp _nonVisitType = RegExp(
  r'non-visit|care coordination|care plan',
  caseSensitive: false,
);

bool isOrderVisitType(String name) => _orderType.hasMatch(name);
bool isNonVisitVisitType(String name) => _nonVisitType.hasMatch(name);

/// The visit types a visit can be changed to: real visits only (no orders, no
/// non-visit notes), and only those the visit's discipline does (its eligible
/// clinicians). A type with no eligible clinicians set is open to all.
/// The backend refuses the same changes, so this list only spares a failed Submit.
List<VisitListData> changeableVisitTypes(
  List<VisitListData> all, {
  required int employeeTypeId,
}) {
  return all.where((t) {
    if (isOrderVisitType(t.typeOfVisit) || isNonVisitVisitType(t.typeOfVisit)) {
      return false;
    }
    if (employeeTypeId <= 0 || t.eligibleClinician.isEmpty) return true;
    return t.eligibleClinician.any((e) => e.employeeTypeId == employeeTypeId);
  }).toList();
}
