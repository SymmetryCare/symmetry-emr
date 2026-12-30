import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_order_status.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/dashboard_middle_widget_component/widgets/open_visit_form.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/patient_chart_tabs/subtabs_popup/pending_order_dialog.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';

/// The API calls behind [PocOrderController]; tests replace them.
class PocOrderApi {
  const PocOrderApi({
    required this.loadStatus,
    required this.findPending,
    required this.create,
    required this.write,
    required this.openOrder,
  });

  /// The real calls, for patient [ptId].
  factory PocOrderApi.of(BuildContext context, int ptId) => PocOrderApi(
        loadStatus: () => getPocOrderStatus(context, ptId),
        findPending: () => getPendingPhysicianOrder(context, ptId),
        create: (changeIds, combineWith) => createPocChangesOrderForm(context,
            ptId: ptId, changeIds: changeIds, combineWith: combineWith),
        write: (patientFormId, section) => addPocChangesToPhysicianOrder(context,
            patientFormId: patientFormId, section: section),
        openOrder: (patientFormId) =>
            openVisitForm(context, patientFormId: patientFormId, patientId: ptId),
      );

  /// Null: the backend has no order status for the Plan of Care yet.
  final Future<PocOrderStatus?> Function() loadStatus;
  final Future<PendingPhysicianOrder?> Function() findPending;
  final Future<int> Function(List<int> changeIds, int? combineWith) create;
  final Future<String> Function(int patientFormId, String section) write;
  final Future<void> Function(int patientFormId) openOrder;
}

/// Which Plan of Care changes need a Physician Order, for one patient. The
/// Plan of Care page has one for all its sections, so changes made in several
/// of them go in one order. Opened from an order ([orderFormId] and
/// [onlySection]), a change is written in THAT order as soon as it is saved.
class PocOrderController extends ChangeNotifier {
  PocOrderController(this.api, {this.orderFormId, this.onlySection, this.onOrderNote})
      : assert((orderFormId == null) == (onlySection == null));

  final PocOrderApi api;
  final int? orderFormId;
  final String? onlySection;

  /// Opened from an order: its S-BAR gets this Plan of Care note.
  final void Function(String note)? onOrderNote;

  bool get fromOrder => orderFormId != null;

  PocOrderStatus _status = const PocOrderStatus();
  PocOrderStatus get status => _status;

  /// The status could not be read (not the same as a backend without it).
  bool get loadFailed => _loadFailed;
  bool _loadFailed = false;

  /// Why the last change was not written in the order; null when it was.
  String? get writeError => _writeError;
  String? _writeError;

  bool get busy => _working > 0;
  int _working = 0;

  /// Goes up when the sections must load again (back from an order, where a
  /// change can have been taken back).
  int get revision => _revision;
  int _revision = 0;

  /// The changes already there when the page opened: only those made since
  /// keep the clinician on the page.
  Set<int>? _before;
  final Set<int> _unticked = {};
  int _seq = 0;
  bool _disposed = false;

  /// The changes shown in the bar.
  List<PocChange> get changes => onlySection == null
      ? _status.needsOrder
      : _status.inSection(onlySection!);

  List<int> get tickedIds => [
        for (final c in changes)
          if (!_unticked.contains(c.changeId)) c.changeId,
      ]..sort();

  bool isTicked(int changeId) => !_unticked.contains(changeId);

  void tick(int changeId, bool on) {
    on ? _unticked.remove(changeId) : _unticked.add(changeId);
    notifyListeners();
  }

  /// Made on this page and not ordered yet.
  int get madeHere => _before == null
      ? 0
      : _status.needsOrder.where((c) => !_before!.contains(c.changeId)).length;

  Future<void> load() async {
    final seq = ++_seq;
    PocOrderStatus? next;
    var failed = false;
    try {
      next = await api.loadStatus();
    } catch (_) {
      failed = true;
    }
    if (_disposed || seq != _seq) return;
    _loadFailed = failed;
    // A failed reload keeps what was known: a change must not look ordered.
    if (!failed) {
      _status = next ?? const PocOrderStatus();
      _before ??= {for (final c in _status.needsOrder) c.changeId};
    }
    notifyListeners();
  }

