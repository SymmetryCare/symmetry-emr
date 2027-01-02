import 'package:symmetry_emr/app/services/time/clinic_time.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/visit_type_choices.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/services/token/token_manager.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dash_manager/patient_visit_list_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_dashboard_tab_manager/visit_details_type_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/patientVisit_list_emr_model.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/emr_dash_data/visist_type_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/chart_patient_referral_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/oasis_form_mapper.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/services/api/managers/patient_form_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

class ViewStartVisit extends StatefulWidget {
  final VisitPrefillByIdModel visitData;
  final VoidCallback onRefresh;
  final bool allowChangeVisitType;
  String? visitType;
  ViewStartVisit({
    super.key,
    this.visitType,
    required this.visitData,
    required this.onRefresh,
    this.allowChangeVisitType = false,
  });

  @override
  State<ViewStartVisit> createState() => _ViewStartVisitState();
}

class _ViewStartVisitState extends State<ViewStartVisit> {
  bool _isStartingVisit = false;
  bool _isChangingVisitType = false;
  VisitListData? _updatedVisitType;

  PatientPrefillModel get _patient => widget.visitData.patient;

  String get _fullName =>
      '${_patient.ptFirstName} ${_patient.ptLastName}'.trim();

  String get _initials {
    final first =
    _patient.ptFirstName.isNotEmpty ? _patient.ptFirstName[0] : '';
    final last =
    _patient.ptLastName.isNotEmpty ? _patient.ptLastName[0] : '';
    return '$first$last'.toUpperCase();
  }

  String get _dob {
    if (_patient.ptDateOfBirth.isEmpty) return '--';
    final dt = DateTime.tryParse(_patient.ptDateOfBirth);
    if (dt == null) return '--';
    final age = DateTime.now().year - dt.year;
    return '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year} | ${age}y';
  }

