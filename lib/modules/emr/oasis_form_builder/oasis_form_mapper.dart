import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_leave_guard.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_page_nav.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/supervisory_note_required.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/emr_top_menu.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_st_start_of_care/static_screens/static_functional_assessment.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_builder.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/patient_profile_widget.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/tablet_app_bar.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/not_attempted_questions_overlay.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/app_bar.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/side_drawer/side_drawer_item.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';

import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/coder/coder_dashboard/coder_desktop_screen.dart'
    show AppBarIconWithImage;
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/oasis_rn_start_of_care/static_screens/wound_screen.dart';

class OasisFormMapper extends StatefulWidget {
  final PatientForm form;
  final PatientSubForm subForm;
  final ChartPatientReferral patient;
  String userRole;
  String lastFormFillByAssist;
  int visitId;
  final String appBarString;
  String formStatus;
  /// Why the document opens view-only (not the signed-in clinician's, or no
  /// longer Pending); null when it can be edited.
  final String? viewOnlyReason;

   OasisFormMapper({
    super.key,
    required this.form,
    required this.subForm,
    required this.patient,
    this.userRole = "",
     this.formStatus = "",
     this.viewOnlyReason,
     required this.appBarString,
     this.lastFormFillByAssist = "Clinitian",
      this.visitId = 0,
  });

  @override
  State<OasisFormMapper> createState() => _OasisFormMapperState();
}

class _OasisFormMapperState extends State<OasisFormMapper> {
  List<SideDrawerItem> sideDrawerItems = [];
  bool isLoading = true;
  String? _loadError;
  late int _patientFormId;

  /// The visit date of a visit note, shown instead of the chart number.
  DateTime? _visitDate;

  ChartPatientReferral get patient => widget.patient;

