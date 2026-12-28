import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/alert_manager/alert_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/alert_data/alart_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/todays_visit_alert_flip.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/visit_details_alerts_section.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/constant_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets/add_alert_popup.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';

/// The three tabs on the Alerts screen, in display order.
enum PatientAlertTab {
  patient('Patient Alerts', VisitAlertKind.patient),
  visit('Visit Alerts', VisitAlertKind.visit),
  discipline('Discipline Alerts', VisitAlertKind.discipline);

  const PatientAlertTab(this.label, this.kind);
  final String label;
  final VisitAlertKind kind;

  /// Value sent as `alertType` to the API.
  String get apiType => kind.apiType;
}

/// Patients → {patient} → Alerts. Opened from the "Alerts" button on the
/// patient details header. Shows Patient / Visit / Discipline alert tabs.
class PatientsAlertsScreen extends StatefulWidget {
  final int ptId;

  /// Rows to show instead of calling the API (tests / sample data).
  final Map<PatientAlertTab, List<ClinicianAlertData>>? alertsOverride;

  const PatientsAlertsScreen({
    super.key,
    required this.ptId,
    this.alertsOverride,
  });

  @override
  State<PatientsAlertsScreen> createState() => _PatientsAlertsScreenState();
}

class _PatientsAlertsScreenState extends State<PatientsAlertsScreen> {
  PatientAlertTab _tab = PatientAlertTab.patient;

  /// Loaded rows per tab, so switching back does not refetch.
  final Map<PatientAlertTab, List<ClinicianAlertData>> _alerts = {};
  final Map<PatientAlertTab, Object> _loading = {};
  final Set<PatientAlertTab> _failed = {};

