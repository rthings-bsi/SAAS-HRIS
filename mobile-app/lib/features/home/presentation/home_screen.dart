import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../auth/provider/auth_provider.dart';
import '../../leave/presentation/leave_screen.dart';
import '../../overtime/presentation/overtime_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import 'home_dashboard_view.dart';

class HomeTabIndex {
  const HomeTabIndex._();

  static const int home = 0;
  static const int attendance = 1;
  static const int overtime = 2;
  static const int leave = 3;
  static const int profile = 4;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = HomeTabIndex.home;
  bool _dialogShown = false;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeDashboardView(
        onNavigateToTab: (index) {
          if (index < 0 || index >= _pages.length) return;
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      const AttendanceScreen(),
      const OvertimeScreen(),
      const LeaveScreen(),
      const ProfileScreen(),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAdminNotice();
    });
  }

  void _checkAdminNotice() {
    if (!mounted || _dialogShown) return;
    final auth = ref.read(authStateProvider);
    if (auth.user != null &&
        !auth.hasEmployeeProfile &&
        !auth.canApproveRequests) {
      _dialogShown = true;
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.cardBorderRadius,
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: AppDimensions.cardBorderRadius,
                ),
                child: const Icon(
                  LucideIcons.shieldAlert,
                  color: AppColors.warningText,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Akun Pengelola',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Anda masuk sebagai ${auth.roleLabel}.',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Aplikasi mobile HR Hub dikhususkan untuk karyawan operasional melakukan pencatatan kehadiran (Clock-In/Out) dan pengajuan cuti.\n\nAkun Anda adalah akun pengelola dan belum terhubung dengan profil karyawan. Untuk manajemen data, persetujuan cuti, dan payroll, silakan gunakan Web Admin.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.inkMuted,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                ref.read(authStateProvider.notifier).logout();
              },
              child: const Text(
                'Ganti Akun Karyawan',
                style: TextStyle(
                  color: AppColors.dangerText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.actionAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.buttonBorderRadius,
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Mengerti',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const navItems = [
      _BottomNavItem(
        tabIndex: HomeTabIndex.home,
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Beranda',
      ),
      _BottomNavItem(
        tabIndex: HomeTabIndex.overtime,
        icon: LucideIcons.clock,
        activeIcon: LucideIcons.clock,
        label: 'Lembur',
      ),
      _BottomNavItem(
        tabIndex: HomeTabIndex.attendance,
        icon: LucideIcons.scanFace,
        activeIcon: LucideIcons.scanFace,
        label: 'Absensi',
        isCenterHill: true,
      ),
      _BottomNavItem(
        tabIndex: HomeTabIndex.leave,
        icon: LucideIcons.calendarCheck,
        activeIcon: LucideIcons.calendarCheck,
        label: 'Cuti',
      ),
      _BottomNavItem(
        tabIndex: HomeTabIndex.profile,
        icon: LucideIcons.user,
        activeIcon: LucideIcons.user,
        label: 'Profil',
      ),
    ];

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final entranceDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: entranceDuration,
            curve: Curves.easeOutCubic,
            builder: (context, t, child) {
              if (reduceMotion || t >= 1.0) return child!;
              return Opacity(
                opacity: (0.88 + (0.12 * t)).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 10.0 * (1.0 - t)),
                  child: child,
                ),
              );
            },
            child: _AnimatedTabBody(
              currentIndex: _currentIndex,
              pages: _pages,
            ),
          ),
        ),
      ),
      bottomNavigationBar: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: entranceDuration,
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          if (reduceMotion || t >= 1.0) return child!;
          return Opacity(
            opacity: (0.88 + (0.12 * t)).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 14.0 * (1.0 - t)),
              child: child,
            ),
          );
        },
        child: _SmoothBottomNavBar(
          currentIndex: _currentIndex,
          items: navItems,
          onTap: (tabIndex) {
            if (_currentIndex != tabIndex) {
              setState(() {
                _currentIndex = tabIndex;
              });
            }
          },
        ),
      ),
    );
  }
}

class _AnimatedTabBody extends StatefulWidget {
  final int currentIndex;
  final List<Widget> pages;

  const _AnimatedTabBody({
    required this.currentIndex,
    required this.pages,
  });

  @override
  State<_AnimatedTabBody> createState() => _AnimatedTabBodyState();
}

