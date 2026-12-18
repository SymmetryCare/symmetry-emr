import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:shimmer/shimmer.dart';

/// Loading skeletons for EMR (Referral, Intake, Scheduler lists and the
/// Dashboard). They mirror the real layout so the screen doesn't jump when
/// the data arrives.

const Color _base = Color(0xFFE6EAF0);
const Color _highlight = Color(0xFFF7F9FC);
const Color _cardBorder = Color(0xFFE0E0E0);

/// Wraps grey [EmrShimmerBox]es in the moving shine.
class EmrShimmer extends StatelessWidget {
  const EmrShimmer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _base,
      highlightColor: _highlight,
      period: const Duration(milliseconds: 1600),
      child: child,
    );
  }
}

/// A rounded grey placeholder block. Use inside [EmrShimmer].
class EmrShimmerBox extends StatelessWidget {
  const EmrShimmerBox({super.key, this.width, this.height = 12, this.radius = 6, this.circle = false});

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: _base,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Skeleton for the EMR patient lists: a header strip and [rows] row cards
/// shaped like the real ones (white, 12px radius, thicker bottom border).
class EmrTableShimmer extends StatelessWidget {
  const EmrTableShimmer({super.key, this.rows = 6, this.columns = 5, this.header = true});

  final int rows;

  /// Draw the header strip too (off when the screen has its own header).
  final bool header;

  /// Number of text columns between the patient cell and the actions.
  final int columns;

  @override
  Widget build(BuildContext context) {
    // A plain Column inside EmrSkeletonFit, not a ListView: some screens
    // (Lab Results, Medications) show this inside a scroll view, where a
    // ListView gets unlimited height and throws "Vertical viewport was given
    // unbounded height". EmrSkeletonFit keeps the natural height there and
    // clips it where the height is limited.
    return EmrSkeletonFit(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header) _header(),
          for (var i = 0; i < rows; i++) _row(i),
        ],
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(27, 6, 21, 10),
      child: EmrShimmer(
        child: Row(children: [
          const EmrShimmerBox(width: 70, height: 10),
          const Spacer(flex: 2),
          for (var c = 0; c < columns; c++) ...[
            const Expanded(flex: 3, child: Align(alignment: Alignment.centerLeft, child: EmrShimmerBox(width: 64, height: 10))),
          ],
          const EmrShimmerBox(width: 64, height: 10),
        ]),
      ),
    );
  }

  Widget _row(int i) {
    // Vary bar lengths a little so it reads as text, not a grid.
    const lengths = [0.85, 0.6, 0.75, 0.5, 0.7, 0.9, 0.55];
    double len(int c) => lengths[(i + c) % lengths.length];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: const Border(
            bottom: BorderSide(color: _cardBorder, width: 3),
            left: BorderSide(color: _cardBorder, width: 1),
            right: BorderSide(color: _cardBorder, width: 1),
            top: BorderSide(color: _cardBorder, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        child: EmrShimmer(
          child: Row(children: [
            const EmrShimmerBox(height: 44, circle: true),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(widthFactor: len(0), child: const EmrShimmerBox(height: 12)),
                  const SizedBox(height: 7),
                  FractionallySizedBox(widthFactor: len(1) * 0.7, child: const EmrShimmerBox(height: 9)),
                  const SizedBox(height: 7),
                  FractionallySizedBox(widthFactor: len(2) * 0.6, child: const EmrShimmerBox(height: 9)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            for (var c = 0; c < columns; c++)
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(widthFactor: len(c + 3), child: const EmrShimmerBox(height: 11)),
                  ),
                ),
              ),
            const EmrShimmerBox(width: 30, height: 30, circle: true),
            const SizedBox(width: 12),
            const EmrShimmerBox(width: 110, height: 30, radius: 8),
          ]),
        ),
      ),
    );
  }
}

/// Fills a dashboard card body (chart or count area) while it loads.
class EmrCardBodyShimmer extends StatelessWidget {
  const EmrCardBodyShimmer({super.key, this.bars = false});

  /// Draw column-chart bars instead of text lines.
  final bool bars;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: EmrShimmer(
        child: bars
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (final f in const [0.45, 0.8, 0.6, 0.95, 0.35, 0.7, 0.55])
                    FractionallySizedBox(heightFactor: f, child: const EmrShimmerBox(width: 14, radius: 3)),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < 2; i++)
                    const Column(mainAxisSize: MainAxisSize.min, children: [
                      EmrShimmerBox(width: 48, height: 28),
                      SizedBox(height: 10),
                      EmrShimmerBox(width: 64, height: 10),
                    ]),
                ],
              ),
      ),
    );
  }
}

