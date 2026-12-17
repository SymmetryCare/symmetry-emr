import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/constant_import.dart';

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
    return Padding(
      padding: buttonSize == null ? const EdgeInsets.all(4) : EdgeInsets.zero,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _getButtonWidget(),
          if (hint != null)
            Flexible(
              child: _getHintWidget(),
            )
        ],
      ),
    );
  }

  Widget _getButtonWidget() {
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
          padding: size == null
              ? EdgeInsets.symmetric(horizontal: 20.w, vertical: 1.h)
              : const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
