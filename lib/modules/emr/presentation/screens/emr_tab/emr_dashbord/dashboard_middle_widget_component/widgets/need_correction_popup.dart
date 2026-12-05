import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/common_resources/emr_theme_const.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/emr_dashboard_screen.dart';

class NeedCorrectionPopup extends StatefulWidget {
  const NeedCorrectionPopup({super.key});

  @override
  State<NeedCorrectionPopup> createState() => _NeedCorrectionPopupState();
}

class _NeedCorrectionPopupState extends State<NeedCorrectionPopup> {

  bool _isLoading = true;
  int? _openingFormId;
  String? _error;
  List<PhysicianOrderData> _items = [];

  int _page       = 1;
  int _totalPages = 1;
  static const int _limit = 20;

  final ScrollController _scrollController = ScrollController();

  // ✅ tracks the last insurance filter selection sent to the server, so we
  // only re-fetch when it actually changes rather than on every rebuild.
  // Set<String> to match FilterDrawerProvider.savedInsurances' actual type.
  Set<String> _lastAppliedInsurances = {};

  @override
  void initState() {
    super.initState();
    _lastAppliedInsurances =
        Set.from(context.read<FilterDrawerProvider>().savedInsurances);
    _fetchData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 100 &&
        !_isLoading &&
        _page < _totalPages) {
      _fetchData(loadMore: true);
    }
  }

  Future<void> _fetchData({bool loadMore = false}) async {
    if (_isLoading && loadMore) return;

    setState(() {
      _isLoading = true;
      _error     = null;
      if (!loadMore) _page = 1;
    });

    try {
      // ✅ pass the selected insurance filter(s) straight to the API instead
      // of only filtering whatever page happens to already be loaded —
      // otherwise matching records on unfetched pages are silently missed
      final savedInsurances =
          context.read<FilterDrawerProvider>().savedInsurances;
      final insuranceParam =
      savedInsurances.isNotEmpty ? savedInsurances.join(',') : null;

      final result = await getMyTasksList(
        context,
        tab:             'needs_correction',
        page:            loadMore ? _page + 1 : 1,
        limit:           _limit,
        primaryInsurance: insuranceParam,
      );

      final total = result.total ?? 0;
      if (!mounted) return;

      setState(() {
        if (loadMore) {
          _items.addAll(result.data ?? []);
          _page++;
        } else {
          _items = result.data ?? [];
          _page  = 1;
        }
        _totalPages = (total / _limit).ceil();
        _isLoading  = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error     = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _onTap({
    required int patientFormId,
    required int chartNo,
    required int patientID,
  }) async {
    if (_openingFormId != null) return;
    setState(() => _openingFormId = patientFormId);

    try {
      if (patientFormId <= 0) {
        throw StateError('Missing patient form ID');
      }
      final result = await getPatientFormByPatientID(
        context,
        patientFormId: patientFormId,
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (result.formId <= 0 ||
          (result.patientFormId > 0 && result.patientFormId != patientFormId) ||
          (result.patientId > 0 &&
              patientID > 0 &&
              result.patientId != patientID)) {
        throw StateError('Unexpected patient form details');
      }

      final form = PatientForm.fromDetails(result, patientFormId: patientFormId);
      final selectedPatientId = result.patientId > 0 ? result.patientId : patientID;
      if (form.subForms.isEmpty &&
          selectedPatientId > 0 &&
          result.chartId > 0 &&
          result.episodeId > 0) {
        final chart = await FormBuilderManager()
            .getInitFormData(
              context,
              patientID: selectedPatientId,
              chartID: result.chartId,
              episodeID: result.episodeId,
            )
            .timeout(const Duration(seconds: 30));
        if (!mounted) return;
        if (chart.isEmpty) {
          throw StateError('Could not load the patient chart forms');
        }
        form.subForms = form.sectionsFromChart([
          if (chart['filled'] case final List<PatientForm> filled) ...filled,
          if (chart['unfilled'] case final List<PatientForm> unfilled) ...unfilled,
        ], patientFormId: patientFormId);
      }
      if (form.subForms.isEmpty) {
        await _showFormError('This form has no sections to show.');
        return;
      }

      final role = await TokenManager.getRole();
      if (!mounted) return;
      final referral = result.referralData;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OasisFormMapper(
            form: form,
            subForm: form.subForms.first,
            patient: ChartPatientReferral(
              patientId: selectedPatientId,
              firstName: referral.patientFirstname,
              lastName: referral.patientLastname,
              contactNumber: referral.patientPhone,
              address: referral.patientAddress,
              imageUrl: referral.patientImageUrl,
              gender: Gender(genderID: 1, genderName: 'Male'),
              dateOfBirth: DateTime.tryParse(referral.patientDob) ?? DateTime.now(),
              chartNo: referral.patientChartNo > 0 ? referral.patientChartNo : chartNo,
              episodes: [],
            ),
            userRole: role,
            appBarString: 'EMR - Clinical',
            formStatus: 'needs_correction',
          ),
        ),
      );
      if (mounted) _fetchData();
    } catch (_) {
      if (mounted) {
        await _showFormError('Could not load the selected form. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _openingFormId = null);
    }
  }

  Future<void> _showFormError(String message) => showDialog<void>(
        context: context,
        builder: (_) => EMRFailedPopup(
          title: 'Could not open form',
          message: message,
        ),
      );

  // ✅ insurance filtering now happens server-side (see _fetchData) so it's
  // no longer applied here — only formType filtering remains client-side,
  // since the API has no equivalent formType query param
  List<PhysicianOrderData> _applyFilters(
      List<PhysicianOrderData> items,
      FilterDrawerProvider provider,
      ) {
    return items.where((item) {
      final formMatch = provider.savedFormNames.isEmpty ||
          provider.savedFormNames.contains(item.formType);
      return formMatch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filterProvider = context.watch<FilterDrawerProvider>();

    // ✅ if the insurance filter selection changed since the last fetch,
    // re-fetch from the server (page 1) with the new filter applied.
    // Set equality (unordered) via Dart's built-in Set.== override.
    if (_lastAppliedInsurances.length != filterProvider.savedInsurances.length ||
        !_lastAppliedInsurances.containsAll(filterProvider.savedInsurances)) {
      _lastAppliedInsurances = Set.from(filterProvider.savedInsurances);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchData();
      });
    }

    return Stack(
      children: [

        // ── Main dialog ───────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 220.0),
          child: DialogueTemplateNoButtons(
            width:  double.infinity,
            height: double.maxFinite,
            title:  "Needs Correction",
            body: const [],
            // The list fills the dialog down to its bottom edge.
            expandedBody: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppPadding.p18,
                horizontal: AppPadding.p30,
              ),
              child: Column(
                children: [

                  // ── Search & Filter ─────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      CustomSearchFieldSM(onPressed: () {}),
                      const SizedBox(width: 20),
                      IconButton(
                        highlightColor: Colors.transparent,
                        splashColor:    Colors.transparent,
                        hoverColor:     Colors.transparent,
                        focusColor:     Colors.transparent,
                        onPressed: () =>
                            context.read<FilterDrawerProvider>().toggleFilter(),
                        icon: Image.asset(
                          "images/sm/sm_refferal/filter_icon.png",
                          height: AppSize.s18,
                          width:  AppSize.s16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSize.s10),

                  // ── Table header ────────────────────────────────────
                  Container(
                    height: AppSize.s33,
                    decoration: BoxDecoration(
                      color: ColorManager.SMFBlue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    padding: const EdgeInsets.only(left: AppPadding.p40, right: AppPadding.p50),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Padding(
                            padding: const EdgeInsets.only(left: AppPadding.p10),
                            child: Text("Patient Name",
                                style: EMRListViewHead.customTextStyle(context)),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: Padding(
                            padding: const EdgeInsets.only(right: AppPadding.p25),
                            child: Text("Form Name",
                                textAlign: TextAlign.center,
                                style: EMRListViewHead.customTextStyle(context)),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.only(right: AppPadding.p30),
                            child: Text("Form Date",
                                textAlign: TextAlign.center,
                                style: EMRListViewHead.customTextStyle(context)),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 15),
                            child: Text("Insurance         ",
                                textAlign: TextAlign.end,
                                style: EMRListViewHead.customTextStyle(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSize.s10),

                  // ── List body ───────────────────────────────────────
                  Expanded(
                    child: EmrLoadSwitch(
                      loading: _isLoading && _items.isEmpty,
                      skeleton: const EmrPanelShimmer(kind: EmrSkeleton.rows, count: 6),
                      builder: (context) => _error != null && _items.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline,
                              color: Colors.red.shade300, size: 36),
                          const SizedBox(height: 8),
                          Text(_error!,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.red)),
                          const SizedBox(height: 8),
                          TextButton(
                              onPressed: _fetchData,
                              child: const Text('Retry')),
                        ],
                      ),
                    )
                        : Builder(
                      builder: (context) {
                        final filtered =
                        _applyFilters(_items, filterProvider);

                        if (filtered.isEmpty) {
                          return Center(
                            child: Text(
                              'No need correction data found!',
                              style: AllNoDataAvailable.customTextStyle(context),
                            ),
                          );
                        }

                        return ListView.builder(
                          controller: _scrollController,
                          itemCount:
                          filtered.length + (_isLoading ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == filtered.length) {
                              return const EmrPanelShimmer(
                                kind: EmrSkeleton.rows,
                                count: 1,
                                height: 72,
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              );
                            }
                            final item = filtered[index];
                            return _CorrectionRow(
                              item: item,
                              opening: _openingFormId == item.patientFormId,
                              onTap: () => _onTap(
                                patientFormId:
                                item.patientFormId,
                                chartNo: item.patient.chartNo,
                                patientID: item.patient.ptId,
                              ),
                            );
                          },
                        );
                      },
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // ── Barrier — close on outside tap ────────────────────────────
        if (filterProvider.isFilterOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => context.read<FilterDrawerProvider>().closeFilter(),
              behavior: HitTestBehavior.translucent,
              child: Container(color: Colors.transparent),
            ),
          ),

        // ── Filter panel ──────────────────────────────────────────────
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          right: filterProvider.isFilterOpen ? 0 : -320,
          top: 0,
          bottom: 0,
          width: 300,
          child: EMRFilterDrawer(
            onClose: () => context.read<FilterDrawerProvider>().closeFilter(),
          ),
        ),
      ],
    );
  }
}

// ─── Single row widget ────────────────────────────────────────────────────────
// NOTE: Outer padding here (left: p40, right: p50) mirrors the header
// Container's padding, and the inner column paddings mirror the header's
// inner paddings, so columns line up pixel-for-pixel with the header.

class _CorrectionRow extends StatefulWidget {
  final PhysicianOrderData item;
  final bool opening;
  final void Function() onTap;
  const _CorrectionRow({
    required this.item,
    required this.opening,
    required this.onTap,
  });

  @override
  State<_CorrectionRow> createState() => _CorrectionRowState();
}

class _CorrectionRowState extends State<_CorrectionRow> {


  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Padding(
      padding: const EdgeInsets.only(
        left:   AppPadding.p20,
        right:  AppPadding.p70,
        bottom: AppSize.s10,
      ),
      child: Row(
        children: [

          // Patient Name + MRN + Form Date + Diagnosis
          Expanded(
            flex: 4,
            child: Row(
              children: [
                EmrAvatar(
                  url: item.patient.ptImgUrl,
                  name: item.patient.name,
                  radius: 20,
                ),
                const SizedBox(width: AppSize.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.patient.name,
                          style: EMRListViewHead.customTextStyle(context),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: AppSize.s2),
                      Text("MRN: ${item.patient.mrn}",
                          style: EMRListViewHead.customTextStyle(context)
                              .copyWith(fontWeight: FontWeight.w400),
                          overflow: TextOverflow.ellipsis),
                      Text(usDateFromString(item.formDate),
                          style: EMRListViewHead.customTextStyle(context)
                              .copyWith(fontWeight: FontWeight.w400),
                          overflow: TextOverflow.ellipsis),
                      Text(item.patient.primaryDiagnosis?.dgnName ?? '-',
                          style: EMRListViewHead.customTextStyle(context)
                              .copyWith(fontWeight: FontWeight.w400),
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Form Name
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.only(right: AppPadding.p10),
              child: InkWell(
                splashColor:    Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor:     Colors.transparent,
                onTap: widget.opening ? null : widget.onTap,
                child: widget.opening
                    ? const Center(
                        child: SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : Text(
                          item.formType,
                          textAlign: TextAlign.center,
                          style: EMRListViewHead.customTextStyle(context).copyWith(
                            fontWeight: FontWeight.w400,
                            color: ColorManager.blueprime,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                        ),
              ),
            ),
          ),

          // Form Date
          Expanded(
            flex: 3,
            child: Text(
              usDateFromString(item.formDate),
              textAlign: TextAlign.center,
              style: EMRListViewHead.customTextStyle(context)
                  .copyWith(fontWeight: FontWeight.w400),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Insurance
          // ✅ patient is a non-nullable required field on PhysicianOrderData,
          // so this direct access (no `?.`) is correct and matches the rest
          // of this row's field access style
          Expanded(
            flex: 3,
            child: Text(
              item.patient.primaryInsurance ?? '-',
              textAlign: TextAlign.end,
              style: EMRListViewHead.customTextStyle(context)
                  .copyWith(fontWeight: FontWeight.w400),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
