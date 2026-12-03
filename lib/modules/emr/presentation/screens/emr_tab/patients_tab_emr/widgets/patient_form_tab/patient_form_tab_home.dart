import 'package:flutter/material.dart';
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

class _PatientFormsPageState extends State<PatientFormsPage> {
  List<PatientForm> _filledForms = [];
  List<PatentDataEpisode> _episodeList = [];
  PatentDataEpisode? _selectedEpisode;
  bool _isFormsLoading = false;
  bool _isEpisodesLoading = true;
  bool _isUserSelection = false;
  final PatienFormTapping _formTapping = PatienFormTapping();

  DemographicPatientDataModel? _demographics;
  int? _demographicsForPatient;
  bool _isConfirming = false;

  PatientFormCompletion _completionOf(PatientForm form) =>
      PatientFormCompletion.from(
          form.fillStatus, form.subForms.map((sf) => sf.fillStatus).toList());

  /// DOB and address for the popup come from the patient's demographics.
  /// Fetched once per patient; a failure just leaves those fields as "--".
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
    if (parts.length != 3) return raw.isEmpty ? '--' : raw;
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

    String address = '--';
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
      dob: demo == null ? '--' : _formatDob(demo.demoDob),
      diagnosis: (sel?.diagnosis.trim().isNotEmpty ?? false) ? sel!.diagnosis : '--',
      mrn: (sel?.mrn.trim().isNotEmpty ?? false) ? sel!.mrn : '--',
      address: address,
    );
  }

  /// Tap on a form name: show the Confirm Details popup, open on Yes.
  Future<void> _confirmAndOpen(PatientForm form) async {
    if (_isConfirming) return;
    _isConfirming = true;
    try {
      final ptId = _selectedEpisode?.pt_id ?? widget.patientID;
      final demo = await _loadDemographics(ptId);
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => PatientFormTabPopp(
          formTitle: form.formName,
          patient: _buildInfo(demo),
          completion: _completionOf(form),
        ),
      );
      if (confirmed == true && mounted) _openForm(form);
    } finally {
      _isConfirming = false;
    }
  }

  /// Opens a filled form in the OASIS form screen, the same way the
  /// patient-chart notes tabs do.
  void _openForm(PatientForm form) {
    final patientFormId = form.subForms
        .map((sf) => sf.patientFormID)
        .firstWhere((id) => id > 0, orElse: () => -1);
    if (patientFormId <= 0) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: ColorManager.white,
          title: const Text('Couldn\'t open form',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          content: const Text('This form has no saved data to open yet.',
              style: TextStyle(fontSize: 13)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('OK', style: TextStyle(color: ColorManager.blueprime)),
            ),
          ],
        ),
      );
      return;
    }
    _formTapping.onTap(
      context: context,
      patientFormId: patientFormId,
      ptId: _selectedEpisode?.pt_id ?? widget.patientID,
      chartNo: _selectedEpisode?.chartId ?? widget.chartID,
    );
  }

  @override
  void initState() {
    super.initState();
    _loadEpisodes();
  }

  Future<void> _loadEpisodes() async {
    final episodes = await FormBuilderManager().getEpisodeDropdown(
      context,
      patientID: widget.patientID,
    );

    if (mounted) {
      final matched = episodes.where((e) => e.episodeId == widget.episodeID).toList();

      setState(() {
        _episodeList = episodes;
        _isEpisodesLoading = false;
      });

      if (_selectedEpisode != null) {
        await _loadForms(
          chartID: _selectedEpisode!.chartId,
          episodeID: _selectedEpisode!.episodeId,
          showLoader: false,
          patientId: widget.patientID,
        );
      }
    }
  }

  Future<void> _loadForms({
    required int chartID,
    required int episodeID,
    required int patientId,
    bool showLoader = true,
  }) async {
    if (showLoader) setState(() => _isFormsLoading = true);

    final result = await FormBuilderManager().getInitFormData(
      context,
      patientID: patientId,
      chartID: chartID,
      episodeID: episodeID,
    );

    if (mounted) {
      setState(() {
        _filledForms = (result['filled'] as List<PatientForm>?) ?? [];
        _isFormsLoading = false;
        _isUserSelection = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final int itemsPerColumn = _filledForms.isNotEmpty
        ? (_filledForms.length / 3).ceil()
        : 0;
    final List<List<PatientForm>> columns = _filledForms.isNotEmpty
        ? List.generate(3, (colIndex) {
      final start = colIndex * itemsPerColumn;
      final end = (start + itemsPerColumn).clamp(0, _filledForms.length);
      return start < _filledForms.length
          ? _filledForms.sublist(start, end)
          : [];
    })
        : [];

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(AppPadding.p24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              child: Row(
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
                      height: 30,
                      headText: 'Select Episode',
                      items: _episodeList.map((e) => e.label).toList(),
                      value: _selectedEpisode?.label,
                      onChanged: (value) {
                        if (value == null) return;
                        final selected = _episodeList.firstWhere(
                              (e) => e.label == value,
                          orElse: () => _episodeList.first,
                        );
                        setState(() {
                          _selectedEpisode = selected;
                          _isUserSelection = true;
                        });
                        _loadForms(
                          chartID: selected.chartId,
                          episodeID: selected.episodeId,
                          showLoader: true,
                          patientId: selected.pt_id,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSize.s16),

            // Forms content area
            if (_selectedEpisode == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Text('Please select an episode to view forms.',
                  style: AllNoDataAvailable.customTextStyle(context),),
                ),
              )
            else if (_isFormsLoading && _isUserSelection)
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_filledForms.isEmpty)
                Center(child: Padding(
                  padding: const EdgeInsets.only(top: AppPadding.p50),
                  child: Text('No filled forms found!',
                  style: AllNoDataAvailable.customTextStyle(context),),
                ))
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(flex: 1, child: SizedBox()),
                    ...List<Widget>.from(
                      columns.expand((columnItems) => <Widget>[
                        const SizedBox(width: 40),
                        Expanded(
                          flex: 2,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: columnItems.map((form) {
                              final String title = form.formName ?? '';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: AppPadding.p16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    MouseRegion(
                                      cursor: SystemMouseCursors.click,
                                      child: GestureDetector(
                                      onTap: () => _confirmAndOpen(form),
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppPadding.p10,
                                          top: AppPadding.p10,
                                        ),
                                        child: Text(
                                          title,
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
                            }).toList(),
                          ),
                        ),
                      ]),
                    ),
                    const Expanded(flex: 1, child: SizedBox()),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}