/// Skeleton for the whole EMR dashboard, matching its card grid: white
/// cards with their blue header strip, and avatar rows, stat icons and chart
/// bars inside, so the page looks like the dashboard it is about to be.
class EmrDashboardShimmer extends StatelessWidget {
  const EmrDashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(30, 8, 30, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Office picker
          const Row(children: [
            Spacer(flex: 6),
            Expanded(
              flex: 6,
              child: EmrShimmer(
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Padding(padding: EdgeInsets.only(left: 70), child: EmrShimmerBox(width: 130, height: 12)),
                  EmrShimmerBox(width: 200, height: 34, radius: 8),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          // Small stat cards | to-be-scheduled | scheduled patients list
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 5,
              child: Row(children: [
                Expanded(child: Column(children: [_stat(), const SizedBox(height: 17), _stat()])),
                const SizedBox(width: 15),
                Expanded(child: Column(children: [_stat(), const SizedBox(height: 17), _stat()])),
              ]),
            ),
            const SizedBox(width: 20),
            Expanded(flex: 3, child: _card(257, const EmrCardBodyShimmer())),
            const SizedBox(width: 20),
            Expanded(flex: 7, child: _card(255, const EmrListLinesShimmer(lines: 4))),
          ]),
          const SizedBox(height: 30),
          // Charts | highest case loads | most missed visits
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 6,
              child: Column(children: [
                _card(215, const EmrCardBodyShimmer(bars: true)),
                const SizedBox(height: 10),
                _card(225, const EmrCardBodyShimmer()),
              ]),
            ),
            const SizedBox(width: 20),
            Expanded(flex: 3, child: _card(445, const EmrListLinesShimmer(lines: 6))),
            const SizedBox(width: 20),
            Expanded(flex: 3, child: _card(445, const EmrListLinesShimmer(lines: 6))),
          ]),
        ],
      ),
    );
  }

  static BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6, offset: const Offset(0, 2))],
      );

  Widget _stat() {
    return Container(
      height: 120,
      decoration: _cardDecoration,
      padding: const EdgeInsets.all(14),
      child: const EmrShimmer(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            EmrShimmerBox(height: 36, circle: true),
            SizedBox(width: 10),
            Expanded(child: EmrShimmerBox(height: 10)),
          ]),
          Spacer(),
          EmrShimmerBox(width: 46, height: 22),
          SizedBox(height: 10),
          EmrShimmerBox(height: 6, radius: 3),
        ]),
      ),
    );
  }

  Widget _card(double height, Widget body) {
    return Container(
      height: height,
      decoration: _cardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          height: 35,
          color: const Color(0xFFF1F6FC),
          alignment: Alignment.center,
          child: const EmrShimmer(child: EmrShimmerBox(width: 140, height: 10)),
        ),
        Expanded(child: body),
      ]),
    );
  }
}

