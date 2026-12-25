import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_dashboard/widgets/clinician_details_sub_popup_short.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/widgets/constants/dropdown_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_provider/clinical_provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/constant_widgets/dashboard_const.dart';

class OutstandingDocumentationDetailsScreen extends StatelessWidget {
  const OutstandingDocumentationDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.read<OutstandingDocSearchProvider>();
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppPadding.p50, AppPadding.p12, AppPadding.p16, AppPadding.p20),
            child: Row(
              children: [
                InkWell(
                  onTap: () =>
                      context.read<ClinicalCoordinatorProvider>().closeOutstandingDoc(),
                  borderRadius: BorderRadius.circular(AppSize.s6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back,
                          size: AppSize.s16, color: ColorManager.mediumgrey),
                      const SizedBox(width: AppSize.s16),
                      Text(
                        'Outstanding Documentation',
                        style: TextStyle(
                          fontSize: FontSize.s14,
                          fontWeight: FontWeight.w700,
                          color: ColorManager.mediumgrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Body ──
          Row(
            children: [
              const Expanded(flex: 2, child: SizedBox()),
              Expanded(
                flex: 8,
                child: Column(
                  children: [
                    // ── Toolbar ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CustomSearchFieldSM(
                              searchController: searchProvider.searchController,
                              width: 300,
                              onPressed: () {},
                            ),
                            const SizedBox(width: AppSize.s20),
                            IconButton(
                              hoverColor:     Colors.transparent,
                              splashColor:    Colors.transparent,
                              highlightColor: Colors.transparent,
                              onPressed: () {},
                              icon: Image.asset(
                                'images/sm/sm_refferal/filter_icon.png',
                                height: AppSize.s18,
                                width:  AppSize.s16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          width: AppSize.s150,
                          child: CustomDropdown(
                            items: ['Pending', 'Needs correction', 'Need Signature'],
                            initialValue: 'sort by',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSize.s10),

                    // ── Table header ──
                    Container(
                      height: AppSize.s33,
                      decoration: BoxDecoration(
                        color:        ColorManager.SMFBlue,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      padding: const EdgeInsets.only(
                          left: AppPadding.p60, right: AppPadding.p30),
                      child: Row(
                        children: [
                          Expanded(flex: 2, child: Text('Patient Name',  style: EMRListViewHead.customTextStyle(context))),
                          Expanded(flex: 2, child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text('Clinician Name', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context)),
                          )),
                          Expanded(flex: 3, child: Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: Text('Form Date', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context)),
                          )),
                          Expanded(flex: 2, child: Padding(
                            padding: const EdgeInsets.only(left: 25),
                            child: Text('Form Type', style: EMRListViewHead.customTextStyle(context)),
                          )),
                          Expanded(flex: 2, child: Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: Text('Patient Form', style: EMRListViewHead.customTextStyle(context)),
                          )),
                          Expanded(flex: 1, child: Text('Zone', textAlign: TextAlign.center, style: EMRListViewHead.customTextStyle(context))),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSize.s10),

                    // ── List ── (fixed height Container → ListView, no Expanded or SingleChildScrollView)
                    SizedBox(
                      height: 350,
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                        child: ListView.builder(
                          itemCount: 10,
                          itemBuilder: (context, index) => _buildRow(context),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSize.s10),
                  ],
                ),
              ),
              const Expanded(flex: 2, child: SizedBox()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Container(
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade300, width: 3),
            left:   BorderSide(color: Colors.grey.shade300, width: 1),
            right:  BorderSide(color: Colors.grey.shade300, width: 1),
          ),
        ),
        padding: const EdgeInsets.only(
          left:   AppPadding.p12,
          top:    AppPadding.p10,
          bottom: AppPadding.p10,
        ),
        child: Row(
          children: [
            // Col 0 — Patient
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => const ClinicianDetailsSubPopupShort(patientId: 0,),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius:          20,
                      backgroundColor: Colors.orange.shade100,
                      child: Text('LG',
                          style: TextStyle(
                              color:      Colors.orange.shade800,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: AppSize.s10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Lucas Garcia', style: EMRListViewHead.customTextStyle(context)),
                        const SizedBox(height: AppSize.s2),
                        Text('Anxiety',
                            style: EMRListViewHead.customTextStyle(context)
                                .copyWith(fontWeight: FontWeight.w400)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: AppSize.s20),

            // Col 1 — Clinician
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => const ClinicianDetailsSubPopup(clinicianId: 0, abbreviation: '',),
                ),
                child: Row(
                  children: [
                    const ClinicalAvatarWithBadge(name: 'JST', badgeText: 'JS', circleImage: 'images/profile.png'),
                    const SizedBox(width: AppSize.s10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('John',
                              style: TextStyle(
                                  fontSize:   FontSize.s12,
                                  fontWeight: FontWeight.w600,
                                  color:      ColorManager.darkgrey)),
                          Text('Part Time',
                              style: TextStyle(
                                  fontSize: FontSize.s11,
                                  color:    ColorManager.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Col 2 — Form Date
            Expanded(
              flex: 2,
              child: Text('05/04/2025',
                  style: EMRListViewHead.customTextStyle(context)
                      .copyWith(fontWeight: FontWeight.w400)),
            ),

            // Col 3 — Form Type
            Expanded(
              flex: 2,
              child: Text('RN SOC',
                  textAlign: TextAlign.center,
                  style: EMRListViewHead.customTextStyle(context)
                      .copyWith(fontWeight: FontWeight.w400)),
            ),

            // Col 4 — Patient Form
            Expanded(
              flex: 2,
              child: Text('04',
                  textAlign: TextAlign.center,
                  style: EMRListViewHead.customTextStyle(context)
                      .copyWith(fontWeight: FontWeight.w400, color: ColorManager.red)),
            ),

            // Col 5 — Zone
            Expanded(
              flex: 2,
              child: Text('Scarmato',
                  textAlign: TextAlign.center,
                  style: EMRListViewHead.customTextStyle(context)
                      .copyWith(fontWeight: FontWeight.w400)),
            ),
          ],
        ),
      ),
    );
  }
}