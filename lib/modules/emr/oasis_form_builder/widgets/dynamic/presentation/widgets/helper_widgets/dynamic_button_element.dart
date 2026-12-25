import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_popup.dart';

typedef DynamicCallBack = Function(String value, int index);

class DynamicButtonElement extends StatelessWidget {
  const DynamicButtonElement(
      {super.key,
      required this.label,
      required this.value,
      required this.selected,
      required this.onTap,
      required this.index,
      this.hint,
      this.buttonSize});

  final String label;
  final String value;
  final int index;
  final DynamicCallBack onTap;
  final bool selected;
  final String? hint;
  final Size? buttonSize;

  @override
  Widget build(BuildContext context) {
    final constrain = FormPatientScope.constrainControlsForComments(context);
    return Padding(
      padding: buttonSize == null ? const EdgeInsets.all(4) : EdgeInsets.zero,
      child: constrain
          ? LayoutBuilder(
              builder: (context, constraints) {
                if (!constraints.hasBoundedWidth) return _buildRow();
                final hasHint = hint?.trim().isNotEmpty ?? false;
                final width = constraints.maxWidth;
                final hintSpace = hasHint ? (width * .32).clamp(0.0, 120.0) : 0;
                return _buildRow(
                  maxButtonWidth: width - hintSpace,
                  showHint: hasHint,
                );
              },
            )
          : _buildRow(),
    );
  }

  Widget _buildRow({double? maxButtonWidth, bool? showHint}) {
    final button = _getButtonWidget(maxButtonWidth);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (maxButtonWidth == null)
          Flexible(
            flex: (hint?.trim().isNotEmpty ?? false) ? 0 : 1,
            child: button,
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxButtonWidth),
            child: button,
          ),
        // Not for a blank hint: in a narrow card it was left 0 px and crashed.
        if (showHint ?? (hint?.trim().isNotEmpty ?? false))
          Flexible(child: _getHintWidget()),
      ],
    );
  }

  Widget _getButtonWidget(double? maxWidth) {
    final size = buttonSize;
    final labelStyles = FormBuilderTextStyle.htmlTextStyle(selected);
    if (size != null) {
      labelStyles['body']!.margin = Margins.zero;
    }
    return InkWell(
      onTap: () {
        onTap(value, index);
      },
      hoverColor: const Color(0xff51B5E6),
      child: Container(
          width: size?.width,
          constraints: size == null
              ? BoxConstraints(minWidth: 50.w)
              : BoxConstraints(minHeight: size.height),
          decoration: BoxDecoration(
              borderRadius:
                  BorderRadius.all(Radius.circular(size == null ? 20.r : 20)),
              color: selected ? const Color(0xff51B5E6) : Colors.white,
              boxShadow: [
                BoxShadow(
                    offset: const Offset(0, 2),
                    blurRadius: 4,
                    spreadRadius: 0,
                    color: Colors.black.withAlpha(25))
              ]),
          padding: EdgeInsets.symmetric(
            horizontal: maxWidth == null
                ? (size == null ? 20.w : 8)
                : (size == null ? 20.w : 8.0)
                    .clamp(0.0, maxWidth * .2)
                    .toDouble(),
            vertical: size == null ? 1.h : 3,
          ),
          child: Center(
            child: Html(
              shrinkWrap: true,
              data: label,
              style: labelStyles,
            ),
          )),
    );
  }

  Widget _getHintWidget() {
    return Html(
      shrinkWrap: true,
      data: '<i>$hint</i>',
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }
}
