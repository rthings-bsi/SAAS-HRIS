import 'package:flutter/material.dart';

/// Cascades Bento cards and grid items onto screen with a subtle upward glide
/// and scale settle, respecting [reduceMotion].
class BentoStaggeredEntrance extends StatelessWidget {
  final int delayMs;
  final bool reduceMotion;
  final double slideY;
  final double beginScale;
  final Widget child;

  const BentoStaggeredEntrance({
    super.key,
    required this.delayMs,
    required this.reduceMotion,
    required this.child,
    this.slideY = 10.0,
    this.beginScale = 0.985,
  });

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;

    final clampedDelay = delayMs.clamp(0, 260);
    final totalMs = 200 + clampedDelay;
    final beginInterval = (clampedDelay / totalMs).clamp(0.0, 0.58);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(beginInterval, 1.0, curve: Curves.easeOutCubic),
      builder: (context, t, builtChild) {
        if (t >= 1.0) return builtChild!;
        final eased = t.clamp(0.0, 1.0);
        final scale = beginScale + ((1.0 - beginScale) * eased);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, slideY * (1.0 - eased)),
            child: Transform.scale(
              scale: scale,
              child: builtChild,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Non-intrusive tactile press scale wrapper using [Listener] so it never
/// competes in the gesture arena with nested [InkWell] or [ElevatedButton]s.
class BentoTactileScale extends StatefulWidget {
  final bool reduceMotion;
  final double scaleOnPress;
  final Widget child;

  const BentoTactileScale({
    super.key,
    required this.reduceMotion,
    required this.child,
    this.scaleOnPress = 0.96,
  });

  @override
  State<BentoTactileScale> createState() => _BentoTactileScaleState();
}

class _BentoTactileScaleState extends State<BentoTactileScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 110);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _isPressed && !widget.reduceMotion ? widget.scaleOnPress : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