/// Avatar + name + detail rows, as in the dashboard lists. Fills the
/// height it is given, one row per [lines].
class EmrListLinesShimmer extends StatelessWidget {
  const EmrListLinesShimmer({super.key, required this.lines});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: EmrShimmer(
        child: Column(
          children: [
            for (var i = 0; i < lines; i++)
              Expanded(
                child: Row(children: [
                  const EmrShimmerBox(height: 30, circle: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(widthFactor: i.isEven ? 0.7 : 0.55, child: const EmrShimmerBox(height: 10)),
                        const SizedBox(height: 6),
                        FractionallySizedBox(widthFactor: i.isEven ? 0.4 : 0.5, child: const EmrShimmerBox(height: 8)),
                      ],
                    ),
                  ),
                  const EmrShimmerBox(width: 40, height: 10),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

/// Donut chart + legend rows, as in the dashboard's "Types of Visits" card.
class EmrDonutShimmer extends StatelessWidget {
  const EmrDonutShimmer({super.key, this.legendRows = 4});

  final int legendRows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: EmrShimmer(
        child: Row(children: [
          // A ring the size of the real donut (190, 22 thick).
          Container(
            width: 168,
            height: 168,
            margin: const EdgeInsets.all(11),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 22)),
          ),
          const SizedBox(width: 28),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < legendRows; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                Row(children: [
                  const EmrShimmerBox(width: 12, height: 12, radius: 3),
                  const SizedBox(width: 10),
                  Expanded(child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: i.isEven ? 0.6 : 0.45, child: const EmrShimmerBox(height: 10))),
                  const EmrShimmerBox(width: 28, height: 10),
                ]),
                const SizedBox(height: 6),
                const EmrShimmerBox(height: 5, radius: 3),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Thin progress line shown above a loading skeleton.
///
/// It creeps forward on its own (fast at first, slowing near 90%) so it never
/// looks stuck, jumps ahead whenever [progress] (the real share of finished
/// requests) is further along, and when [loading] turns false it runs to the
/// end and fades out. This makes the wait feel shorter than a bare skeleton.
class EmrLoadingBar extends StatefulWidget {
  const EmrLoadingBar({super.key, required this.loading, this.progress = 0, this.height = 3});

  final bool loading;

  /// Real progress, 0..1.
  final double progress;
  final double height;

  @override
  State<EmrLoadingBar> createState() => _EmrLoadingBarState();
}

class _EmrLoadingBarState extends State<EmrLoadingBar> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _value = 0;
  double _opacity = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (widget.loading) _start();
  }

  void _start() {
    _value = 0.08; // show something the moment loading starts
    _opacity = 1;
    _last = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  @override
  void didUpdateWidget(EmrLoadingBar old) {
    super.didUpdateWidget(old);
    if (widget.loading && !old.loading) {
      _start();
    } else if (!widget.loading && old.loading && !_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    setState(() {
      if (widget.loading) {
        // Ease toward 90%, never reaching it on its own.
        _value += (0.9 - _value) * dt * 0.9;
        final real = widget.progress.clamp(0.0, 1.0) * 0.95;
        if (real > _value) _value += (real - _value) * (dt * 10).clamp(0.0, 1.0);
      } else {
        _value += (1 - _value) * (dt * 14).clamp(0.0, 1.0);
        if (_value > 0.98) {
          _value = 1;
          _opacity -= dt * 4;
          if (_opacity <= 0) {
            _opacity = 0;
            _ticker.stop();
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_opacity <= 0) return SizedBox(height: widget.height);
    return IgnorePointer(
      child: Opacity(
        opacity: _opacity.clamp(0.0, 1.0),
        child: SizedBox(
          height: widget.height,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: _value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(3)),
                  gradient: const LinearGradient(colors: [Color(0xFF50B5E5), Color(0xFF1696C8)]),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF1696C8).withValues(alpha: 0.45), blurRadius: 6, offset: const Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fades [child] in while it moves up a little. Give each section its
/// [index] so they come in one after another.
class EmrReveal extends StatefulWidget {
  const EmrReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
    this.stagger = const Duration(milliseconds: 80),
    this.duration = const Duration(milliseconds: 450),
  });

  final Widget child;
  final int index;

  /// How far below its place the child starts, in pixels.
  final double offset;
  final Duration stagger;
  final Duration duration;

  @override
  State<EmrReveal> createState() => _EmrRevealState();
}

class _EmrRevealState extends State<EmrReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    final delay = widget.stagger * widget.index;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, widget.offset * (1 - _curve.value)), child: child),
      ),
    );
  }
}

/// Shape of a [EmrPanelShimmer].
enum EmrSkeleton {
  /// A few text-like bars of varying width (forms, details, text panels).
  lines,

  /// Stacked rounded rows (lists, tables, pickers).
  rows,

  /// One soft block filling the area (charts, documents, maps, calendars).
  block,

  /// Plain text lines of varying length (PDF / note text).
  paragraph,
}

/// Simple soft skeleton for any panel that is loading: a few rounded blocks
/// under one shine, nothing detailed. Fills a bounded area; where the height
/// is unbounded it uses [height].
class EmrPanelShimmer extends StatelessWidget {
  const EmrPanelShimmer({super.key, this.kind = EmrSkeleton.lines, this.count = 4, this.height = 200, this.padding = const EdgeInsets.all(16)});

  final EmrSkeleton kind;

  /// How many bars / rows to draw (ignored for [EmrSkeleton.block]).
  final int count;

  /// Used only when the parent gives no height limit.
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    // Fill whatever space is offered, like the Center(spinner) it replaces,
    // so the panel keeps its size when the content arrives. Not a
    // LayoutBuilder: these panels often sit inside IntrinsicHeight, which
    // LayoutBuilder can't answer (it breaks layout and every hit test after).
    return _EmrFill(
      fallbackWidth: 300,
      fallbackHeight: height,
      child: ClipRect(child: Padding(padding: padding, child: EmrShimmer(child: _shape()))),
    );
  }

  Widget _shape() {
    switch (kind) {
      case EmrSkeleton.block:
        return const SizedBox.expand(child: EmrShimmerBox(radius: 12));
      case EmrSkeleton.paragraph:
        const widths = [0.96, 0.88, 0.93, 0.7, 0.9, 0.82, 0.5];
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: FractionallySizedBox(widthFactor: widths[i % widths.length], child: const EmrShimmerBox(height: 10, radius: 5)),
              ),
          ]),
        );
      case EmrSkeleton.rows:
        // List rows: avatar, name, a detail line and a value on the right.
        const widths = [0.62, 0.48, 0.7, 0.55, 0.66, 0.5];
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(children: [
            for (var i = 0; i < count; i++)
              Container(
                height: 56,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  const EmrShimmerBox(height: 34, circle: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(widthFactor: widths[i % widths.length], child: const EmrShimmerBox(height: 11)),
                        const SizedBox(height: 8),
                        FractionallySizedBox(widthFactor: widths[(i + 2) % widths.length] * 0.6, child: const EmrShimmerBox(height: 8)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const EmrShimmerBox(width: 56, height: 10),
                ]),
              ),
          ]),
        );
      case EmrSkeleton.lines:
        // Form fields: a small label above a full-width input box.
        const widths = [0.22, 0.3, 0.18, 0.26, 0.2, 0.28];
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FractionallySizedBox(widthFactor: widths[i % widths.length], child: const EmrShimmerBox(height: 9)),
                  const SizedBox(height: 8),
                  const EmrShimmerBox(height: 32, radius: 6),
                ]),
              ),
          ]),
        );
    }
  }
}

