import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class IosGlassIconPalette {
  final Color topColor;
  final Color bottomColor;
  final Color shadowColor;
  final Color cutoutColor;

  const IosGlassIconPalette({
    required this.topColor,
    required this.bottomColor,
    required this.shadowColor,
    required this.cutoutColor,
  });
}

IosGlassIconPalette iosGlassPaletteForMenu(String menuId) {
  switch (menuId) {
    case 'overtime':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFEFF6FF),
        shadowColor: Color(0xFF3B82F6),
        cutoutColor: Color(0xFF1D4ED8),
      );
    case 'leave':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFECFDF5),
        shadowColor: Color(0xFF10B981),
        cutoutColor: Color(0xFF059669),
      );
    case 'payroll':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFF0FDFA),
        shadowColor: Color(0xFF14B8A6),
        cutoutColor: Color(0xFF0D9488),
      );
    case 'attendance_camera':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFF0F9FF),
        shadowColor: Color(0xFF0EA5E9),
        cutoutColor: Color(0xFF0284C7),
      );
    case 'on_duty':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFFFF7ED),
        shadowColor: Color(0xFFF97316),
        cutoutColor: Color(0xFFEA580C),
      );
    case 'profile':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFEEF2FF),
        shadowColor: Color(0xFF6366F1),
        cutoutColor: Color(0xFF4338CA),
      );
    case 'attendance_history':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFF5F3FF),
        shadowColor: Color(0xFF8B5CF6),
        cutoutColor: Color(0xFF6D28D9),
      );
    case 'shift_schedule':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFECFEFF),
        shadowColor: Color(0xFF06B6D4),
        cutoutColor: Color(0xFF0891B2),
      );
    case 'company_policy':
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFF1F5F9),
        shadowColor: Color(0xFF64748B),
        cutoutColor: Color(0xFF1E293B),
      );
    default:
      return const IosGlassIconPalette(
        topColor: Color(0xFFFFFFFF),
        bottomColor: Color(0xFFEFF6FF),
        shadowColor: Color(0xFF3B82F6),
        cutoutColor: Color(0xFF1D4ED8),
      );
  }
}

IconData shadcnIconForMenu(String menuId) {
  switch (menuId) {
    case 'overtime':
      return LucideIcons.clockArrowUp;
    case 'leave':
      return LucideIcons.calendarCheck2;
    case 'payroll':
      return LucideIcons.receiptText;
    case 'attendance_camera':
      return LucideIcons.camera;
    case 'on_duty':
      return LucideIcons.briefcaseBusiness;
    case 'profile':
      return LucideIcons.idCard;
    case 'attendance_history':
      return LucideIcons.history;
    case 'shift_schedule':
      return LucideIcons.calendarClock;
    case 'company_policy':
      return LucideIcons.bookOpenText;
    default:
      return LucideIcons.layoutGrid;
  }
}

class IosSquircleBorder extends OutlinedBorder {
  const IosSquircleBorder({super.side});

  static Path buildSquirclePath(Rect rect) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final rx = rect.width / 2.0;
    final ry = rect.height / 2.0;
    const double exp = 2.0 / 4.2;
    const int steps = 64;

    final path = Path();
    for (int i = 0; i < steps; i++) {
      final theta = (2.0 * math.pi * i) / steps;
      final cosT = math.cos(theta);
      final sinT = math.sin(theta);
      final x = cx + rx * cosT.sign * math.pow(cosT.abs(), exp).toDouble();
      final y = cy + ry * sinT.sign * math.pow(sinT.abs(), exp).toDouble();
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return buildSquirclePath(rect.deflate(side.width));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return buildSquirclePath(rect);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final paint = side.toPaint();
    canvas.drawPath(buildSquirclePath(rect.deflate(side.width / 2.0)), paint);
  }

  @override
  ShapeBorder scale(double t) => IosSquircleBorder(side: side.scale(t));

  @override
  IosSquircleBorder copyWith({BorderSide? side}) =>
      IosSquircleBorder(side: side ?? this.side);
}

class IosGlassMenuIcon extends StatelessWidget {
  final String menuId;
  final double size;
  final bool showShadow;

  const IosGlassMenuIcon({
    super.key,
    required this.menuId,
    this.size = 52.0,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = iosGlassPaletteForMenu(menuId);
    final iconSize = (size * 0.42).roundToDouble();
    final haloSize = size * 0.64;

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.topColor,
            palette.bottomColor,
          ],
        ),
        shape: IosSquircleBorder(
          side: BorderSide(
            color: palette.shadowColor.withValues(alpha: 0.26),
            width: 1.2,
          ),
        ),
        shadows: showShadow
            ? [
                BoxShadow(
                  color: palette.shadowColor.withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
                const BoxShadow(
                  color: Color(0x080F172A),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: haloSize,
            height: haloSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  palette.shadowColor.withValues(alpha: 0.16),
                  palette.shadowColor.withValues(alpha: 0.03),
                ],
              ),
            ),
          ),
          Icon(
            shadcnIconForMenu(menuId),
            size: iconSize,
            color: palette.cutoutColor,
          ),
        ],
      ),
    );
  }
}
