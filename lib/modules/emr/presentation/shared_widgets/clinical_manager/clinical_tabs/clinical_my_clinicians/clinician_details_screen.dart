import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/widgets/tabs/clinician_missed_visits_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/widgets/tabs/clinician_productivity_visits_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/widgets/tabs/clinician_scorecard_screen.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_clinicians/widgets/tabs/clinician_setting_screen.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_tasks_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_tasks_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';

class ClinicianDetailsScreen extends StatefulWidget {
  const ClinicianDetailsScreen({super.key});

  @override
  State<ClinicianDetailsScreen> createState() => _ClinicianDetailsScreenState();
}

class _ClinicianDetailsScreenState extends State<ClinicianDetailsScreen> {
  int _tab = 0;
  EmployeeByIdData? _data;
  bool _isLoading = true;

  static const List<String> _labels = [
    'Productivity Visits',
    'Missed Visits',
    'Clinician Settings',
    'Clinician Scorecard',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final clinician = context.read<ClinicalCoordinatorProvider>().selectedClinician;
    if (clinician == null) {
      setState(() => _isLoading = false);
      return;
    }
    final result = await getEmployeeById(context, clinician.employeeId);
    if (mounted) {
      setState(() {
        _data = result;
        _isLoading = false;
      });
    }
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

  String _hireDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      final dt = DateTime.parse(iso);
      final diff = DateTime.now().difference(dt);
      final years = diff.inDays ~/ 365;
      final months = (diff.inDays % 365) ~/ 30;
      final formatted = '${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}/${dt.year}';
      return '$formatted (${years.toString().padLeft(2, '0')} Y ${months.toString().padLeft(2, '0')} M)';
    } catch (_) {
      return '-';
    }
  }

  Color _hexToColor(String hex) {
    try {
      final cleaned = hex.replaceAll('#', '');
      return Color(int.parse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16));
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
    final clinician = context.read<ClinicalCoordinatorProvider>().selectedClinician;
    final abbreviation = clinician?.employeeType?.abbreviation ?? '';
    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Back header ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 12, 20, 12),
              child: InkWell(
                onTap: () => context
                    .read<ClinicalCoordinatorProvider>()
                    .closeClinicianDetails(),
                borderRadius: BorderRadius.circular(AppSize.s6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back,
                        size: AppSize.s16, color: ColorManager.mediumgrey),
                    const SizedBox(width: AppSize.s6),
                    Text(
                      'Clinician Details',
                      style: TextStyle(
                        fontSize: FontSize.s13,
                        fontWeight: FontWeight.w600,
                        color: ColorManager.mediumgrey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: MediaQuery.of(context).size.height - 60,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppPadding.p40),
                  child: Text(
                    'Dependency on forms builder which is under development!',
                    textAlign: TextAlign.center,
                    style: AllNoDataAvailable.customTextStyle(context),
                  ),
                ),
              ),
            )
            // ── Profile block ────────────────────────────────────────
            // Padding(
            //   padding: const EdgeInsets.fromLTRB(
            //       AppPadding.p100, AppPadding.p0, AppPadding.p100, AppPadding.p20),
            //   child: _isLoading
            //       ? const Center(child: CircularProgressIndicator())
            //       : Column(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [
            //
            //       // ── Avatar row ───────────────────────────────────
            //       Row(
            //         crossAxisAlignment: CrossAxisAlignment.center,
            //         children: [
            //           // Circular avatar + abbreviation badge
            //           Stack(
            //             clipBehavior: Clip.none,
            //             children: [
            //               CircleAvatar(
            //                 radius: 36,
            //                 backgroundColor: Colors.grey.shade300,
            //                 backgroundImage: (_data != null && _data!.imgurl.isNotEmpty)
            //                     ? NetworkImage(_data!.imgurl) as ImageProvider
            //                     : const AssetImage('images/clinician_avatar.png'),
            //                 child: (_data == null || _data!.imgurl.isEmpty)
            //                     ? Icon(Icons.person, size: 36, color: Colors.grey.shade500)
            //                     : null,
            //               ),
            //               Positioned(
            //                 bottom: 0,
            //                 right: 0,
            //                 child: Container(
            //                   padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            //                   decoration: BoxDecoration(
            //                     color: _data != null && _data!.color.isNotEmpty
            //                         ? _hexToColor(_data!.color)
            //                         : ColorManager.red,
            //                     borderRadius: BorderRadius.circular(AppSize.s4),
            //                     border: Border.all(color: Colors.white, width: 1),
            //                   ),
            //                   child: Text(
            //                     abbreviation.isNotEmpty ? abbreviation : '-',
            //                     style: const TextStyle(
            //                       fontSize: FontSize.s9,
            //                       fontWeight: FontWeight.w700,
            //                       color: Colors.white,
            //                     ),
            //                   ),
            //                 ),
            //                 // child: Container(
            //                 //   width: 32,
            //                 //   height: 32,
            //                 //   decoration: BoxDecoration(
            //                 //     color: ColorManager.red,
            //                 //     shape: BoxShape.rectangle,
            //                 //     // border: Border.all(
            //                 //     //     color: Colors.white, width: 1.5),
            //                 //   ),
            //                 //   alignment: Alignment.center,
            //                 //   child: const Text(
            //                 //     'PT',
            //                 //     style: TextStyle(
            //                 //       fontSize: 7,
            //                 //       fontWeight: FontWeight.w800,
            //                 //       color: Colors.white,
            //                 //     ),
            //                 //   ),
            //                 // ),
            //               ),
            //             ],
            //           ),
            //
            //           const SizedBox(width: 14),
            //
            //           // Name + Employment + Zone
            //           Expanded(
            //             child: Column(
            //               crossAxisAlignment: CrossAxisAlignment.start,
            //               children: [
            //                 Text(
            //                   _fullName,
            //                   style: TextStyle(
            //                     fontSize: FontSize.s15,
            //                     fontWeight: FontWeight.w700,
            //                     color: ColorManager.darkgrey,
            //                   ),
            //                 ),
            //                 const SizedBox(height: 6),
            //                 _InlineDetail(
            //                     label: 'Employment Type',
            //                     value: _data?.employment.isNotEmpty == true ? _data!.employment : '-'),
            //                 const SizedBox(height: 4),
            //                 _InlineDetail(
            //                     label: 'Zone',
            //                     value: _data?.address.isNotEmpty == true ? _data!.address : '-'),
            //               ],
            //             ),
            //           ),
            //           const Spacer(),
            //
            //           // Contact / chat icon — vertically centered, slightly right
            //           SvgPicture.asset(
            //             'images/sm/contact_sv.svg',
            //             height: 34,
            //             width: 34,
            //           ),
            //           const Spacer(),
            //           const Spacer(),
            //         ],
            //       ),
            //
            //       const SizedBox(height: 18),
            //
            //       // ── Detail grid — 3 columns, label inline with value ─
            //       Row(
            //         crossAxisAlignment: CrossAxisAlignment.start,
            //         children: [
            //
            //           // Column 1
            //           Expanded(
            //             child: Column(
            //               crossAxisAlignment: CrossAxisAlignment.start,
            //               children: [
            //                 _DetailItem(
            //                     label: 'Gender:',
            //                     value: _data?.gender.isNotEmpty == true ? _data!.gender : '-'),
            //                 _DetailItem(
            //                     label: 'Phone Number:',
            //                     value: _data?.primaryPhoneNbr.isNotEmpty == true ? _data!.primaryPhoneNbr : '-'),
            //                 _DetailItem(
            //                   label: 'Personal Email:',
            //                   value: _data?.personalEmail.isNotEmpty == true ? _data!.personalEmail : '-',
            //                   valueColor: ColorManager.blueprime,
            //                   isUnderline: true,
            //                 ),
            //                 _DetailItem(
            //                     label: 'Service:',
            //                     value: _data?.service.isNotEmpty == true ? _data!.service : '-'),
            //               ],
            //             ),
            //           ),
            //
            //           // Column 2
            //           Expanded(
            //             child: Column(
            //               crossAxisAlignment: CrossAxisAlignment.start,
            //               children: [
            //                 _DetailItem(
            //                     label: 'Performance Evaluation Date:',
            //                     value: _formatDate(_data?.dateofHire)),
            //                 const _DetailItem(
            //                     label: 'Language:',
            //                     value: '-'),
            //                 _DetailItem(
            //                     label: 'Clinical Skills:',
            //                     value: _data?.expertise.isNotEmpty == true ? _data!.expertise : '-'),
            //               ],
            //             ),
            //           ),
            //
            //           // Column 3
            //           const Expanded(
            //             child: Column(
            //               crossAxisAlignment: CrossAxisAlignment.start,
            //               children: [
            //                 _ComplianceRow(
            //                     label: 'Compliance:', isComplete: true),
            //                 SizedBox(height: 8),
            //                 _ComplianceRow(
            //                     label: 'Administrative:', isComplete: true),
            //                 SizedBox(height: 8),
            //                 _DetailItem(
            //                   label: 'Approved PTO:',
            //                   value: '12/15/25-12/29/25',
            //                 ),
            //               ],
            //             ),
            //           ),
            //         ],
            //       ),
            //
            //       const SizedBox(height: 30),
            //       const Divider(),
            //       const SizedBox(height: 10),
            //
            //       Row(
            //         mainAxisAlignment: MainAxisAlignment.center,
            //         children: List.generate(_labels.length, (i) {
            //           final active = _tab == i;
            //           final tp = TextPainter(
            //             text: TextSpan(
            //               text: _labels[i],
            //               style: const TextStyle(
            //                 fontSize: 13,
            //                 fontWeight: FontWeight.w600,
            //               ),
            //             ),
            //             textDirection: TextDirection.ltr,
            //           )..layout();
            //
            //           return InkWell(
            //             splashColor: Colors.transparent,
            //             hoverColor: Colors.transparent,
            //             focusColor: Colors.transparent,
            //             highlightColor: Colors.transparent,
            //             onTap: () => setState(() => _tab = i),
            //             child: Padding(
            //               padding: const EdgeInsets.symmetric(
            //                   horizontal: 22),
            //               child: Column(
            //                 mainAxisSize: MainAxisSize.min,
            //                 children: [
            //                   Text(
            //                     _labels[i],
            //                     style: TextStyle(
            //                       fontSize: FontSize.s13,
            //                       fontWeight: active
            //                           ? FontWeight.w600
            //                           : FontWeight.w400,
            //                       color: active
            //                           ? ColorManager.blueprime
            //                           : ColorManager.grey,
            //                     ),
            //                   ),
            //                   const SizedBox(height: 7),
            //                   Container(
            //                     height: 2,
            //                     width: tp.width,
            //                     color: active
            //                         ? ColorManager.blueprime
            //                         : Colors.transparent,
            //                   ),
            //                 ],
            //               ),
            //             ),
            //           );
            //         }),
            //       ),
            //     ],
            //   ),
            // ),
            //
            // const SizedBox(height: 8),
            //
            // // ── Tab content ──────────────────────────────────────────
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 20),
            //   child: IndexedStack(
            //     index: _tab,
            //     children: const [
            //       ClinicianProductivityVisitsScreen(),
            //       ClinicianMissedVisitsScreen(),
            //       ClinicianSettingScreen(),
            //       ClinicianScorecardScreen(),
            //     ],
            //   ),
            // ),

          ],
        ),
        ),
      ),
    );
  }
}