/// The loading pattern used across EMR in place of a spinner:
///
/// * while [loading]: [skeleton] (default [EmrPanelShimmer]) with a thin
///   [EmrLoadingBar] across the top;
/// * when loading ends: the bar runs to the end and fades, the skeleton fades
///   out, and the content from [builder] fades in while rising a little.
///
/// [builder] runs only when not loading, so it can safely read loaded data.
/// Put this *inside* an `Expanded`/`Flexible`, never around one.
class EmrLoadSwitch extends StatefulWidget {
  const EmrLoadSwitch({super.key, required this.loading, required this.builder, this.skeleton, this.showBar = true});

  final bool loading;
  final WidgetBuilder builder;
  final Widget? skeleton;
  final bool showBar;

  /// Space between the progress line and the skeleton below it.
  static const double barGap = 10;

  @override
  State<EmrLoadSwitch> createState() => _EmrLoadSwitchState();
}

class _EmrLoadSwitchState extends State<EmrLoadSwitch> {
  int _gen = 0;
  bool _animateIn = false;
  bool _fadingSkeleton = false;

  @override
  void didUpdateWidget(EmrLoadSwitch old) {
    super.didUpdateWidget(old);
    if (old.loading && !widget.loading) {
      _gen++;
      _animateIn = true;
      _fadingSkeleton = true;
    }
  }

  /// The skeleton sits a little below the progress line so the line never
  /// touches the first skeleton row.
  Widget get _skeleton {
    final skeleton = widget.skeleton ?? const EmrPanelShimmer();
    if (!widget.showBar) return skeleton;
    return Padding(padding: const EdgeInsets.only(top: EmrLoadSwitch.barGap), child: skeleton);
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (widget.loading) {
      body = _skeleton;
    } else {
      final content = widget.builder(context);
      body = _animateIn ? EmrReveal(key: ValueKey(_gen), child: content) : content;
    }
    if (!widget.showBar && !_fadingSkeleton) return body;
    // passthrough: the content gets exactly the constraints it had before
    // (tight stays tight), so wrapping a loader doesn't change layout.
    return Stack(fit: StackFit.passthrough, children: [
      body,
      if (!widget.loading && _fadingSkeleton)
        Positioned.fill(child: _FadeAway(key: ValueKey('fade$_gen'), child: _skeleton)),
      if (widget.showBar)
        Positioned(top: 0, left: 0, right: 0, child: EmrLoadingBar(loading: widget.loading)),
    ]);
  }
}

/// Fades [child] out once and then removes it, without rebuilding the
/// parent (so the loaded content isn't rebuilt when the skeleton is gone).
class _FadeAway extends StatefulWidget {
  const _FadeAway({super.key, required this.child});

  final Widget child;

  @override
  State<_FadeAway> createState() => _FadeAwayState();
}

class _FadeAwayState extends State<_FadeAway> {
  bool _gone = false;

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 0),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeIn,
        onEnd: () {
          if (mounted) setState(() => _gone = true);
        },
        builder: (context, v, child) => Opacity(opacity: v, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Placeholder for a network image (avatar, photo) while it downloads: a
/// shimmering fill clipped by the image's own shape.
class EmrImageShimmer extends StatelessWidget {
  const EmrImageShimmer({super.key, this.size = 40, this.circle = true});

  /// Used only when the parent gives no size.
  final double size;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    // Bounded → fill it; unbounded → [size]. Circle stays round (shortest side).
    return _EmrFill(
      fallbackWidth: size,
      fallbackHeight: size,
      child: EmrShimmer(
        child: circle
            ? const Center(child: AspectRatio(aspectRatio: 1, child: EmrShimmerBox(circle: true)))
            : const EmrShimmerBox(radius: 8),
      ),
    );
  }
}


