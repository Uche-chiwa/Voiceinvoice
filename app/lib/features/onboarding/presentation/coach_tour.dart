import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/gen/app_localizations.dart';

/// One stop on the tour: the widget to point at, and what to say about it.
class TourStep {
  const TourStep({
    required this.target,
    required this.icon,
    required this.title,
    required this.body,
  });

  final GlobalKey target;
  final IconData icon;
  final String title;
  final String body;
}

/// Plays [steps] over the current screen: the page dims, a spotlight with a
/// pulsing ring glides to each target, and a speech bubble explains it.
/// Tapping anywhere moves on; Skip (or back) ends it. Steps whose widget
/// isn't on screen are left out.
Future<void> showCoachTour(BuildContext context, List<TourStep> steps) async {
  final shown = [
    for (final s in steps)
      if (s.target.currentContext != null) s,
  ];
  if (shown.isEmpty) return;
  await Navigator.of(context, rootNavigator: true).push(_TourRoute(shown));
}

class _TourRoute extends PopupRoute<void> {
  _TourRoute(this.steps);

  final List<TourStep> steps;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(context, animation, secondaryAnimation) =>
      _CoachTour(steps: steps);

  @override
  Widget buildTransitions(context, animation, secondaryAnimation, child) =>
      FadeTransition(opacity: animation, child: child);
}

class _CoachTour extends StatefulWidget {
  const _CoachTour({required this.steps});

  final List<TourStep> steps;

  @override
  State<_CoachTour> createState() => _CoachTourState();
}

class _CoachTourState extends State<_CoachTour>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  int _index = 0;

  /// Where the current target sits on screen (null until measured).
  Rect? _target;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _goTo(0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No pulsing for people who turn animations off.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulse.dispose();
    super.dispose();
  }

  // The window was resized or rotated: the target moved.
  @override
  void didChangeMetrics() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

  Future<void> _goTo(int index) async {
    setState(() => _index = index);
    final targetContext = widget.steps[index].target.currentContext;
    if (targetContext != null && targetContext.mounted) {
      // Bring it into view if the page scrolls (no-op when it doesn't).
      await Scrollable.ensureVisible(
        targetContext,
        alignment: 0.4,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box =
        widget.steps[_index].target.currentContext?.findRenderObject()
            as RenderBox?;
    if (box == null || !box.hasSize) return;
    setState(() => _target = box.localToGlobal(Offset.zero) & box.size);
  }

  void _next() {
    if (_index == widget.steps.length - 1) {
      Navigator.of(context).pop();
    } else {
      _goTo(_index + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final target = _target;
    final hole = target?.inflate(6);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              // Plain dim until the first target is measured; then the
              // spotlight glides from one target to the next.
              child: hole == null
                  ? CustomPaint(
                      painter: _SpotlightPainter(hole: null, pulse: _pulse),
                    )
                  : TweenAnimationBuilder<Rect?>(
                      tween: RectTween(end: hole),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 450),
                      curve: Curves.easeInOutCubic,
                      builder: (context, rect, _) => CustomPaint(
                        painter: _SpotlightPainter(hole: rect, pulse: _pulse),
                      ),
                    ),
            ),
          ),
          if (hole != null)
            _BubbleLayout(
              hole: hole,
              child: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.92, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: _Bubble(
                  key: ValueKey(_index),
                  step: widget.steps[_index],
                  index: _index,
                  count: widget.steps.length,
                  onNext: _next,
                  onSkip: () => Navigator.of(context).pop(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dims everything except a rounded hole around the target, with a soft
/// ring pulsing out from it.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.hole, required this.pulse})
    : super(repaint: pulse);

  final Rect? hole;
  final Animation<double> pulse;

  static const _radius = Radius.circular(16);

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Paint()..color = const Color(0xA6000000);
    final rect = hole;
    if (rect == null) {
      canvas.drawRect(Offset.zero & size, dim);
      return;
    }
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(RRect.fromRectAndRadius(rect, _radius)),
      dim,
    );
    final t = pulse.value;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(2 + 10 * t), _radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = AppColors.white.withValues(alpha: 0.85 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.hole != hole;
}

/// Puts the bubble below the target when there's room, else above, kept
/// on screen, with its arrow pointing at the target's centre.
class _BubbleLayout extends StatelessWidget {
  const _BubbleLayout({required this.hole, required this.child});

  final Rect hole;
  final Widget child;

  static const _gap = 12.0;
  static const _margin = 16.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final width = math.min(screen.width - 2 * _margin, 360.0);
    final below = screen.height - media.padding.bottom - hole.bottom;
    final above = hole.top - media.padding.top;
    final showBelow = below >= 220 || below >= above;
    final left = (hole.center.dx - width / 2).clamp(
      _margin,
      screen.width - _margin - width,
    );
    final arrowX = (hole.center.dx - left).clamp(24.0, width - 24.0);

    return Positioned(
      left: left,
      width: width,
      top: showBelow ? hole.bottom + _gap : null,
      bottom: showBelow ? null : screen.height - hole.top + _gap,
      child: _ArrowScope(arrowX: arrowX, pointsUp: showBelow, child: child),
    );
  }
}

/// Hands the arrow's position to the bubble inside the AnimatedSwitcher.
class _ArrowScope extends InheritedWidget {
  const _ArrowScope({
    required this.arrowX,
    required this.pointsUp,
    required super.child,
  });

  final double arrowX;
  final bool pointsUp;

  static _ArrowScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ArrowScope>()!;

  @override
  bool updateShouldNotify(_ArrowScope old) =>
      old.arrowX != arrowX || old.pointsUp != pointsUp;
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.step,
    required this.index,
    required this.count,
    required this.onNext,
    required this.onSkip,
  });

  final TourStep step;
  final int index;
  final int count;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final arrow = _ArrowScope.of(context);
    final last = index == count - 1;

    final card = Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.brandSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  step.icon,
                  size: 20,
                  fill: 1,
                  color: AppColors.brandDark,
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(child: Text(step.title, style: text.titleMedium)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(step.body, style: text.bodyMedium),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Semantics(
                container: true,
                label: l10n.tourStepOf(index + 1, count),
                child: Row(
                  children: [
                    for (var i = 0; i < count; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.only(right: 4),
                        width: i == index ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == index
                              ? AppColors.brand
                              : AppColors.fillStrong,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(),
              if (!last)
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.inkSecondary,
                  ),
                  child: Text(l10n.tourSkip),
                ),
              const SizedBox(width: AppSpace.xs),
              FilledButton(
                onPressed: onNext,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(88, 44),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                ),
                child: Text(last ? l10n.tourDone : l10n.tourNext),
              ),
            ],
          ),
        ],
      ),
    );

    final pointer = Padding(
      padding: EdgeInsets.only(left: arrow.arrowX - 10),
      child: CustomPaint(
        size: const Size(20, 10),
        painter: _ArrowPainter(pointsUp: arrow.pointsUp),
      ),
    );

    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: arrow.pointsUp ? [pointer, card] : [card, pointer],
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.pointsUp});

  final bool pointsUp;

  @override
  void paint(Canvas canvas, Size size) {
    final path = pointsUp
        ? (Path()
            ..moveTo(0, size.height)
            ..lineTo(size.width / 2, 0)
            ..lineTo(size.width, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width / 2, size.height)
            ..lineTo(size.width, 0));
    canvas.drawPath(path..close(), Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.pointsUp != pointsUp;
}