  @override
  void initState() {
    super.initState();
    _patientFormId = widget.subForm.patientFormID;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_patientFormId > 0) {
        getPatientFormVisitDate(context, _patientFormId).then((date) {
          if (mounted && date != null) setState(() => _visitDate = date);
        });
      }
      try {
        _buildSidebarAndInit(widget.form);
      } catch (_) {
        _finishWithError('Could not open the selected form. Please try again.');
      }
    });
  }

  Future<void> _reloadFormMapper(int? formId) async {
    if (!mounted || isLoading) return;

    final patientFormId = formId == null || formId == 0 ? _patientFormId : formId;
    if (patientFormId <= 0) {
      _finishWithError('This form has no saved record to reload.');
      return;
    }
    setState(() {
      isLoading = true;
      _loadError = null;
    });

    try {
      final result = await getPatientFormByPatientID(
        context,
        patientFormId: patientFormId,
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (result.formId <= 0 ||
          (result.patientFormId > 0 && result.patientFormId != patientFormId)) {
        _finishWithError('Could not load the selected form. Please try again.');
        return;
      }
      _buildSidebarAndInit(
        PatientForm.fromDetails(result, patientFormId: patientFormId),
      );
    } catch (_) {
      if (!mounted) return;
      _finishWithError('Could not load the selected form. Please try again.');
    }
  }

  void _buildSidebarAndInit(PatientForm targetForm) {
    if (targetForm.subForms.isEmpty) {
      _finishWithError('This form has no sections to show.');
      return;
    }

    final items = targetForm.subForms
        .map((section) => _buildSidebarItem(targetForm, section))
        .toList();
    var index = targetForm.subForms.indexWhere(
      (section) => section.subFormID == widget.subForm.subFormID,
    );
    // A note sent back for correction opens on the first section with a
    // correction (an open QA comment), not on its first page.
    if (!_openedOnce && index <= 0 && _inCorrection(targetForm)) {
      final firstCorrection =
          targetForm.subForms.indexWhere((s) => s.commentCount > 0);
      if (firstCorrection >= 0) index = firstCorrection;
    }
    _openedOnce = true;
    final selectedIndex = index < 0 ? 0 : index;
    context.read<SideDrawerProvider>().updateSideBarItem(items[selectedIndex]);
    setState(() {
      _patientFormId = targetForm.subForms[selectedIndex].patientFormID;
      sideDrawerItems = items;
      _loadError = null;
      isLoading = false;
    });
  }

  bool _openedOnce = false;

  bool _inCorrection(PatientForm form) =>
      widget.formStatus == 'needs_correction' ||
      form.fillStatus == 'SENT_FOR_CORRECTION' ||
      form.fillStatus == 'CODER_SENT_FOR_CORRECTION';

  /// Save in a section opens the next one in the side drawer (the last
  /// section stays where it is).
  void _goToNextSection() {
    if (!mounted) return;
    final provider = context.read<SideDrawerProvider>();
    final index = sideDrawerItems.indexOf(provider.activeSideDrawerItem);
    if (index < 0 || index + 1 >= sideDrawerItems.length) return;
    provider.updateSideBarItem(sideDrawerItems[index + 1]);
  }

  /// Previous page: opens the section before the open one.
  void _goToPreviousSection() {
    if (!mounted) return;
    final provider = context.read<SideDrawerProvider>();
    final index = sideDrawerItems.indexOf(provider.activeSideDrawerItem);
    if (index <= 0) return;
    provider.updateSideBarItem(sideDrawerItems[index - 1]);
  }

  /// The open section, inside a [FormPageScope] so its Previous page /
  /// Next page buttons know where it sits.
  Widget _openSection(SideDrawerProvider provider) {
    final item = provider.activeSideDrawerItem;
    return FormPageScope(
      index: sideDrawerItems.indexOf(item),
      count: sideDrawerItems.length,
      onPrevious: _goToPreviousSection,
      onNext: _goToNextSection,
      child: item.widget,
    );
  }

  void _finishWithError(String message) {
    final hasPreviousForm = sideDrawerItems.isNotEmpty;
    setState(() {
      isLoading = false;
      _loadError = hasPreviousForm ? null : message;
    });
    if (hasPreviousForm) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final width = MediaQuery.of(context).size.width;
    final loadError = _loadError;
    return FormReadOnly(
      reason: widget.viewOnlyReason,
      child: Scaffold(
      key: _scaffoldKey,
      drawer: Container(
        padding: const EdgeInsets.all(15),
        width: (width - 32).clamp(0.0, 350.0).toDouble(),
        color: ColorManager.blueprime,
        child: CustomSideDrawer(
          key: ObjectKey(sideDrawerItems),
          drawerItems: sideDrawerItems,
          patient: patient,
        ),
      ),
      endDrawer: const NonAttemptedQuestions(),
      drawerScrimColor: Colors.transparent,
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size(double.maxFinite, 100),
        child: Responsive(
          tablet: TabletAppBar(
            headingText: widget.appBarString,
            openDrawer: () {
              if (!isLoading && sideDrawerItems.isNotEmpty) {
                _scaffoldKey.currentState?.openDrawer();
              }
            },
          ),
          desktop:   ApplicationEmrAppBar(
            headingText: widget.appBarString,
            body: [
              // if (anyOverlay) ...[
              //   Expanded(
              //     child: Center(
              //       child: Text(
              //         'QA Coordinator',
              //         style: TextStyle(
              //           fontSize: FontSize.s14,
              //           fontWeight: FontWeight.w700,
              //           color: const Color(0xff3E3B3B),
              //           decoration: TextDecoration.none,
              //         ),
              //       ),
              //     ),
              //   ),
              // ] else ...[
              //   const SizedBox(width: 16),
              //   Expanded(flex: 2, child: const SizedBox()),
              //   Expanded(
              //     child: Obx(() => CustomTitleButtonemr(
              //       height: AppSize.s30,
              //       width: AppSize.s100,
              //       text: 'Dashboard',
              //       onPressed: () =>
              //           context.read<QaCoordinatorProvider>().jumpTo(0),
              //       isSelected:
              //       coordinator.tabCtrl.selectedIndex.value == 0,
              //     )),
              //   ),
              //   const SizedBox(width: 16),
              //   Expanded(
              //     child: Obx(() => CustomTitleButtonemr(
              //       height: AppSize.s30,
              //       width: AppSize.s100,
              //       text: 'My Tasks',
              //       onPressed: () {
              //         context
              //             .read<QaDashboardProvider>()
              //             .selectButton(0);
              //         context
              //             .read<QaCoordinatorProvider>()
              //             .jumpTo(1);
              //       },
              //       isSelected:
              //       coordinator.tabCtrl.selectedIndex.value == 1,
              //     )),
              //   ),
                // The clinician desktop's top menu, as on every EMR screen;
                // empty on the QA / Coder desktops. Was: Expanded(flex: 2).
                const Expanded(child: EmrFormTopMenu()),
                const SizedBox(width: 16),
                AppBarIconWithImage(
                  iconImage: "images/sm/contact_sv.svg",
                  onPressed: () {

                  },
                      // context.read<QaCoordinatorProvider>().jumpTo(2),
                ),
                const SizedBox(width: 16),
              ],
          ),
        ),
      ),
      body: FormEditWatcher(
        child: EmrLoadSwitch(
        loading: isLoading,
        skeleton: const EmrPanelShimmer(kind: EmrSkeleton.lines, count: 10, padding: EdgeInsets.all(24)),
        builder: (context) => loadError != null
          ? Center(
              child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(loadError, textAlign: TextAlign.center),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              child: const Text('Back'),
                            ),
                            if (_patientFormId > 0)
                              TextButton(
                                onPressed: () => _reloadFormMapper(null),
                                child: const Text('Retry'),
                              ),
                          ],
                        ),
                      ],
                    ),
            )
          : Responsive(
              tablet: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Consumer<SideDrawerProvider>(
                      builder: (context, provider, _) => _openSection(provider),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _getNonAttemptedWidget(context, compact: true),
                  ),
                ],
              ),
              desktop: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 15, top: 10, bottom: 10),
                          child: InkWell(
                            splashColor: Colors.transparent,
                            highlightColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            // Always asks "Leave this form?" first, also
                            // when everything is saved (never on a
                            // view-only form).
                            onTap: () async {
                              if (!await confirmLeaveForm(context)) return;
                              if (context.mounted) Navigator.pop(context);
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back,
                                  size: AppSize.s17,
                                  color: ColorManager.granitegray,
                                ),
                                const SizedBox(width: AppSize.s7),
                                Text(
                                  'Back',
                                  style: TextStyle(
                                    fontSize: FontSize.s16,
                                    color: ColorManager.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        PatientProfileWidget(
                          "${patient.firstName} ${patient.lastName}",
                          patient.imageUrl,
                          patient.dateOfBirth,
                          chartNumber:
                          patient.chartNo.toString(),
                          visitDate: _visitDate,
                        ),
                        Expanded(
                          flex: 12,
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            width: width/6,
                            color: ColorManager.blueprime,
                            child:
                                CustomSideDrawer(
                                  key: ObjectKey(sideDrawerItems),
                                  drawerItems: sideDrawerItems,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: Consumer<SideDrawerProvider>(
                      builder: (BuildContext context, sideDrawerProvider,
                          Widget? child) {
                        return _openSection(sideDrawerProvider);
                      },
                    ),
                  ),
                  _getNonAttemptedWidget(context),
                ],
              ),
            ),
      ),
      ),
    ),
    );
  }

  SideDrawerItem _buildSidebarItem(PatientForm form, PatientSubForm subForm) {
    //Return Static Screens Here With Their Case. [Case is Subform ID]
    switch (subForm.subFormID) {
      case 19:
      case 164:
      case 300:
      case 539:
      case 701:
      case 760:
      case 892:
      case 998:
        return SideDrawerItem(
          itemTitle: subForm.subFormName,
          widget: WoundScreen(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: subForm.subFormName,
            templateName: form.formName,
          ),
          commentCount: subForm.commentCount
        );
      case 129:
      case 271:
      case 407:
      case 591:
      case 659:
      case 867:
      case 972:
      case 1082:
        return SideDrawerItem(
          itemTitle: subForm.subFormName,
          widget: StaticFunctionalAssessment(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: subForm.subFormName,
            templateName: form.formName,
          ),
          commentCount: subForm.commentCount
        );
      default:
        // The Supervisory Note opened from the patient chart comes with the
        // backend's names ("Supervisory Note" / "Supervision"); show the
        // Figma's one heading, as the dashboard copy does.
        // The therapists' Supervisory Visits (77-79) likewise.
        final supervisoryTitle = supervisoryFormTitles[form.formID];
        final sectionName = supervisoryTitle ?? subForm.subFormName;
        final formName = supervisoryTitle ?? form.formName;
        late final SideDrawerItem item;
        return item = SideDrawerItem(
          itemTitle: sectionName,
          widget: OasisFormBuilder(
            subFormId: subForm.subFormID,
            formId: form.formID,
            patientFormID: subForm.patientFormID,
            formTitle: sectionName,
            templateName: formName,
            userRole: widget.userRole,
            documentStatus: form.fillStatus,
            onOrderAdded:(newFormId)=> _reloadFormMapper(newFormId),
            formStatus: widget.formStatus,
            lastFormFillByAssist: widget.lastFormFillByAssist,
            visitId: widget.visitId,
            onGoToNextSection: _goToNextSection,
            // The side drawer's comment count follows the section's comments.
            onCommentCountChanged: (count) {
              if (mounted && item.commentCount != count) {
                setState(() => item.commentCount = count);
              }
            },
            onFormChange: (nextFormId){
              _reloadFormMapper(nextFormId);
              widget.lastFormFillByAssist = "Clinician";
           }
          ),
          commentCount:  subForm.commentCount


        );
    }
  }

  Widget _getNonAttemptedWidget(BuildContext context, {bool compact = false}) {
    return InkWell(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(20),
        bottomLeft: Radius.circular(20),
      ),
      onTap: () {
        _scaffoldKey.currentState!.openEndDrawer();
      },
      child: Container(
        margin: compact ? EdgeInsets.zero : EdgeInsets.only(top: 20.h),
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 8)
            : EdgeInsets.symmetric(
                horizontal: 8,
                vertical: MediaQuery.sizeOf(context).height < 460 ? 12 : 56,
              ),
        // alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.primaryAppLightColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            bottomLeft: Radius.circular(20),
          ),
        ),
        child: RotatedBox(
          quarterTurns: compact ? 0 : 1,
          child: Text(
            'Not Attempted Questions',
            style:
                FormBuilderTextStyle.bold10Style.copyWith(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
