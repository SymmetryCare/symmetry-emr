import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/my_task_order_tab_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/my_task_order_tab_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/sucess_failed_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_my_tasks/widgets/widgets/const_oasis_navigation.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';

/// Clinical Manager → My Tasks → Visit Notes (checklist 4.2; client calls 22
/// and 28 Dec 2026): the clinician's set share of visit notes given to this
/// Clinical Manager. Notes are already completed and billable; the review is
/// optional. Reviewed closes it; a problem goes back to the clinician's
/// Needs Correction list, and the corrected note comes back here.
class TasksVisitNotesScreen extends StatefulWidget {
  const TasksVisitNotesScreen({super.key});

  @override
  State<TasksVisitNotesScreen> createState() => _TasksVisitNotesScreenState();
}

class _TasksVisitNotesScreenState extends State<TasksVisitNotesScreen> {
  bool _reviewedTab = false;
  bool _isLoading = false;
  List<PhysicianOrderData> _rows = [];
  final Set<int> _busy = {};

  // Filters: search (patient, clinician, visit note) and status.
  String _search = '';
  String _statusFilter = 'All';
  static const Map<String, String?> _statusFilters = {
    'All': null,
    'Completed': 'COMPLETED',
    'With clinician for correction': 'SENT_FOR_CORRECTION',
    'Corrected': 'CORRECTED',
  };

  List<PhysicianOrderData> get _visibleRows {
    final q = _search.trim().toLowerCase();
    final status = _statusFilters[_statusFilter];
    return _rows.where((r) {
      if (status != null && r.status != status) return false;
      if (q.isEmpty) return true;
      return r.patient.name.toLowerCase().contains(q) ||
          r.clinician.name.toLowerCase().contains(q) ||
          r.formType.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final result = await getMyTasksList(
      context,
      page: 1,
      limit: 99999,
      tab: _reviewedTab ? 'visit_notes_reviewed' : 'visit_notes',
    );
    if (!mounted) return;
    setState(() {
      _rows = result.data ?? [];
      _isLoading = false;
    });
  }

  Future<void> _showResult(bool success, String message) async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (_) => success
          ? EMRSuccessPopup(title: 'Success', message: message)
          : EMRFailedPopup(title: 'Failed', message: message),
    );
  }

  Future<void> _markReviewed(PhysicianOrderData item) async {
    setState(() => _busy.add(item.patientFormId));
    final res = await markVisitNoteReviewed(context, item.patientFormId);
    if (!mounted) return;
    setState(() => _busy.remove(item.patientFormId));
    await _showResult(res.success, res.message);
    if (res.success) _load();
  }

  Future<void> _sendBack(PhysicianOrderData item) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send for correction'),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: controller,
            maxLines: 4,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'What should the clinician correct?',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.pop(ctx, controller.text.trim());
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;
    setState(() => _busy.add(item.patientFormId));
    final res = await sendVisitNoteForCorrection(context, item.patientFormId, note);
    if (!mounted) return;
    setState(() => _busy.remove(item.patientFormId));
    await _showResult(res.success, res.message);
    if (res.success) _load();
  }

  static String _statusLabel(String status) => switch (status) {
        'COMPLETED' => 'Completed',
        'SENT_FOR_CORRECTION' => 'With clinician for correction',
        'CORRECTED' => 'Corrected',
        'UNDER_QA_REVIEW' => 'With QA',
        _ => status.replaceAll('_', ' '),
      };

  Widget _header(String text, int flex) => Expanded(
        flex: flex,
        child: Text(text,
            style: TextStyle(fontSize: FontSize.s12, fontWeight: FontWeight.w600, color: ColorManager.mediumgrey)),
      );

  Widget _cell(String text, int flex) => Expanded(
        flex: flex,
        child: Text(text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: FontSize.s12, color: Colors.black87)),
      );

  Widget _segment(String label, bool reviewed) {
    final active = _reviewedTab == reviewed;
    return InkWell(
      onTap: () {
        if (active) return;
        setState(() => _reviewedTab = reviewed);
        _load();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active ? ColorManager.blueprime : Colors.white,
          border: Border.all(color: ColorManager.blueprime),
          borderRadius: BorderRadius.circular(AppSize.s4),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : ColorManager.blueprime,
            )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _segment('To review', false),
              const SizedBox(width: 8),
              _segment('Reviewed', true),
              const SizedBox(width: 12),
              ReloadIconButton(onTap: _load),
              const SizedBox(width: 16),
              SizedBox(
                width: 240,
                height: 34,
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  style: const TextStyle(fontSize: FontSize.s12),
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.search, size: 18),
                    hintText: 'Patient, clinician or note',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _statusFilter,
                underline: const SizedBox.shrink(),
                style: const TextStyle(fontSize: FontSize.s12, color: Colors.black87),
                items: _statusFilters.keys
                    .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                    .toList(),
                onChanged: (v) => setState(() => _statusFilter = v ?? 'All'),
              ),
              const Spacer(),
              Text(
                'Visit notes are already completed and billable. Your review is optional.',
                style: TextStyle(fontSize: FontSize.s11, color: ColorManager.mediumgrey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              _header('Patient', 3),
              _header('Visit note', 3),
              _header('Clinician', 3),
              _header('Date', 2),
              _header('Status', 3),
              _header('', 4),
            ]),
          ),
          const Divider(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _visibleRows.isEmpty
                    ? Center(
                        child: Text(
                          _reviewedTab ? 'No reviewed visit notes yet.' : 'No visit notes to review.',
                          style: TextStyle(fontSize: FontSize.s13, color: ColorManager.mediumgrey),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _visibleRows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final item = _visibleRows[i];
                          final busy = _busy.contains(item.patientFormId);
                          final waitingForClinician = item.status == 'SENT_FOR_CORRECTION';
                          return InkWell(
                            onTap: () => formNavigation(
                              context: context,
                              patientFormId: item.patientFormId,
                              ptId: item.patient.ptId,
                              chartNo: item.patient.chartNo,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(children: [
                                _cell(item.patient.name, 3),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    item.formType,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: FontSize.s12,
                                      color: ColorManager.blueprime,
                                      decoration: TextDecoration.underline,
                                      decorationColor: ColorManager.blueprime,
                                    ),
                                  ),
                                ),
                                _cell(item.clinician.name, 3),
                                _cell(item.formDate, 2),
                                _cell(_statusLabel(item.status), 3),
                                Expanded(
                                  flex: 4,
                                  child: _reviewedTab
                                      ? const SizedBox.shrink()
                                      : busy
                                          ? const Align(
                                              alignment: Alignment.centerLeft,
                                              child: SizedBox(
                                                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                                            )
                                          : Row(children: [
                                              OutlinedButton(
                                                onPressed: waitingForClinician ? null : () => _markReviewed(item),
                                                child: const Text('Reviewed'),
                                              ),
                                              const SizedBox(width: 8),
                                              TextButton(
                                                onPressed: waitingForClinician ? null : () => _sendBack(item),
                                                child: Text('Send for correction',
                                                    style: TextStyle(color: waitingForClinician ? Colors.grey : ColorManager.redDark)),
                                              ),
                                            ]),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
