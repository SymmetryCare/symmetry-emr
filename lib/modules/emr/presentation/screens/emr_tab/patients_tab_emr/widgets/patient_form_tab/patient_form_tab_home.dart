import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/intake/all_intake_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/sm_data/sm_intake_data/intake_demographics/demographic_patient_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/widgets/patient_form_tab_popp.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/widgets/constant_widgets/dropdown_constant_sm.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/form_builder_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/const_form_tap.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_form_tab/new_forms_menu.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

class PatientFormsPage extends StatefulWidget {
  final int patientID;
  final int chartID;
  final int episodeID;

  const PatientFormsPage({
    super.key,
    required this.patientID,
    required this.chartID,
    required this.episodeID,
  });

  @override
  State<PatientFormsPage> createState() => _PatientFormsPageState();
}

/// Patient Chart > Patient Forms: the forms the clinician may start for the
/// patient, by discipline (new_forms_menu.dart), in three columns. Tapping
/// one asks to confirm (no Status), then opens the clinician's saved draft of
/// that form in the selected episode if there is one, else starts a new form
/// (its first section filled from the chart).
class _PatientFormsPageState extends State<PatientFormsPage> {
  NewFormsMenu? _menu;
  bool _isMenuLoading = true;
  List<PatentDataEpisode> _episodeList = [];
  PatentDataEpisode? _selectedEpisode;
  bool _isEpisodesLoading = true;
  final PatienFormTapping _formTapping = PatienFormTapping();

  DemographicPatientDataModel? _demographics;
  int? _demographicsForPatient;
  bool _isConfirming = false;

  /// DOB and address for the popup come from the patient's demographics.
  /// Fetched once per patient; a failure just leaves those fields as "N/A".
  Future<DemographicPatientDataModel?> _loadDemographics(int ptId) async {
    if (_demographicsForPatient == ptId) return _demographics;
    try {
      _demographics =
          await getDemographichPatientDetail(context: context, patientId: ptId);
    } catch (e) {
      debugPrint('PatientFormsPage: demographics for $ptId failed — $e');
      _demographics = null;
    }
    _demographicsForPatient = ptId;
    return _demographics;
  }

  static String _formatDob(String raw) {
    // getDemographichPatientDetail returns yyyy/MM/dd.
    final parts = raw.split(RegExp(r'[/-]'));
    if (parts.length != 3) return orEmpty(raw);
    final y = int.tryParse(parts[0]), m = int.tryParse(parts[1]), d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return raw;
    final now = DateTime.now();
    var age = now.year - y;
    if (now.month < m || (now.month == m && now.day < d)) age--;
    return '${m.toString().padLeft(2, '0')}/${d.toString().padLeft(2, '0')}/$y | ${age}y';
  }

  PatientFormConfirmInfo _buildInfo(DemographicPatientDataModel? demo) {
    final sel = context.read<EMRNavigationController>().selectedPatient;
    String name = sel?.name ?? '';
    if (demo != null) {
      final full = [demo.firstName.demoFirstName, demo.lastName.demoLastName]
          .where((e) => e.trim().isNotEmpty)
          .join(' ');
      if (full.isNotEmpty) name = full;
    }
    if (name.trim().isEmpty) name = 'Patient';
    final initials = (sel?.initials.isNotEmpty ?? false)
        ? sel!.initials
        : name.trim().split(RegExp(r'\s+')).take(2).map((w) => w[0].toUpperCase()).join();

    String address = kEmptyValue;
    if (demo != null) {
      final line1 = [demo.street.demoStreet, demo.suite.demoSuite]
          .where((e) => e.trim().isNotEmpty)
          .join(', ');
      final line2 = [
        demo.city.demoCity,
        [demo.state.demoState, demo.zipcode.demoZipcode]
            .where((e) => e.trim().isNotEmpty)
            .join(' '),
      ].where((e) => e.trim().isNotEmpty).join(', ');
      final joined = [line1, line2].where((e) => e.isNotEmpty).join(',\n');
      if (joined.isNotEmpty) address = joined;
    }

    return PatientFormConfirmInfo(
      name: name,
      initials: initials,
      avatarColor: sel != null && sel.avatarBgValue != 0
          ? Color(sel.avatarBgValue)
          : const Color(0xFFE0C99A),
      dob: demo == null ? kEmptyValue : _formatDob(demo.demoDob),
      diagnosis: (sel?.diagnosis.trim().isNotEmpty ?? false) ? sel!.diagnosis : kEmptyValue,
      mrn: (sel?.mrn.trim().isNotEmpty ?? false) ? sel!.mrn : kEmptyValue,
      address: address,
    );
  }

