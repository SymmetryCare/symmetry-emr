import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/primary_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/dynamic/model/option_data_model.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/signature_upload_popup.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/overlays/local_notification_manager.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/static/presentation/widgets/image_preview_dialog_ui.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/uploaded_image_preview.dart';

class DynamicUploadElement extends StatelessWidget {
  const DynamicUploadElement(
      {super.key, required this.option, required this.questionWrapper});

  final OptionDataModel option;
  final QuestionWrapper questionWrapper;

  bool get _isPhysicalTherapySignature =>
      questionWrapper.question.id == 370619001;
  bool get _isSpeechTherapySignature => questionWrapper.question.id == 390645001;
  bool get _isRnOtherFollowUpSignature =>
      questionWrapper.question.id == 510879001;
  bool get _usesWrappingSignatureLayout =>
      questionWrapper.question.id == 300528001 ||
      questionWrapper.question.id == 300549003 ||
      questionWrapper.question.id == 430692001 ||
      _isRnOtherFollowUpSignature;

  static bool usesCompactPatientSignatureLayout(
    BuildContext context,
    int id,
  ) =>
      id == 380635001 ||
      (id == 651105001 && FormPatientScope.formIdOf(context) == 38);

  static bool _isMedicalSocialServicesSignature(BuildContext context, int id) =>
      id == 711125001 ||
      (id == 651105001 && FormPatientScope.formIdOf(context) == 71);

  @override
  Widget build(BuildContext context) {
    if (_usesWrappingSignatureLayout) return _buildRow(context);
    final restorePositions =
        _isMedicalSocialServicesSignature(context, questionWrapper.question.id);
    final useCompactLayout = restorePositions ||
        usesCompactPatientSignatureLayout(
          context,
          questionWrapper.question.id,
        );
    if (_isPhysicalTherapySignature || useCompactLayout) {
      return Padding(
        padding: EdgeInsets.only(
          left: restorePositions ? 0 : 8,
          top: restorePositions ? 0 : (useCompactLayout ? 10 : 8),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => _buildRow(
            context,
            constrained:
                !useCompactLayout && constraints.maxWidth < 350,
            useCompactLayout: useCompactLayout,
            restorePositions: restorePositions,
            stacked: useCompactLayout &&
                constraints.maxWidth < (restorePositions ? 326 + 10.w : 350),
          ),
        ),
      );
    }
    if (_isSpeechTherapySignature ||
        FormPatientScope.constrainControlsForComments(context)) {
      final row = LayoutBuilder(
        builder: (context, constraints) =>
            _buildRow(context, constrained: constraints.maxWidth < 390),
      );
      return _isSpeechTherapySignature
          ? Padding(padding: const EdgeInsets.only(left: 8, top: 12), child: row)
          : row;
    }
    return _buildRow(context);
  }

