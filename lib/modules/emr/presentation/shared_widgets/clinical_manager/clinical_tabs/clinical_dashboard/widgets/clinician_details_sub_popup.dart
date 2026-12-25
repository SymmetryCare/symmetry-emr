import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_tasks_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_tasks_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/textfield_dropdown_constant/chatbotContainer.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';

class ClinicianDetailsSubPopup extends StatefulWidget {
  final int clinicianId;
  final String abbreviation;
  const ClinicianDetailsSubPopup({super.key, required this.clinicianId, required this.abbreviation});

  @override
  State<ClinicianDetailsSubPopup> createState() =>
      _ClinicianDetailsSubPopupState();
}

class _ClinicianDetailsSubPopupState extends State<ClinicianDetailsSubPopup> {
  EmployeeByIdData? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await getEmployeeById(context, widget.clinicianId);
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

  String _hireDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso);
      final diff = DateTime.now().difference(dt);
      final years = diff.inDays ~/ 365;
      final months = (diff.inDays % 365) ~/ 30;
      final formatted =
          '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}/${dt.year}';
      return '$formatted (${years.toString().padLeft(2, '0')} Y ${months.toString().padLeft(2, '0')} M)';
    } catch (_) {
      return '-';
    }
  }

  Color _hexToColor(String hex) {
    try {
      final cleaned = hex.replaceAll('#', '');
      final value = int.parse(
        cleaned.length == 6 ? 'FF$cleaned' : cleaned,
        radix: 16,
      );
      return Color(value);
    } catch (_) {
      return const Color(0xFFC5E1A5);
    }
  }

  String get _fullName {
    if (_data == null) return '--';
    return '${_data!.firstName} ${_data!.lastName}'.trim().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplateNoButtons(
      width: AppSize.s700,
      height: AppSize.s400,
      title: "Clinician Details",
      body: [
        if (_isLoading)
          const SizedBox(
            height: 300,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_data == null)
          const SizedBox(
            height: 300,
            child: Center(child: Text('Failed to load clinician details')),
          )
        else
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top section ─────────────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Avatar + initials badge
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0E0E0),
                            shape: BoxShape.circle,
                          ),
                          child: _data!.imgurl.isNotEmpty
                              ? ClipOval(
                            child: Image.network(
                              _data!.imgurl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                  Icons.person,
                                  size: AppSize.s40,
                                  color: Colors.grey.shade500),
                            ),
                          )
                              : Icon(Icons.person,
                              size: AppSize.s40,
                              color: Colors.grey.shade500),
                        ),
                        Positioned(
                          bottom: -4,
                          right: -4,
                          child: Container(
                            width: AppSize.s22,
                            height: AppSize.s22,
                            decoration: BoxDecoration(
                              color: _hexToColor(_data!.color),
                              shape: BoxShape.rectangle,
                              border:
                              Border.all(color: Colors.white, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              widget.abbreviation.isNotEmpty ? widget.abbreviation : '-',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(width: AppSize.s80),

                    // Name + Employment + Location
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fullName,
                            style: TextStyle(
                              fontSize: FontSize.s14,
                              fontWeight: FontWeight.w700,
                              color: ColorManager.darkgrey,
                            ),
                          ),
                          const SizedBox(height: AppSize.s10),
                          Row(
                            children: [
                              Text(
                                'Employment Type',
                                style: TextStyle(
                                  fontSize: FontSize.s11,
                                  color: ColorManager.grey,
                                ),
                              ),
                              const SizedBox(width: AppSize.s14),
                              Text(
                                _data!.employment.isNotEmpty
                                    ? _data!.employment
                                    : '-',
                                style: TextStyle(
                                  fontSize: FontSize.s11,
                                  fontWeight: FontWeight.w600,
                                  color: ColorManager.darkgrey,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSize.s10),
                          Text(
                            _data!.address.isNotEmpty ? _data!.address : '-',
                            style: TextStyle(
                              fontSize: FontSize.s11,
                              color: ColorManager.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Expanded(child: SizedBox()),

                    // ── Chat icon ────────────────────────────────────────
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: InkWell(
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        onTap: () {
                          Navigator.pop(context);
                          showDialog(
                            context: context,
                            barrierColor: Colors.black.withOpacity(0.3),
                            builder: (BuildContext context) {
                              return Align(
                                alignment: Alignment.center,
                                child: Material(
                                  color: Colors.transparent,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF7F8FA),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                          Colors.black.withOpacity(0.15),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    height: 500,
                                    width: 550,
                                    child: ChatBotContainer(
                                      onClose: () =>
                                          Navigator.of(context).pop(),
                                      receiverEmpId: _data!.employeeId!,
                                      receiverName: _fullName,
                                      receiverImageUrl:
                                      _data!.imgurl.isNotEmpty
                                          ? _data!.imgurl
                                          : '',
                                      receiverAbbreviation:  widget.abbreviation.isNotEmpty ? widget.abbreviation : '-',
                                      receiverColor: _data!.color.isNotEmpty
                                          ? _data!.color
                                          : '#FFA500',
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        child: SvgPicture.asset('images/sm/contact_sv.svg'),
                      ),
                    ),

                    const SizedBox(width: AppSize.s100),
                  ],
                ),

                const SizedBox(height: AppSize.s16),

                // ── Detail grid ──────────────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetailItem(
                            label: 'Age:',
                            value:
                            '${_formatDate(_data!.dateOfBirth)} (${_age(_data!.dateOfBirth)})',
                          ),
                          DetailItem(
                            label: 'Gender:',
                            value: _data!.gender.isNotEmpty
                                ? _data!.gender
                                : '-',
                          ),
                          DetailItem(
                            label: 'Social Security No.:',
                            value: _data!.ssnNbr.isNotEmpty
                                ? _data!.ssnNbr
                                : '-',
                          ),
                          DetailItem(
                            label: 'Phone Number:',
                            value: _data!.primaryPhoneNbr.isNotEmpty
                                ? _data!.primaryPhoneNbr
                                : '-',
                          ),
                          DetailItem(
                            label: 'Personal Email:',
                            value: _data!.personalEmail.isNotEmpty
                                ? _data!.personalEmail
                                : '-',
                            valueColor: ColorManager.blueprime,
                            isUnderline: true,
                          ),
                          DetailItem(
                            label: 'Service:',
                            value: _data!.service.isNotEmpty
                                ? _data!.service
                                : '-',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: AppSize.s30),

                    // Right column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetailItem(
                            label: 'Speciality:',
                            value: _data!.expertise.isNotEmpty
                                ? _data!.expertise
                                : '-',
                          ),
                          DetailItem(
                            label: 'Service:',
                            value: _data!.service.isNotEmpty
                                ? _data!.service
                                : '-',
                          ),
                          DetailItem(
                            label: 'Reporting Office:',
                            value: _data!.regOfficId.isNotEmpty
                                ? _data!.regOfficId
                                : '-',
                          ),
                          DetailItem(
                            label: 'Summary:',
                            value: _data!.summary.isNotEmpty
                                ? _data!.summary
                                : '-',
                          ),
                          DetailItem(
                            label: 'Hire Date:',
                            value: _hireDate(_data!.dateofHire),
                          ),
                          DetailItem(
                            label: 'Rating:',
                            value: _data!.rating.isNotEmpty
                                ? _data!.rating
                                : '-',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}