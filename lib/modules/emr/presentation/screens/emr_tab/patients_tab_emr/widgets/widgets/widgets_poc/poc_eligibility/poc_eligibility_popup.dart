import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/const_components.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/scheduler/sm_refferal/widgets/refferal_pending_widgets/widgets/referral_Screen_const.dart';

enum _EligibilityCategory { homeboundStatus, faceToFace }

// Colours sampled from the ProHealth Eligibility dialog design.
const _kText = Color(0xFF5D5959);
const _kSoftText = Color(0xFF838080);
const _kMuted = Color(0xFFB5B3B3);
const _kLine = Color(0xFFE6E6E6);
const _kDivider = Color(0xFFD4D4D4);
const _kBadge = Color(0xFFCFECF5);

/// Plan of Care → Eligibility "+" dialog: Homebound Status (Level 1 / Level 2
/// criteria) and Face-to-Face Encounter. Insert saves with
/// PATCH /plan-of-care/patient/{id}/eligibility and pops the saved
/// [PocEligibilityData].
class PocEligibilityPopup extends StatefulWidget {
  final int ptId;
  final PocEligibilityData initial;
  final PocEligibilityOptions options;
  const PocEligibilityPopup({
    super.key,
    required this.ptId,
    required this.initial,
    required this.options,
  });

  @override
  State<PocEligibilityPopup> createState() => _PocEligibilityPopupState();
}

class _PocEligibilityPopupState extends State<PocEligibilityPopup> {
  _EligibilityCategory _selected = _EligibilityCategory.homeboundStatus;

  // Homebound Status
  bool _expandedLevel1 = true;
  bool _expandedLevel2 = false;
  String? _normalAbility;
  final TextEditingController _conditionController = TextEditingController();
  final TextEditingController _otherController = TextEditingController();
  final Map<String, bool> _checks = {};

  // Face to Face
  bool _f2fNotRequired = false;
  DateTime? _f2fDate;

  final TextEditingController _searchController = TextEditingController();
  bool _saving = false;

  List<(String, String)> get _level1 =>
      [for (final e in widget.options.level1) (e.key, e.value)];
  List<(String, String)> get _devices =>
      [for (final e in widget.options.devices) (e.key, e.value)];

  @override
  void initState() {
    super.initState();
    final d = widget.initial;
    for (final k in [...d.criteria, ...d.devices]) {
      _checks[k] = true;
    }
    _otherController.text = d.otherText;
    _conditionController.text = d.conditionNarrative;
    if (d.hasHomebound) _normalAbility = d.normalInability ? 'yes' : 'no';
    _f2fNotRequired = d.f2fNotRequired;
    _f2fDate = DateTime.tryParse(d.f2fDate);
  }