  /// [section] was saved.
  Future<void> saved(String section) async {
    if (fromOrder) await writeInOrder(section);
    if (!_disposed) await load();
  }

  /// Opened from an order: writes [section]'s changes in it.
  Future<bool> writeInOrder(String section) async {
    final formId = orderFormId;
    if (formId == null) return false;
    return whileBusy(() async {
      try {
        final note = await api.write(formId, section);
        _writeError = null;
        if (note.isNotEmpty) onOrderNote?.call(note);
        return true;
      } catch (e) {
        _writeError = e.toString();
        return false;
      }
    });
  }

  /// One order for the ticked changes; its patientFormId.
  Future<int> createOrder(int? combineWith) => whileBusy(() async {
        final id = await api.create(tickedIds, combineWith);
        await load();
        return id;
      });

  /// Opens the order; back from it, the sections and the status load again.
  Future<void> openOrder(int patientFormId) async {
    await api.openOrder(patientFormId);
    if (_disposed) return;
    _revision++;
    await load();
  }

  /// The buttons are off while [run] works.
  Future<T> whileBusy<T>(Future<T> Function() run) async {
    _working++;
    notifyListeners();
    try {
      return await run();
    } finally {
      _working--;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Hands the [PocOrderController] to the sections under it.
class PocOrderScope extends InheritedNotifier<PocOrderController> {
  const PocOrderScope(
      {super.key, required PocOrderController controller, required super.child})
      : super(notifier: controller);

  static PocOrderController? watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PocOrderScope>()?.notifier;

  static PocOrderController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PocOrderScope>()?.notifier;
}

/// The line under a Plan of Care row, as under a medication or an allergy:
/// "*Needs Order", or "Order created 12/21/2026" with View Order.
class PocOrderLine extends StatelessWidget {
  const PocOrderLine({super.key, required this.section, required this.itemKey});

  final String section;
  final String itemKey;

  @override
  Widget build(BuildContext context) {
    final orders = PocOrderScope.watch(context);
    if (orders == null) return const SizedBox.shrink();
    if (orders.status.needs(section, itemKey)) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSize.s2),
        child: Text('*Needs Order',
            style: TextStyle(
                fontSize: FontSize.s12, color: ColorManager.red, fontStyle: FontStyle.italic)),
      );
    }
    final order = orders.status.orderOf(section, itemKey);
    if (order == null) return const SizedBox.shrink();
    final formId = order.patientFormId;
    return Padding(
      padding: const EdgeInsets.only(top: AppSize.s2),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSize.s6,
        children: [
          Icon(Icons.check_circle, size: AppSize.s12, color: ColorManager.greenDark),
          Text(order.label,
              style: TextStyle(
                  fontSize: FontSize.s12,
                  color: ColorManager.greenDark,
                  fontStyle: FontStyle.italic)),
          // From an order there is already an order open.
          if (formId != null && !orders.fromOrder)
            InkWell(
              key: Key('poc-view-order-$section-$itemKey'),
              onTap: () => orders.openOrder(formId),
              child: Text('View Order',
                  style: TextStyle(
                      fontSize: FontSize.s12,
                      color: ColorManager.blueprime,
                      decoration: TextDecoration.underline)),
            ),
        ],
      ),
    );
  }
}

/// Create Order for the ticked Plan of Care changes: with a pending order,
/// Combine (today's) or Create new order first; then the order opens.
Future<void> createPocOrder(BuildContext context, PocOrderController orders) async {
  if (orders.busy) return;
  if (orders.tickedIds.isEmpty) {
    showPocSnack(context, 'Tick the changes to order.');
    return;
  }
  final formId = await orders.whileBusy(() => _createPocOrder(context, orders));
  if (formId > 0 && context.mounted) await orders.openOrder(formId);
}

