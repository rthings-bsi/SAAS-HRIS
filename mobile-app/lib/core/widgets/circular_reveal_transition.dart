import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the global screen center of the morphed Login button so the route
/// transition to Beranda can anchor its circular reveal cleanly.
final loginRevealOriginProvider = StateProvider<Offset?>((ref) => null);

double _maxDistanceToCorner(Size size, Offset center) {
  final dx = math.max(center.dx, size.width - center.dx);
  final dy = math.max(center.dy, size.height - center.dy);
  return math.sqrt((dx * dx) + (dy * dy));
}

/// Reveals the child inside a circle growing from [startRadius] at [center].
class CircularRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double progress;
  final double startRadius;

  const CircularRevealClipper({
    required this.center,
    required this.progress,
    this.startRadius = 24.0,
  });

  @override
  Path getClip(Size size) {
    final maxRadius = _maxDistanceToCorner(size, center) + 8.0;
    final radius = startRadius + ((maxRadius - startRadius) * progress);
    return Path()..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant CircularRevealClipper oldClipper) {
    return oldClipper.center != center ||
        oldClipper.progress != progress ||
        oldClipper.startRadius != startRadius;
  }
}

/// Clips away a growing circular hole from [child], revealing the route behind.
class InvertedCircularRevealClipper extends CustomClipper<Path> {
  final Offset center;
  final double progress;
  final double startRadius;

  const InvertedCircularRevealClipper({
    required this.center,
    required this.progress,
    this.startRadius = 24.0,
  });

  @override
  Path getClip(Size size) {
    final maxRadius = _maxDistanceToCorner(size, center) + 8.0;
    final radius = startRadius + ((maxRadius - startRadius) * progress);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(covariant InvertedCircularRevealClipper oldClipper) {
    return oldClipper.center != center ||
        oldClipper.progress != progress ||
        oldClipper.startRadius != startRadius;
  }
}

/// Builds a forward Circular Reveal route anchored at [revealCenter].
PageRoute<void> buildCircularRevealRoute({
  required WidgetBuilder builder,
  required Offset? revealCenter,
  required bool reduceMotion,
}) {
  return PageRouteBuilder<void>(
    transitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 340),
    reverseTransitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reduceMotion) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      if (revealCenter == null) {
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      }

      return AnimatedBuilder(
        animation: curved,
        builder: (context, revealedChild) {
          final tintOpacity =
              (1.0 - (curved.value / 0.32)).clamp(0.0, 1.0) * 0.22;
          return ClipPath(
            clipper: CircularRevealClipper(
              center: revealCenter,
              progress: curved.value,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                revealedChild!,
                if (tintOpacity > 0.001)
                  IgnorePointer(
                    child: ColoredBox(
                      color: const Color(0xFF003893).withValues(
                        alpha: tintOpacity,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: child,
      );
    },
  );
}
