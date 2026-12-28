import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/ai_summary_actions.dart';
import 'package:flutter/material.dart';
export 'outstanding_docs.dart' show OutstandingDoc, OutstandingDocStatus;

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/open_visit_form.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/outstanding_docs.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_view_old_auth_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/authorization_requests.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorizations_api.dart';

/// Patient Chart landing page (Patient Chart selected, no sub-tab picked).
/// Left: Outstanding Documentation — Need Correction, Late Documentation,
/// Pending (live, see outstanding_docs.dart).
/// Right: Active Authorization, the authorizations in effect (not expired,
/// not used up) from Billing, or RIS's first one (chart_authorizations_api.dart).
class PatientChartScreen extends StatefulWidget {
  final int? patientId;
  final int? chartId;
  final int? episodeId;

  /// Fixed rows instead of loading (tests, previews).
  final List<OutstandingDoc>? docs;

  /// Replaces the API loader (tests).
  final OutstandingDocsLoader? loadDocs;

  /// Opens a row's form; defaults to openVisitForm. Rows reload after.
  final Future<void> Function(BuildContext context, OutstandingDoc doc)?
      openDoc;

  /// Fixed authorizations instead of loading (tests, previews).
  final ChartAuthorizations? authorizations;

  /// Replaces the authorizations API loader (tests).
  final ChartAuthorizationsLoader? loadAuths;

  /// Fixed authorization requests instead of loading (tests, previews).
  final List<AuthorizationRequestRow>? authRequests;

  const PatientChartScreen({
    super.key,
    this.patientId,
    this.chartId,
    this.episodeId,
    this.docs,
    this.loadDocs,
    this.openDoc,
    this.authorizations,
    this.loadAuths,
    this.authRequests,
  });

  @override
  State<PatientChartScreen> createState() => _PatientChartScreenState();
}

class _PatientChartScreenState extends State<PatientChartScreen> {
  List<OutstandingDoc> _rows = const [];
  bool _loading = false;
  String? _error;
  int _request = 0;
  ChartAuthorizations _auths = ChartAuthorizations.empty;
  bool _authsLoading = false;
  int _authRequest = 0;

  @override
  void initState() {
    super.initState();
    // After the first frame: the loader uses the context (Api, providers).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _loadAuths();
    });
  }

  @override
  void didUpdateWidget(covariant PatientChartScreen old) {
    super.didUpdateWidget(old);
    // The Ch/Ep dropdown changes chartId / episodeId.
    if (old.patientId != widget.patientId ||
        old.chartId != widget.chartId ||
        old.episodeId != widget.episodeId) {
      _load();
      _loadAuths();
    }
  }

  Future<void> _load() async {
    final patientId = widget.patientId ?? 0;
    if (widget.docs != null || patientId <= 0) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await (widget.loadDocs ?? loadOutstandingDocs)(
        context,
        patientId: patientId,
        chartId: widget.chartId ?? 0,
        episodeId: widget.episodeId ?? 0,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e) {
      debugPrint('PatientChartScreen: outstanding docs failed — $e');
      if (!mounted || request != _request) return;
      setState(() {
        _error = 'Could not load outstanding documentation.';
        _loading = false;
      });
    }
  }

  Future<void> _loadAuths() async {
    final patientId = widget.patientId ?? 0;
    if (widget.authorizations != null || patientId <= 0) return;
    final request = ++_authRequest;
    setState(() => _authsLoading = true);
    ChartAuthorizations auths;
    try {
      auths = await (widget.loadAuths ?? loadChartAuthorizations)(
        context,
        patientId: patientId,
        chartId: widget.chartId ?? 0,
        episodeId: widget.episodeId ?? 0,
      );
    } catch (e) {
      debugPrint('PatientChartScreen: authorizations failed — $e');
      auths = ChartAuthorizations.empty;
    }
    if (!mounted || request != _authRequest) return;
    setState(() {
      _auths = auths;
      _authsLoading = false;
    });
  }

  Future<void> _open(OutstandingDoc doc) async {
    final open = widget.openDoc ??
        (BuildContext ctx, OutstandingDoc d) => openVisitForm(
              ctx,
              patientFormId: d.patientFormId,
              patientId: widget.patientId ?? 0,
              visitId: d.visitId,
              visitType:
                  d.status == OutstandingDocStatus.late ? d.formName : null,
            );
    await open(context, doc);
    // The form may have been saved or submitted.
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.docs ?? _rows;
    final needCorrection = rows
        .where((d) => d.status == OutstandingDocStatus.needCorrection)
        .toList();
    final late =
        rows.where((d) => d.status == OutstandingDocStatus.late).toList();
    final pending =
        rows.where((d) => d.status == OutstandingDocStatus.pending).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppPadding.p30, AppPadding.p20, AppPadding.p20, AppPadding.p20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Outstanding Documentation:',
                  style: TextStyle(
                    fontSize: FontSize.s18,
                    fontWeight: FontWeight.w700,
                    color: ColorManager.darkgrey,
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: AppSize.s30),
                if (_loading && widget.docs == null)
                  const _DocsShimmer()
                else if (_error != null && widget.docs == null)
                  _DocsError(message: _error!, onRetry: _load)
                else ...[
                  if (rows.isEmpty)
                    Text(
                      'No outstanding documentation',
                      style: TextStyle(
                        fontSize: FontSize.s13,
                        color: ColorManager.mediumgrey,
                      ),
                    ),
                  if (needCorrection.isNotEmpty) ...[
                    _GroupTitle(
                      'Need Correction - ${needCorrection.length}',
                      color: ColorManager.orangeheading,
                    ),
                    const SizedBox(height: AppSize.s10),
                    for (final d in needCorrection)
                      _DocItem(
                        doc: d,
                        onTap: () => _open(d),
                        trailing: CorrectionsAiIcon(
                          patientFormId: d.patientFormId ?? 0,
                          size: 18,
                          logo: true,
                        ),
                      ),
                    const SizedBox(height: AppSize.s40),
                  ],
                  if (late.isNotEmpty) ...[
                    _GroupTitle(
                      'Late Documentation - ${late.length}',
                      color: _lateRed,
                    ),
                    const SizedBox(height: AppSize.s10),
                    for (final d in late)
                      _DocItem(doc: d, onTap: () => _open(d)),
                    const SizedBox(height: AppSize.s40),
                  ],
                  if (pending.isNotEmpty) ...[
                    _GroupTitle(
                      'Pending - ${pending.length}',
                      color: ColorManager.rednew,
                    ),
                    const SizedBox(height: AppSize.s10),
                    for (final d in pending)
                      _DocItem(doc: d, onTap: () => _open(d)),
                  ],
                ],
              ],
            ),
          ),
          Container(
            width: 1,
            height: 220,
            margin: const EdgeInsets.symmetric(horizontal: AppSize.s30),
            color: Colors.grey.shade300,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ActiveAuthorization(
                  auths: widget.authorizations ?? _auths,
                  loading: widget.authorizations == null && _authsLoading,
                ),
                // Task 3.4: extra visits an order asked for, waiting for Billing.
                ChartAuthorizationRequests(
                  patientId: widget.patientId ?? 0,
                  // Fixed authorizations (tests, previews): no requests loaded.
                  rows: widget.authRequests ??
                      (widget.authorizations != null || widget.loadAuths != null ? const [] : null),
                  onApproved: _loadAuths,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Darker than Pending's red, so the two groups read apart.
const _lateRed = Color(0xFFB00020);

/// Three grey bars while the rows load.
class _DocsShimmer extends StatelessWidget {
  const _DocsShimmer();

  @override
  Widget build(BuildContext context) {
    return EmrShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EmrShimmerBox(width: 140, height: 14),
          const SizedBox(height: AppSize.s15),
          for (final w in const [0.75, 0.6, 0.7]) ...[
            FractionallySizedBox(
                widthFactor: w, child: const EmrShimmerBox(height: 12)),
            const SizedBox(height: AppSize.s12),
          ],
        ],
      ),
    );
  }
}

