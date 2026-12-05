import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/patient_chart_view_old_auth_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/widget/chart_authorization_card.dart';

/// Status of a document that still needs work from the clinician.
enum OutstandingDocStatus { needCorrection, pending }

/// One row under "Outstanding Documentation".
///
/// TODO(backend): map from the outstanding-documentation API response.
/// Expected fields per row: form id (patient_form_id), form name, visit /
/// form date, status ("need_correction" | "pending").
class OutstandingDoc {
  final int? formId;
  final String formName;
  final DateTime date;
  final OutstandingDocStatus status;

  const OutstandingDoc({
    this.formId,
    required this.formName,
    required this.date,
    required this.status,
  });

  /// "OASIS Start of Care (4/12/2025)"
  String get label =>
      '$formName (${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year})';
}

/// Static sample rows until the API is wired.
/// TODO(backend): remove once rows come from the API.
final List<OutstandingDoc> sampleOutstandingDocs = [
  OutstandingDoc(
    formName: 'OASIS Start of Care',
    date: DateTime(2025, 4, 12),
    status: OutstandingDocStatus.needCorrection,
  ),
  OutstandingDoc(
    formName: 'Skilled Nursing Discharge Visit',
    date: DateTime(2025, 8, 7),
    status: OutstandingDocStatus.needCorrection,
  ),
  OutstandingDoc(
    formName: 'Skilled Nursing Discharge Visit',
    date: DateTime(2025, 8, 28),
    status: OutstandingDocStatus.pending,
  ),
];

/// Patient Chart landing page (Patient Chart selected, no sub-tab picked).
/// Left: Outstanding Documentation. Right: Active Authorization.
class PatientChartScreen extends StatelessWidget {
  final int? patientId;
  final int? chartId;
  final int? episodeId;

  /// TODO(backend): drop this once the screen loads its own rows.
  final List<OutstandingDoc>? docs;

  /// TODO(backend): load the active authorization for the episode.
  /// `null` uses the sample; pass [showNoActiveAuth] for the empty state.
  final ChartAuthorization? activeAuth;
  final bool showNoActiveAuth;

  const PatientChartScreen({
    super.key,
    this.patientId,
    this.chartId,
    this.episodeId,
    this.docs,
    this.activeAuth,
    this.showNoActiveAuth = false,
  });

  // TODO(backend): load outstanding documentation for
  // patientId + chartId + episodeId (reload when the Ch/Ep dropdown changes),
  // with a loader and an empty/error state.

  @override
  Widget build(BuildContext context) {
    final rows = docs ?? sampleOutstandingDocs;
    final needCorrection = rows
        .where((d) => d.status == OutstandingDocStatus.needCorrection)
        .toList();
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
                      // TODO(backend): open the correction / addendum flow for
                      // this form (confirm with backend what + should do).
                      onAdd: () {},
                    ),
                  const SizedBox(height: AppSize.s40),
                ],
                if (pending.isNotEmpty) ...[
                  _GroupTitle(
                    'Pending - ${pending.length}',
                    color: ColorManager.rednew,
                  ),
                  const SizedBox(height: AppSize.s10),
                  for (final d in pending) _DocItem(doc: d),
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
            child: _ActiveAuthorization(
              auth: showNoActiveAuth
                  ? null
                  : (activeAuth ?? sampleActiveAuthorization),
            ),
          ),
        ],
      ),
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

/// "• OASIS Start of Care (4/12/2025)            +"
class _DocItem extends StatelessWidget {
  final OutstandingDoc doc;
  final VoidCallback? onAdd;
  const _DocItem({required this.doc, this.onAdd});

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
            child: Align(
            alignment: Alignment.centerLeft,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                // TODO(backend): open the form with
                // PatienFormTapping.onTap (const_form_tap.dart) using
                // doc.formId once the API returns it.
                onTap: () {},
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
          if (onAdd != null) ...[
            const SizedBox(width: AppSize.s20),
            IconButton(
              onPressed: onAdd,
              tooltip: 'Add',
              icon: Icon(Icons.add, size: 18, color: blue),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              splashRadius: 14,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActiveAuthorization extends StatelessWidget {
  final ChartAuthorization? auth;
  const _ActiveAuthorization({required this.auth});

  @override
  Widget build(BuildContext context) {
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
        if (auth == null)
          Text(
            'No active authorization',
            style: TextStyle(
              fontSize: FontSize.s13,
              color: ColorManager.mediumgrey,
            ),
          )
        else
          ChartAuthorizationCard(
            auth: auth!,
            trailing: _ViewOldAuthButton(
              onTap: () => showDialog(
                context: context,
                // TODO(backend): pass the patient's old authorizations.
                builder: (_) => const PatientChartViewOldAuthPopup(),
              ),
            ),
          ),
      ],
    );
  }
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
