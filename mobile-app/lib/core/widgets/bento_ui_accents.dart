import 'package:flutter/material.dart';

const LinearGradient kHeroWaveGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF005BEA),
    Color(0xFF0052D4),
    Color(0xFF0A2E7A),
  ],
  stops: [0.0, 0.45, 1.0],
);

const List<BoxShadow> kHeroWaveShadows = [
  BoxShadow(
    color: Color(0x280052D4),
    blurRadius: 16,
    offset: Offset(0, 6),
  ),
];

class HeroWaveOverlayPainter extends CustomPainter {
  const HeroWaveOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final lightWave = Path()
      ..moveTo(size.width * 0.48, 0)
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.36,
        size.width,
        size.height * 0.18,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(
      lightWave,
      Paint()..color = const Color(0x244DA3FF),
    );

    final deepWave = Path()
      ..moveTo(size.width * 0.34, size.height)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.45,
        size.width,
        size.height * 0.56,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      deepWave,
      Paint()..color = const Color(0x28041438),
    );
  }

  @override
  bool shouldRepaint(covariant HeroWaveOverlayPainter oldDelegate) => false;
}

class ModernBentoSquircleIcon extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bgTop;
  final Color bgBottom;
  final Color borderColor;
  final double size;
  final double iconSize;

  const ModernBentoSquircleIcon({
    super.key,
    required this.icon,
    required this.iconColor,
    this.bgTop = const Color(0xFFEAF2FF),
    this.bgBottom = const Color(0xFFDCEBFF),
    this.borderColor = const Color(0x284DA3FF),
    this.size = 40,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.6),
          side: BorderSide(
            color: borderColor,
            width: 1.0,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: iconColor,
      ),
    );
  }
}

class BentoFilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Duration duration;
  final VoidCallback onTap;
  final Key? tapKey;

  const BentoFilterPill({
    super.key,
    required this.label,
    required this.isSelected,
    required this.duration,
    required this.onTap,
    this.tapKey,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        key: tapKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF0066FF)
                : const Color(0xFFF1F5FA),
            borderRadius: BorderRadius.circular(999),
            border: isSelected
                ? null
                : Border.all(color: const Color(0x0D0A1F4D), width: 1.0),
          ),
          alignment: Alignment.center,
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF33476B),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