/// The order's patientFormId; 0 when none was made.
Future<int> _createPocOrder(BuildContext context, PocOrderController orders) async {
  PendingPhysicianOrder? pending;
  try {
    pending = await orders.api.findPending();
  } catch (_) {
    pending = null; // Cannot check: a new order.
  }
  if (!context.mounted) return 0;
  int? combineWith;
  if (pending != null) {
    final choice = await askPendingOrder(context, date: pending.date, sameDay: pending.sameDay);
    if (choice == null || !context.mounted) return 0;
    if (choice == PendingOrderChoice.combine) combineWith = pending.patientFormId;
  }
  try {
    final formId = await orders.createOrder(combineWith);
    if (!context.mounted) return 0;
    showPocSnack(
        context,
        combineWith != null
            ? 'Added to the pending Physician Order of ${pendingOrderUsDate(pending!.date)}.'
            : 'Physician Order created. It is in the chart under Physician Orders.',
        error: false);
    return formId;
  } catch (e) {
    if (context.mounted) showPocSnack(context, e.toString());
    return 0;
  }
}

/// Over the sections: the changes that need an order, ticked, with Create
/// Order. Nothing when there are none. Opened from an order it only shows
/// what is not written in that order yet, with Add to This Order.
class PocOrderBar extends StatelessWidget {
  const PocOrderBar({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = PocOrderScope.watch(context);
    if (orders == null) return const SizedBox.shrink();
    final changes = orders.changes;
    final error = orders.writeError;
    if (changes.isEmpty && error == null) {
      return orders.loadFailed ? _loadFailed(orders) : const SizedBox.shrink();
    }
    final text = emrT(FontSize.s12, FontWeight.w400, EmrC.ink2);
    final n = changes.length;
    return Container(
      key: const Key('poc-order-bar'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
          AppPadding.p16, AppPadding.p10, AppPadding.p16, AppPadding.p4),
      padding: const EdgeInsets.all(AppPadding.p12),
      decoration: BoxDecoration(
        color: ColorManager.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ColorManager.red.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null)
            Text('Saved to the Plan of Care, but not written in this order. $error',
                style: text.copyWith(color: ColorManager.red))
          else
            Text(
                orders.fromOrder
                    ? '$n ${n == 1 ? 'change is' : 'changes are'} not in an order yet'
                    : '$n ${n == 1 ? 'change needs' : 'changes need'} a Physician Order',
                style: emrT(FontSize.s13, FontWeight.w600, EmrC.ink)),
          if (n > 0) ...[
            const SizedBox(height: AppSize.s8),
            // Many changes scroll here, so the section stays in view.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 132),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final c in changes) _change(orders, c, text)],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSize.s8),
          ElevatedButton(
            onPressed: orders.busy
                ? null
                : orders.fromOrder
                    ? () => orders.saved(orders.onlySection!)
                    : () => createPocOrder(context, orders),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorManager.blueprime,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p16, vertical: AppPadding.p10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSize.s20)),
              elevation: 0,
            ),
            child: Text(orders.fromOrder ? 'Add to This Order' : 'Create Order',
                style: const TextStyle(
                    color: Colors.white, fontSize: FontSize.s12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _change(PocOrderController orders, PocChange c, TextStyle text) {
    final line = Text.rich(TextSpan(children: [
      TextSpan(text: '${c.kindLabel}: ', style: text.copyWith(fontWeight: FontWeight.w600)),
      TextSpan(
          text: c.text,
          style: c.removed ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
      if (!orders.fromOrder)
        TextSpan(text: '  (${c.sectionLabel})', style: const TextStyle(color: EmrC.ink3)),
    ]), style: text);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!orders.fromOrder) ...[
            SizedBox(
              width: AppSize.s16,
              height: AppSize.s16,
              child: Checkbox(
                key: Key('poc-change-${c.changeId}'),
                value: orders.isTicked(c.changeId),
                onChanged: orders.busy ? null : (v) => orders.tick(c.changeId, v == true),
                activeColor: ColorManager.blueprime,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: ColorManager.blueprime, width: 1.2),
              ),
            ),
            const SizedBox(width: AppSize.s8),
          ],
          Expanded(child: line),
        ],
      ),
    );
  }

  Widget _loadFailed(PocOrderController orders) => Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p16, vertical: AppPadding.p6),
        child: InkWell(
          onTap: orders.load,
          child: Text('Could not check which changes need an order. Tap to retry.',
              style: TextStyle(fontSize: FontSize.s12, color: ColorManager.red)),
        ),
      );
}