/// Lets a tall skeleton sit anywhere: where the height is limited it is
/// clipped (no overflow stripes), where it isn't it keeps its natural height.
class EmrSkeletonFit extends StatelessWidget {
  const EmrSkeletonFit({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The child always gets an unlimited height and is clipped to whatever
    // height the parent allows. Unlike a LayoutBuilder this also works
    // inside IntrinsicHeight.
    return ClipRect(
      child: OverflowBox(
        minHeight: 0,
        maxHeight: double.infinity,
        fit: OverflowBoxFit.deferToChild,
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}

/// Fills the space it is given; where width or height is unbounded it uses
/// the fallback instead. Reports the fallbacks as its intrinsic size, so it is
/// safe under IntrinsicHeight / IntrinsicWidth (a LayoutBuilder is not).
class _EmrFill extends SingleChildRenderObjectWidget {
  const _EmrFill({required this.fallbackWidth, required this.fallbackHeight, super.child});

  final double fallbackWidth;
  final double fallbackHeight;

  @override
  _RenderEmrFill createRenderObject(BuildContext context) =>
      _RenderEmrFill(fallbackWidth, fallbackHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderEmrFill renderObject) {
    renderObject
      ..fallbackWidth = fallbackWidth
      ..fallbackHeight = fallbackHeight;
  }
}

class _RenderEmrFill extends RenderProxyBox {
  _RenderEmrFill(this._fallbackWidth, this._fallbackHeight);

  double _fallbackWidth;
  set fallbackWidth(double v) {
    if (v == _fallbackWidth) return;
    _fallbackWidth = v;
    markNeedsLayout();
  }

  double _fallbackHeight;
  set fallbackHeight(double v) {
    if (v == _fallbackHeight) return;
    _fallbackHeight = v;
    markNeedsLayout();
  }

  Size _sizeFor(BoxConstraints c) => c.constrain(Size(
        c.hasBoundedWidth ? c.maxWidth : _fallbackWidth,
        c.hasBoundedHeight ? c.maxHeight : _fallbackHeight,
      ));

  @override
  double computeMinIntrinsicWidth(double height) => 0;
  @override
  double computeMaxIntrinsicWidth(double height) => _fallbackWidth;
  @override
  double computeMinIntrinsicHeight(double width) => _fallbackHeight;
  @override
  double computeMaxIntrinsicHeight(double width) => _fallbackHeight;

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _sizeFor(constraints);

  @override
  void performLayout() {
    size = _sizeFor(constraints);
    child?.layout(BoxConstraints.tight(size));
  }
}

/// Skeleton for a month grid (Timesheet, Calendar month): weekday header
/// and [rows] rows of day cells with a day number and a chip or two.
class EmrCalendarGridShimmer extends StatelessWidget {
  const EmrCalendarGridShimmer({super.key, this.rows = 5});

  final int rows;

  @override
  Widget build(BuildContext context) {
    const border = BorderSide(color: Color(0xFFEEEEEE));
    return Column(
      children: [
        const SizedBox(height: 10),
        EmrShimmer(
          child: Row(children: [
            for (var c = 0; c < 7; c++)
              const Expanded(child: Center(child: EmrShimmerBox(width: 30, height: 10))),
          ]),
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0xFFEEEEEE)),
        Expanded(
          child: Column(
            children: [
              for (var r = 0; r < rows; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var c = 0; c < 7; c++)
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                            decoration: const BoxDecoration(border: Border(right: border, bottom: border)),
                            child: EmrShimmer(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const EmrShimmerBox(width: 16, height: 10),
                                  const Spacer(),
                                  if ((r + c) % 3 != 0) const EmrShimmerBox(height: 12, radius: 4),
                                  if ((r + c) % 3 == 1) ...const [SizedBox(height: 4), EmrShimmerBox(height: 12, radius: 4)],
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Skeleton for the week grid (Calendar): an hour column and [columns] day
/// columns with a few visit-shaped blocks, like the real grid.
class EmrWeekShimmer extends StatelessWidget {
  const EmrWeekShimmer({super.key, this.columns = 7});

  final int columns;

  static const _blocks = [
    [(0.04, 0.10), (0.22, 0.08), (0.46, 0.12), (0.70, 0.07)],
    [(0.10, 0.12), (0.34, 0.08), (0.56, 0.10)],
    [(0.02, 0.08), (0.18, 0.12), (0.42, 0.08), (0.62, 0.11)],
    [(0.12, 0.09), (0.30, 0.12), (0.58, 0.08)],
    [(0.06, 0.11), (0.26, 0.08), (0.46, 0.10), (0.74, 0.08)],
    [(0.16, 0.10)],
    [(0.30, 0.08)],
  ];

  @override
  Widget build(BuildContext context) {
    const line = Color(0xFFEEEEEE);
    return LayoutBuilder(builder: (context, box) {
      const timeWidth = 56.0;
      const headerHeight = 60.0;
      final gridHeight = (box.maxHeight - headerHeight).clamp(0.0, double.infinity);
      final colWidth = (box.maxWidth - timeWidth) / columns;
      final hours = (gridHeight / 80).floor().clamp(1, 12);
      final step = gridHeight / hours;
      return ClipRect(
        child: Stack(children: [
          for (var i = 1; i < hours; i++)
            Positioned(top: headerHeight + i * step, left: timeWidth, right: 0, height: 1, child: Container(color: line)),
          for (var c = 0; c <= columns; c++)
            Positioned(top: 0, bottom: 0, left: timeWidth + c * colWidth, width: 1, child: Container(color: line)),
          Positioned(top: headerHeight, left: 0, right: 0, height: 1, child: Container(color: line)),
          Positioned.fill(
            child: EmrShimmer(
              child: Stack(children: [
                for (var c = 0; c < columns; c++)
                  Positioned(
                    top: 18,
                    left: timeWidth + c * colWidth,
                    width: colWidth,
                    child: const Center(child: EmrShimmerBox(width: 44, height: 12)),
                  ),
                for (var i = 0; i < hours; i++)
                  Positioned(top: headerHeight + i * step + 4, left: 12, child: const EmrShimmerBox(width: 28, height: 9)),
                for (var c = 0; c < columns; c++)
                  for (final (top, height) in _blocks[c % _blocks.length])
                    Positioned(
                      top: headerHeight + top * gridHeight,
                      height: height * gridHeight,
                      left: timeWidth + c * colWidth + 4,
                      width: colWidth - 8,
                      child: const EmrShimmerBox(radius: 6),
                    ),
              ]),
            ),
          ),
        ]),
      );
    });
  }
}

/// Skeleton for the Visit Details screen (dashboard "Today's Visits" row and
/// calendar visit): patient row, address line, discipline tabs, the visit
/// block and clinician cards on the left; the map and the three action
/// buttons on the right. Same paddings and flexes as the real screen so
/// nothing jumps when the data arrives.
class EmrVisitDetailsShimmer extends StatelessWidget {
  const EmrVisitDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return EmrSkeletonFit(
      child: EmrShimmer(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // ── Left panel ──
          Expanded(
            flex: 6,
            child: Padding(
              padding: const EdgeInsets.only(left: 40, right: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Patient row: avatar + name lines, badges, phone, date/time.
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(
                    flex: 3,
                    child: Row(children: [
                      const EmrShimmerBox(height: 56, circle: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                          FractionallySizedBox(widthFactor: 0.75, child: EmrShimmerBox(height: 12)),
                          SizedBox(height: 7),
                          FractionallySizedBox(widthFactor: 0.9, child: EmrShimmerBox(height: 9)),
                          SizedBox(height: 6),
                          FractionallySizedBox(widthFactor: 0.45, child: EmrShimmerBox(height: 8)),
                          SizedBox(height: 5),
                          FractionallySizedBox(widthFactor: 0.6, child: EmrShimmerBox(height: 8)),
                        ]),
                      ),
                    ]),
                  ),
                  Expanded(
                    flex: 3,
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                      EmrShimmerBox(width: 30, height: 18, radius: 4),
                      SizedBox(width: 6),
                      EmrShimmerBox(width: 30, height: 18, radius: 4),
                    ]),
                  ),
                  Expanded(
                    flex: 2,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                      FractionallySizedBox(widthFactor: 0.7, child: EmrShimmerBox(height: 8)),
                      SizedBox(height: 7),
                      FractionallySizedBox(widthFactor: 0.85, child: EmrShimmerBox(height: 11)),
                    ]),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                      FractionallySizedBox(widthFactor: 0.35, child: EmrShimmerBox(height: 9)),
                      SizedBox(height: 7),
                      FractionallySizedBox(widthFactor: 0.5, child: EmrShimmerBox(height: 10)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 22),

                // Address · zone · charge · episode · in zone · chat.
                Row(children: const [
                  EmrShimmerBox(height: 13, circle: true),
                  SizedBox(width: 6),
                  Expanded(flex: 5, child: EmrShimmerBox(height: 9)),
                  SizedBox(width: 14),
                  Expanded(flex: 1, child: EmrShimmerBox(height: 9)),
                  SizedBox(width: 14),
                  Expanded(flex: 1, child: EmrShimmerBox(height: 9)),
                  SizedBox(width: 14),
                  Expanded(flex: 4, child: EmrShimmerBox(height: 9)),
                  SizedBox(width: 14),
                  Expanded(flex: 1, child: EmrShimmerBox(height: 9)),
                  SizedBox(width: 14),
                  EmrShimmerBox(height: 22, circle: true),
                ]),
                const SizedBox(height: 14),
                const EmrShimmerBox(height: 1, radius: 0),

                // Discipline tabs.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                    EmrShimmerBox(width: 44, height: 12),
                    SizedBox(width: 56),
                    EmrShimmerBox(width: 44, height: 12),
                  ]),
                ),

                // Remaining frequency.
                const FractionallySizedBox(widthFactor: 0.4, child: EmrShimmerBox(height: 10)),
                const SizedBox(height: 14),

                // Today's Visit block.
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    border: Border.all(color: _cardBorder),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: const [
                      EmrShimmerBox(width: 90, height: 11),
                      Spacer(),
                      EmrShimmerBox(width: 64, height: 18, radius: 9),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: const [
                      EmrShimmerBox(width: 20, height: 20, radius: 4),
                      SizedBox(width: 10),
                      Expanded(child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: 0.4, child: EmrShimmerBox(height: 10))),
                      EmrShimmerBox(width: 70, height: 9),
                      SizedBox(width: 16),
                      EmrShimmerBox(width: 90, height: 9),
                    ]),
                  ]),
                ),
                const SizedBox(height: 18),

                // Clinicians.
                const EmrShimmerBox(width: 80, height: 11),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < 2; i++)
                    Container(
                      width: 180,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        border: Border.all(color: _cardBorder),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(children: const [
                        EmrShimmerBox(height: 32, circle: true),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            FractionallySizedBox(widthFactor: 0.85, child: EmrShimmerBox(height: 10)),
                            SizedBox(height: 6),
                            EmrShimmerBox(width: 28, height: 14, radius: 4),
                          ]),
                        ),
                      ]),
                    ),
                ]),
              ]),
            ),
          ),

          // ── Right panel: map + actions ──
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: 40, left: 10),
              child: Column(children: [
                const SizedBox(height: 300, width: double.infinity, child: EmrShimmerBox(radius: 8)),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    for (var i = 0; i < 3; i++)
                      const Column(children: [
                        EmrShimmerBox(height: 18, circle: true),
                        SizedBox(height: 6),
                        EmrShimmerBox(width: 52, height: 8),
                      ]),
                  ]),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The cache key of a photo URL. The backend signs S3 links again on every
