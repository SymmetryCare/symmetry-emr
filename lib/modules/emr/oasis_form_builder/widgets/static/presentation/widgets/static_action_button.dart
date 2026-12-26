import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/sub_question_wrapper_provider.dart';

class StaticActionButton extends StatelessWidget {
  final SubQuestionWrapper subQuestionWrapper;
  final VoidCallback? onTap;

  const StaticActionButton({super.key, required this.subQuestionWrapper,  this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: (){
        if(onTap!=null)
          {
            onTap!();
          }
      },
      child: Container(
        constraints: const BoxConstraints(minWidth: 150),
        decoration: BoxDecoration(
            color: AppColors.primaryAppLightColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  offset: const Offset(0, 4),
                  blurRadius: 4,
                  spreadRadius: 0,
                  color: Colors.black.withAlpha(25))
            ]),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              subQuestionWrapper.subQuestion.options.first.label,
              style: FormBuilderTextStyle.bold14style
                  .copyWith(color: Colors.white, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class CommonButton extends StatelessWidget {
  final Function onTap;
  final String label;
  final Color buttonColor;
  final Color textColor;
  final bool dense;

  const CommonButton({
    super.key,
    required this.onTap,
    required this.label,
    this.dense = false,
    this.buttonColor = AppColors.primaryAppLightColor,
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(dense ? 10 : 12.r);
    return InkWell(
      onTap: () {
        onTap();
      },
      borderRadius: radius,
      child: Container(
        constraints: BoxConstraints(minWidth: 150.w),
        decoration: BoxDecoration(
            color: buttonColor,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                  offset: const Offset(0, 4),
                  blurRadius: 4,
                  spreadRadius: 0,
                  color: Colors.black.withAlpha(25))
            ]),
        padding: dense
            ? const EdgeInsets.symmetric(vertical: 7, horizontal: 8)
            : const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: FormBuilderTextStyle.bold14style
                  .copyWith(color: textColor, fontSize: dense ? 12 : 14),
              textAlign: dense ? TextAlign.center : null,
            ),
          ],
        ),
      ),
    );
  }
}