class _DocsError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _DocsError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            message,
            style: TextStyle(
              fontSize: FontSize.s13,
              color: ColorManager.mediumgrey,
            ),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  final String text;
  final Color color;
  const _GroupTitle(this.text, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: FontSize.s16,
        fontWeight: FontWeight.w600,
        color: color,
        decoration: TextDecoration.none,
      ),
    );
  }
}

/// "• OASIS Start of Care (04/12/2025)" — tap opens the form.
class _DocItem extends StatelessWidget {
  final OutstandingDoc doc;
  final VoidCallback? onTap;

  /// Shown at the right end of the row (Need Correction: the AI
  /// corrections summary).
  final Widget? trailing;
  const _DocItem({required this.doc, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final blue = ColorManager.bluebottom;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p5),
      child: Row(
        children: [
          const SizedBox(width: AppSize.s8),
          Icon(Icons.circle, size: 5, color: blue),
          const SizedBox(width: AppSize.s8),
          Expanded(
            // The label on the left, the trailing icon at the right end.
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: onTap,
                        child: Text(
                          doc.label,
                          style: TextStyle(
                            fontSize: FontSize.s14,
                            fontWeight: FontWeight.w500,
                            color: blue,
                            decoration: TextDecoration.underline,
                            decorationColor: blue,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSize.s8),
                  trailing!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveAuthorization extends StatelessWidget {
  final ChartAuthorizations auths;
  final bool loading;
  const _ActiveAuthorization({required this.auths, this.loading = false});

  @override
  Widget build(BuildContext context) {
    final active = [...auths.active]..sort(ChartAuthorization.chronological);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active Authorization:',
          style: TextStyle(
            fontSize: FontSize.s18,
            fontWeight: FontWeight.w700,
            color: ColorManager.darkgrey,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(height: AppSize.s40),
        if (loading)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (auths.active.isEmpty) ...[
          Text(
            'No active authorization',
            style: TextStyle(
              fontSize: FontSize.s13,
              color: ColorManager.mediumgrey,
            ),
          ),
          if (auths.old.isNotEmpty) ...[
            const SizedBox(height: AppSize.s16),
            _ViewOldAuthButton(onTap: () => _showOld(context)),
          ],
        ] else ...[
          for (final (i, a) in active.indexed) ...[
            if (i > 0) const SizedBox(height: AppSize.s20),
            ChartAuthorizationCard(auth: a),
          ],
          // One View Old Auth button, centred under the whole list.
          const SizedBox(height: AppSize.s20),
          Center(
            child: _ViewOldAuthButton(onTap: () => _showOld(context)),
          ),
        ],
      ],
    );
  }

  void _showOld(BuildContext context) => showDialog(
        context: context,
        builder: (_) => PatientChartViewOldAuthPopup(oldAuths: auths.old),
      );
}

class _ViewOldAuthButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ViewOldAuthButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.visibility_outlined, size: 14),
      label: const Text(
        'View Old Auth',
        style: TextStyle(fontSize: FontSize.s10, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: ColorManager.bluebottom,
        foregroundColor: Colors.white,
        elevation: 2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }
}
