import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/vertical_icon_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/manual_signature_popup.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';

class SignatureUploadPopup extends StatelessWidget {
  const SignatureUploadPopup(
      {super.key,
      this.onManualSignTap,
      this.onTakePhotoTap,
      this.onsignSaveAction,
      this.onUploadFileTap,
      this.wrapActions = false});
  final void Function()? onManualSignTap;
  final void Function()? onTakePhotoTap;
  final void Function(Uint8List image)? onsignSaveAction;
  final void Function()? onUploadFileTap;
  final bool wrapActions;

  @override
  Widget build(BuildContext context) {
    // Narrow screens (under 834 px, tablets too): an 85 x 80 card left the
    // two-line label no room and cut it off. Room for icon + two lines.
    final narrow = Responsive.isMobile(context);
    final cardWidth = narrow ? 104.0 : 166.0;
    final cardHeight = narrow ? 92.0 : 110.0;
    Widget action(int index) {
      const labels = ['Manual Signature', 'Take a Photo', 'Upload File'];
      const icons = [
        AppAsset.manaulSignatureSvgIcon,
        AppAsset.cameraSvgIcon,
        AppAsset.uploadSvgIcon
      ];
      return VerticalIconButton(
        width: cardWidth,
        height: cardHeight,
        onTap: () {
          switch (index) {
            case 0:
              showDialog(
                context: context,
                builder: (context) => ManualSignaturePopup(
                  onsignSaveAction: (image) => onsignSaveAction!(image),
                ),
              );
              onManualSignTap?.call();
              break;
            case 1:
              onTakePhotoTap?.call();
              break;
            case 2:
              onUploadFileTap?.call();
              break;
          }
        },
        icon: SvgPicture.asset(
          icons[index],
          // Source SVGs are 18 px; show them a bit larger.
          width: narrow ? 24 : 28,
          height: narrow ? 24 : 28,
          colorFilter:
              const ColorFilter.mode(AppColors.textGreyColor, BlendMode.srcIn),
        ),
        labelStyle: FormBuilderTextStyle.regular16style
            .copyWith(fontSize: narrow ? 12 : 14, fontWeight: FontWeight.w500),
        label: labels[index],
      );
    }

    final spacing = narrow ? 10.0 : 59.0;
    final choices = wrapActions
        ? SingleChildScrollView(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing,
              runSpacing: 12,
              children: List.generate(3, action),
            ),
          )
        : SizedBox(
            height: cardHeight,
            child: ListView.separated(
              itemCount: 3,
              shrinkWrap: true,
              scrollDirection: Axis.horizontal,
              separatorBuilder: (_, __) => customWidth(spacing),
              itemBuilder: (_, index) => action(index),
            ),
          );
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: narrow ? 20 : 73,
            vertical: narrow ? 20 : 44,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: choices,
        ),
      ),
    );
  }
}