  /// Tap on a form name: show the Confirm Details popup; on Yes start a new
  /// form for the selected episode and open it.
  Future<void> _confirmAndStart(NewFormEntry entry) async {
    final episode = _selectedEpisode;
    if (_isConfirming || episode == null) return;
    _isConfirming = true;
    try {
      final ptId = episode.pt_id;
      final demo = await _loadDemographics(ptId);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => PatientFormTabPopp(
          formTitle: entry.label,
          patient: _buildInfo(demo),
        ),
      );
      if (confirmed != true || !mounted) return;
      final patientFormId = await FormBuilderManager().startNewPatientForm(
        context,
        patientID: ptId,
        chartID: episode.chartId,
        episodeID: episode.episodeId,
        formID: entry.formId,
      );
      if (!mounted) return;
      if (patientFormId == null) {
        showDialog(
          context: context,
          builder: (_) => const StatusPopup.warning(
            'The form could not be started. Please try again.',
            title: "Couldn't start form",
          ),
        );
        return;
      }
      _formTapping.onTap(
        context: context,
        patientFormId: patientFormId,
        ptId: ptId,
        chartNo: episode.chartId,
      );
    } finally {
      _isConfirming = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    final menu = await FormBuilderManager().getNewFormsMenu(context);
    if (!mounted) return;
    setState(() {
      _menu = menu;
      _isMenuLoading = false;
    });
  }

  /// The chart's episode is selected to start with (else the first one).
  Future<void> _loadEpisodes() async {
    final episodes = await FormBuilderManager().getEpisodeDropdown(
      context,
      patientID: widget.patientID,
    );
    if (!mounted) return;
    setState(() {
      _episodeList = episodes;
      _isEpisodesLoading = false;
      _selectedEpisode ??= episodes.where((e) => e.episodeId == widget.episodeID).firstOrNull ??
          episodes.firstOrNull;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(AppPadding.p24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 300,
              child: _isEpisodesLoading
                  ? const CustomDropdownTextFieldsm(
                      height: 30,
                      headText: 'Select Episode',
                      items: ['Loading episodes...'],
                      value: null,
                      onChanged: null,
                    )
                  : CustomDropdownTextFieldsm(
                      // Keyed by the selection: the dropdown shows the value
                      // it was built with, so a new key shows the chart's episode.
                      key: ValueKey('episode-${_selectedEpisode?.label}'),
                      height: 30,
                      headText: 'Select Episode',
                      items: _episodeList.map((e) => e.label).toList(),
                      value: _selectedEpisode?.label,
                      onChanged: (value) {
                        if (value == null) return;
                        final selected = _episodeList.where((e) => e.label == value).firstOrNull;
                        if (selected != null) setState(() => _selectedEpisode = selected);
                      },
                    ),
            ),
            const SizedBox(height: AppSize.s16),
            EmrLoadSwitch(
              loading: _isMenuLoading || _isEpisodesLoading,
              skeleton: const EmrPanelShimmer(
                  kind: EmrSkeleton.paragraph, count: 10, height: 320, padding: EdgeInsets.only(top: 20)),
              builder: (context) => _body(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _message(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.only(top: AppPadding.p50),
          child: Text(text, style: AllNoDataAvailable.customTextStyle(context)),
        ),
      );

  Widget _body() {
    final menu = _menu;
    if (_selectedEpisode == null) {
      return _message(_episodeList.isEmpty
          ? 'This patient has no episode to start a form in.'
          : 'Please select an episode to start a form.');
    }
    if (menu == null) return _message("Couldn't load the forms. Please try again.");
    if (menu.isEmpty) return _message('No forms to start for your discipline.');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(flex: 1, child: SizedBox()),
        for (final column in menu.columns) ...[
          const SizedBox(width: 40),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final entry in column) _formLink(entry)],
            ),
          ),
        ],
        const Expanded(flex: 1, child: SizedBox()),
      ],
    );
  }

  Widget _formLink(NewFormEntry entry) => Padding(
        key: ValueKey('new-form-${entry.formId}'),
        padding: const EdgeInsets.only(bottom: AppPadding.p16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => _confirmAndStart(entry),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppPadding.p10),
                  child: Text(
                    entry.label,
                    style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w500,
                      color: ColorManager.blueprime,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
            Container(height: 1, color: Colors.grey.shade300),
          ],
        ),
      );
}