  Map<PatientAlertTab, List<ClinicianAlertData>>? get _override =>
      widget.alertsOverride;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch(_tab));
  }

  Future<void> _fetch(PatientAlertTab tab, {bool force = false}) async {
    final override = _override;
    if (override != null) {
      setState(() => _alerts[tab] = alertHistory(override[tab] ?? const []));
      return;
    }
    if (!force && (_alerts.containsKey(tab) || _loading.containsKey(tab))) return;

    final request = Object();
    setState(() {
      _loading[tab] = request;
      _failed.remove(tab);
    });
    final result = await getAlertsByPatient(
      context: context,
      patientId: widget.ptId,
      alertType: tab.apiType,
    );
    if (!mounted || _loading[tab] != request) return;
    setState(() {
      _loading.remove(tab);
      if (result == null) {
        _failed.add(tab);
        _alerts.remove(tab);
      } else {
        _alerts[tab] = alertHistory(result);
      }
    });
  }

  void _selectTab(PatientAlertTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    _fetch(tab);
  }

  Future<void> _deleteAlert(ClinicianAlertData alert) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmPopup(
        title: 'Delete alert?',
        message: 'This alert will be removed for this patient.',
        confirmText: 'Delete',
        danger: true,
        onCancel: () => Navigator.pop(dialogContext, false),
        onConfirm: () => Navigator.pop(dialogContext, true),
      ),
    );
    if (confirm != true || !mounted) return;

    if (_override != null) {
      // Sample data: just drop the row locally.
      setState(() => _alerts[_tab]?.removeWhere((a) => a.alertId == alert.alertId));
      return;
    }

    final result = await deleteAlert(context: context, alertId: alert.alertId);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => result.success
          ? const StatusPopup.success('The alert has been deleted.', title: 'Deleted')
          : StatusPopup.error(result.message, title: "Couldn't delete alert"),
    );
    if (result.success) _fetch(_tab, force: true);
  }

  Future<void> _editAlert(ClinicianAlertData alert) async {
    if (_override != null) return; // sample/test data: nothing to save to
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AddAlertPopup(
        ptId: widget.ptId,
        alertType: _tab.apiType,
        alert: alert,
      ),
    );
    if (saved == true && mounted) _fetch(_tab, force: true);
  }

  Future<void> _addAlert() async {
    if (_override != null) return;
    final savedKind = await showDialog<VisitAlertKind>(
      context: context,
      builder: (_) => AddVisitAlertDialog(
        patientId: widget.ptId,
        initialKind: _tab.kind,
      ),
    );
    if (savedKind == null || !mounted) return;
    final savedTab =
        PatientAlertTab.values.firstWhere((tab) => tab.kind == savedKind);
    setState(() => _tab = savedTab);
    await _fetch(savedTab, force: true);
  }

  @override
  Widget build(BuildContext context) {
    final nav = context.read<EMRNavigationController>();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PatientBackButtonEMR(onTap: nav.closeAlerts),
          PatientBreadcrumbEMR(
            patientName: nav.selectedPatient?.name ?? '',
            current: 'Alerts',
            onPatients: () {
              nav.closeAlerts();
              nav.closePatientDetail();
            },
            onPatient: nav.closeAlerts,
          ),
          Center(
            child: _AlertTabs(selected: _tab, onSelect: _selectTab),
          ),
          const SizedBox(height: AppSize.s24),
          Expanded(
            child: EmrLoadSwitch(
              loading: _loading.containsKey(_tab) && !_alerts.containsKey(_tab),
              skeleton: const Center(
                child: SizedBox(
                  width: 560,
                  child: EmrPanelShimmer(kind: EmrSkeleton.rows, count: 5, padding: EdgeInsets.zero),
                ),
              ),
              builder: (_) => _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final tab = _tab;

    final alerts = _alerts[tab] ?? const <ClinicianAlertData>[];
    final failed = _failed.contains(tab);
    // Every alert here is about this patient; the API sends no name.
    final patientName =
        context.read<EMRNavigationController>().selectedPatient?.name ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppPadding.p20),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: tab == PatientAlertTab.visit ? 580 : 560,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failed)
                _EmptyMessage(
                  text: "Couldn't load alerts.",
                  actionLabel: 'Try again',
                  onAction: () => _fetch(tab, force: true),
                )
              else if (alerts.isEmpty)
                _EmptyMessage(text: 'No ${tab.label.toLowerCase()} yet.')
              else
                for (var i = 0; i < alerts.length; i++)
                  tab == PatientAlertTab.visit
                      ? _VisitAlertRow(
                          alert: alerts[i],
                          patientName: patientName,
                          onEdit: () => _editAlert(alerts[i]),
                          onDelete: () => _deleteAlert(alerts[i]),
                        )
                      : _AlertCard(
                          index: i + 1,
                          alert: alerts[i],
                          patientName: patientName,
                          showDisciplineBadge: tab == PatientAlertTab.discipline,
                          onEdit: () => _editAlert(alerts[i]),
                          onDelete: () => _deleteAlert(alerts[i]),
                        ),
              const SizedBox(height: AppSize.s40),
              Center(child: _AddAlertButton(onPressed: _addAlert)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tabs ──────────────────────────────────────────────────────────────────────
class _AlertTabs extends StatelessWidget {
  final PatientAlertTab selected;
  final ValueChanged<PatientAlertTab> onSelect;

  const _AlertTabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final tab in PatientAlertTab.values)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(tab),
              child: Container(
                width: 130,
                padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 2,
                      color: tab == selected
                          ? ColorManager.bluebottom
                          : Colors.transparent,
                    ),
                  ),
                ),
                child: Text(
                  tab.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: tab == selected
                        ? ColorManager.bluebottom
                        : ColorManager.darkgrey,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Patient / Discipline alert card ───────────────────────────────────────────
class _AlertCard extends StatelessWidget {
  final int index;
  final ClinicianAlertData alert;
  final String patientName;
  final bool showDisciplineBadge;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AlertCard({
    required this.index,
    required this.alert,
    required this.patientName,
    required this.showDisciplineBadge,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final clinician = alert.clinicians.isEmpty ? null : alert.clinicians.first;
    final badge = showDisciplineBadge
        ? (alert.disciplineAbbreviation?.isNotEmpty == true
            ? alert.disciplineAbbreviation!
            : clinician?.abbreviation ?? '')
        : clinician?.abbreviation ?? '';

    return ListViewContainerConstantEMR(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              vertical: AppPadding.p10, horizontal: AppPadding.p14),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                child: Text(
                  'Alert #$index:',
                  style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.darkgrey,
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PatientName(patientName),
                    // A new alert has no clinician yet: only the patient.
                    if (clinician != null) ...[
                      const SizedBox(height: 2),
                      _ClinicianChip(clinician: clinician, badge: badge),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: _AlertText(alert: alert),
              ),
              if (alert.alertResolve) ...[
                const SizedBox(width: AppSize.s8),
                AlertReviewedBadge(alert: alert),
              ],
              // A reviewed alert is history: it can be deleted, not edited.
              _RowActions(
                onEdit: alert.alertResolve ? null : onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Visit alert row ───────────────────────────────────────────────────────────
class _VisitAlertRow extends StatelessWidget {
  final ClinicianAlertData alert;
  final String patientName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VisitAlertRow({
    required this.alert,
    required this.patientName,
    required this.onEdit,
    required this.onDelete,
  });

  static DateTime? _parse(String? v) =>
      (v == null || v.isEmpty) ? null : DateTime.tryParse(v)?.toLocal();

  @override
  Widget build(BuildContext context) {
    final clinician = alert.clinicians.isEmpty ? null : alert.clinicians.first;
    final from = _parse(alert.visiteDateTimeFrom);
    final to = _parse(alert.visitDateTimeTo);
    final time = DateFormat('h:mma');
    final date = from == null ? '' : DateFormat('MM/dd/yyyy').format(from);
    final range = from == null
        ? ''
        : to == null
            ? time.format(from)
            : '${time.format(from)}-${time.format(to)}';
    final textStyle = TextStyle(
      fontSize: FontSize.s12,
      fontWeight: FontWeight.w500,
      color: ColorManager.darkgrey,
    );

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ColorManager.cream)),
      ),
      padding: const EdgeInsets.only(top: AppPadding.p8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _VisitTypeStrip(type: alert.visitType),
            const SizedBox(width: AppSize.s10),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
                child: Row(
                  children: [
                    if (clinician != null)
                      _ClinicianAvatar(
                          clinician: clinician, badge: clinician.abbreviation),
                    const SizedBox(width: AppSize.s10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _PatientName(patientName),
                          if (alert.visitNumber?.isNotEmpty == true)
                            Text(
                              'Visit# ${alert.visitNumber}',
                              style: TextStyle(
                                fontSize: FontSize.s11,
                                color: ColorManager.darkgrey,
                              ),
                            ),
                          if (clinician != null)
                            Text(
                              clinician.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: FontSize.s12,
                                fontWeight: FontWeight.w600,
                                color: ColorManager.darkgrey,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(date, style: textStyle),
              ),
            ),
            Expanded(
              flex: 4,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(range, style: textStyle),
              ),
            ),
            Expanded(
              flex: 5,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _AlertText(alert: alert),
              ),
            ),
            if (alert.alertResolve) ...[
              const SizedBox(width: AppSize.s8),
              Center(child: AlertReviewedBadge(alert: alert)),
            ],
            _RowActions(
              onEdit: alert.alertResolve ? null : onEdit,
              onDelete: onDelete,
              size: AppSize.s20,
            ),
          ],
        ),
      ),
    );
  }
}

