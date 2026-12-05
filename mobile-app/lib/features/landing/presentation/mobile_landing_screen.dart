import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/circular_reveal_transition.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../auth/presentation/login_screen.dart';

const Color _kAppleBg = Color(0xFFFFFFFF);
const Color _kAppleSurface = Color(0xFFF5F5F7);
const Color _kAppleAccent = Color(0xFF0066FF);
const Color _kAppleAccentText = Color(0xFF0055D4);
const Color _kAppleAccentTint = Color(0xFFEEF4FF);
const Color _kAppleInkPrimary = Color(0xFF1D1D1F);
const Color _kAppleInkSecondary = Color(0xFF515154);
const Color _kAppleInkTertiary = Color(0xFF636366);
const Color _kAppleDivider = Color(0xFFE5E5EA);
const Color _kAppleSuccess = Color(0xFF047857);
const Color _kAppleSuccessBg = Color(0xFFECFDF5);
const Color _kAppleWarning = Color(0xFFB45309);

const Cubic _kAppleEase = Cubic(0.22, 1.0, 0.36, 1.0);

class _WelcomeFeatureItem {
  final String title;
  final String subtitle;
  final String detailDescription;
  final IconData icon;

  const _WelcomeFeatureItem({
    required this.title,
    required this.subtitle,
    required this.detailDescription,
    required this.icon,
  });
}

class MobileLandingScreen extends StatefulWidget {
  const MobileLandingScreen({super.key});

  @override
  State<MobileLandingScreen> createState() => _MobileLandingScreenState();
}