/// response (new `X-Amz-Signature`, `X-Amz-Date`...), so the same photo comes
/// back under a new URL each time; keyed by the full URL, every reload missed
/// the cache, downloaded the photo again and flashed the shimmer. A signed
/// link is keyed by its address without the query; any other URL as it is.
String emrImageCacheKey(String url) {
  final q = url.indexOf('?');
  if (q < 0) return url;
  final query = url.substring(q + 1);
  final signed = query.contains('X-Amz-Signature=') || query.contains('Signature=');
  return signed ? url.substring(0, q) : url;
}

/// A network photo that shows a shimmering placeholder (circle by default)
/// until its first frame is decoded, then fades the photo in over it.
///
/// Uses `frameBuilder`, not `loadingBuilder`: on web the byte progress is
/// often never reported, so a `loadingBuilder` placeholder never shows and
/// the slot stays blank until the photo pops in.
class EmrFadeInImage extends StatelessWidget {
  const EmrFadeInImage({
    super.key,
    required this.url,
    this.size,
    this.circle = true,
    this.fit = BoxFit.cover,
    this.error,
    this.fadeDuration = const Duration(milliseconds: 350),
  });

  final String url;

  /// Width and height. Null: the image takes the space its parent gives
  /// (e.g. a chat attachment in a sized box).
  final double? size;
  final bool circle;
  final BoxFit fit;

