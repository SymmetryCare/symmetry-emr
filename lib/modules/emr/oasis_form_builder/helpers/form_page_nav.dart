import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_leave_guard.dart';

/// Tells the open page (section) of an OASIS form where it sits among the
/// form's pages, and how to open the page before or after it. Put by the
/// form screen (OasisFormMapper) around the page it shows.
class FormPageScope extends InheritedWidget {
  /// The open page, counted from 0.
  final int index;

  /// How many pages the form has.
  final int count;

  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const FormPageScope({
    super.key,
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required super.child,
  });

  /// A form of one page has nothing to move between.
  bool get hasPages => count > 1;
  bool get hasPrevious => index > 0;
  bool get hasNext => index >= 0 && index < count - 1;

  static FormPageScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormPageScope>();

  @override
  bool updateShouldNotify(FormPageScope oldWidget) =>
      oldWidget.index != index || oldWidget.count != count;
}

/// Opens the page before ([next] false) or after ([next] true) the open
/// one. Asks first when the open page has answers not saved yet.
Future<void> goToFormPage(BuildContext context, {required bool next}) async {
  final scope = FormPageScope.maybeOf(context);
  if (scope == null || !(next ? scope.hasNext : scope.hasPrevious)) return;
  if (!await confirmLeavePage(context)) return;
  next ? scope.onNext() : scope.onPrevious();
}

/// "Previous page" / "Next page": a white pill with a blue border, like
/// Cancel under the form. Greyed on the first / last page; nothing at all
/// when the form has one page (or is not inside a [FormPageScope]).
class FormPageButton extends StatelessWidget {
  const FormPageButton({super.key, required this.next});

  /// true: Next page; false: Previous page.
  final bool next;

  static const previousLabel = 'Previous page';
  static const nextLabel = 'Next page';

  @override
  Widget build(BuildContext context) {
    final scope = FormPageScope.maybeOf(context);
    if (scope == null || !scope.hasPages) return const SizedBox.shrink();
    final enabled = next ? scope.hasNext : scope.hasPrevious;
    final color = enabled ? ColorManager.blueprime : const Color(0xFFB8B8B8);
    final textStyle = Theme.of(context)
        .textTheme
        .bodyMedium!
        .copyWith(color: color, fontWeight: FontWeight.bold);
    final icon = Icon(
      next ? Icons.arrow_forward_ios_rounded : Icons.arrow_back_ios_new_rounded,
      size: 14,
      color: color,
    );
    final button = InkWell(
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      onTap: enabled ? () => goToFormPage(context, next: next) : null,
      child: Container(
        decoration: BoxDecoration(
          color: ColorManager.white,
          border: Border.all(color: color, width: 1),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: next
              ? [Text(nextLabel, style: textStyle), icon]
              : [icon, Text(previousLabel, style: textStyle)],
        ),
      ),
    );
    if (enabled) return button;
    return Tooltip(
      message: next ? 'This is the last page' : 'This is the first page',
      child: MouseRegion(cursor: SystemMouseCursors.forbidden, child: button),
    );
  }
}

/// Previous page on the left, Next page on the right, and [child] (the
/// page's own buttons, e.g. Cancel / Save) centred between them. The 200 px
/// strip under a form page.
class FormPageNavRow extends StatelessWidget {
  const FormPageNavRow({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final hasPages = FormPageScope.maybeOf(context)?.hasPages ?? false;
    if (child == null && !hasPages) return const SizedBox.shrink();
    return SizedBox(
      height: 200,
      width: double.maxFinite,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            const FormPageButton(next: false),
            Expanded(child: Center(child: child ?? const SizedBox.shrink())),
            const FormPageButton(next: true),
          ],
        ),
      ),
    );
  }
}