  Widget _buildRow(
    BuildContext context, {
    bool constrained = false,
    bool useCompactLayout = false,
    bool restorePositions = false,
    bool stacked = false,
  }) {
    final button = _getUploadButton(context, questionWrapper, option,
        constrained: constrained,
        useCompactLayout: useCompactLayout,
        restorePositions: restorePositions);
    final status = _getFileStatusButton(
      context,
      questionWrapper,
      option,
      useCompactLayout: useCompactLayout,
      restorePositions: restorePositions,
    );
    if (_usesWrappingSignatureLayout) {
      return Wrap(
        spacing: 16,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [button, status],
      );
    }
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: button,
          ),
          status,
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: restorePositions
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (constrained) Flexible(flex: 3, child: button) else button,
        customWidth(switch (questionWrapper.question.id) {
          // Original 16 px gap plus the width removed from the upload button.
          _ when restorePositions => 10 + 10.w,
          _ when constrained => 8,
          _ when useCompactLayout => 34,
          370619001 => 34,
          390645001 => 38,
          701124002 => 30,
          661110011 => 40,
          _ => 16,
        }),
        Flexible(
          flex: constrained ? 2 : 1,
          child: restorePositions
              ? Padding(padding: const EdgeInsets.only(top: 2), child: status)
              : status,
        ),
      ],
    );
  }

  Widget _getFileStatusButton(BuildContext context,
      QuestionWrapper questionWrapper, OptionDataModel option,
      {required bool useCompactLayout, required bool restorePositions}) {
    return UploadedImageStatusBox(
      image: option.image,
      value: option.value,
      emptyPadding: restorePositions
          ? const EdgeInsets.fromLTRB(15, 12, 19, 16)
          : useCompactLayout
          ? const EdgeInsets.symmetric(horizontal: 17, vertical: 14)
          : null,
      onTap: () {
        if (option.image == null && option.value.isEmpty) return;
        showDialog(
          context: context,
          builder: (context) {
            return ImagePreviewDialogUi(
              image: option.image,
              imageUrl: option.value,
              isButtonShow: false,
            );
          },
        );
      },
      onRemove: () => questionWrapper.updateUploadImageValue(option.index, null, ""),
    );
  }

  Widget _getUploadButton(
    BuildContext context,
    QuestionWrapper questionWrapper,
    OptionDataModel option, {
    required bool constrained,
    required bool useCompactLayout,
    required bool restorePositions,
  }) {
    final isVisitNotePatientSignature = questionWrapper.question.id == 360602001;
    final isDmeSignature = questionWrapper.question.id == 701124002;
    final isInfectionSignature = questionWrapper.question.id == 661110011;
    final usesLargerIcon =
        _isPhysicalTherapySignature ||
        _isSpeechTherapySignature ||
        useCompactLayout;
    return PrimaryButton(
        width: 137.w,
        centerLabel: !_usesWrappingSignatureLayout,
        padding: constrained
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 10)
            : restorePositions
            ? const EdgeInsets.fromLTRB(20, 12, 14, 6)
            : useCompactLayout
            ? const EdgeInsets.symmetric(horizontal: 17, vertical: 9)
            : _isPhysicalTherapySignature
            ? const EdgeInsets.symmetric(horizontal: 18, vertical: 11)
            : _isSpeechTherapySignature
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 10)
            : isInfectionSignature
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 13)
            : isVisitNotePatientSignature || isDmeSignature
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
            : null,
        iconSpacing: 8,
        icon: SvgPicture.asset(
          AppAsset.uploadSvgIcon,
          width: usesLargerIcon ? 22 : null,
          height: usesLargerIcon ? 22 : null,
        ),
        onTap: () async {
          showDialog(
            context: context,
            builder: (context) => SignatureUploadPopup(
              wrapActions: questionWrapper.question.id == 430692001 ||
                  _isRnOtherFollowUpSignature,
              onTakePhotoTap: () => onTakePhotoButtonAction(
                  context: context,
                  index: option.index,
                  questionWrapper: questionWrapper),
              onUploadFileTap: () => onFileUploadTapButtonAction(
                  context: context,
                  index: option.index,
                  questionWrapper: questionWrapper),
              onsignSaveAction: (image) => onSignUploadTapButtonAction(
                  context: context,
                  index: option.index,
                  image: image,
                  questionWrapper: questionWrapper),
            ),
          );
          // }
        },
        label: option.label);
  }

  Future<void> onSignUploadTapButtonAction(
      {required BuildContext context,
      required QuestionWrapper questionWrapper,
      required int index,
      required Uint8List image}) async {
    try {
      if (image.isNotEmpty) {
        questionWrapper.updateUploadImageValue(index, XFile.fromData(image),
            "signature${DateTime.now().millisecondsSinceEpoch}.png");

        // Close both dialogs
        Navigator.pop(context); // close preview
        Navigator.pop(context);
      }
    } catch (e) {}
  }

  Future<void> onFileUploadTapButtonAction(
      {required BuildContext context,
      required int index,
      required QuestionWrapper questionWrapper}) async {
    try {
      var file = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'png'],
        withData: true,
      );

      if ((file?.files ?? []).isNotEmpty) {
        // On web PlatformFile.path throws, so use the bytes + name (we ask
        // for withData: true) on every platform.
        final picked = file!.files.first;
        final imageBytes = picked.bytes;
        final name = picked.name;

        if (imageBytes != null && imageBytes.isNotEmpty) {
          showDialog(
            context: context,
            builder: (context) {
              return ImagePreviewDialogUi(
                image: XFile.fromData(imageBytes, name: name),
                onCancelOnTapAction: () {
                  Navigator.pop(context);
                },
                onSaveTapAction: () {
                  questionWrapper.updateUploadImageValue(
                      index, XFile.fromData(imageBytes, name: name), name);
                  // Close both dialogs
                  Navigator.pop(context); // close preview
                  Navigator.pop(context); // close SignatureUploadPopup
                },
              );
            },
          );
        }
      }
    } catch (e) {}
  }

  Future<void> onTakePhotoButtonAction(
      {required BuildContext context,
      required int index,
      required QuestionWrapper questionWrapper}) async {
    try {
      bool isCameraSupport =
          ImagePicker().supportsImageSource(ImageSource.camera);
      if (!isCameraSupport) {
        LocalNotificationManager.showErrorNotification(context, 'Error!',
            subtitle: 'Camera is not supported on this device');
      } else {
        var file = await ImagePicker()
            .pickImage(source: ImageSource.camera, requestFullMetadata: true);
        if (file == null) {
          return;
        }
        final path = file.path ?? "";
        final imageBytes = await file.readAsBytes();

        if (path.isNotEmpty) {
          showDialog(
            context: context,
            builder: (context) {
              return ImagePreviewDialogUi(
                image: XFile(path),
                imageUrl: path,
                onCancelOnTapAction: () {
                  Navigator.pop(context);
                },
                onSaveTapAction: () {
                  questionWrapper.updateUploadImageValue(
                      index, XFile.fromData(imageBytes!), path);
                  // Close both dialogs
                  Navigator.pop(context); // close preview
                  Navigator.pop(context); // close SignatureUploadPopup
                },
              );
            },
          );
        }
      }
    } catch (e) {
      LocalNotificationManager.showErrorNotification(context, 'Error!',
          subtitle: 'Camera is not supported on this device');
    }
  }
}
