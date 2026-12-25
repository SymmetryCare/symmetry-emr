import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';

/// Keeps task columns measurable even when the comments panel narrows a card.
class CarePlanTaskTable extends StatefulWidget {
  const CarePlanTaskTable({super.key, required this.child});

  static const columnFlex = [34, 18, 24, 24];
  static const columnGap = 12.0;
  static const rowGap = 4.0;

  static Widget heading() {
    const labels = ['Task', 'Assigned', 'Frequency', 'Notes'];
    return Row(
      spacing: columnGap,
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            flex: columnFlex[i],
            child: Html(
              shrinkWrap: true,
              style: FormBuilderTextStyle.htmlTextStyle(false),
              data: i == 0
                  ? '<b>${labels[i]}</b>'
                  : '<div style="text-align:center"><b>${labels[i]}</b></div>',
            ),
          ),
      ],
    );
  }

  final Widget child;

  @override
  State<CarePlanTaskTable> createState() => _CarePlanTaskTableState();
}

class _CarePlanTaskTableState extends State<CarePlanTaskTable> {
  static const _minimumWidth = 500.0;
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _minimumWidth) return widget.child;
        return Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(width: _minimumWidth, child: widget.child),
          ),
        );
      },
    );
  }
}