/// Coloured vertical strip with the rotated visit type (SOC, RECERT…).
class _VisitTypeStrip extends StatelessWidget {
  final String? type;
  const _VisitTypeStrip({this.type});

  static Color colorFor(String? type) {
    switch ((type ?? '').toUpperCase()) {
      case 'SOC':
        return const Color(0xFFF5A3A3);
      case 'RECERT':
        return const Color(0xFFF7CD8C);
      case 'ROC':
        return const Color(0xFFB9D7F2);
      case 'DC':
      case 'DISCHARGE':
        return const Color(0xFFC9C9C9);
      default:
        return const Color(0xFFD6E4F0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = (type ?? '').toUpperCase();
    return Container(
      width: 14,
      color: colorFor(type),
      alignment: Alignment.center,
      child: label.isEmpty
          ? null
          : RotatedBox(
              quarterTurns: 3,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 7,
                  fontWeight: FontWeight.w600,
                  color: ColorManager.darkgrey,
                ),
              ),
            ),
    );
  }
}

// ── Shared bits ───────────────────────────────────────────────────────────────
class _AlertText extends StatelessWidget {
  final ClinicianAlertData alert;
  const _AlertText({required this.alert});

  @override
  Widget build(BuildContext context) {
    final text =
        alert.alertBody.isNotEmpty ? alert.alertBody : alert.alertHeading;
    return Tooltip(
      message: text,
      waitDuration: const Duration(milliseconds: 500),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: FontSize.s11,
          color: ColorManager.darkgrey,
        ),
      ),
    );
  }
}

/// The patient the alert is about, first line of the name column.
class _PatientName extends StatelessWidget {
  final String name;
  const _PatientName(this.name);

  @override
  Widget build(BuildContext context) {
    if (name.trim().isEmpty) return const SizedBox.shrink();
    return Text(
      name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: FontSize.s12,
        fontWeight: FontWeight.w700,
        color: ColorManager.textBlack,
      ),
    );
  }
}

class _ClinicianChip extends StatelessWidget {
  final AlertClinician clinician;
  final String badge;
  const _ClinicianChip({required this.clinician, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ClinicianAvatar(clinician: clinician, badge: badge),
        const SizedBox(width: AppSize.s8),
        Expanded(
          child: Text(
            clinician.fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: FontSize.s12,
              fontWeight: FontWeight.w600,
              color: ColorManager.darkgrey,
            ),
          ),
        ),
      ],
    );
  }
}

/// Round photo (or initials) with a small discipline badge bottom-right.
class _ClinicianAvatar extends StatelessWidget {
  final AlertClinician clinician;
  final String badge;
  const _ClinicianAvatar({required this.clinician, required this.badge});

