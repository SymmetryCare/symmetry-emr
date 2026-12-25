






import 'package:flutter/material.dart';
import 'package:symmetry_emr/data/api_data/api_data.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/skill_filter_data.dart';
import 'package:symmetry_emr/app/services/api/api.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/hr_module_manager/profile_mnager.dart';




class EmployeeTypeRepository {
  // ── Base path segments ─────────────────────────────────────────────────────
  static String _employeeTypes = '/employee-types';
  static String _department    = '/Department';

  // ── Dynamic paths ──────────────────────────────────────────────────────────
  static String byDepartment({required int departmentId}) {
    return '$_employeeTypes$_department/$departmentId';
  }
}


// ── GET employee types for the current employee's department ────────────────
// Internally resolves employeeId → profile → departmentId → employee types.
// Skill box only needs `abbreviation`, but full record is returned so callers
// can still access employeeTypeId / employeeType if needed later.
Future<List<EmployeeTypeSkillData>> getEmployeeTypesForCurrentDepartment(
    BuildContext context,
    ) async {
  List<EmployeeTypeSkillData> itemsList = [];
  try {
    final employeeId = await TokenManager.getEmployeeId();
    final profile     = await getSearchByEmployeeIdProfileByText(context, employeeId);
    final departmentId = profile.departmentId;

    final response = await Api(context).get(
      path: EmployeeTypeRepository.byDepartment(departmentId: departmentId),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      for (var item in response.data) {
        itemsList.add(
          EmployeeTypeSkillData(
            employeeTypeId:     item['employeeTypeId'],
            employeeType:       item['employeeType']   ?? '',
            color:              item['color'],
            abbreviation:       item['abbreviation']    ?? '',
            departmentId:       item['DepartmentId']    ?? departmentId,
            childEmpTypeId:     List<int>.from(item['childEmpTypeId'] ?? []),
            masterEmpTypeId:    item['masterEmpTypeId'],
            roleId:             item['roleId'],
            templateIdParttime: item['templateId_parttime'],
            templateIdPerdiem:  item['templateId_perdiem'],
            templateIdSalaried: item['templateId_salaried'],
            roleName:           item['roleName'],
            masterEmpTypeName:  item['masterEmpTypeName'],
            childEmpTypeNames:  List<String?>.from(item['childEmpTypeNames'] ?? []),
          ),
        );
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return itemsList;
  } catch (e) {
    print("Error $e");
    return itemsList;
  }
}

// ── GET employee types for an explicit departmentId (if ever needed directly) ─
Future<List<EmployeeTypeSkillData>> getEmployeeTypesByDepartment(
    BuildContext context,
    int departmentId,
    ) async {
  List<EmployeeTypeSkillData> itemsList = [];
  try {
    final response = await Api(context).get(
      path: EmployeeTypeRepository.byDepartment(departmentId: departmentId),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      for (var item in response.data) {
        itemsList.add(
          EmployeeTypeSkillData(
            employeeTypeId:     item['employeeTypeId'],
            employeeType:       item['employeeType']   ?? '',
            color:              item['color'],
            abbreviation:       item['abbreviation']    ?? '',
            departmentId:       item['DepartmentId']    ?? departmentId,
            childEmpTypeId:     List<int>.from(item['childEmpTypeId'] ?? []),
            masterEmpTypeId:    item['masterEmpTypeId'],
            roleId:             item['roleId'],
            templateIdParttime: item['templateId_parttime'],
            templateIdPerdiem:  item['templateId_perdiem'],
            templateIdSalaried: item['templateId_salaried'],
            roleName:           item['roleName'],
            masterEmpTypeName:  item['masterEmpTypeName'],
            childEmpTypeNames:  List<String?>.from(item['childEmpTypeNames'] ?? []),
          ),
        );
      }
    } else {
      print('Api Error');
    }
    print("Response:::::${response}");
    return itemsList;
  } catch (e) {
    print("Error $e");
    return itemsList;
  }
}