import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/theme_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/clinical_manager_manager/review_percentages_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/clinical_manager_data/review_percentages_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/clinical_manager/clinical_tabs/clinical_clinician_settings/edit_review_percentages_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/reload_button/reload_button_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

/// Clinician Settings: how much of each clinician's documentation goes to QA.
/// Only the server's `canEdit` (the Clinical Manager) shows the edit button.
class ClinicianSettingsHomeScreen extends StatefulWidget {
  const ClinicianSettingsHomeScreen({super.key});

  @override
  State<ClinicianSettingsHomeScreen> createState() =>
      _ClinicianSettingsHomeScreenState();
}

class _ClinicianSettingsHomeScreenState
    extends State<ClinicianSettingsHomeScreen> {
  static const _itemsPerPage = 10;
  static const _nameWidth = 200.0;
  static const _groupWidth = 100.0;
  static const _actionWidth = 150.0;

  final _search = TextEditingController();
  final _horizontal = ScrollController();

  ReviewPercentagesData? _data;
  String? _error;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() => _page = 1));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _data = null;
      _error = null;
    });
    try {
      final data = await getReviewPercentages(context);
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _edit(ClinicianReviewPercentages clinician) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => EditReviewPercentagesPopup(clinician: clinician),
    );
    if (saved == true && mounted) await _load();
  }

  Widget _cell(String text, double width,
          {bool head = false, TextAlign align = TextAlign.center}) =>
      SizedBox(
        width: width,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p5),
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: CustomTextStylesCommon.commonStyle(
              fontSize: FontSize.s12,
              fontWeight: head ? FontWeight.w700 : FontWeight.w500,
              color: head ? ColorManager.granitegray : ColorManager.mediumgrey,
            ),
          ),
        ),
      );

  Widget _row(List<Widget> cells, {required bool head}) => Container(
        height: 46,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: AppPadding.p15),
        decoration: BoxDecoration(
          color: head ? const Color(0xFFEEF8FC) : ColorManager.white,
          borderRadius: BorderRadius.circular(8),
          border: head ? null : Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: cells,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final query = _search.text.trim().toLowerCase();
    final rows = data == null
        ? <ClinicianReviewPercentages>[]
        : data.clinicians
            .where((c) => c.name.toLowerCase().contains(query))
            .toList();
    final pages = (rows.length / _itemsPerPage).ceil();
    final page = pages == 0 ? 1 : _page.clamp(1, pages);
    final visible =
        rows.skip((page - 1) * _itemsPerPage).take(_itemsPerPage).toList();
    final canEdit = data?.canEdit ?? false;
    final tableWidth = _nameWidth +
        _groupWidth * reviewFormGroups.length +
        (canEdit ? _actionWidth : 0) +
        2 * AppPadding.p15 +
        2;

    Widget message(String text) => Center(
        child: Text(text, style: AllNoDataAvailable.customTextStyle(context)));

    return Padding(
      padding: const EdgeInsets.only(
          left: AppSizeConst.A40,
          right: AppSizeConst.A40,
          top: AppSizeConst.A20),
      child: Column(
        children: [
          Row(
            children: [
              CustomSearchFieldSM(
                searchController: _search,
                width: 300,
                onPressed: () => setState(() => _page = 1),
              ),
              const SizedBox(width: AppSize.s20),
              ReloadIconButton(onTap: _load),
              const Spacer(),
              Flexible(
                child: Text(
                  'Share of each clinician\'s visit notes you review (default 0%)',
                  style: CustomTextStylesCommon.commonStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: ColorManager.mediumgrey,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSize.s15),
          Expanded(
            child: _error != null
                ? message(_error!)
                : data == null
                    ? Center(
                        child: CircularProgressIndicator(
                            color: ColorManager.blueprime))
                    : LayoutBuilder(builder: (context, constraints) {
                        final width = constraints.maxWidth > tableWidth
                            ? constraints.maxWidth
                            : tableWidth;
                        return Scrollbar(
                          controller: _horizontal,
                          child: SingleChildScrollView(
                            controller: _horizontal,
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: width,
                              child: Column(
                                children: [
                                  _row(head: true, [
                                    _cell('Clinician Name', _nameWidth,
                                        head: true, align: TextAlign.start),
                                    for (final label in reviewFormGroups.values)
                                      _cell(label, _groupWidth, head: true),
                                    if (canEdit)
                                      const SizedBox(width: _actionWidth),
                                  ]),
                                  Expanded(
                                    child: visible.isEmpty
                                        ? message('No clinicians found!')
                                        : ListView(
                                            children: [
                                              for (final c in visible)
                                                _row(head: false, [
                                                  _cell(c.name, _nameWidth,
                                                      align: TextAlign.start),
                                                  for (final key
                                                      in reviewFormGroups.keys)
                                                    _cell(
                                                        '${c.percentages[key]}%',
                                                        _groupWidth),
                                                  if (canEdit)
                                                    SizedBox(
                                                      width: _actionWidth,
                                                      child: TextButton(
                                                        onPressed: () =>
                                                            _edit(c),
                                                        child: Text(
                                                          'Edit Percentages',
                                                          style: TextStyle(
                                                            fontSize:
                                                                FontSize.s12,
                                                            color: ColorManager
                                                                .blueprime,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ]),
                                            ],
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
          ),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: AppSize.s10),
            PaginationControlsWidget(
              currentPage: page,
              items: rows,
              itemsPerPage: _itemsPerPage,
              onPreviousPagePressed: () {
                if (page > 1) setState(() => _page = page - 1);
              },
              onPageNumberPressed: (p) => setState(() => _page = p),
              onNextPagePressed: () {
                if (page < pages) setState(() => _page = page + 1);
              },
            ),
            const SizedBox(height: AppSize.s10),
          ],
        ],
      ),
    );
  }
}