class _AnimatedTabBodyState extends State<_AnimatedTabBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _outgoingIndex;
  bool _isTransitioning = false;

  static int _visualSlotOf(int tabIndex) {
    return switch (tabIndex) {
      HomeTabIndex.home => 0,
      HomeTabIndex.overtime => 1,
      HomeTabIndex.attendance => 2,
      HomeTabIndex.leave => 3,
      HomeTabIndex.profile => 4,
      _ => tabIndex,
    };
  }

  @override
  void initState() {
    super.initState();
    _outgoingIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _isTransitioning = false;
            _outgoingIndex = widget.currentIndex;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIndex != oldWidget.currentIndex) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.stop();
        _controller.value = 1.0;
        _outgoingIndex = widget.currentIndex;
        _isTransitioning = false;
      } else {
        _outgoingIndex = oldWidget.currentIndex;
        _isTransitioning = true;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final activeTransition = _isTransitioning && !reduceMotion;
    final currentSlot = _visualSlotOf(widget.currentIndex);
    final outgoingSlot = _visualSlotOf(_outgoingIndex);
    final direction = currentSlot >= outgoingSlot ? 1.0 : -1.0;

    return ClipRect(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = activeTransition
              ? Curves.easeOutCubic.transform(_controller.value)
              : 1.0;

          return Stack(
            fit: StackFit.expand,
            children: List.generate(widget.pages.length, (i) {
              final isCurrent = i == widget.currentIndex;
              final isOutgoing = activeTransition &&
                  i == _outgoingIndex &&
                  _outgoingIndex != widget.currentIndex;
              final offstage = !isCurrent && !isOutgoing;

              Offset translation = Offset.zero;
              double opacity = 1.0;
              double scale = 1.0;
              if (activeTransition) {
                if (isCurrent) {
                  translation = Offset(direction * 0.035 * (1.0 - t), 0.0);
                  opacity = t;
                  scale = 0.988 + (0.012 * t);
                } else if (isOutgoing) {
                  translation = Offset(-direction * 0.025 * t, 0.0);
                  opacity = (1.0 - t).clamp(0.0, 1.0);
                  scale = 1.0 - (0.012 * t);
                }
              }

              return Offstage(
                offstage: offstage,
                child: TickerMode(
                  enabled: isCurrent || isOutgoing,
                  child: IgnorePointer(
                    ignoring: !isCurrent,
                    child: ExcludeSemantics(
                      excluding: !isCurrent,
                      child: FractionalTranslation(
                        translation: translation,
                        child: Transform.scale(
                          scale: scale,
                          child: Opacity(
                            opacity: opacity,
                            child: widget.pages[i],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _SmoothBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_BottomNavItem> items;
  final ValueChanged<int> onTap;

  const _SmoothBottomNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  static const double _capsuleTopOffset = 14.0;
  static const double _capsuleHeight = 68.0;
  static const double _cradleDip = 10.0;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final outerBottom = math.max(bottomInset, 10.0);

    return ColoredBox(
      color: const Color(0xFFF4F6FA),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 4, 14, outerBottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SizedBox(
              height: _capsuleTopOffset + _capsuleHeight,
              child: Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _capsuleTopOffset,
                    bottom: 0,
                    child: const RepaintBoundary(
                      child: CustomPaint(
                        painter: _FloatingCapsuleCradlePainter(
                          cradleDip: _cradleDip,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(items.length, (slot) {
                      final item = items[slot];
                      return Expanded(
                        child: _SmoothNavTabButton(
                          item: item,
                          isActive: currentIndex == item.tabIndex,
                          capsuleTopOffset: _capsuleTopOffset,
                          capsuleHeight: _capsuleHeight,
                          reduceMotion: reduceMotion,
                          onTap: () => onTap(item.tabIndex),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCapsuleCradlePainter extends CustomPainter {
  final double cradleDip;

  const _FloatingCapsuleCradlePainter({required this.cradleDip});

  Path _buildCapsulePath(Size size) {
    final w = size.width;
    final h = size.height;
    final r = math.min(h / 2, 16.0);
    final cx = w / 2;

    return Path()
      ..moveTo(r, 0)
      ..lineTo(cx - 48, 0)
      ..cubicTo(cx - 32, 0, cx - 26, cradleDip, cx, cradleDip)
      ..cubicTo(cx + 26, cradleDip, cx + 32, 0, cx + 48, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(
        Offset(w, r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(w, h - r)
      ..arcToPoint(
        Offset(w - r, h),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(r, h)
      ..arcToPoint(
        Offset(0, h - r),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..lineTo(0, r)
      ..arcToPoint(
        Offset(r, 0),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final capsulePath = _buildCapsulePath(size);

    canvas.drawShadow(
      capsulePath.shift(const Offset(0, 4)),
      const Color(0x160A1F4D),
      14.0,
      false,
    );

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(capsulePath, fillPaint);

    final hairlinePaint = Paint()
      ..color = const Color(0x0E0A1F4D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(capsulePath, hairlinePaint);
  }

  @override
  bool shouldRepaint(covariant _FloatingCapsuleCradlePainter oldDelegate) {
    return oldDelegate.cradleDip != cradleDip;
  }
}

class _SmoothNavTabButton extends StatefulWidget {
  final _BottomNavItem item;
  final bool isActive;
  final double capsuleTopOffset;
  final double capsuleHeight;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _SmoothNavTabButton({
    required this.item,
    required this.isActive,
    required this.capsuleTopOffset,
    required this.capsuleHeight,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_SmoothNavTabButton> createState() => _SmoothNavTabButtonState();
}

class _SmoothNavTabButtonState extends State<_SmoothNavTabButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() {
      _isPressed = value;
    });
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final pressDuration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 120);
    final switchDuration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    const brandBlue = Color(0xFF0066FF);
    const secondaryGlow = Color(0xFF4DA3FF);
    const activeDeepDark = Color(0xFF0A1F4D);

    if (widget.item.isCenterHill) {
      final centerScale = widget.reduceMotion
          ? 1.0
          : (_isPressed ? 0.92 : (widget.isActive ? 1.04 : 1.0));

      return Semantics(
        button: true,
        selected: widget.isActive,
        label: widget.item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _handleTap,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            borderRadius: BorderRadius.circular(32),
            splashColor: secondaryGlow.withValues(alpha: 0.16),
            highlightColor: secondaryGlow.withValues(alpha: 0.08),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppDimensions.minTouchTarget,
                minHeight: AppDimensions.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AnimatedScale(
                      scale: centerScale,
                      duration: pressDuration,
                      curve: Curves.easeOutCubic,
                      child: Container(
                        width: 60,
                        height: 60,
                        padding: const EdgeInsets.all(4.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isActive
                              ? const Color(0x474DA3FF)
                              : const Color(0x334DA3FF),
                        ),
                        child: AnimatedContainer(
                          duration: switchDuration,
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: widget.isActive ? activeDeepDark : brandBlue,
                            shape: BoxShape.circle,
                            border: widget.isActive
                                ? Border.all(color: secondaryGlow, width: 1.5)
                                : null,
                            boxShadow: [
                              BoxShadow(
                                color: widget.isActive
                                    ? const Color(0x330A1F4D)
                                    : const Color(0x360066FF),
                                blurRadius: widget.isActive ? 12 : 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            widget.isActive
                                ? widget.item.activeIcon
                                : widget.item.icon,
                            size: 24,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedDefaultTextStyle(
                      duration: switchDuration,
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.1,
                        fontWeight:
                            widget.isActive ? FontWeight.w700 : FontWeight.w600,
                        color: widget.isActive
                            ? activeDeepDark
                            : AppColors.textMuted,
                        letterSpacing: -0.1,
                      ),
                      child: Text(
                        widget.item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: widget.isActive,
      label: widget.item.label,
      child: Padding(
        padding: EdgeInsets.only(top: widget.capsuleTopOffset),
        child: SizedBox(
          height: widget.capsuleHeight,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _handleTap,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              borderRadius: BorderRadius.circular(10),
              splashColor: secondaryGlow.withValues(alpha: 0.14),
              highlightColor: secondaryGlow.withValues(alpha: 0.06),
              child: AnimatedScale(
                scale: _isPressed && !widget.reduceMotion ? 0.94 : 1.0,
                duration: pressDuration,
                curve: Curves.easeOutCubic,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppDimensions.minTouchTarget,
                    minHeight: AppDimensions.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: widget.isActive && !widget.reduceMotion
                              ? 1.06
                              : 1.0,
                          duration: switchDuration,
                          curve: Curves.easeOutCubic,
                          child: AnimatedSwitcher(
                            duration: switchDuration,
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: Icon(
                              widget.isActive
                                  ? widget.item.activeIcon
                                  : widget.item.icon,
                              key: ValueKey<bool>(widget.isActive),
                              size: 21,
                              color: widget.isActive
                                  ? brandBlue
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedDefaultTextStyle(
                          duration: switchDuration,
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.15,
                            fontWeight: widget.isActive
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: widget.isActive
                                ? brandBlue
                                : AppColors.textMuted,
                            letterSpacing: -0.1,
                          ),
                          child: Text(
                            widget.item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: switchDuration,
                          curve: Curves.easeOutCubic,
                          width: widget.isActive ? 22 : 0,
                          height: 2.5,
                          decoration: BoxDecoration(
                            color: widget.isActive
                                ? brandBlue
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem {
  final int tabIndex;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isCenterHill;

  const _BottomNavItem({
    required this.tabIndex,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.isCenterHill = false,
  });
}
