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

  bool get _isSpeechTherapySignature => questionWrapper.question.id == 390645001;

  @override
  Widget build(BuildContext context) {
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

  Widget _buildRow(BuildContext context, {bool constrained = false}) {
    final button = _getUploadButton(context, questionWrapper, option,
        constrained: constrained);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (constrained) Flexible(flex: 3, child: button) else button,
        customWidth(constrained ? 8 : switch (questionWrapper.question.id) {
          390645001 => 38,
          701124002 => 30,
          661110011 => 40,
          _ => 16,
        }),
        Flexible(
          flex: constrained ? 2 : 1,
          child: _getFileStatusButton(context, questionWrapper, option),
        ),
      ],
    );
  }

  Widget _getFileStatusButton(BuildContext context,
      QuestionWrapper questionWrapper, OptionDataModel option) {
    return UploadedImageStatusBox(
      image: option.image,
      value: option.value,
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

  Widget _getUploadButton(BuildContext context, QuestionWrapper questionWrapper,
      OptionDataModel option, {required bool constrained}) {
    final isVisitNotePatientSignature = questionWrapper.question.id == 360602001;
    final isDmeSignature = questionWrapper.question.id == 701124002;
    final isInfectionSignature = questionWrapper.question.id == 661110011;
    return PrimaryButton(
        width: 137.w,
        padding: constrained
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 10)
            : _isSpeechTherapySignature
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 10)
            : isInfectionSignature
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 13)
            : isVisitNotePatientSignature || isDmeSignature
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
            : null,
        iconSpacing: constrained ||
                _isSpeechTherapySignature ||
                isVisitNotePatientSignature ||
                isDmeSignature ||
                isInfectionSignature
            ? 8
            : null,
        icon: SvgPicture.asset(
          AppAsset.uploadSvgIcon,
          width: _isSpeechTherapySignature ? 22 : null,
          height: _isSpeechTherapySignature ? 22 : null,
        ),
        onTap: () async {
          showDialog(
            context: context,
            builder: (context) => SignatureUploadPopup(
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