class _MobileLandingScreenState extends State<MobileLandingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  int? _selectedFeatureIndex;
  bool _hasStartedEntrance = false;

  static const List<_WelcomeFeatureItem> _features = [
    _WelcomeFeatureItem(
      title: 'Absensi & Presensi',
      subtitle: 'Clock In dan Clock Out dengan verifikasi lokasi kantor.',
      detailDescription:
          'Rekam kehadiran harian secara akurat dengan validasi titik geofence cabang dan verifikasi swafoto langsung dari ponsel.',
      icon: LucideIcons.calendarCheck2,
    ),
    _WelcomeFeatureItem(
      title: 'Pengajuan & Approval',
      subtitle: 'Ajukan cuti atau lembur dan pantau status persetujuan.',
      detailDescription:
          'Kirim permohonan cuti, izin, atau lembur beserta lampiran bukti, lalu pantau keputusan atasan secara langsung.',
      icon: LucideIcons.fileText,
    ),
    _WelcomeFeatureItem(
      title: 'Data Karyawan',
      subtitle: 'Lihat profil kepegawaian, jabatan, dan jadwal shift Anda.',
      detailDescription:
          'Akses informasi NIK, divisi, posisi kerja, cabang penempatan, dan jadwal shift aktif dalam satu profil terpusat.',
      icon: LucideIcons.users,
    ),
    _WelcomeFeatureItem(
      title: 'Laporan & Analitik',
      subtitle: 'Rekap kehadiran dan ringkasan persetujuan tim yang rapi.',
      detailDescription:
          'Pantau riwayat kehadiran bulanan, catatan keterlambatan, serta ringkasan lembur dan cuti dengan tampilan terstruktur.',
      icon: LucideIcons.chartColumn,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 920),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _entranceController.value = 1.0;
      _hasStartedEntrance = true;
    } else if (!_hasStartedEntrance) {
      _hasStartedEntrance = true;
      _entranceController.forward();
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _openLoginScreen() {
    HapticFeedback.lightImpact();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final route = PageRouteBuilder<void>(
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 360),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const LoginScreen(returnToRootOnSuccess: true),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (reduceMotion) return child;

        final container = ProviderScope.containerOf(context, listen: false);
        final revealOrigin = container.read(loginRevealOriginProvider);

        if (animation.status == AnimationStatus.reverse &&
            revealOrigin != null) {
          final revealProgress = _kAppleEase.transform(
            (1.0 - animation.value).clamp(0.0, 1.0),
          );
          final veilAlpha =
              (1.0 - (revealProgress / 0.28)).clamp(0.0, 1.0) * 0.85;

          return Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(
                clipper: InvertedCircularRevealClipper(
                  center: revealOrigin,
                  progress: revealProgress,
                ),
                child: child,
              ),
              if (veilAlpha > 0.001)
                IgnorePointer(
                  child: ClipPath(
                    clipper: CircularRevealClipper(
                      center: revealOrigin,
                      progress: revealProgress,
                    ),
                    child: ColoredBox(
                      color: _kAppleAccent.withValues(alpha: veilAlpha),
                    ),
                  ),
                ),
            ],
          );
        }

        final curved = CurvedAnimation(
          parent: animation,
          curve: _kAppleEase,
          reverseCurve: Curves.easeInCubic,
        );
        final fade = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.72, curve: _kAppleEase),
            reverseCurve: Curves.easeInCubic,
          ),
        );
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 0.045),
          end: Offset.zero,
        ).animate(curved);
        final scale = Tween<double>(begin: 0.965, end: 1.0).animate(curved);

        return FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
    );

    Navigator.of(context).push(route);
    route.completed.then((_) {
      if (!mounted) return;
      ProviderScope.containerOf(context, listen: false)
          .read(loginRevealOriginProvider.notifier)
          .state = null;
    });
  }

  void _showFeatureDetailSheet(int index, _WelcomeFeatureItem item) {
    HapticFeedback.selectionClick();
    setState(() => _selectedFeatureIndex = index);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kAppleBg,
      barrierColor: const Color(0x4D1D1D1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => _FeaturePreviewSheet(
        index: index,
        item: item,
        onLoginPressed: () {
          Navigator.of(ctx).pop();
          _openLoginScreen();
        },
      ),
    );
  }

  void _showAccountHelpSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _kAppleBg,
      barrierColor: const Color(0x4D1D1D1F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D1D6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _kAppleAccentTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: _kAppleAccentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Informasi Akses Akun',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _kAppleInkPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Akun HR Hub diterbitkan oleh administrator HR perusahaan Anda sesuai data karyawan aktif.',
                style: TextStyle(
                  fontSize: 14,
                  color: _kAppleInkSecondary,
                  height: 1.48,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _kAppleSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildHelpContactRow(
                      icon: LucideIcons.mail,
                      title: 'Email Helpdesk HR',
                      value: 'support@hrhub.id',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: _kAppleDivider),
                    ),
                    _buildHelpContactRow(
                      icon: LucideIcons.headset,
                      title: 'Layanan IT & HR',
                      value: 'Hubungi tim HR internal perusahaan Anda',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kAppleAccent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Mengerti',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHelpContactRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _kAppleBg,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: _kAppleAccentText),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: _kAppleInkSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _kAppleInkPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _kAppleBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _kAppleBg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewportConstraints) {
              final isNarrow = viewportConstraints.maxWidth < 340;
              final horizontalPad = isNarrow ? 20.0 : 28.0;

              return Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, scrollConstraints) {
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: 460,
                                minHeight: scrollConstraints.maxHeight,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPad,
                                  isNarrow ? 20 : 28,
                                  horizontalPad,
                                  20,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildHeroHeader(
                                      isNarrow: isNarrow,
                                      reduceMotion: reduceMotion,
                                    ),
                                    SizedBox(height: isNarrow ? 24 : 32),
                                    _buildFeatureList(
                                      isNarrow: isNarrow,
                                      reduceMotion: reduceMotion,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  _buildBottomDock(
                    horizontalPad: horizontalPad,
                    reduceMotion: reduceMotion,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader({
    required bool isNarrow,
    required bool reduceMotion,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _AppleReveal(
          controller: _entranceController,
          begin: 0.0,
          end: 0.44,
          slideY: 14,
          beginScale: 0.86,
          reduceMotion: reduceMotion,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x220066FF),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: const Hero(
              tag: 'hr_hub_brand_logo',
              child: HrHubLogo(size: 64, isSquircleCard: true),
            ),
          ),
        ),
        SizedBox(height: isNarrow ? 18 : 22),
        _AppleReveal(
          controller: _entranceController,
          begin: 0.10,
          end: 0.54,
          slideY: 16,
          reduceMotion: reduceMotion,
          child: Semantics(
            header: true,
            child: RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: isNarrow ? 26 : 31,
                  fontWeight: FontWeight.w700,
                  color: _kAppleInkPrimary,
                  height: 1.14,
                  letterSpacing: -0.9,
                ),
                children: const [
                  TextSpan(text: 'Selamat Datang di\n'),
                  TextSpan(
                    text: 'HR Hub',
                    style: TextStyle(color: _kAppleAccent),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _AppleReveal(
          controller: _entranceController,
          begin: 0.18,
          end: 0.60,
          slideY: 12,
          reduceMotion: reduceMotion,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: const Text(
              'Presensi harian, pengajuan tim, dan data karyawan dalam satu aplikasi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: _kAppleInkSecondary,
                height: 1.45,
                letterSpacing: -0.15,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureList({
    required bool isNarrow,
    required bool reduceMotion,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < _features.length; i++) ...[
          if (i > 0) SizedBox(height: isNarrow ? 4 : 6),
          _AppleReveal(
            controller: _entranceController,
            begin: 0.24 + (i * 0.065),
            end: 0.66 + (i * 0.065),
            slideY: 16,
            reduceMotion: reduceMotion,
            child: _WelcomeFeatureRow(
              index: i,
              item: _features[i],
              isSelected: _selectedFeatureIndex == i,
              reduceMotion: reduceMotion,
              onTap: () => _showFeatureDetailSheet(i, _features[i]),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomDock({
    required double horizontalPad,
    required bool reduceMotion,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: _kAppleBg,
        border: Border(
          top: BorderSide(color: _kAppleDivider, width: 0.5),
        ),
      ),
      padding: EdgeInsets.fromLTRB(horizontalPad, 14, horizontalPad, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: _AppleReveal(
            controller: _entranceController,
            begin: 0.46,
            end: 0.94,
            slideY: 14,
            reduceMotion: reduceMotion,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ApplePrimaryCta(
                  buttonKey: const Key('landing_login_cta'),
                  label: 'Masuk Sekarang',
                  reduceMotion: reduceMotion,
                  onTap: _openLoginScreen,
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    key: const Key('landing_help_btn'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        AppDimensions.minTouchTarget,
                        AppDimensions.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _showAccountHelpSheet,
                    child: const Text(
                      'Butuh bantuan akses akun?',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _kAppleAccentText,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                ),
                const Text(
                  '© 2026 HR Hub',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _kAppleInkTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeFeatureRow extends StatefulWidget {
  final int index;
  final _WelcomeFeatureItem item;
  final bool isSelected;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _WelcomeFeatureRow({
    required this.index,
    required this.item,
    required this.isSelected,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_WelcomeFeatureRow> createState() => _WelcomeFeatureRowState();
}

class _WelcomeFeatureRowState extends State<_WelcomeFeatureRow> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    final item = widget.item;

    return _ApplePressScale(
      reduceMotion: widget.reduceMotion,
      scaleOnPress: 0.985,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '${item.title}. ${item.subtitle}',
        child: AnimatedContainer(
          duration: widget.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: _kAppleEase,
          decoration: BoxDecoration(
            color: isSelected ? _kAppleSurface : _kAppleBg,
            borderRadius: BorderRadius.circular(16),
            border: _isFocused
                ? Border.all(color: _kAppleAccentText, width: 2)
                : Border.all(color: Colors.transparent, width: 2),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: Key('landing_feature_${widget.index}'),
              onTap: widget.onTap,
              onFocusChange: (focused) {
                if (_isFocused != focused) {
                  setState(() => _isFocused = focused);
                }
              },
              borderRadius: BorderRadius.circular(14),
              hoverColor: _kAppleSurface,
              focusColor: _kAppleAccentTint,
              splashColor: _kAppleAccentTint,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: Icon(
                            item.icon,
                            size: 25,
                            color: _kAppleAccentText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: _kAppleInkPrimary,
                                height: 1.25,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w400,
                                color: _kAppleInkSecondary,
                                height: 1.38,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: _kAppleInkTertiary,
                      ),
                    ],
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

class _FeaturePreviewSheet extends StatefulWidget {
  final int index;
  final _WelcomeFeatureItem item;
  final VoidCallback onLoginPressed;

  const _FeaturePreviewSheet({
    required this.index,
    required this.item,
    required this.onLoginPressed,
  });

  @override
  State<_FeaturePreviewSheet> createState() => _FeaturePreviewSheetState();
}

class _FeaturePreviewSheetState extends State<_FeaturePreviewSheet> {
  bool _demoClockedIn = false;
  bool _demoApproved = false;
  int _demoProfileTab = 0;
  bool _demoMonthlyView = false;

  Widget _buildInteractivePreview(bool reduceMotion) {
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);

    switch (widget.index) {
      case 0:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kAppleBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: duration,
                curve: _kAppleEase,
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _demoClockedIn
                      ? _kAppleSuccessBg
                      : _kAppleAccentTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  _demoClockedIn
                      ? LucideIcons.circleCheck
                      : LucideIcons.mapPin,
                  size: 18,
                  color: _demoClockedIn ? _kAppleSuccess : _kAppleAccentText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _demoClockedIn
                          ? 'Simulasi Clock In Tercatat'
                          : 'Simulasi Presensi GPS',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kAppleInkPrimary,
                      ),
                    ),
                    Text(
                      _demoClockedIn
                          ? 'Lokasi kantor & swafoto terverifikasi'
                          : 'Ketuk tombol untuk mencoba alur check-in',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kAppleInkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _demoClockedIn ? _kAppleInkPrimary : _kAppleAccent,
                  minimumSize: const Size(
                    AppDimensions.minTouchTarget,
                    AppDimensions.minTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _demoClockedIn = !_demoClockedIn);
                },
                child: Text(
                  _demoClockedIn ? 'Ulangi' : 'Clock In',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      case 1:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kAppleBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Simulasi Pengajuan Cuti',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kAppleInkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _demoApproved
                          ? 'Status: Disetujui oleh Atasan'
                          : 'Status: Menunggu Persetujuan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            _demoApproved ? _kAppleSuccess : _kAppleWarning,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      _demoApproved ? _kAppleSuccess : _kAppleAccent,
                  minimumSize: const Size(
                    AppDimensions.minTouchTarget,
                    AppDimensions.minTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _demoApproved = !_demoApproved);
                },
                child: Text(
                  _demoApproved ? 'Disetujui' : 'Setujui',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      case 2:
        const segments = [
          (
            label: 'Profil',
            note: 'Menampilkan NIK, email kerja, dan status kepegawaian aktif.',
          ),
          (
            label: 'Jadwal Shift',
            note: 'Menampilkan jam masuk, jam pulang, dan toleransi terlambat.',
          ),
          (
            label: 'Cabang',
            note: 'Menampilkan lokasi kantor penugasan dan radius presensi.',
          ),
        ];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kAppleBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (int i = 0; i < segments.length; i++)
                    ChoiceChip(
                      label: Text(segments[i].label),
                      selected: _demoProfileTab == i,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _demoProfileTab = i);
                      },
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _demoProfileTab == i
                            ? Colors.white
                            : _kAppleInkPrimary,
                      ),
                      selectedColor: _kAppleAccent,
                      backgroundColor: _kAppleSurface,
                      side: BorderSide.none,
                      showCheckmark: false,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: duration,
                child: Text(
                  segments[_demoProfileTab].note,
                  key: ValueKey(_demoProfileTab),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _kAppleInkSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      default:
        final bars = _demoMonthlyView
            ? [0.84, 0.72, 0.92, 0.88]
            : [0.64, 0.90, 0.78, 0.96];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kAppleBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Contoh Grafik Kehadiran',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kAppleInkPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(
                        AppDimensions.minTouchTarget,
                        AppDimensions.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      backgroundColor: _kAppleSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _demoMonthlyView = !_demoMonthlyView);
                    },
                    child: Text(
                      _demoMonthlyView ? 'Bulanan' : 'Mingguan',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _kAppleAccentText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final h in bars)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: AnimatedContainer(
                            duration: duration,
                            curve: _kAppleEase,
                            height: 44 * h,
                            decoration: BoxDecoration(
                              color: _kAppleAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D1D6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _kAppleAccentTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    item.icon,
                    color: _kAppleAccentText,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _kAppleInkPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _kAppleInkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _kAppleSurface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.detailDescription,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: _kAppleInkPrimary,
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildInteractivePreview(reduceMotion),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      backgroundColor: _kAppleSurface,
                      foregroundColor: _kAppleInkPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      backgroundColor: _kAppleAccent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: widget.onLoginPressed,
                    child: const Text(
                      'Masuk Sekarang',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AppleReveal extends StatelessWidget {
  final AnimationController controller;
  final double begin;
  final double end;
  final double slideY;
  final double beginScale;
  final bool reduceMotion;
  final Widget child;

  const _AppleReveal({
    required this.controller,
    required this.begin,
    required this.end,
    required this.slideY,
    this.beginScale = 1.0,
    required this.reduceMotion,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;

    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(
        begin.clamp(0.0, 1.0),
        end.clamp(0.0, 1.0),
        curve: _kAppleEase,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, builtChild) {
        final t = animation.value.clamp(0.0, 1.0);
        if (t >= 1.0) return builtChild!;
        final scale = beginScale + ((1.0 - beginScale) * t);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, slideY * (1.0 - t)),
            child: beginScale == 1.0
                ? builtChild
                : Transform.scale(scale: scale, child: builtChild),
          ),
        );
      },
      child: child,
    );
  }
}

class _ApplePrimaryCta extends StatefulWidget {
  final Key buttonKey;
  final String label;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _ApplePrimaryCta({
    required this.buttonKey,
    required this.label,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_ApplePrimaryCta> createState() => _ApplePrimaryCtaState();
}

class _ApplePrimaryCtaState extends State<_ApplePrimaryCta> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    return _ApplePressScale(
      reduceMotion: widget.reduceMotion,
      child: AnimatedContainer(
        duration: widget.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isFocused ? _kAppleInkPrimary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Material(
          color: _kAppleAccent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            key: widget.buttonKey,
            onTap: widget.onTap,
            onFocusChange: (focused) {
              if (_isFocused != focused) {
                setState(() => _isFocused = focused);
              }
            },
            borderRadius: BorderRadius.circular(14),
            focusColor: Colors.white.withValues(alpha: 0.16),
            highlightColor: Colors.white.withValues(alpha: 0.08),
            splashColor: Colors.white.withValues(alpha: 0.14),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ApplePressScale extends StatefulWidget {
  final bool reduceMotion;
  final double scaleOnPress;
  final Widget child;

  const _ApplePressScale({
    required this.reduceMotion,
    this.scaleOnPress = 0.975,
    required this.child,
  });

  @override
  State<_ApplePressScale> createState() => _ApplePressScaleState();
}

class _ApplePressScaleState extends State<_ApplePressScale> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.reduceMotion
        ? Duration.zero
        : (_pressed
              ? const Duration(milliseconds: 110)
              : const Duration(milliseconds: 240));
    final curve = _pressed ? Curves.easeOutCubic : _kAppleEase;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && !widget.reduceMotion ? widget.scaleOnPress : 1.0,
        duration: duration,
        curve: curve,
        child: widget.child,
      ),
    );
  }
}
