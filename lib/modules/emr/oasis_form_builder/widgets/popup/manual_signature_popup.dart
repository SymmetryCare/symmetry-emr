import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_colors.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/primary_button.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/buttons/primary_outlined_button.dart';

/// "Clinician Signature" pop-up: draw a signature on a bordered pad, then
/// Save hands the PNG bytes to [onsignSaveAction] (the caller closes the
/// pop-ups). Sizes are fixed px, not ScreenUtil .w/.h, which stretch on
/// desktop.
class ManualSignaturePopup extends StatefulWidget {
  final void Function(Uint8List image)? onsignSaveAction;
  const ManualSignaturePopup({super.key, this.onsignSaveAction});

  @override
  State<ManualSignaturePopup> createState() => _ManualSignaturePopupState();
}

class _ManualSignaturePopupState extends State<ManualSignaturePopup> {
  final SignatureController sigController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.transparent,
  );

  bool _drawing = false;
  bool _saving = false;
  // The package has no canRedo: count undos since the last new stroke.
  int _redoSteps = 0;

  @override
  void initState() {
    super.initState();
    // Rebuild so the hint, Undo/Clear and Save follow what is drawn.
    sigController.addListener(_onChanged);
    sigController.onDrawStart = () => setState(() {
          _drawing = true;
          _redoSteps = 0; // a new stroke drops the redo history
        });
    sigController.onDrawEnd = () => setState(() => _drawing = false);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    sigController.removeListener(_onChanged);
    sigController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = Responsive.isMobile(context);
    final hasInk = sigController.isNotEmpty;
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: mobile ? 20 : 40),
          constraints: const BoxConstraints(maxWidth: 520),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x29000000), blurRadius: 24, offset: Offset(0, 8)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    mobile ? 16 : 24, 18, mobile ? 16 : 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Draw your signature inside the box below.',
                      style: FormBuilderTextStyle.normal12style.copyWith(
                          fontSize: 13, color: AppColors.textGreyColor),
                    ),
                    const SizedBox(height: 12),
                    _pad(mobile ? 170 : 210),
                    const SizedBox(height: 8),
                    _toolbar(hasInk),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.dividerColor),
              _actions(context, mobile, hasInk),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 12, 14),
      color: AppColors.primaryAppLightColor,
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Clinician Signature',
              style: FormBuilderTextStyle.normal12style.copyWith(
                  fontSize: 15,
                  color: Colors.white,
                  fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Close',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  /// The drawing area: rounded border (blue while drawing), light fill,
  /// "Sign here" hint + baseline until the first stroke.
  Widget _pad(double height) {
    final borderColor =
        _drawing ? AppColors.primaryAppColor : AppColors.textFieldBorderColor;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: _drawing ? 1.6 : 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: LayoutBuilder(builder: (context, c) {
          return Stack(
            children: [
              // Baseline the signature sits on.
              Positioned(
                left: 24,
                right: 24,
                bottom: height * 0.28,
                child: Row(
                  children: [
                    Text('✕',
                        style: TextStyle(
                            fontSize: 14,
                            color: AppColors.grey.withValues(alpha: 0.8))),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                          height: 1,
                          color: AppColors.grey.withValues(alpha: 0.5)),
                    ),
                  ],
                ),
              ),
              if (sigController.isEmpty)
                Center(
                  child: IgnorePointer(
                    child: Text(
                      'Sign here',
                      style: FormBuilderTextStyle.normal12style.copyWith(
                          fontSize: 16,
                          color: AppColors.hintGreyColor,
                          fontStyle: FontStyle.italic),
                    ),
                  ),
                ),
              Signature(
                controller: sigController,
                width: c.maxWidth,
                height: c.maxHeight,
                backgroundColor: Colors.transparent,
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _toolbar(bool hasInk) {
    Widget tool(IconData icon, String label, VoidCallback? onTap) {
      return TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primaryAppColor,
          disabledForegroundColor: AppColors.greyColor,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 34),
          textStyle: FormBuilderTextStyle.normal12style
              .copyWith(fontSize: 13, fontWeight: FontWeight.w500),
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 4,
      children: [
        tool(
            Icons.undo,
            'Undo',
            hasInk
                ? () {
                    _redoSteps++;
                    sigController.undo();
                  }
                : null),
        tool(
            Icons.redo,
            'Redo',
            _redoSteps > 0
                ? () {
                    _redoSteps--;
                    sigController.redo();
                  }
                : null),
        tool(
            Icons.delete_outline,
            'Clear',
            hasInk
                ? () {
                    _redoSteps = 0;
                    sigController.clear();
                  }
                : null),
      ],
    );
  }

  Widget _actions(BuildContext context, bool mobile, bool hasInk) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: mobile ? 16 : 24, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          PrimaryOutlinedButton(
            width: 100,
            height: 40,
            text: 'Cancel',
            radius: 8,
            textStyle: FormBuilderTextStyle.normal10style
                .copyWith(fontWeight: FontWeight.w600),
            onPressed: () {
              // Closes this pad and the Upload Signature chooser under it.
              Navigator.pop(context);
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 12),
          Opacity(
            opacity: hasInk && !_saving ? 1 : 0.5,
            child: PrimaryButton(
              label: _saving ? 'Saving…' : 'Save',
              borderRadius: 8,
              onTap: hasInk && !_saving ? onsignSaveButtonAction : null,
              height: 40,
              width: mobile ? 100 : 130,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              labelStyle: FormBuilderTextStyle.normal10style
                  .copyWith(fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> onsignSaveButtonAction() async {
    if (sigController.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Please sign before saving')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final Uint8List? data = await sigController.toPngBytes();
      if (data != null && data.isNotEmpty) {
        widget.onsignSaveAction?.call(data);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
