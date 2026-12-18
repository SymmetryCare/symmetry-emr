import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/hold_medication_rules.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

// Colours from the ProHealth "Hold" design.
const _kText = Color(0xFF5D5959);
const _kFieldBorder = Color(0xFF9E9E9E);
const _kMenuBorder = Color(0xFFE4E4E4);
const double _kFieldWidth = 275;

/// Medication → Hold. Pick how to hold (next dose / # of doses / until a
/// date) and how to resume. Save closes with a [HoldRequest]; the caller
/// sends it (POST /patient-medications/:id/hold).
class HoldMedicationPopup extends StatefulWidget {
  const HoldMedicationPopup({super.key});

  @override
  State<HoldMedicationPopup> createState() => _HoldMedicationPopupState();
}

class _HoldMedicationPopupState extends State<HoldMedicationPopup> {
  static const _holdDoses = 'Hold # of Doses';
  static const _holdUntil = 'Hold until Date';
  static final _holdOptions = kHoldTypes.keys.toList();
  static final _resumeOptions = kResumeTypes.keys.toList();

  String? _hold;
  String? _resume = kResumeTypes.keys.first;
  String? _error;
  final TextEditingController _dosesController = TextEditingController();
  DateTime? _untilDate;

  @override
  void dispose() {
    _dosesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _untilDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _untilDate = picked);
  }

  void _save() {
    final r = holdRequestFrom(
      hold: _hold,
      resume: _resume,
      dosesText: _dosesController.text,
      untilDate: _untilDate,
      today: DateTime.now(),
    );
    if (r.request == null) {
      setState(() => _error = r.error);
      return;
    }
    Navigator.pop(context, r.request);
  }

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 32).clamp(320.0, 615.0);
    const label = TextStyle(
        fontSize: FontSize.s11, fontWeight: FontWeight.w600, color: _kText);

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(AppSize.s12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Blue header ──────────────────────────────────────────
            Container(
              color: ColorManager.blueprime,
              padding: const EdgeInsets.only(left: AppPadding.p20),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Hold',
                        style: PopupBlueBarText.customTextStyle(context)),
                  ),
                  IconButton(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: ColorManager.white),
                  ),
                ],
              ),
            ),

            // ── Body ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppPadding.p20, AppPadding.p20, AppPadding.p20, AppPadding.p30),
              child: Center(
                child: SizedBox(
                  width: _kFieldWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hold', style: label),
                      const SizedBox(height: AppSize.s6),
                      _SelectField(
                        value: _hold,
                        options: _holdOptions,
                        onSelected: (v) => setState(() {
                          _hold = v;
                          _error = null;
                        }),
                      ),
                      if (_hold == _holdDoses) ...[
                        const SizedBox(height: AppSize.s12),
                        const Text('Number of Doses', style: label),
                        const SizedBox(height: AppSize.s6),
                        _BoxField(
                          child: TextField(
                            controller: _dosesController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            style: const TextStyle(
                                fontSize: FontSize.s11, color: _kText),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                              hintText: 'Enter number',
                              hintStyle: TextStyle(
                                  fontSize: FontSize.s11, color: _kFieldBorder),
                            ),
                          ),
                        ),
                      ],
                      if (_hold == _holdUntil) ...[
                        const SizedBox(height: AppSize.s12),
                        const Text('Hold Until', style: label),
                        const SizedBox(height: AppSize.s6),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(8),
                          child: _BoxField(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _untilDate == null
                                        ? 'mm/dd/yyyy'
                                        : DateFormat('MM/dd/yyyy')
                                            .format(_untilDate!),
                                    style: TextStyle(
                                        fontSize: FontSize.s11,
                                        color: _untilDate == null
                                            ? _kFieldBorder
                                            : _kText),
                                  ),
                                ),
                                Icon(Icons.calendar_month,
                                    size: 14, color: ColorManager.blueprime),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSize.s14),
                      const Text('Resume', style: label),
                      const SizedBox(height: AppSize.s6),
                      _ResumeList(
                        options: _resumeOptions,
                        value: _resume,
                        onSelected: (v) => setState(() => _resume = v),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSize.s10),
                        Text(_error!,
                            style: TextStyle(
                                fontSize: FontSize.s11, color: ColorManager.red)),
                      ],
                      const SizedBox(height: AppSize.s14),
                      Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomButtonTransparent(
                              text: 'Cancel',
                              width: 82,
                              height: 24,
                              verticalPadding: 0,
                              borderRadius: 12,
                              style: TextStyle(
                                fontSize: FontSize.s11,
                                fontWeight: FontWeight.w600,
                                color: ColorManager.bluebottom,
                              ),
                              onPressed: () => Navigator.pop(context),
                            ),
                            const SizedBox(width: AppSize.s6),
                            CustomElevatedButton(
                              text: 'Save',
                              width: 82,
                              height: 24,
                              borderRadius: 12,
                              paddingVertical: 0,
                              paddingHorizontal: 0,
                              style: const TextStyle(
                                fontSize: FontSize.s11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              onPressed: _save,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded bordered box, the same size as the Hold field.
class _BoxField extends StatelessWidget {
  final Widget child;
  const _BoxField({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: AppPadding.p12),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: _kFieldBorder),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      );
}

/// "Select ▾" field whose menu drops down over the content below it.
class _SelectField extends StatelessWidget {
  final String? value;
  final List<String> options;
  final ValueChanged<String> onSelected;

  const _SelectField({
    required this.value,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      constraints: const BoxConstraints.tightFor(width: _kFieldWidth),
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 0,
      menuPadding: const EdgeInsets.symmetric(vertical: AppPadding.p8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: _kMenuBorder),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final o in options)
          PopupMenuItem(
            value: o,
            height: 23,
            padding: const EdgeInsets.symmetric(horizontal: AppPadding.p16),
            child: Text(o,
                style: TextStyle(
                  fontSize: FontSize.s10,
                  fontWeight: FontWeight.w600,
                  color: o == value ? ColorManager.bluebottom : _kText,
                )),
          ),
      ],
      child: _BoxField(
        child: Row(
          children: [
            Expanded(
              child: Text(value ?? 'Select',
                  style: const TextStyle(fontSize: FontSize.s10, color: _kText)),
            ),
            const Icon(Icons.arrow_drop_down, size: 16, color: _kText),
          ],
        ),
      ),
    );
  }
}

/// The Resume choices as an always-visible bordered list.
class _ResumeList extends StatelessWidget {
  final List<String> options;
  final String? value;
  final ValueChanged<String> onSelected;

  const _ResumeList({
    required this.options,
    required this.value,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _kFieldBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final o in options)
            InkWell(
              onTap: () => onSelected(o),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppPadding.p12, vertical: AppPadding.p6),
                color: o == value ? ColorManager.lightBlue : Colors.transparent,
                child: Text(o,
                    style: TextStyle(
                      fontSize: FontSize.s10,
                      fontWeight: o == value ? FontWeight.w600 : FontWeight.w400,
                      color: o == value ? ColorManager.bluebottom : _kText,
                    )),
              ),
            ),
        ],
      ),
    );
  }
}
