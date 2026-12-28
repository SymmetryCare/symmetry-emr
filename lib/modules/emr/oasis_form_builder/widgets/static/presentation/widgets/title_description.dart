import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/app_text_style.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/constants/responsive.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/provider/question_wapper_provider.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/ui_components/app_hover_tooltip.dart';
import 'package:provider/provider.dart';

import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/popup_handler.dart';

class TitleDescription extends StatelessWidget {
  final String? code;
  final String? title;
  final String? description;
  final List<String>? flags;
  final Widget? options;
  final String textAlign;
  final bool questionLookupEnabled;

  const TitleDescription(
      {super.key,
      this.code,
      this.title,
      this.description,
      this.flags,
      this.options,
      this.textAlign = 'justify',
      this.questionLookupEnabled = false});

  /// Below this width the code, title and flags no longer fit side by side.
  /// The title `Html` would be squeezed to a few px, and flutter_html's
  /// default 8 px body margin then gives it a negative width: a layout
  /// crash that leaves boxes unsized and floods the console with
  /// `!_debugDuringDeviceUpdate` on every mouse move. Stack them instead.
  static const double _minInlineWidth = 200;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final questionId = context.read<QuestionWrapper?>()?.question.id ?? 0;
        if (constraints.maxWidth < _minInlineWidth ||
            (options != null &&
                questionId ~/ 10000000 == 47 &&
                constraints.maxWidth < 400)) {
          return _stacked(context, isMobile);
        }
        return isMobile ? _mobile(context, isMobile) : _inline(context, isMobile);
      },
    );
  }

  Widget _stacked(BuildContext context, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (code != null && code!.isNotEmpty) QuestionMarkupCode(code: code!),
        if (title != null && title!.isNotEmpty)
          _getTitleWidget(context, isMobile),
        if (flags != null && flags!.isNotEmpty) _getFlagWidget(),
        if (description != null && description!.isNotEmpty)
          _getDescriptionWidget(isMobile),
        if (options != null) options!
      ],
    );
  }

  Widget _mobile(BuildContext context, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (code != null && code!.isNotEmpty)
              QuestionMarkupCode(code: code!),
            if (title != null && title!.isNotEmpty)
              Expanded(child: _getTitleWidget(context, isMobile)),
          ],
        ),
        if (flags != null && flags!.isNotEmpty) _getFlagWidget(),
        if (description != null && description!.isNotEmpty)
          _getDescriptionWidget(isMobile),
        if (options != null) options!
      ],
    );
  }

  Widget _inline(BuildContext context, bool isMobile) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (code != null && code!.isNotEmpty)
              QuestionMarkupCode(code: code!),
            if (title != null && title!.isNotEmpty && !questionLookupEnabled)
              Expanded(
                child: _getTitleWidget(context, isMobile),
              ),
            if (title != null && title!.isNotEmpty && questionLookupEnabled)
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: _getTitleWidget(context, isMobile),
                    ),
                    InkWell(
                      onTap: () async {
                        PopupHandler.questionLookupDialogForSelfCare(context);
                      },
                      child: Image.asset(
                        'assets/png/question_lookup.png',
                        height: 20,
                      ),
                    )
                  ],
                ),
              ),
            if (options != null) Expanded(child: options!),
            if (flags != null) _getFlagWidget(),
          ],
        ),
        if (description != null && description!.isNotEmpty)
          _getDescriptionWidget(isMobile),
      ],
    );
  }

  Widget _getTitleWidget(BuildContext context, bool isMobile) {
    final showFallsInfo = code == 'J1900' &&
        context.read<QuestionWrapper?>()?.question.id == 50142005;
    final titleData = showFallsInfo ? '$title<falls-info></falls-info>' : title;
    return Html(
      data:
          '${isMobile ? "<div style='text-align:$textAlign'>" : ""}$titleData${isMobile ? "</div>" : ""}',
      style: FormBuilderTextStyle.htmlTextStyle(false),
      shrinkWrap: true,
      extensions: [
        if (showFallsInfo)
          TagExtension.inline(
            tagsToExtend: const {'falls-info'},
            child: WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: InkWell(
                  onTap: () {},
                  child: const Icon(
                    Icons.info,
                    size: 18,
                    color: Color(0xFF009BFA),
                    semanticLabel: 'Information',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _getDescriptionWidget(bool isMobile) {
    return Html(
      data:
          '${isMobile ? "<div style='text-align:$textAlign'>" : ""}$description${isMobile ? "</div>" : ""}',
      style: FormBuilderTextStyle.htmlTextStyle(false),
    );
  }

  Widget _getFlagWidget() {
    return FlagOverlayWidget(flagList: flags!);
  }
}

class QuestionMarkupCode extends StatelessWidget {
  final String code;
  final EdgeInsetsGeometry padding;
  const QuestionMarkupCode({
    super.key,
    required this.code,
    this.padding = const EdgeInsets.only(top: 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: InkWell(
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        onTap: () {
          PopupHandler.showQuestionCodePopup(context, code);
        },
        child: Text(
          "($code)",
          style: FormBuilderTextStyle.bold10Style.copyWith(
              color: const Color(0xffFF0000),
              fontWeight: FontWeight.bold,
              decoration: TextDecoration.underline),
        ),
      ),
    );
  }
}
