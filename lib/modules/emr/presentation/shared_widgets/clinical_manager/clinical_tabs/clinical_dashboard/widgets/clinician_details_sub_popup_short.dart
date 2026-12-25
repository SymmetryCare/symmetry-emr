import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_tasks_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_tasks_data.dart';

class ClinicianDetailsSubPopupShort extends StatefulWidget {
  final int patientId;
  const ClinicianDetailsSubPopupShort({super.key, required this.patientId});

  @override
  State<ClinicianDetailsSubPopupShort> createState() =>
      _ClinicianDetailsSubPopupShortState();
}

class _ClinicianDetailsSubPopupShortState
    extends State<ClinicianDetailsSubPopupShort> {
  PatientReferralData? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await getPatientReferralById(context, widget.patientId);
    setState(() {
      _data = result;
      _isLoading = false;
    });
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso);
      return '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return '-';
    }
  }

  String _age(String? dob) {
    if (dob == null || dob.isEmpty) return '-';
    try {
      final dt = DateTime.parse(dob);
      final age = DateTime.now().difference(dt).inDays ~/ 365;
      return age.toString();
    } catch (_) {
      return '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: AppSize.s500,
      height: AppSize.s280,
      title: "Patient Details",
      body: [
        if (_isLoading)
          const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_data == null)
          const SizedBox(
            height: 200,
            child: Center(child: Text('Failed to load patient details')),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar + Name centered ───────────────────────────────
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: AppSize.s32,
                      backgroundColor: const Color(0xFFE0E0E0),
                      backgroundImage: (_data!.ptImgUrl.isNotEmpty)
                          ? NetworkImage(_data!.ptImgUrl)
                          : null,
                      child: _data!.ptImgUrl.isEmpty
                          ? Icon(Icons.person,
                          size: AppSize.s36, color: Colors.grey.shade500)
                          : null,
                    ),
                    const SizedBox(height: AppSize.s8),
                    Text(
                      '${_data!.ptFirstName} ${_data!.ptLastName}',
                      style: TextStyle(
                        fontSize: FontSize.s14,
                        fontWeight: FontWeight.w700,
                        color: ColorManager.darkgrey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSize.s16),

              // ── Detail grid (2 equal columns) ────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ShortItem(
                          label: 'Gender:',
                          value: _data!.gender.genderName.isNotEmpty
                              ? _data!.gender.genderName
                              : '-',
                        ),
                        _ShortItem(
                          label: 'Age:',
                          value:
                          '${_formatDate(_data!.ptDateOfBirth)} (${_age(_data!.ptDateOfBirth)})',
                        ),
                        _ShortItem(
                          label: 'Location:',
                          value: _data!.ptAddress.isNotEmpty
                              ? _data!.ptAddress
                              : '-',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSize.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ShortItem(
                          label: 'Phone:',
                          value: _data!.ptContactNo.isNotEmpty
                              ? _data!.ptContactNo
                              : '-',
                        ),
                        _ShortItem(
                          label: 'MRN:',
                          value: _data!.ptMRN != 0
                              ? _data!.ptMRN.toString()
                              : '-',
                        ),
                        _ShortItem(
                          label: 'Zip Code:',
                          value: _data!.ptZipCode.isNotEmpty
                              ? _data!.ptZipCode
                              : '-',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

class _ShortItem extends StatelessWidget {
  final String label;
  final String value;

  const _ShortItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppPadding.p8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s11,
                fontWeight: FontWeight.w600,
                color: ColorManager.darkgrey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: FontSize.s11,
                color: ColorManager.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}