// ── Inline: "Label  Value" on one line ───────────────────────────────────────
// ── Inline label + value — fixed two-column layout ───────────────────────────
class _InlineDetail extends StatelessWidget {
  final String label;
  final String value;
  const _InlineDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s12,
                color: ColorManager.grey,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: FontSize.s12,
                fontWeight: FontWeight.w700,
                color: ColorManager.darkgrey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Grid detail: label on top, value below with gap ──────────────────────────
class _DetailItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isUnderline;

  const _DetailItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.isUnderline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label column — fixed width
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s11,
                fontWeight: FontWeight.w600,
                color: ColorManager.darkgrey,
              ),
            ),
          ),
          // Fixed gap between label and value
          const SizedBox(width: 12),
          // Value column — takes remaining space
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: FontSize.s11,
                color: valueColor ?? ColorManager.grey,
                decoration: isUnderline
                    ? TextDecoration.underline
                    : TextDecoration.none,
                decorationColor: valueColor ?? ColorManager.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Compliance row — same two-column layout as _DetailItem ───────────────────
class _ComplianceRow extends StatelessWidget {
  final String label;
  final bool isComplete;
  const _ComplianceRow({required this.label, required this.isComplete});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label column — fixed width
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: TextStyle(
                fontSize: FontSize.s11,
                fontWeight: FontWeight.w600,
                color: ColorManager.blueprime,
                decoration: TextDecoration.underline,
                decorationColor: ColorManager.blueprime,
              ),
            ),
          ),
          // Fixed gap
          const SizedBox(width: 12),
          // Value column — tick image
          if (isComplete)
            Container(
              height: 15,
              width: 15,
              child: Image.asset(
                'images/sm/tick.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.error, size: 12, color: Colors.red);
                },
              ),
            ),
        ],
      ),
    );
  }
}


////

////