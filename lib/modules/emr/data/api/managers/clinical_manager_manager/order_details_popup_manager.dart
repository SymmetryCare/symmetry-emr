


import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/services/api/api.dart';

class GetOrderSupplyDetailsId {
  final int? supplyOrderId;
  final String? orderId;
  final String? formDate;
  final String? status;
  final String? orderStatus;
  final String? deliveryStatus;
  final int? patientFormId;
  final int? chartId;
  final int? assignedCmEmployeeId;
  final int? assignedDmeEmployeeId;
  final String? primaryInsurance;
  final String? secondaryInsurance;
  final String? taskType;
  final OrderSupplyPatient? patient;
  final OrderSupplyClinician? clinician;

  GetOrderSupplyDetailsId({
    this.supplyOrderId,
    this.orderId,
    this.formDate,
    this.status,
    this.orderStatus,
    this.deliveryStatus,
    this.patientFormId,
    this.chartId,
    this.assignedCmEmployeeId,
    this.assignedDmeEmployeeId,
    this.primaryInsurance,
    this.secondaryInsurance,
    this.taskType,
    this.patient,
    this.clinician,
  });
}

class OrderSupplyPatient {
  final int? patientId;
  final String? name;
  final String? photo;
  final String? diagnosis;

  OrderSupplyPatient({
    this.patientId,
    this.name,
    this.photo,
    this.diagnosis,
  });
}

class OrderSupplyClinician {
  final int? employeeId;
  final String? name;
  final String? photo;
  final String? role;
  final String? colorCode;

  OrderSupplyClinician({
    this.employeeId,
    this.name,
    this.photo,
    this.role,
    this.colorCode,
  });
}

class OrderDetailsPopupManager {
  ///supply-orders/{supplyOrderId}/details
  static String orderSupplyDetails(
      {required int supplyOrderId}) {
    return "/supply-orders/$supplyOrderId/details";
  }
}




Future<GetOrderSupplyDetailsId> getOrderSupplyDetailsForPopup(
    BuildContext context, int supplyOrderId) async {
  try {
    final response = await Api(context).get(
        path: OrderDetailsPopupManager.orderSupplyDetails(
            supplyOrderId: supplyOrderId));
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      final result = GetOrderSupplyDetailsId(
        supplyOrderId: data['supplyOrderId'],
        orderId: data['orderId'],
        formDate: data['formDate'],
        status: data['status'],
        orderStatus: data['orderStatus'],
        deliveryStatus: data['deliveryStatus'],
        patientFormId: data['patient_form_id'],
        chartId: data['chartId'],
        assignedCmEmployeeId: data['assignedCmEmployeeId'],
        assignedDmeEmployeeId: data['assignedDmeEmployeeId'],
        primaryInsurance: data['primaryInsurance'],
        secondaryInsurance: data['secondaryInsurance'],
        taskType: data['taskType'],
        patient: data['patient'] != null
            ? OrderSupplyPatient(
                patientId: data['patient']['patientId'],
                name: data['patient']['name'],
                photo: data['patient']['photo'],
                diagnosis: data['patient']['diagnosis'],
              )
            : null,
        clinician: data['clinician'] != null
            ? OrderSupplyClinician(
                employeeId: data['clinician']['employeeId'],
                name: data['clinician']['name'],
                photo: data['clinician']['photo'],
                role: data['clinician']['role'],
                colorCode: data['clinician']['colorCode'],
              )
            : null,
      );
      print("Order Supply Details Response:::::$result");
      return result;
    } else {
      throw Exception('API Error: ${response.statusCode}');
    }
  } catch (e) {
    print("Error $e");
    rethrow;
  }
}