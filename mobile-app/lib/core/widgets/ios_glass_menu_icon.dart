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
    case 'leave':
    case 'shift_schedule':
      return const IosGlassIconPalette(
        topColor: Color(0xFFDFEFF8),
        bottomColor: Color(0xFFD2E8F5),
        shadowColor: Color(0xFF2B7FA8),
        cutoutColor: Color(0xFF2B7FA8),
      );
    case 'attendance_history':
    case 'attendance_camera':
    case 'on_duty':
      return const IosGlassIconPalette(
        topColor: Color(0xFFDBF4F6),
        bottomColor: Color(0xFFCBECEF),
        shadowColor: Color(0xFF1AA2A8),
        cutoutColor: Color(0xFF1AA2A8),
      );
    case 'profile':
    case 'company_policy':
      return const IosGlassIconPalette(
        topColor: Color(0xFFDEF5E4),
        bottomColor: Color(0xFFCEEED6),
        shadowColor: Color(0xFF31B24C),
        cutoutColor: Color(0xFF31B24C),
      );
    default:
      return const IosGlassIconPalette(
        topColor: Color(0xFFDFEFF8),
        bottomColor: Color(0xFFD2E8F5),
        shadowColor: Color(0xFF2B7FA8),
        cutoutColor: Color(0xFF2B7FA8),
      );
  }
}

IconData shadcnIconForMenu(String menuId) {
  switch (menuId) {
    case 'overtime':
      return LucideIcons.clock;
    case 'leave':
      return LucideIcons.clipboardCheck;
    case 'attendance_camera':
      return LucideIcons.camera;
    case 'on_duty':
      return LucideIcons.briefcase;
    case 'profile':
      return LucideIcons.idCard;
    case 'attendance_history':
      return LucideIcons.history;
    case 'shift_schedule':
      return LucideIcons.calendarDays;
    case 'company_policy':
      return LucideIcons.bookOpen;
    default:
      return LucideIcons.layoutGrid;
  }
}

class IosGlassMenuIcon extends StatelessWidget {
  final String menuId;
  final double size;
  final bool showShadow;
  final bool isActive;

  const IosGlassMenuIcon({
    super.key,
    required this.menuId,
    this.size = 48.0,
    this.showShadow = true,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final palette = iosGlassPaletteForMenu(menuId);
    final iconSize = (size * 0.46).roundToDouble();

    return AnimatedContainer(
      width: size,
      height: size,
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isActive ? palette.bottomColor : palette.topColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        shadcnIconForMenu(menuId),
        size: iconSize,
        color: palette.cutoutColor,
      ),
    );
  }
}
