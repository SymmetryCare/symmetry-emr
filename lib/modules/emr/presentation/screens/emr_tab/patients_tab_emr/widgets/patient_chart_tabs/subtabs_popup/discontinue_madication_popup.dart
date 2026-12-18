import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/common_resources/common_theme_const.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/calender_popup_const.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/add_medication_popup.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

class DiscontinueMadicationPopup extends StatefulWidget {
  const DiscontinueMadicationPopup({super.key});

  @override
  State<DiscontinueMadicationPopup> createState() =>
      _DiscontinueMadicationPopupState();
}

class _DiscontinueMadicationPopupState
    extends State<DiscontinueMadicationPopup> {
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _dateController = TextEditingController();
  bool _missingDate = false;

  Future<void> _pickDate() async {
    final picked = await CalendarDialogHelper.show(
      context: context,
      selectedDate: _selectedDate,
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _missingDate = false;
      });
      _dateController.text = CalendarDialogHelper.fmt(picked);
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: AppSize.s350,
        decoration: BoxDecoration(
          color: ColorManager.white,
          borderRadius: BorderRadius.circular(AppSize.s8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Blue header ──────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: ColorManager.blueprime,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppSize.s8),
                  topRight: Radius.circular(AppSize.s8),
                ),
              ),
              padding: const EdgeInsets.symmetric(
                  vertical: AppPadding.p5, horizontal: AppPadding.p20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Discontinue',
                    style: PopupBlueBarText.customTextStyle(context),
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
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppPadding.p20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSize.s8),
                    // ── Discontinue Date label ───────────────────────
                    Text(
                      'Discontinue Date',
                      style: TextStyle(
                        fontSize: FontSize.s12,
                        fontWeight: FontWeight.w600,
                        color: ColorManager.darkgrey,
                      ),
                    ),

                    const SizedBox(height: AppSize.s8),

                    // ── Date field ───────────────────────────────────
                    AppTextField(
                      controller: _dateController,
                      hint: 'Select date',
                      readOnly: true,
                      onTap: _pickDate,
                      fontSize: FontSize.s12,
                      suffixIcon: Icon(
                        Icons.calendar_month_outlined,
                        size: AppSize.s16,
                        color: ColorManager.blueprime,
                      ),
                    ),

                    if (_missingDate)
                      Padding(
                        padding: const EdgeInsets.only(top: AppPadding.p8),
                        child: Text('Pick the discontinue date.',
                            style: TextStyle(fontSize: FontSize.s11, color: ColorManager.red)),
                      ),
                    const SizedBox(height: AppSize.s32),

                    // ── Buttons ──────────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // App's standard button text (14 px bold), as on
                        // the medication popup's Hold / Change buttons.
                        CustomButtonTransparent(
                          text: 'Cancel',
                          width: AppSize.s100,
                          height: AppSize.s35,
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: AppSize.s12),
                        CustomElevatedButton(
                          text: 'Discontinue',
                          width: 120,
                          height: AppSize.s35,
                          paddingVertical: 0,
                          paddingHorizontal: 0,
                          // Pops the date picked; the caller discontinues.
                          onPressed: () {
                            if (_dateController.text.trim().isEmpty) {
                              setState(() => _missingDate = true);
                              return;
                            }
                            Navigator.pop(context, _selectedDate);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}