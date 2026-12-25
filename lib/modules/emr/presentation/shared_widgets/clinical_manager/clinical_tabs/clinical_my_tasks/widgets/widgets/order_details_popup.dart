import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/order_details_popup_manager.dart';

class OrderDetailsPopup extends StatefulWidget {
  final int supplyOrderId;
  const OrderDetailsPopup({super.key, required this.supplyOrderId});

  @override
  State<OrderDetailsPopup> createState() => _OrderDetailsPopupState();
}

class _OrderDetailsPopupState extends State<OrderDetailsPopup> {
  late Future<GetOrderSupplyDetailsId> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _detailsFuture =
        getOrderSupplyDetailsForPopup(context, widget.supplyOrderId);
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return "-";
    try {
      final d = DateTime.parse(iso).toLocal();
      final mm = d.month.toString().padLeft(2, '0');
      final dd = d.day.toString().padLeft(2, '0');
      return "${d.year}/$mm/$dd";
    } catch (_) {
      return iso;
    }
  }

  String _initials(String? name) {
    if (name == null || name.trim().isEmpty) return "?";
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final cleaned = hex.replaceAll('#', '');
    final value = int.tryParse(
        cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return value != null ? Color(value) : null;
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: AppSize.s600,
      height: AppSize.s350,
      title: "Order Details",
      body: [
        FutureBuilder<GetOrderSupplyDetailsId>(
          future: _detailsFuture,
          builder: (context, snapshot) {
            // Loading state
            if (snapshot.connectionState == ConnectionState.waiting) {
              return SizedBox(
                height: AppSize.s300,
                child: Center(
                  child: CircularProgressIndicator(
                    color: ColorManager.blueprime,
                  ),
                ),
              );
            }

            // Error state
            if (snapshot.hasError) {
              debugPrint("OrderDetailsPopup ERROR: ${snapshot.error}");
              debugPrint("OrderDetailsPopup STACK: ${snapshot.stackTrace}");
              return SizedBox(
                height: AppSize.s300,
                child: Center(
                  child: Text(
                    "Something went wrong. Please try again!",
                    style: AllNoDataAvailable.customTextStyle(context),
                  ),
                ),
              );
            }

            final data = snapshot.data;

            // Empty state
            if (data == null || data.supplyOrderId == null) {
              return SizedBox(
                height: AppSize.s300,
                child: Center(
                  child: Text(
                    "No order details found!",
                    style: AllNoDataAvailable.customTextStyle(context),
                  ),
                ),
              );
            }

            // Success state
            return _buildContent(data);
          },
        ),
      ],
    );
  }

  Widget _buildContent(GetOrderSupplyDetailsId data) {
    final patient = data.patient;
    final clinician = data.clinician;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Supply Order ID + Status
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: "Supply Order ID #",
                    style: TextStyle(
                      fontSize: FontSize.s14,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.grey,
                    ),
                  ),
                  TextSpan(
                    text: "${data.supplyOrderId}",
                    style: TextStyle(
                      fontSize: FontSize.s14,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.black,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppPadding.p12,
                vertical: AppPadding.p6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(AppSize.s20),
              ),
              child: Text(
                data.status ?? "-",
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF9A6B00),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: AppSizeConst.A20),

        // PEOPLE section
        Text(
          "PEOPLE",
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: ColorManager.grey,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: AppSize.s10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Patient container
              Expanded(
                child: _personCard(
                  photo: patient?.photo,
                  avatarColor: const Color(0xFFE0E0E0),
                  avatarLetter: _initials(patient?.name),
                  roleLabel: "PATIENT",
                  roleColor: const Color(0xFF29ABE2),
                  name: patient?.name ?? "-",
                  line1:
                  "Diagnosis: ${(patient?.diagnosis == null || patient?.diagnosis?.isEmpty == true) ? '-' : patient!.diagnosis}",
                  line2: "Patient ID: ${patient?.patientId ?? '-'}",
                ),
              ),
              SizedBox(width: AppSize.s16),
              // Clinician container
              Expanded(
                child: _personCard(
                  photo: clinician?.photo,
                  avatarColor: Color(0xFFE0E0E0),
                  avatarLetter: _initials(clinician?.name),
                  roleLabel: "CLINICIAN",
                  roleColor: const Color(0xFF29ABE2),
                  name: clinician?.name ?? "-",
                  chip: clinician?.role ?? "-",
                  chipColor: _parseColor(clinician?.colorCode),
                  line2: "Employee ID: ${clinician?.employeeId ?? '-'}",
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSizeConst.A20),

        // ORDER INFORMATION section
        Text(
          "ORDER INFORMATION",
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: ColorManager.grey,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: AppSize.s10),
        Row(
          children: [
            Expanded(
              child: _infoField("Order ID:", data.orderId ?? "-"),
            ),
            SizedBox(width: AppSize.s20,),
            Expanded(
              child: _infoField("Form Date:", _formatDate(data.formDate)),
            ),
          ],
        ),
        SizedBox(height: AppSize.s10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppPadding.p6,right: AppPadding.p6),
                    child: _fieldLabel("Task Type:"),
                  ),
                  SizedBox(width: AppSize.s6),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppPadding.p12,
                      vertical: AppPadding.p6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(AppSize.s6),
                    ),
                    child: Text(
                      data.taskType ?? "-",
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: ColorManager.blueprime,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: AppSize.s20,),
            Expanded(
              child: _infoField(
                "Order Status:",
                data.orderStatus ?? "-",
                valueColor: ColorManager.grey,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _personCard({
    String? photo,
    required Color avatarColor,
    required String avatarLetter,
    required String roleLabel,
    required Color roleColor,
    required String name,
    String? line1,
    String? line2,
    String? chip,
    Color? chipColor,
  }) {
    return Container(
      height: double.infinity,
      padding: EdgeInsets.symmetric(
          horizontal: AppPadding.p16, vertical: AppPadding.p12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        border: Border.all(color: const Color(0xFFE0E0E0)),
        borderRadius: BorderRadius.circular(AppSize.s10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: AppSize.s18,
            backgroundColor: avatarColor,
            backgroundImage: (photo != null && photo.isNotEmpty)
                ? NetworkImage(photo)
                : null,
            child: (photo == null || photo.isEmpty)
                ? Icon(Icons.person,
                size: AppSize.s36, color: Colors.grey.shade500)
                : null,
          ),
          SizedBox(width: AppSize.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roleLabel,
                  style: TextStyle(
                    fontSize: FontSize.s13,
                    fontWeight: FontWeight.w700,
                    color: roleColor,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: AppSize.s4),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.black,
                  ),
                ),
                if (chip != null) ...[
                  SizedBox(height: AppSize.s4),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppPadding.p10,
                      vertical: AppPadding.p2,
                    ),
                    decoration: BoxDecoration(
                      color: chipColor?.withOpacity(0.15) ?? const Color(0xFFC5E1A5),
                      borderRadius: BorderRadius.circular(AppSize.s20),
                    ),
                    child: Text(
                      chip,
                      style: TextStyle(
                        fontSize: FontSize.s11,
                        fontWeight: FontWeight.w600,
                        color: chipColor ?? const Color(0xFF33691E),
                      ),
                    ),
                  ),
                ],
                if (line1 != null) ...[
                  SizedBox(height: AppSize.s6),
                  Text(
                    line1,
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.grey,
                    ),
                  ),
                ],
                if (line2 != null) ...[
                  SizedBox(height: AppSize.s6),
                  Text(
                    line2,
                    style: TextStyle(
                      fontSize: FontSize.s11,
                      color: ColorManager.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoField(String label, String value, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        SizedBox(width: AppSize.s6),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
              color: valueColor ?? ColorManager.black,
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: FontSize.s12,
        fontWeight: FontWeight.w600,
        color: ColorManager.grey,
      ),
    );
  }
}