  /// Shown if the photo fails to load. Defaults to an empty grey shape.
  final Widget? error;
  final Duration fadeDuration;

  @override
  Widget build(BuildContext context) {
    final size = this.size;
    final fallback = error ??
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _base,
            shape: circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: circle ? null : BorderRadius.circular(8),
          ),
        );
    final image = Image(
      // Keyed by the photo's address without the signature, so a re-signed
      // link to the same photo is a cache hit and doesn't load it again.
      image: CachedNetworkImageProvider(url, cacheKey: emrImageCacheKey(url)),
      width: size,
      height: size,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => fallback,
      frameBuilder: (context, child, frame, sync) {
        // Already in the cache: show it at once, no shimmer or fade.
        if (sync) return child;
        return _EmrImageFade(
          loaded: frame != null,
          duration: fadeDuration,
          placeholder: EmrImageShimmer(size: size ?? 120, circle: circle),
          child: child,
        );
      },
    );
    return SizedBox(
      width: size,
      height: size,
      child: circle ? ClipOval(child: image) : ClipRRect(borderRadius: BorderRadius.circular(8), child: image),
    );
  }
}

/// Shimmer underneath, the photo fading in on top; the shimmer is dropped
/// once the fade is over so it doesn't keep animating behind the photo.
class _EmrImageFade extends StatefulWidget {
  const _EmrImageFade({required this.loaded, required this.duration, required this.placeholder, required this.child});