  String get _formattedDate {
    if (widget.visitData.visiteDateTimeFrom.isEmpty) return '--';
    final dt = ClinicTime.parse(widget.visitData.visiteDateTimeFrom);
    if (dt == null) return widget.visitData.visiteDateTimeFrom;
    return '${dt.month.toString().padLeft(2, '0')}/'
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.year}';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour > 12
        ? dt.hour - 12
        : dt.hour == 0
        ? 12
        : dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:${m} $period';
  }

  String get _formattedTimeRange {
    final from = ClinicTime.parse(widget.visitData.visiteDateTimeFrom);
    final to = ClinicTime.parse(widget.visitData.visitDateTimeTo);
    if (from == null || to == null) return '--';
    return '${_formatTime(from)}-${_formatTime(to)}';
  }

  Future<void> _onTap({
    required int patientFormId,
    required int ptId,
    required int chartNo,
  }) async {
    setState(() => _isStartingVisit = true);

    try {
      final result = await getPatientFormByPatientID(
        context,
        patientFormId: patientFormId,
      );
      String userRole = await TokenManager.getRole();

      if (!mounted) return;
      setState(() => _isStartingVisit = false);

      // ✅ Guard: bail out if result or critical data is null
      if (result == null) {
        debugPrint('_onTap: result is null — aborting navigation');
        return;
      }

      print('patinet DOB ${result.referralData.patientDob }');
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OasisFormMapper(
            form: PatientForm(
              formID: result.formId,
              formName: result.formName,
              fillStatus: result.status,
              subForms: result.subForms
                  .map((e) => PatientSubForm(
                formID: result.formId,
                subFormID: e.id,
                subFormName: e.subFormName,
                patientFormID: result.patientFormId,
                fillStatus: e.isFilled,
                commentCount: e.comment_count
              ))
                  .toList(),
            ),
            subForm: PatientSubForm(
              formID: result.formId,
              subFormID: result.subForms.isNotEmpty ? result.subForms.first.id : 0,
              subFormName: result.subForms.isNotEmpty ? result.subForms.first.subFormName : '',
              patientFormID: result.patientFormId,
              commentCount: result.subForms.isNotEmpty ? result.subForms.first.comment_count : 0,
              fillStatus: result.subForms.isNotEmpty ? result.subForms.first.isFilled : false,
            ),
            patient: ChartPatientReferral(
              patientId: ptId,
              firstName: result.referralData.patientFirstname,
              lastName: result.referralData.patientLastname,
              contactNumber: result.referralData.patientPhone,
              address: result.referralData.patientAddress,
              imageUrl: result.referralData.patientImageUrl,
              gender: Gender(genderID: 1, genderName: 'Male'),
              dateOfBirth: DateTime.tryParse(result.referralData.patientDob ?? '') ?? DateTime.now(),
              chartNo: result.referralData.patientChartNo,
              episodes: [],
            ),
            appBarString: 'EMR - Clinical',
            userRole: userRole,
          ),
        ),
      );
    } catch (e, stack) {
      debugPrint('_onTap error: $e\n$stack');
      if (mounted) setState(() => _isStartingVisit = false);
    }
  }

  // ── Start visit handler ──────────────────────────────────────────────────

  Future<void> _handleStartVisit() async {
    setState(() => _isStartingVisit = true);

    final result = await patchStartVisit(
      context: context,
      visitId: widget.visitData.visitId,
      onWay: true,
      visitTypeData: widget.visitType == null ? "" : widget.visitType!,
      isLastVisit: widget.visitData.isSecoundLastEpisodeVisit == true ? true : false,
      lateStartReason: widget.visitData.lateStartReason,
    );

    if (!mounted) return;
    setState(() => _isStartingVisit = false);

    if (result.success) {
      _onTap(
        patientFormId: result.ptFormId!,
        ptId: result.ptId!,
        chartNo: widget.visitData.patient.ptChartNo,
      );

    } else {
      showDialog(
        context: context,
        builder: (_) => EMRFailedPopup(
          title: "Couldn't start visit",
          message: result.message,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dialog = DialogueTemplateNoButtonsColoum(
      title: 'View Start Visit',
      width: 400,
      height: 445, // room for a 2-line summary
      body: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              // ── Patient Details label ─────────────────────────────────
              const Text(
                'Patient Details',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 12),

              // ── Avatar + Name / DOB / Summary ─────────────────────────
              Row(
                children: [
                  _patient.ptImgUrl.isNotEmpty
                      ? EmrFadeInImage(
                    url: _patient.ptImgUrl,
                    size: 44,
                    error: const CircleAvatar(
                      radius: 22,
                      backgroundColor: Color(0xFF4CAF93),
                    ),
                  )
                      : CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF4CAF93),
                    child: Text(_initials,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                  const SizedBox(width: 10),
                  // Expanded: long names / summaries wrap or ellipsize
                  // instead of overflowing the 400px dialog.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fullName.isNotEmpty ? _fullName : '--',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: Colors.black87),
                        ),
                        const SizedBox(height: 4),
                        Text(_dob,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54)),
                        const SizedBox(height: 4),
                        Tooltip(
                          message: _patient.ptSummary,
                          child: Text(
                            _patient.ptSummary.isNotEmpty
                                ? _patient.ptSummary
                                : '--',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Address + MRN ─────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Icon(Icons.location_on_outlined,
                            size: 16, color: ColorManager.blueprime),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _patient.ptAddress.isNotEmpty
                                ? _patient.ptAddress
                                : 'No address on file',
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Expanded(flex: 1, child: SizedBox()),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('MRN:',
                            style: TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        Text(
                          _patient.ptMRN > 0
                              ? _patient.ptMRN.toString()
                              : '--',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              // ── Visit Date/Time + Type ─────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Icon(Icons.access_time,
                            size: 16, color: ColorManager.blueprime),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_formattedDate,
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.black87)),
                              Text(_formattedTimeRange,
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.black87)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Expanded(flex: 1, child: SizedBox()),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Type of Visit:',
                            style: TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        Text(
                          _updatedVisitType?.typeOfVisit ??
                              (widget.visitData.typeOfVisitName.isNotEmpty
                                  ? widget.visitData.typeOfVisitName
                                  : '--'),
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Note section ──────────────────────────────────────────
              Text(
                'Note',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.redd),
              ),
              const SizedBox(height: 6),
              Text(
                'Patient MR#: ${_patient.ptMRN > 0 ? _patient.ptMRN : '--'}'
                    '\n${_patient.ptMedicalNote.isNotEmpty ? _patient.ptMedicalNote : 'No medical note available.'}',
                style:
                const TextStyle(fontSize: 12, color: Colors.black87),
              ),
              const SizedBox(height: 20),

              // ── Confirmation question ─────────────────────────────────
              const Center(
                child: Text(
                  'Do you really want to continue this patient?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 20),

              // ── Buttons ───────────────────────────────────────────────
              LayoutBuilder(
                builder: (context, constraints) {
                  final stack = constraints.maxWidth <
                      (widget.allowChangeVisitType ? 330 : 180);
                  final buttons = Flex(
                    direction: stack ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      // Cancel
                      Flexible(
                        flex: stack ? 0 : 1,
                        fit: FlexFit.tight,
                        child: OutlinedButton(
                          onPressed: _isStartingVisit
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: ColorManager.blueprime),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: ColorManager.blueprime,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),

                      // Yes — calls patchStartVisit
                      Flexible(
                        flex: stack ? 0 : 1,
                        fit: FlexFit.tight,
                        child: ElevatedButton(
                          onPressed:
                              _isStartingVisit ? null : _handleStartVisit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorManager.blueprime,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: _isStartingVisit
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Yes',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                        ),
                      ),
                      if (widget.allowChangeVisitType)
                        Flexible(
                          flex: stack ? 0 : 1,
                          fit: FlexFit.tight,
                          child: ElevatedButton(
                            onPressed: _isStartingVisit
                                ? null
                                : _showChangeVisitTypeConfirm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ColorManager.blueprime,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: const Text(
                              'Change Visit Type',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  );
                  return stack ? buttons : IntrinsicHeight(child: buttons);
                },
              ),
            ],
          ),
        ),
      ],
    );
    return Visibility(
      visible: !_isChangingVisitType,
      maintainState: true,
      child: dialog,
    );
  }

  Future<void> _showChangeVisitTypeConfirm() async {
    if (_isChangingVisitType || _isStartingVisit) return;
    setState(() => _isChangingVisitType = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (dialogContext) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: SizedBox(
            width: 300,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(dialogContext, false),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Are you sure you want to change the visit type?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: ColorManager.blueprime),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: Text(
                          'No',
                          style: TextStyle(
                            color: ColorManager.blueprime,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ColorManager.blueprime,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        child: const Text(
                          'Yes',
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (!mounted || confirmed != true) return;

      // Only the visit types this clinician's discipline does, and no orders / non-visit notes.
      final visitListFuture = getVisitList(context).then(
        (all) => changeableVisitTypes(
          all,
          employeeTypeId: widget.visitData.employeeTypeId,
        ),
      );
      final updatedType = await showDialog<VisitListData>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (_) => _ChangeVisitTypeDialog(
          currentVisitTypeId:
              _updatedVisitType?.visitId ??
              (widget.visitData.typeOfVisitId > 0
                  ? widget.visitData.typeOfVisitId
                  : widget.visitData.visitType),
          currentVisitType:
              _updatedVisitType?.typeOfVisit ??
              widget.visitData.typeOfVisitName,
          visitId: widget.visitData.visitId,
          ptId: widget.visitData.patient.ptId,
          visitListFuture: visitListFuture,
        ),
      );
      if (!mounted || updatedType == null) return;

      setState(() => _updatedVisitType = updatedType);
    } finally {
      if (mounted) setState(() => _isChangingVisitType = false);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _ChangeVisitTypeDialog extends StatefulWidget {
  final int currentVisitTypeId;
  final String currentVisitType;
  final int visitId;
  final int ptId;
  final Future<List<VisitListData>> visitListFuture;
  const _ChangeVisitTypeDialog({
    required this.currentVisitTypeId,
    required this.currentVisitType,
    required this.visitId,
    required this.ptId,
    required this.visitListFuture,
  });

  @override
  State<_ChangeVisitTypeDialog> createState() => _ChangeVisitTypeDialogState();
}

class _ChangeVisitTypeDialogState extends State<_ChangeVisitTypeDialog> {
  VisitListData? _selection;
  bool _isLoading = false;

  Future<void> _onSubmit(VisitListData selection) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final result = await updatePatientVisit(
        context,
        widget.visitId.toString(),
        widget.ptId,
        selection.visitId,
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (result.success) {
        Navigator.pop(context, selection);
      } else {
        await showDialog<void>(
          context: context,
          builder: (_) =>
              EMRFailedPopup(title: 'Failed', message: result.message),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AbsorbPointer(
        absorbing: _isLoading,
        child: DialogueTemplateNoButtonsColoum(
          title: 'Change Visit Type',
          width: 400,
          height: 255,
          body: [
            const Text(
              'Visit Type',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            FutureBuilder<List<VisitListData>>(
              future: widget.visitListFuture,
              builder: (context, snapshot) {
                final list = snapshot.data ?? const <VisitListData>[];
                final loading =
                    snapshot.connectionState == ConnectionState.waiting;
                final selection =
                    _selection ??
                    list
                        .where(
                          (item) => item.visitId == widget.currentVisitTypeId,
                        )
                        .firstOrNull ??
                    list
                        .where(
                          (item) => item.typeOfVisit == widget.currentVisitType,
                        )
                        .firstOrNull;
                return Column(
                  children: [
                    VisitTypeDropdown(
                      hintText: loading
                          ? 'Loading...'
                          : list.isEmpty
                          ? 'No visit types found'
                          : selection?.typeOfVisit ?? 'Select',
                      items: list,
                      selectedVisitId: selection?.visitId,
                      height: 32,
                      onChanged: (visitId, _) {
                        setState(() {
                          _selection = list.firstWhere(
                            (item) => item.visitId == visitId,
                          );
                        });
                      },
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _isLoading || selection == null
                          ? null
                          : () => _onSubmit(selection),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorManager.blueprime,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 10,
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Submit',
                              style: TextStyle(fontSize: 13),
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ── Visit Type Dropdown ───────────────────────────────────────────────────────
class VisitTypeDropdown extends StatefulWidget {
  final String hintText;
  final List<VisitListData> items;
  final int? selectedVisitId;
  final void Function(int visitId, String typeOfVisit)? onChanged;
  final double? height;
  final double? width;

  const VisitTypeDropdown({
    Key? key,
    required this.hintText,
    required this.items,
    this.selectedVisitId,
    this.onChanged,
    this.height,
    this.width,
  }) : super(key: key);

  @override
  State<VisitTypeDropdown> createState() => _VisitTypeDropdownState();
}

class _VisitTypeDropdownState extends State<VisitTypeDropdown> {
  String? _selectedLabel;

  void _showDropdownDialog() async {
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final int itemCount = widget.items.length;
    const itemHeight = 48.0;
    final double maxHeight = itemCount > 4
        ? itemHeight * 4
        : itemHeight * itemCount;

    final result = await showDialog<VisitListData>(
      context: context,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (BuildContext context) {
        final media = MediaQuery.of(context);
        final spaceBelow =
            media.size.height -
            media.viewPadding.bottom -
            offset.dy -
            size.height;
        final spaceAbove = offset.dy - media.viewPadding.top;
        final openAbove = spaceBelow < maxHeight && spaceAbove > spaceBelow;
        final menuHeight = (openAbove ? spaceAbove : spaceBelow)
            .clamp(0.0, maxHeight)
            .toDouble();
        return Stack(
          children: [
            Positioned(
              left: offset.dx,
              top: openAbove ? offset.dy - menuHeight : offset.dy + size.height,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  width: widget.width ?? size.width,
                  constraints: BoxConstraints(maxHeight: menuHeight),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: itemCount,
                    itemBuilder: (context, index) {
                      final item = widget.items[index];
                      return ListTile(
                        selected: item.visitId == widget.selectedVisitId,
                        title: Text(
                          item.typeOfVisit,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                        onTap: () => Navigator.of(context).pop(item),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (mounted && result != null) {
      setState(() => _selectedLabel = result.typeOfVisit);
      widget.onChanged?.call(result.visitId, result.typeOfVisit);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: widget.height ?? AppSize.s31),
      child: GestureDetector(
        onTap: widget.items.isEmpty ? null : _showDropdownDialog,
        child: Container(
          padding: const EdgeInsets.only(
            bottom: 3,
            top: 5,
            left: 12,
            right: 10,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _selectedLabel ?? widget.hintText,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                ),
              ),
              Icon(Icons.arrow_drop_down, color: ColorManager.blueprime),
            ],
          ),
        ),
      ),
    );
  }
}