  @override
  void dispose() {
    _conditionController.dispose();
    _otherController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _insert() async {
    final criteria = [
      for (final (k, _) in _level1)
        if (_isChecked(k)) k,
    ];
    final devices = _isChecked('illness_devices')
        ? [
            for (final (k, _) in _devices)
              if (_isChecked(k)) k,
          ]
        : <String>[];
    setState(() => _saving = true);
    try {
      final saved = await savePocEligibility(context, widget.ptId, {
        'homebound': {
          'level1': {
            'criteria': criteria,
            'devices': devices,
            'otherText':
                criteria.contains('other') ? _otherController.text.trim() : null,
          },
          'level2': {
            'normalInabilityToLeaveHome': _normalAbility == 'yes',
            'conditionNarrative': _conditionController.text.trim(),
          },
        },
        'faceToFace': {
          'notRequired': _f2fNotRequired,
          if (!_f2fNotRequired && _f2fDate != null)
            'encounterDate': DateFormat('yyyy-MM-dd').format(_f2fDate!),
        },
      });
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPocSnack(context, e.toString());
    }
  }

  bool _isChecked(String key) => _checks[key] ?? false;
  void _toggle(String key) => setState(() => _checks[key] = !_isChecked(key));

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final hPad = w > 1100 ? AppPadding.p150 : AppPadding.p20;
    final narrow = w < 760;
    // DialogueTemplate's body column has no bounded height: size it from the
    // screen (dialog padding + title bar + buttons ≈ 300 px).
    final bodyHeight =
        (MediaQuery.sizeOf(context).height - 300).clamp(280.0, 900.0);

    final categories = _Categories(
      selected: _selected,
      onSelect: (c) => setState(() => _selected = c),
      horizontal: narrow,
      homeboundCount: [for (final (k, _) in _level1) if (_isChecked(k)) k].length,
      faceToFaceCount: _f2fNotRequired || _f2fDate != null ? 1 : 0,
    );
    final content = _selected == _EligibilityCategory.homeboundStatus
        ? _homebound()
        : _faceToFace();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: AppPadding.p30),
      child: DialogueTemplate(
        width: double.infinity,
        height: double.infinity,
        title: 'Eligibility',
        body: [
          SizedBox(
            width: double.infinity,
            height: bodyHeight,
            child: narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      categories,
                      const SizedBox(height: AppSize.s12),
                      Expanded(child: content),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 170, child: categories),
                      Container(
                        width: 1,
                        height: 320,
                        margin: const EdgeInsets.symmetric(
                            horizontal: AppPadding.p20),
                        color: _kDivider,
                      ),
                      Expanded(child: content),
                    ],
                  ),
          ),
        ],
        bottomButtons: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomButtonTransparent(
              text: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: AppSize.s12),
            CustomElevatedButton(
              text: _saving ? 'Saving...' : 'Insert',
              onPressed: _saving ? () {} : _insert,
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared right-side pieces ──────────────────────────────────────────────
  Widget _search() => Align(
        alignment: Alignment.centerLeft,
        child: CustomSearchFieldSM(
          searchController: _searchController,
          width: 156,
          onPressed: () {},
        ),
      );

  Widget _headerBar(String title) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p8, vertical: AppPadding.p10),
        decoration: const BoxDecoration(
          color: kPocHeaderBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        ),
        child: Text(title,
            style: const TextStyle(
                fontSize: FontSize.s12,
                fontWeight: FontWeight.w600,
                color: _kText)),
      );

  // ── Homebound Status ──────────────────────────────────────────────────────
  Widget _homebound() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _search(),
          const SizedBox(height: AppSize.s20),
          _headerBar('Homebound Status'),
          _LevelHeader(
            title: 'Level 1 Criteria (Assistance/Condition)',
            expanded: _expandedLevel1,
            onTap: () => setState(() => _expandedLevel1 = !_expandedLevel1),
          ),
          if (_expandedLevel1)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppPadding.p10, AppPadding.p16, AppPadding.p10, AppPadding.p8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The patient is considered homebound/confirmed to home because (select all apply)',
                    style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: _kText),
                  ),
                  const SizedBox(height: AppSize.s12),
                  for (final (key, label) in _level1) ...[
                    _Check(
                      label: label,
                      value: _isChecked(key),
                      onTap: () => _toggle(key),
                    ),
                    if (key == 'illness_devices')
                      Padding(
                        padding: const EdgeInsets.only(
                            left: AppPadding.p24, top: AppPadding.p10),
                        child: Wrap(
                          spacing: AppSize.s20,
                          runSpacing: AppSize.s8,
                          children: [
                            for (final (dKey, dLabel) in _devices)
                              _Check(
                                label: dLabel,
                                value: _isChecked(dKey),
                                onTap: () => _toggle(dKey),
                              ),
                          ],
                        ),
                      ),
                    if (key == 'other' && _isChecked('other'))
                      Padding(
                        padding: const EdgeInsets.only(
                            left: AppPadding.p24, top: AppPadding.p8),
                        child: TextField(
                          controller: _otherController,
                          style: const TextStyle(
                              fontSize: FontSize.s12, color: _kText),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Specify',
                            hintStyle: const TextStyle(
                                fontSize: FontSize.s12, color: _kSoftText),
                            contentPadding: const EdgeInsets.all(AppPadding.p8),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSize.s6),
                              borderSide: const BorderSide(color: _kLine),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppSize.s6),
                              borderSide: BorderSide(
                                  color: ColorManager.blueprime, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSize.s12),
                  ],
                ],
              ),
            ),
          _LevelHeader(
            title: 'Level 2 Criteria (Inability/Taxing Effort)',
            expanded: _expandedLevel2,
            onTap: () => setState(() => _expandedLevel2 = !_expandedLevel2),
          ),
          if (_expandedLevel2)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppPadding.p10, AppPadding.p16, AppPadding.p10, AppPadding.p8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Does a normal inability to leave the home exist and leaving the home requires a considerable and taxing effort?',
                    style: TextStyle(fontSize: FontSize.s12, color: _kText),
                  ),
                  const SizedBox(height: AppSize.s8),
                  Row(
                    children: [
                      _RadioOption(
                        label: 'Yes',
                        value: 'yes',
                        groupValue: _normalAbility,
                        onChanged: (v) => setState(() => _normalAbility = v),
                      ),
                      const SizedBox(width: AppSize.s24),
                      _RadioOption(
                        label: 'No',
                        value: 'no',
                        groupValue: _normalAbility,
                        onChanged: (v) => setState(() => _normalAbility = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSize.s20),
                  const Text(
                    "Document patient's condition and limitations as it relates to their homebound status.",
                    style: TextStyle(fontSize: FontSize.s12, color: _kText),
                  ),
                  const SizedBox(height: AppSize.s8),
                  TextField(
                    controller: _conditionController,
                    maxLines: 3,
                    style: const TextStyle(fontSize: FontSize.s12, color: _kText),
                    decoration: InputDecoration(
                      hintText: 'Enter Text',
                      hintStyle: const TextStyle(
                          fontSize: FontSize.s12, color: _kSoftText),
                      contentPadding: const EdgeInsets.all(AppPadding.p10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSize.s6),
                        borderSide: const BorderSide(color: _kLine),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSize.s6),
                        borderSide: BorderSide(
                            color: ColorManager.blueprime, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ── Face to Face ──────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _f2fDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _f2fDate = picked);
  }

  Widget _faceToFace() {
    const body = TextStyle(fontSize: FontSize.s12, color: _kText, height: 1.5);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _search(),
          const SizedBox(height: AppSize.s20),
          _headerBar('Face to Face Encounter'),
          const SizedBox(height: AppSize.s12),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: AppPadding.p10),
              child: _Check(
                label: 'F2F Not Required',
                value: _f2fNotRequired,
                muted: true,
                onTap: () => setState(() => _f2fNotRequired = !_f2fNotRequired),
              ),
            ),
          ),
          const SizedBox(height: AppSize.s12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppPadding.p10),
            child: Text.rich(
              TextSpan(
                style: body,
                children: [
                  const TextSpan(
                    text:
                        'I certify/recertify that the above-stated patient is homebound and that upon completion of the FTF encounter, has a need/continued need for intermittent skilled nursing, physical therapy, and/or speech or occupational therapy services in their home for their current diagnosis as outlined in their initial plan of care. This patient is under my care, and I will periodically review and update the plan of care as required. I further certify that this patient had a face-to-face on ',
                  ),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: InkWell(
                      onTap: _f2fNotRequired ? null : _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppPadding.p4, vertical: 1),
                        decoration: BoxDecoration(
                          border: Border.all(color: _kDivider),
                          borderRadius: BorderRadius.circular(AppSize.s2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                _f2fDate == null
                                    ? 'mm/dd/yyyy'
                                    : DateFormat('MM/dd/yyyy').format(_f2fDate!),
                                style: const TextStyle(
                                    fontSize: FontSize.s12, color: _kText)),
                            const SizedBox(width: AppSize.s6),
                            Icon(Icons.calendar_month,
                                size: 11, color: ColorManager.blueprime),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(
                    text:
                        ' that was related to the primary reason the patient requires home health services.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Left: Categories ─────────────────────────────────────────────────────────
class _Categories extends StatelessWidget {
  final _EligibilityCategory selected;
  final ValueChanged<_EligibilityCategory> onSelect;
  final bool horizontal;
  final int homeboundCount;
  final int faceToFaceCount;
  const _Categories({
    required this.selected,
    required this.onSelect,
    this.horizontal = false,
    this.homeboundCount = 0,
    this.faceToFaceCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      _CategoryRow(
        label: 'Homebound Status',
        count: homeboundCount.toString().padLeft(2, '0'),
        selected: selected == _EligibilityCategory.homeboundStatus,
        onTap: () => onSelect(_EligibilityCategory.homeboundStatus),
      ),
      _CategoryRow(
        label: 'Face-to-Face Encounter',
        count: faceToFaceCount.toString().padLeft(2, '0'),
        selected: selected == _EligibilityCategory.faceToFace,
        onTap: () => onSelect(_EligibilityCategory.faceToFace),
      ),
    ];
    final title = Text('Categories',
        style: TextStyle(
            fontSize: FontSize.s12,
            fontWeight: FontWeight.w700,
            color: ColorManager.blueprime));
    if (horizontal) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: AppSize.s8),
          Row(children: [
            for (final r in rows) Expanded(child: r),
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: AppSize.s20),
        ...rows,
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String label;
  final String count;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryRow({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p6, vertical: AppPadding.p12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Colors.black : _kMuted,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                          color: Colors.black, shape: BoxShape.circle),
                    )
                  : null,
            ),
            const SizedBox(width: AppSize.s12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: FontSize.s12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? _kText : _kMuted,
                ),
              ),
            ),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? _kBadge : _kBadge.withValues(alpha: .5),
                shape: BoxShape.circle,
              ),
              child: Text(
                count,
                style: TextStyle(
                  fontSize: FontSize.s11,
                  fontWeight: FontWeight.w600,
                  color: selected ? _kText : _kMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Level 1 / Level 2 header ─────────────────────────────────────────────────
class _LevelHeader extends StatelessWidget {
  final String title;
  final bool expanded;
  final VoidCallback onTap;

  const _LevelHeader({
    required this.title,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(
            AppPadding.p8, AppPadding.p16, AppPadding.p12, AppPadding.p8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _kLine)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: FontSize.s12,
                      fontWeight: FontWeight.w600,
                      color: _kText)),
            ),
            Icon(
              expanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
              size: IconSize.I20,
              color: ColorManager.blueprime,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Square blue-outlined checkbox + label ────────────────────────────────────
class _Check extends StatelessWidget {
  final String label;
  final bool value;
  final VoidCallback onTap;
  final bool muted;

  const _Check({
    required this.label,
    required this.value,
    required this.onTap,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final blue = ColorManager.bluebottom;
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: value ? blue : Colors.white,
              border: Border.all(
                  color: muted && !value ? const Color(0xFFA9DCEF) : blue,
                  width: 1.3),
              borderRadius: BorderRadius.circular(1.5),
            ),
            child: value
                ? const Icon(Icons.check, size: 9, color: Colors.white)
                : null,
          ),
          const SizedBox(width: AppSize.s10),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                  fontSize: muted ? FontSize.s11 : FontSize.s12,
                  color: muted ? _kMuted : _kSoftText),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Radio Option ─────────────────────────────────────────────────────────────
class _RadioOption extends StatelessWidget {
  final String label;
  final String value;
  final String? groupValue;
  final ValueChanged<String?> onChanged;

  const _RadioOption({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: AppSize.s16,
            height: AppSize.s16,
            child: Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: ColorManager.blueprime,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(width: AppSize.s8),
          Text(label,
              style: const TextStyle(fontSize: FontSize.s12, color: _kText)),
        ],
      ),
    );
  }
}