  final bool loaded;
  final Duration duration;
  final Widget placeholder;
  final Widget child;

  @override
  State<_EmrImageFade> createState() => _EmrImageFadeState();
}

class _EmrImageFadeState extends State<_EmrImageFade> {
  bool _faded = false;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.passthrough, children: [
      if (!_faded) Positioned.fill(child: widget.placeholder),
      AnimatedOpacity(
        opacity: widget.loaded ? 1 : 0,
        duration: widget.duration,
        curve: Curves.easeOut,
        onEnd: () {
          if (widget.loaded && mounted) setState(() => _faded = true);
        },
        child: widget.child,
      ),
    ]);
  }
}

/// Shown in place of a popup while the data it needs is still loading (a
/// `showDialog` whose FutureBuilder is waiting): a white rounded card the
/// size of a small popup, with the blue progress line across its top and a
/// soft skeleton inside. Replaces a bare spinner floating over the barrier.
class EmrDialogLoading extends StatelessWidget {
  const EmrDialogLoading({
    super.key,
    this.width = 480,
    this.height = 320,
    this.kind = EmrSkeleton.lines,
    this.count = 4,
  });

  final double width;
  final double height;
  final EmrSkeleton kind;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        elevation: 8,
        shadowColor: Colors.black26,
        child: SizedBox(
          width: width,
          height: height,
          child: EmrLoadSwitch(
            loading: true,
            skeleton: EmrPanelShimmer(kind: kind, count: count, padding: const EdgeInsets.fromLTRB(20, 18, 20, 12)),
            builder: (_) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for the patient / care-team chat panels: group header (photo,
/// name, members), the grey recipient strip, message bubbles alternating
/// left and right, and the input bar at the bottom.
class EmrChatShimmer extends StatelessWidget {
  const EmrChatShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    // (isMe, width share, lines)
    const bubbles = [
      (false, 0.46, 2),
      (true, 0.38, 1),
      (false, 0.55, 3),
      (true, 0.42, 2),
      (false, 0.32, 1),
      (true, 0.5, 2),
    ];
    return _EmrFill(
      fallbackWidth: 600,
      fallbackHeight: 480,
      child: EmrShimmer(
        child: Column(children: [
          // Header.
          SizedBox(
            height: 75,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const EmrShimmerBox(width: 55, height: 55, radius: 10),
                const SizedBox(width: 12),
                Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  EmrShimmerBox(width: 150, height: 12),
                  SizedBox(height: 8),
                  EmrShimmerBox(width: 90, height: 9),
                ]),
                const Spacer(),
                const EmrShimmerBox(height: 26, circle: true),
                const SizedBox(width: 12),
                const EmrShimmerBox(height: 26, circle: true),
              ]),
            ),
          ),
          // Recipient strip.
          // (No fill: under the shimmer any fill paints as one solid bar.)
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: const [
              EmrShimmerBox(width: 50, height: 9),
              SizedBox(width: 14),
              EmrShimmerBox(height: 20, circle: true),
              SizedBox(width: 6),
              EmrShimmerBox(width: 70, height: 9),
              SizedBox(width: 14),
              EmrShimmerBox(height: 20, circle: true),
              SizedBox(width: 6),
              EmrShimmerBox(width: 60, height: 9),
            ]),
          ),
          // Messages.
          Expanded(
            child: ClipRect(
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(children: [
                  for (final (isMe, share, lines) in bubbles)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isMe) ...[const EmrShimmerBox(height: 28, circle: true), const SizedBox(width: 8)],
                          Flexible(
                            child: FractionallySizedBox(
                              widthFactor: share,
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: EmrShimmerBox(height: 16.0 + lines * 14, radius: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ]),
              ),
            ),
          ),
          // Input bar.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: const [
              Expanded(child: EmrShimmerBox(height: 40, radius: 20)),
              SizedBox(width: 10),
              EmrShimmerBox(height: 40, circle: true),
            ]),
          ),
        ]),
      ),
    );
  }
}