  static Color _badgeColor(AlertClinician c, String badge) {
    final hex = c.color.replaceFirst('#', '');
    if (hex.length == 6) {
      final v = int.tryParse('FF$hex', radix: 16);
      if (v != null) return Color(v);
    }
    switch (badge.toUpperCase()) {
      case 'PT':
      case 'PTA':
        return const Color(0xFFF28B82);
      case 'OT':
      case 'COTA':
        return const Color(0xFFF7B267);
      case 'ST':
        return const Color(0xFFB39DDB);
      case 'RN':
      case 'LVN':
      case 'LPN':
      default:
        return ColorManager.green;
    }
  }

  String get _initials {
    final parts = clinician.fullName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clinician.fullName.isNotEmpty
        ? clinician.fullName[0].toUpperCase()
        : '?';
  }

  @override
  Widget build(BuildContext context) {
    final hasImg = clinician.imgUrl.trim().isNotEmpty;
    // No photo (or it fails to load): initials on the discipline colour,
    // never white on light grey (that read as an empty circle).
    final initials = CircleAvatar(
      radius: 14,
      backgroundColor: _badgeColor(clinician, badge),
      child: Text(
        _initials,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
    return SizedBox(
      width: 32,
      height: 32,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          hasImg
              ? EmrFadeInImage(
                  url: clinician.imgUrl.trim(),
                  size: 28,
                  error: initials,
                )
              : initials,
          if (badge.isNotEmpty)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                constraints: const BoxConstraints(minWidth: 13, minHeight: 11),
                decoration: BoxDecoration(
                  color: _badgeColor(clinician, badge),
                  borderRadius: BorderRadius.circular(2),
                ),
                alignment: Alignment.center,
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 7,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RowActions extends StatelessWidget {
  /// Null for a reviewed alert: no Edit, only Delete.
  final VoidCallback? onEdit;
  final VoidCallback onDelete;
  final double size;

  const _RowActions({
    required this.onEdit,
    required this.onDelete,
    this.size = AppSize.s16,
  });

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback onTap) => IconButton(
          tooltip: tip,
          onPressed: onTap,
          icon: Icon(icon, size: size, color: ColorManager.mediumgrey),
          padding: const EdgeInsets.all(4),
          constraints: const BoxConstraints(),
          splashRadius: 16,
        );
    final edit = onEdit;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (edit != null) ...[
          btn(Icons.edit_outlined, 'Edit', edit),
          const SizedBox(width: AppSize.s8),
        ],
        btn(Icons.delete_outline, 'Delete', onDelete),
      ],
    );
  }
}

class _AddAlertButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _AddAlertButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add, size: 18, color: Colors.white),
        label: const Text(
          'Add Alert',
          style: TextStyle(
            fontSize: FontSize.s11,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: ColorManager.bluebottom,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyMessage({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p20),
      child: Column(
        children: [
          Text(
            text,
            style: TextStyle(fontSize: FontSize.s12, color: ColorManager.grey),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

// ── Sample data (tests only; the screen reads the API unless alertsOverride is set) ────────────────────────────────────────────
final Map<PatientAlertTab, List<ClinicianAlertData>> samplePatientAlerts = {
  PatientAlertTab.patient: [
    _sample(1, 'Gate code is 012345#', 'Era Thompson', 'RN'),
    _sample(2, 'Call patient when on your way so she can put away the dogs',
        'Era Thompson', 'RN'),
  ],
  PatientAlertTab.visit: [
    _sample(3, 'Wound Measurements Due', 'Era Thompson', 'RN',
        type: 'visit', visitType: 'SOC', visitNumber: '2'),
    _sample(4, 'Get NOMNC Signed', 'John Davis (PCC)', '',
        type: 'visit', visitType: 'RECERT', visitNumber: '2'),
  ],
  PatientAlertTab.discipline: [
    _sample(5, 'Assess 30 sec sit to stand every visit', 'Kia Smith', 'PT',
        type: 'discipline'),
    _sample(6, 'Measure blood glucose every visit', 'Era Thompson', 'RN',
        type: 'discipline'),
  ],
};

ClinicianAlertData _sample(
  int id,
  String body,
  String name,
  String abbr, {
  String type = 'patient',
  String? visitType,
  String? visitNumber,
}) =>
    ClinicianAlertData(
      alertId: id,
      alertHeading: body,
      alertBody: body,
      alertType: type,
      alertResolve: false,
      createdAt: '',
      clinicians: [
        AlertClinician(
          employeeId: id,
          fullName: name,
          imgUrl: '',
          abbreviation: abbr,
          color: '',
        ),
      ],
      visiteDateTimeFrom: type == 'visit' ? '2024-05-08T09:00:00' : null,
      visitDateTimeTo: type == 'visit' ? '2024-05-08T11:00:00' : null,
      visitType: visitType,
      visitNumber: visitNumber,
      discipline: null,
      disciplineAbbreviation: type == 'discipline' ? abbr : null,
    );
