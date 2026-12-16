import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/alert_manager/alert_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// Add Alert / Edit Alert form for one tab of EMR → patient → Alerts: only
/// the alert text (the tab is the alert type).
///
/// [alertType] is the tab: 'patient' | 'visit' | 'discipline'. Visit alerts
/// need a visit and discipline alerts a discipline. Pass [alert] to edit an
/// existing alert (the tab and the visit/discipline can't change then).
/// Pops `true` once the alert is saved, so the screen reloads the tab.
class AddAlertPopup extends StatefulWidget {
  final int ptId;
  final String alertType;
  final int? episodeId;
  final ClinicianAlertData? alert;

  const AddAlertPopup({
    super.key,
    required this.ptId,
    required this.alertType,
    this.episodeId,
    this.alert,
  });

  @override
  State<AddAlertPopup> createState() => _AddAlertPopupState();
}

class _AddAlertPopupState extends State<AddAlertPopup> {
  final _body = TextEditingController();

  AlertTargets? _targets;
  bool _loadingTargets = false;

  int? _visitId;
  int? _disciplineId;
  PlatformFile? _file;

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.alert != null;
  bool get _needsVisit => widget.alertType == 'visit';
  bool get _needsDiscipline => widget.alertType == 'discipline';

  @override
  void initState() {
    super.initState();
    final a = widget.alert;
    if (a != null) {
      _body.text = a.alertBody.trim().isNotEmpty ? a.alertBody : a.alertHeading;
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    if (!_isEdit && (_needsVisit || _needsDiscipline)) {
      setState(() => _loadingTargets = true);
      final targets =
          await getAlertTargets(context: context, patientId: widget.ptId);
      if (!mounted) return;
      setState(() {
        _targets = targets;
        _loadingTargets = false;
      });
    }
  }

  Future<void> _pickFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'pdf'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty || !mounted) return;
    final f = picked.files.first;
    if (f.size > 10 * 1024 * 1024) {
      setState(() => _error = 'The file can be at most 10 MB');
      return;
    }
    setState(() {
      _file = f;
      _error = null;
    });
  }

  String? _validate() {
    if (!_isEdit && _needsVisit && _visitId == null) {
      return 'Pick the visit this alert is about';
    }
    if (!_isEdit && _needsDiscipline && _disciplineId == null) {
      return 'Pick the discipline this alert is about';
    }
    final body = _body.text.trim();
    if (body.isEmpty) return 'Enter the alert text';
    if (body.length > 2000) return 'The alert text can be at most 2000 characters';
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final body = _body.text.trim();
    final a = widget.alert;
    final result = a == null
        ? await createAlert(
            context: context,
            patientId: widget.ptId,
            alertType: widget.alertType,
            alertBody: body,
            episodeId: widget.episodeId,
            visitId: _needsVisit ? _visitId : null,
            disciplineId: _needsDiscipline ? _disciplineId : null,
          )
        : await patchAlert(
            context: context,
            alertId: a.alertId,
            updatedAt: a.updatedAt,
            alertBody: body != a.alertBody ? body : null,
          );
    if (!mounted) return;
    if (!result.success) {
      setState(() {
        _saving = false;
        _error = result.message;
      });
      return;
    }

    // The attachment goes up once the alert exists.
    final file = _file;
    final created = result.data;
    final alertId = a?.alertId ??
        (created is Map ? (created['alert_id'] as num?)?.toInt() : null);
    String? uploadProblem;
    if (file != null && alertId != null) {
      final up = await uploadAlertAttachment(
        context: context,
        alertId: alertId,
        fileName: file.name,
        bytes: file.bytes,
        filePath: file.bytes == null ? file.path : null,
      );
      if (!up.success) uploadProblem = up.message;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(uploadProblem == null
            ? (a == null ? 'Alert added' : 'Alert updated')
            : 'Alert saved, but the file was not attached: $uploadProblem'),
        backgroundColor: uploadProblem == null ? Colors.green : Colors.orange,
      ),
    );
    Navigator.of(context).pop(true);
  }

  // ── UI ──────────────────────────────────────────────────────────────────

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: FontSize.s12, color: ColorManager.grey),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: ColorManager.mediumgrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: ColorManager.blueprime),
        ),
      );

  Widget _label(String text, {bool required = true}) => Padding(
        padding: const EdgeInsets.only(bottom: AppPadding.p5),
        child: Text.rich(TextSpan(
          text: text,
          style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w600,
            color: ColorManager.darkgrey,
          ),
          children: [
            if (required)
              const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
          ],
        )),
      );

  Widget _dropdown<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) =>
      DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        decoration: _decoration(hint),
        hint: Text(hint,
            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.grey)),
        style: TextStyle(fontSize: FontSize.s12, color: ColorManager.textBlack),
        items: items,
        onChanged: _saving ? null : onChanged,
      );

  Widget _field(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p10, vertical: AppPadding.p5),
        child: child,
      );

  Widget _targetField() {
    final a = widget.alert;
    if (_isEdit) {
      // The visit / discipline of an existing alert can't change.
      final text = _needsVisit
          ? [a?.visitType, a?.visitTypeName].whereType<String>().join(' · ')
          : a?.discipline ?? '';
      return _field(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(_needsVisit ? 'Visit' : 'Discipline', required: false),
          Text(orEmpty(text),
              style: TextStyle(
                  fontSize: FontSize.s12, color: ColorManager.textBlack)),
        ],
      ));
    }
    if (_loadingTargets) {
      return _field(const EmrPanelShimmer(kind: EmrSkeleton.lines, count: 1, height: 56, padding: EdgeInsets.zero));
    }
    final targets = _targets;
    if (targets == null) {
      return _field(Text(
        "Couldn't load this patient's ${_needsVisit ? 'visits' : 'disciplines'}.",
        style: TextStyle(fontSize: FontSize.s12, color: Colors.red.shade700),
      ));
    }
    if (_needsVisit) {
      return _field(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Visit'),
          _dropdown<int>(
            hint: targets.visits.isEmpty ? 'No visits yet' : 'Select visit',
            value: _visitId,
            items: [
              for (final v in targets.visits)
                DropdownMenuItem(
                    value: v.visitId,
                    child: Text(v.label, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _visitId = v),
          ),
        ],
      ));
    }
    return _field(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Discipline'),
        _dropdown<int>(
          hint: targets.disciplines.isEmpty
              ? 'No disciplines on the care team'
              : 'Select discipline',
          value: _disciplineId,
          items: [
            for (final d in targets.disciplines)
              DropdownMenuItem(
                value: d.disciplineId,
                child: Text(
                  d.abbreviation == null || d.abbreviation!.isEmpty
                      ? d.name
                      : '${d.name} (${d.abbreviation})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) => setState(() => _disciplineId = v),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplate(
      width: AppSize.s450,
      height: 480,
      isScrollable: true,
      title: _isEdit ? 'Edit Alert' : 'Add Alert',
      body: [
        if (_needsVisit || _needsDiscipline) _targetField(),
        _field(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Alert'),
            TextField(
              controller: _body,
              enabled: !_saving,
              maxLength: 2000,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              style: const TextStyle(fontSize: FontSize.s12),
              decoration: _decoration('Write the alert for the care team'),
            ),
          ],
        )),
        if (!_isEdit)
          _field(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Attachment (photo or PDF)', required: false),
              InkWell(
                onTap: _saving ? null : _pickFile,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: _decoration(''),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _file?.name ?? 'Choose a file (max 10 MB)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: FontSize.s12,
                            color: _file == null
                                ? ColorManager.grey
                                : ColorManager.textBlack,
                          ),
                        ),
                      ),
                      if (_file != null)
                        InkWell(
                          onTap: () => setState(() => _file = null),
                          child: const Icon(Icons.close, size: 16),
                        )
                      else
                        const Icon(Icons.file_upload_outlined, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          )),
        if (_error != null)
          _field(Text(_error!,
              style: TextStyle(
                  fontSize: FontSize.s12, color: Colors.red.shade700))),
      ],
      bottomButtons: _saving
          ? const SizedBox(
              height: 36,
              width: 36,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : CustomElevatedButton(
              onPressed: _submit,
              text: _isEdit ? 'Save' : 'Submit',
            ),
    );
  }
}
