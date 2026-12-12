import 'package:flutter/material.dart';

import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/app/router/emr_routes.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// The clinician desktop's top menu (Dashboard / Calendar / Patients /
/// Timesheet), reachable from screens pushed over the desktop, such as visit
/// notes and OASIS forms ([EmrFormTopMenu]).
///
/// The clinician desktop registers itself here while it is on screen:
/// [page] is the page its URL names, and [select] picks a tab exactly as its
/// own menu does. On the QA and Coder desktops nothing is registered, so
/// [page] is null and [EmrFormTopMenu] shows nothing.
class EmrDesktopTabs {
  EmrDesktopTabs._();

  /// The clinician desktop's current page; null when it isn't on screen.
  static final ValueNotifier<EmrPage?> page = ValueNotifier<EmrPage?>(null);

  /// The clinician desktop's whole URL location (page and patient screens).
  /// A form pushed over the desktop closes when it changes, see
  /// [EmrFormTopMenu].
  static final ValueNotifier<EmrLocation?> location =
      ValueNotifier<EmrLocation?>(null);

  /// Called by the clinician desktop whenever its URL location changes.
  static void show(EmrLocation at) {
    location.value = at;
    page.value = at.page;
  }

  static void Function(EmrPage page)? _select;
  static Object? _owner;

  /// Called by the clinician desktop: [select] picks a tab.
  static void register(Object owner, void Function(EmrPage page) select) {
    _owner = owner;
    _select = select;
  }

  /// Called by the clinician desktop when it goes away.
  static void unregister(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _select = null;
    page.value = null;
    location.value = null;
  }

  /// Go to [to], as the desktop's own menu would.
  static void select(EmrPage to) => _select?.call(to);
}

/// The four top-menu tabs for a screen pushed over the clinician desktop (a
/// visit note / OASIS form). The tab of the page underneath is highlighted.
/// Picking a tab asks first, since answers not saved yet would be lost,
/// then closes the form and goes to that tab.
///
/// The form has no URL of its own, so when the desktop's URL changes under
/// it (browser Back / Forward) the form closes too, instead of staying on
/// top of a different page.
class EmrFormTopMenu extends StatefulWidget {
  const EmrFormTopMenu({super.key});

  @override
  State<EmrFormTopMenu> createState() => _EmrFormTopMenuState();
}

class _EmrFormTopMenuState extends State<EmrFormTopMenu> {
  @override
  void initState() {
    super.initState();
    EmrDesktopTabs.location.addListener(_onLocationChanged);
  }

  @override
  void dispose() {
    EmrDesktopTabs.location.removeListener(_onLocationChanged);
    super.dispose();
  }

  void _onLocationChanged() {
    if (!mounted || EmrDesktopTabs.location.value == null) return;
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route == null || !route.isActive || route.settings is Page) return;
    Navigator.of(context).popUntil((Route<dynamic> r) => r.settings is Page);
  }

  static const List<EmrPage> _tabs = <EmrPage>[
    EmrPage.dashboard,
    EmrPage.calendar,
    EmrPage.patients,
    EmrPage.timesheet,
  ];

  static String _label(EmrPage page) => switch (page) {
        EmrPage.dashboard => 'Dashboard',
        EmrPage.calendar => 'Calendar',
        EmrPage.patients => 'Patients',
        EmrPage.timesheet => 'Timesheet',
        _ => '',
      };

  /// Asks "Leave this form?" first, unless the form is view only: nothing
  /// can be changed there, so there is nothing to lose.
  static Future<void> _leaveTo(BuildContext context, EmrPage to, {required bool viewOnly}) async {
    final bool leave = viewOnly ||
        (await showDialog<bool>(
          context: context,
          builder: (dialogContext) => ConfirmPopup(
            title: 'Leave this form?',
            message: 'Answers you have not saved will be lost.',
            confirmText: 'Leave',
            cancelText: 'Stay',
            onConfirm: () => Navigator.of(dialogContext).pop(true),
            onCancel: () => Navigator.of(dialogContext).pop(false),
          ),
        ) ??
            false);
    if (!leave || !context.mounted) return;
    // Close the form and anything pushed over it, down to the desktop's own
    // page (a router page; forms and popups are pushed without one).
    Navigator.of(context).popUntil((Route<dynamic> route) => route.settings is Page);
    EmrDesktopTabs.select(to);
  }

  @override
  Widget build(BuildContext context) {
    final List<EmrPage> tabs = _tabs;
    final bool viewOnly = FormReadOnly.of(context);
    return ValueListenableBuilder<EmrPage?>(
      valueListenable: EmrDesktopTabs.page,
      builder: (context, current, _) {
        if (current == null) return const SizedBox.shrink();
        return Row(
          children: <Widget>[
            for (final EmrPage tab in tabs) ...<Widget>[
              const SizedBox(width: 16),
              Expanded(
                child: CustomTitleButtonemr(
                  height: AppSize.s30,
                  width: AppSize.s100,
                  text: _label(tab),
                  onPressed: () => _leaveTo(context, tab, viewOnly: viewOnly),
                  isSelected: current == tab,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
