import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_shimmer.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// The patient the Plan of Care screen is open for. Every section reads
/// [ptId] from here so the section widgets stay `const`.
class PocScope extends InheritedWidget {
  final int ptId;
  const PocScope({super.key, required this.ptId, required super.child});

  static int ptIdOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PocScope>();
    assert(scope != null, 'PocScope missing above this widget');
    return scope?.ptId ?? 0;
  }

  @override
  bool updateShouldNotify(PocScope old) => old.ptId != ptId;
}

/// Hands a section's builder a way to reload or replace its data.
class PocLoaderController<T> {
  final VoidCallback reload;
  final ValueChanged<T> set;
  const PocLoaderController(this.reload, this.set);
}

/// Loads [load] once and shows a spinner, an error with Retry, or [builder].
class PocLoader<T> extends StatefulWidget {
  final Future<T> Function(BuildContext context) load;
  final Widget Function(BuildContext context, T data, PocLoaderController<T> c)
      builder;
  const PocLoader({super.key, required this.load, required this.builder});

  @override
  State<PocLoader<T>> createState() => _PocLoaderState<T>();
}

class _PocLoaderState<T> extends State<PocLoader<T>> {
  T? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.load(context);
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return EmrLoadSwitch(
      loading: _loading,
      skeleton: const PocLoadingView(),
      builder: (context) {
    if (_error != null || _data is! T) {
      return PocErrorView(message: _error ?? 'No data.', onRetry: _load);
    }
    return widget.builder(
      context,
      _data as T,
      PocLoaderController<T>(_load, (v) {
        if (mounted) setState(() => _data = v);
      }),
    );
      },
    );
  }
}

class PocLoadingView extends StatelessWidget {
  const PocLoadingView({super.key});

  @override
  Widget build(BuildContext context) => const EmrPanelShimmer(
        kind: EmrSkeleton.paragraph,
        count: 8,
        height: 220,
        padding: EdgeInsets.all(AppPadding.p20),
      );
}

class PocErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const PocErrorView({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppPadding.p30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 28, color: ColorManager.red),
              const SizedBox(height: AppSize.s10),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: FontSize.s12, color: ColorManager.darkgrey)),
              if (onRetry != null) ...[
                const SizedBox(height: AppSize.s10),
                TextButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ],
          ),
        ),
      );
}

/// Red error toast used after a failed save.
void showPocSnack(BuildContext context, String message, {bool error = true}) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.removeCurrentSnackBar(); // The newest message now, not after the last one.
  m?.showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: error ? ColorManager.red : null,
  ));
}

/// The ⓘ dialog of a Plan of Care row: [rows] (label/value pairs) and, when
/// [history] is given, who added / changed / removed it and when.
Future<void> showPocItemDetails(
  BuildContext context, {
  required List<MapEntry<String, String>> rows,
  Future<List<PocHistoryEntry>> Function()? history,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _PocDetailsDialog(rows: rows, history: history),
  );
}

class _PocDetailsDialog extends StatefulWidget {
  final List<MapEntry<String, String>> rows;
  final Future<List<PocHistoryEntry>> Function()? history;
  const _PocDetailsDialog({required this.rows, this.history});

  @override
  State<_PocDetailsDialog> createState() => _PocDetailsDialogState();
}

class _PocDetailsDialogState extends State<_PocDetailsDialog> {
  Future<List<PocHistoryEntry>>? _history;

  @override
  void initState() {
    super.initState();
    _history = widget.history?.call();
  }

  TextStyle get _k => TextStyle(
      fontSize: FontSize.s12, fontWeight: FontWeight.w700, color: ColorManager.grey);
  TextStyle get _v =>
      TextStyle(fontSize: FontSize.s12, color: ColorManager.darkgrey, height: 1.5);

  String _line(PocHistoryEntry h) {
    final what = h.action.isEmpty
        ? ''
        : '${h.action[0].toUpperCase()}${h.action.substring(1)}';
    final parts = [
      what,
      if (h.by.isNotEmpty) 'by ${h.by}',
      if (h.at.isNotEmpty) pocDateTime(h.at),
      if (h.from.isNotEmpty || h.to.isNotEmpty)
        '(${orEmpty(h.from)} to ${orEmpty(h.to)})',
      if (h.formName.isNotEmpty) '- ${h.formName}',
    ];
    return parts.where((p) => p.isNotEmpty).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Details',
          style: TextStyle(
              fontSize: FontSize.s14,
              fontWeight: FontWeight.w700,
              color: ColorManager.darkgrey)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final r in widget.rows) ...[
                Text(r.key, style: _k),
                const SizedBox(height: 2),
                Text(orEmpty(r.value), style: _v),
                const SizedBox(height: 12),
              ],
              if (_history != null) ...[
                Text('History', style: _k),
                const SizedBox(height: 4),
                FutureBuilder<List<PocHistoryEntry>>(
                  future: _history,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const EmrPanelShimmer(
                          kind: EmrSkeleton.paragraph,
                          count: 2,
                          height: 52,
                          padding: EdgeInsets.symmetric(vertical: 6));
                    }
                    if (snap.hasError) {
                      return Text('${snap.error}',
                          style: _v.copyWith(color: ColorManager.red));
                    }
                    final list = snap.data ?? const <PocHistoryEntry>[];
                    if (list.isEmpty) return Text('No history yet.', style: _v);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final h in list)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('•  ${_line(h)}', style: _v),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
