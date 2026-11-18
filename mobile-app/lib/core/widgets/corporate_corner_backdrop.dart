import 'package:flutter/material.dart';

/// Decorative top-left and bottom-left corporate curve motif shared by pre-login screens.
class CorporateCornerBackdrop extends StatelessWidget {
  const CorporateCornerBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          width: 175,
          height: 185,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _TopLeftAmbientPainter(),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          width: 85,
          height: 95,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _BottomLeftGreenWavePainter(),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopLeftAmbientPainter extends CustomPainter {
  const _TopLeftAmbientPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outerPaint = Paint()
      ..color = const Color(0xFFEEF6FD)
      ..style = PaintingStyle.fill;

    final outerPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..quadraticBezierTo(w * 0.65, h * 0.55, 0, h)
      ..close();
    canvas.drawPath(outerPath, outerPaint);

    final innerPaint = Paint()
      ..color = const Color(0xFFDDEAF8)
      ..style = PaintingStyle.fill;

    final innerPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.62, 0)
      ..quadraticBezierTo(w * 0.42, h * 0.42, 0, h * 0.68)
      ..close();
    canvas.drawPath(innerPath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomLeftGreenWavePainter extends CustomPainter {
  const _BottomLeftGreenWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final rimPaint = Paint()
      ..color = const Color(0xFFE1EEE0)
      ..style = PaintingStyle.fill;

    final rimPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.12)
      ..quadraticBezierTo(w * 0.55, h * 0.45, w, h)
      ..close();
    canvas.drawPath(rimPath, rimPaint);

    final fillPaint = Paint()
      ..color = const Color(0xFFAED5AB)
      ..style = PaintingStyle.fill;

    final fillPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.18)
      ..quadraticBezierTo(w * 0.50, h * 0.48, w * 0.94, h)
      ..close();
    canvas.drawPath(fillPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
