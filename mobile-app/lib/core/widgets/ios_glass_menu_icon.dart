import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class IosGlassIconPalette {
  final Color bottomColor;
  final Color shadowColor;
  final Color cutoutColor;

  const IosGlassIconPalette({
    required this.bottomColor,
    required this.shadowColor,
    required this.cutoutColor,
  });
}

IosGlassIconPalette iosGlassPaletteForMenu(String menuId) {
  switch (menuId) {
    case 'attendance_camera':
    case 'overtime':
    case 'shift_schedule':
      return const IosGlassIconPalette(
        bottomColor: Color(0xFFF4F6FA),
        shadowColor: Color(0xFF0066FF),
        cutoutColor: Color(0xFF0066FF),
      );
    case 'leave':
    case 'payroll':
    case 'attendance_history':
      return const IosGlassIconPalette(
        bottomColor: Color(0xFFF4F6FA),
        shadowColor: Color(0xFF4DA3FF),
        cutoutColor: Color(0xFF0A1F4D),
      );
    case 'on_duty':
    case 'profile':
    case 'company_policy':
    default:
      return const IosGlassIconPalette(
        bottomColor: Color(0xFFF4F6FA),
        shadowColor: Color(0xFF4DA3FF),
        cutoutColor: Color(0xFF0A1F4D),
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
        color: Colors.white,
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.56),
          side: const BorderSide(
            color: Color(0x140A1F4D),
            width: 1.0,
          ),
        ),
        shadows: showShadow
            ? const [
                BoxShadow(
                  color: Color(0x0A0A1F4D),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Container(
        width: haloSize,
        height: haloSize,
        decoration: BoxDecoration(
          color: palette.shadowColor.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(
          shadcnIconForMenu(menuId),
          size: iconSize,
          color: palette.cutoutColor,
        ),
      ),
    );
  }
}
