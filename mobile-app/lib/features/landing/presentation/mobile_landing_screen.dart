import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/circular_reveal_transition.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../auth/presentation/login_screen.dart';

const Color _kLandingBg = Color(0xFFF5F8FF);
const Color _kLandingSurface = Color(0xFFFFFFFF);
const Color _kLandingPrimaryBlue = Color(0xFF0754D8);
const Color _kLandingDarkNavy = Color(0xFF09264F);
const Color _kLandingGreenAccent = Color(0xFF19C47B);
const Color _kLandingBorder = Color(0xFFE7EDF6);
const Color _kLandingSecondaryText = Color(0xFF556782);

class _BentoFeatureItem {
  final String title;
  final String gridTitle;
  final String subtitle;
  final String detailDescription;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  const _BentoFeatureItem({
    required this.title,
    required this.gridTitle,
    required this.subtitle,
    required this.detailDescription,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });
}

class MobileLandingScreen extends StatefulWidget {
  const MobileLandingScreen({super.key});

  @override
  State<MobileLandingScreen> createState() => _MobileLandingScreenState();
}

class _MobileLandingScreenState extends State<MobileLandingScreen> {
  int? _selectedFeatureIndex;
  int _phoneTipIndex = 0;

  static const List<String> _phoneHighlights = [
    'Presensi GPS Anti-Mock',
    'Approval Cuti & Lembur Cepat',
    'Laporan Tim Real-Time',
  ];

  static const List<_BentoFeatureItem> _bentoFeatures = [
    _BentoFeatureItem(
      title: 'Absensi & Presensi',
      gridTitle: 'Absensi &\nPresensi',
      subtitle: 'Kelola kehadiran lebih mudah',
      detailDescription:
          'Rekam Clock In dan Clock Out harian lengkap dengan verifikasi swafoto dan validasi GPS anti-mock lokasi.',
      icon: LucideIcons.calendarCheck2,
      iconBg: Color(0xFFEEF4FF),
      iconColor: _kLandingPrimaryBlue,
    ),
    _BentoFeatureItem(
      title: 'Pengajuan & Approval',
      gridTitle: 'Pengajuan\n& Approval',
      subtitle: 'Proses pengajuan lebih cepat',
      detailDescription:
          'Ajukan lembur, cuti, dan izin langsung dari ponsel dengan notifikasi tinjauan instan bagi atasan.',
      icon: LucideIcons.fileText,
      iconBg: Color(0xFFE9FBF3),
      iconColor: Color(0xFF139A62),
    ),
    _BentoFeatureItem(
      title: 'Data Karyawan',
      gridTitle: 'Data Karyawan',
      subtitle: 'Akses data karyawan secara terpusat',
      detailDescription:
          'Pantau profil kepegawaian, jadwal shift, jabatan, dan riwayat informasi kerja dalam satu tempat.',
      icon: LucideIcons.users,
      iconBg: Color(0xFFF3EEFF),
      iconColor: Color(0xFF6D28D9),
    ),
    _BentoFeatureItem(
      title: 'Laporan & Analitik',
      gridTitle: 'Laporan &\nAnalitik',
      subtitle: 'Pantau data dengan visualisasi modern',
      detailDescription:
          'Ringkasan keterlambatan, rasio kehadiran harian tim, dan rekap persetujuan tampil rapi dan mudah dibaca.',
      icon: LucideIcons.chartColumn,
      iconBg: Color(0xFFFFF3E8),
      iconColor: Color(0xFFEA580C),
    ),
  ];

  void _openLoginScreen() {
    HapticFeedback.lightImpact();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final route = PageRouteBuilder<void>(
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 360),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 340),
      pageBuilder: (context, animation, secondaryAnimation) =>
          const LoginScreen(returnToRootOnSuccess: true),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (reduceMotion) return child;

        final container = ProviderScope.containerOf(context, listen: false);
        final revealOrigin = container.read(loginRevealOriginProvider);

        if (animation.status == AnimationStatus.reverse &&
            revealOrigin != null) {
          final revealProgress = Curves.easeOutCubic.transform(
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
                      color: const Color(0xFF003893).withValues(
                        alpha: veilAlpha,
                      ),
                    ),
                  ),
                ),
            ],
          );
        }

        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final fade = Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
            reverseCurve: Curves.easeInCubic,
          ),
        );
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 0.055),
          end: Offset.zero,
        ).animate(curved);
        final scale = Tween<double>(begin: 0.96, end: 1.0).animate(curved);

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

  void _showFeatureDetailSheet(int index, _BentoFeatureItem item) {
    HapticFeedback.lightImpact();
    setState(() => _selectedFeatureIndex = index);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _FeatureInteractiveSheet(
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
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: Color(0xFF0044CC),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Informasi Akses Akun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Akun HR Hub diterbitkan oleh administrator HR perusahaan Anda sesuai data karyawan aktif.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF475569),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildHelpContactRow(
                      icon: LucideIcons.mail,
                      title: 'Email Helpdesk HR',
                      value: 'support@hrhub.id',
                    ),
                    const SizedBox(height: 12),
                    _buildHelpContactRow(
                      icon: LucideIcons.headset,
                      title: 'Layanan IT & HR',
                      value: 'Hubungi tim HR internal perusahaan Anda',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: AppDimensions.minTouchTarget,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0044CC),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Mengerti',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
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
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: const Color(0xFF0044CC)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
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
        statusBarColor: _kLandingBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _kLandingBg,
        body: Stack(
          children: [
            const Positioned(
              top: -60,
              right: -70,
              child: IgnorePointer(
                child: _AmbientBlob(
                  size: 260,
                  colors: [Color(0x4D0754D8), Color(0x000754D8)],
                ),
              ),
            ),
            const Positioned(
              top: 75,
              right: -95,
              child: IgnorePointer(
                child: _AmbientBlob(
                  size: 210,
                  colors: [Color(0x4219C47B), Color(0x0019C47B)],
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, viewportConstraints) {
                  final horizontalPad =
                      viewportConstraints.maxWidth < 340 ? 14.0 : 20.0;

                  return Column(
                    children: [
                      _buildTopBar(horizontalPad),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 600),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPad,
                                  8,
                                  horizontalPad,
                                  20,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _BentoEntrance(
                                      delayMs: 0,
                                      reduceMotion: reduceMotion,
                                      child: _buildHeroSection(reduceMotion),
                                    ),
                                    const SizedBox(height: 18),
                                    _buildBentoGrid(reduceMotion),
                                    const SizedBox(height: 14),
                                    _BentoEntrance(
                                      delayMs: 140,
                                      reduceMotion: reduceMotion,
                                      child: _buildBottomProductivityBanner(
                                        reduceMotion,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    _buildFooter(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(double horizontalPad) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Row(
            children: [
              const Hero(
                tag: 'hr_hub_brand_logo',
                child: HrHubLogo(size: 38, isSquircleCard: true),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'HR Hub',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.inkPrimary,
                        letterSpacing: -0.35,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      'WORKFORCE SUITE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                        letterSpacing: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSection(bool reduceMotion) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final canNotchOverlay =
            textScale <= 1.1 && constraints.maxWidth >= 320;

        final ctaButton = _BentoPressScale(
          reduceMotion: reduceMotion,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [_kLandingPrimaryBlue, Color(0xFF1D6DF0)],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x360754D8),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const Key('landing_login_cta'),
                onTap: _openLoginScreen,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: AppDimensions.minTouchTarget,
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Flexible(
                        child: Text(
                          'Masuk Sekarang',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.arrowRight,
                          size: 16,
                          color: _kLandingPrimaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        final heroPhoto = _InteractiveHeroBuildingCard(
          withTopLeftCutout: canNotchOverlay,
          reduceMotion: reduceMotion,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: _kLandingDarkNavy,
                    height: 1.14,
                    letterSpacing: -0.8,
                  ),
                  children: [
                    TextSpan(text: 'Selamat Datang\ndi '),
                    TextSpan(
                      text: 'HR Hub',
                      style: TextStyle(color: _kLandingPrimaryBlue),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Solusi digital untuk mendukung aktivitas HR yang lebih mudah, cepat dan terintegrasi.',
              style: TextStyle(
                fontSize: 13.5,
                color: _kLandingSecondaryText,
                height: 1.48,
              ),
            ),
            const SizedBox(height: 14),
            if (canNotchOverlay)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: heroPhoto,
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    child: ctaButton,
                  ),
                ],
              )
            else ...[
              ctaButton,
              const SizedBox(height: 14),
              heroPhoto,
            ],
          ],
        );
      },
    );
  }

  Widget _buildBentoGrid(bool reduceMotion) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stackSingleCol = (constraints.maxWidth / textScale) < 280;
        if (stackSingleCol) {
          return Column(
            children: [
              for (int i = 0; i < _bentoFeatures.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildBentoFeatureCard(
                  i,
                  _bentoFeatures[i],
                  reduceMotion,
                  delayMs: 40 + (i * 30),
                ),
              ],
            ],
          );
        }

        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildBentoFeatureCard(
                      0,
                      _bentoFeatures[0],
                      reduceMotion,
                      delayMs: 40,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildBentoFeatureCard(
                      1,
                      _bentoFeatures[1],
                      reduceMotion,
                      delayMs: 70,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildBentoFeatureCard(
                      2,
                      _bentoFeatures[2],
                      reduceMotion,
                      delayMs: 100,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildBentoFeatureCard(
                      3,
                      _bentoFeatures[3],
                      reduceMotion,
                      delayMs: 130,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBentoFeatureCard(
    int index,
    _BentoFeatureItem item,
    bool reduceMotion, {
    int delayMs = 0,
  }) {
    final isSelected = _selectedFeatureIndex == index;
    return _BentoEntrance(
      delayMs: delayMs,
      reduceMotion: reduceMotion,
      child: _BentoPressScale(
        reduceMotion: reduceMotion,
        enableElevationShift: true,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: '${item.title}, ${item.subtitle}',
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: _kLandingSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? item.iconColor : _kLandingBorder,
                width: isSelected ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? item.iconColor.withValues(alpha: 0.14)
                      : const Color(0x0A09264F),
                  blurRadius: isSelected ? 14 : 10,
                  offset: Offset(0, isSelected ? 5 : 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                key: Key('landing_bento_feature_$index'),
                onTap: () => _showFeatureDetailSheet(index, item),
                hoverColor: const Color(0x060754D8),
                splashColor: item.iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppDimensions.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: item.iconBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                item.icon,
                                size: 19,
                                color: item.iconColor,
                              ),
                            ),
                            AnimatedContainer(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? item.iconColor
                                    : const Color(0xFFF3F6FC),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                LucideIcons.arrowRight,
                                size: 14,
                                color: isSelected
                                    ? Colors.white
                                    : _kLandingPrimaryBlue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.gridTitle,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _kLandingDarkNavy,
                            height: 1.2,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.subtitle,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _kLandingSecondaryText,
                            height: 1.4,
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

  Widget _buildBottomProductivityBanner(bool reduceMotion) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final showIllustration = (constraints.maxWidth / textScale) >= 310;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [_kLandingSurface, Color(0xFFE7F0FF)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _kLandingBorder, width: 1.0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A09264F),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HR Digital untuk\nProduktivitas Lebih Baik',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _kLandingDarkNavy,
                        height: 1.24,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bersama HR Hub, wujudkan lingkungan kerja yang lebih produktif dan efisien.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _kLandingSecondaryText,
                        height: 1.45,
                      ),
                    ),
                    AnimatedSize(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: _phoneTipIndex > 0
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE9FBF3),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _phoneHighlights[(_phoneTipIndex - 1) %
                                      _phoneHighlights.length],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF139A62),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 12),
                    _BentoPressScale(
                      reduceMotion: reduceMotion,
                      child: Material(
                        color: _kLandingSurface,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          key: const Key('landing_learn_more_btn'),
                          onTap: _showAccountHelpSheet,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AppDimensions.minTouchTarget,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _kLandingSecondaryText,
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Learn More',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _kLandingDarkNavy,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 6),
                                Icon(
                                  LucideIcons.arrowRight,
                                  size: 14,
                                  color: _kLandingPrimaryBlue,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (showIllustration) ...[
                const SizedBox(width: 12),
                _TiltedPhoneIllustration(
                  tapCount: _phoneTipIndex,
                  reduceMotion: reduceMotion,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _phoneTipIndex = (_phoneTipIndex + 1) % 4);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const Divider(height: 1, color: _kLandingBorder),
        const SizedBox(height: 6),
        TextButton(
          key: const Key('landing_help_btn'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, AppDimensions.minTouchTarget),
          ),
          onPressed: _showAccountHelpSheet,
          child: const Text(
            'Butuh bantuan akses akun?',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _kLandingPrimaryBlue,
            ),
          ),
        ),
        const Text(
          '© 2026 HR Hub. All rights reserved.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            color: _kLandingSecondaryText,
          ),
        ),
      ],
    );
  }
}

class _InteractiveHeroBuildingCard extends StatefulWidget {
  final bool withTopLeftCutout;
  final bool reduceMotion;

  const _InteractiveHeroBuildingCard({
    required this.withTopLeftCutout,
    required this.reduceMotion,
  });

  @override
  State<_InteractiveHeroBuildingCard> createState() =>
      _InteractiveHeroBuildingCardState();
}

class _InteractiveHeroBuildingCardState
    extends State<_InteractiveHeroBuildingCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  double _dragX = 0.0;
  double _dragY = 0.0;
  double _startDragX = 0.0;
  double _startDragY = 0.0;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        final t = Curves.easeOutBack.transform(_resetController.value);
        setState(() {
          _dragX = _startDragX * (1.0 - t);
          _dragY = _startDragY * (1.0 - t);
        });
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (widget.reduceMotion) return;
    if (_resetController.isAnimating) _resetController.stop();
    setState(() {
      _dragY = (_dragY - details.delta.dx * 0.0028).clamp(-0.12, 0.12);
      _dragX = (_dragX + details.delta.dy * 0.0028).clamp(-0.10, 0.10);
    });
  }

  void _onPanEnd(DragEndDetails _) {
    _startDragX = _dragX;
    _startDragY = _dragY;
    if (widget.reduceMotion) {
      setState(() {
        _dragX = 0;
        _dragY = 0;
      });
      return;
    }
    _resetController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final perspective = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(_dragX)
      ..rotateY(_dragY);
    final parallaxX = (_dragY * 36).clamp(-10.0, 10.0);

    return GestureDetector(
      key: const Key('landing_hero_building_card'),
      onPanUpdate: _onPanUpdate,
      onPanEnd: _onPanEnd,
      child: Transform(
        alignment: Alignment.center,
        transform: perspective,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18003893),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: ClipPath(
            clipper: widget.withTopLeftCutout
                ? const _HeroBuildingNotchClipper()
                : _RoundedHeroClipper(),
            child: Container(
              width: double.infinity,
              height: 196,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE0EDFF), Color(0xFFCFE2FF)],
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(parallaxX, 0),
                    child: Transform.scale(
                      scale: 1.04,
                      child: Image.asset(
                        'assets/images/spindo-hero-building.jpg',
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                          child: HrHubLogo(size: 52, showText: true),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 92,
                    child: IgnorePointer(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x0009264F), Color(0x7A09264F)],
                          ),
                        ),
                      ),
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
}

class _FeatureInteractiveSheet extends StatefulWidget {
  final int index;
  final _BentoFeatureItem item;
  final VoidCallback onLoginPressed;

  const _FeatureInteractiveSheet({
    required this.index,
    required this.item,
    required this.onLoginPressed,
  });

  @override
  State<_FeatureInteractiveSheet> createState() =>
      _FeatureInteractiveSheetState();
}

class _FeatureInteractiveSheetState extends State<_FeatureInteractiveSheet> {
  bool _demoClockedIn = false;
  bool _demoApproved = false;
  int _demoDeptIndex = 0;
  bool _demoMonthlyView = false;

  Widget _buildInteractiveSandbox() {
    switch (widget.index) {
      case 0:
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLandingBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _demoClockedIn
                      ? const Color(0xFFE9FBF3)
                      : const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  _demoClockedIn
                      ? LucideIcons.circleCheck
                      : LucideIcons.mapPin,
                  size: 16,
                  color: _demoClockedIn
                      ? const Color(0xFF139A62)
                      : _kLandingPrimaryBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _demoClockedIn
                          ? 'Clock In 08:01 · Radius 14m'
                          : 'Simulasi Presensi GPS',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _kLandingDarkNavy,
                      ),
                    ),
                    Text(
                      _demoClockedIn
                          ? 'Lokasi & swafoto terverifikasi'
                          : 'Ketuk tombol untuk uji simulasi',
                      style: const TextStyle(
                        fontSize: 11,
                        color: _kLandingSecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _demoClockedIn
                      ? _kLandingGreenAccent
                      : _kLandingPrimaryBlue,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _demoClockedIn = !_demoClockedIn);
                },
                child: Text(
                  _demoClockedIn ? 'Ulangi' : 'Clock In',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      case 1:
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLandingBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cuti Tahunan · Budi (2 Hari)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _kLandingDarkNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _demoApproved
                          ? 'Status: Disetujui Real-Time'
                          : 'Status: Menunggu Persetujuan',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _demoApproved
                            ? const Color(0xFF139A62)
                            : const Color(0xFFD97706),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _demoApproved
                      ? const Color(0xFF139A62)
                      : _kLandingPrimaryBlue,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _demoApproved = !_demoApproved);
                },
                child: Text(
                  _demoApproved ? 'Disetujui' : 'Setujui',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      case 2:
        const depts = [
          (label: 'Semua (24)', note: '24 karyawan aktif lintas divisi'),
          (label: 'IT (8)', note: '8 staf IT & Sistem siap operasional'),
          (label: 'HR & GA (6)', note: '6 staf Human Resources aktif'),
        ];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLandingBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (int i = 0; i < depts.length; i++)
                    ChoiceChip(
                      label: Text(depts[i].label),
                      selected: _demoDeptIndex == i,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _demoDeptIndex = i);
                      },
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _demoDeptIndex == i
                            ? Colors.white
                            : _kLandingDarkNavy,
                      ),
                      selectedColor: widget.item.iconColor,
                      backgroundColor: const Color(0xFFF3F6FC),
                      side: BorderSide.none,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                depts[_demoDeptIndex].note,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: _kLandingSecondaryText,
                ),
              ),
            ],
          ),
        );
      default:
        final bars = _demoMonthlyView
            ? [0.85, 0.72, 0.94, 0.88]
            : [0.64, 0.90, 0.78, 0.96];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kLandingBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Kehadiran Tim',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _kLandingDarkNavy,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      backgroundColor: const Color(0xFFFFF3E8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _demoMonthlyView = !_demoMonthlyView);
                    },
                    child: Text(
                      _demoMonthlyView ? 'Bulan Ini' : 'Minggu Ini',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFEA580C),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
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
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            height: 44 * h,
                            decoration: BoxDecoration(
                              color: widget.item.iconColor,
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(item.icon, color: item.iconColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kLandingDarkNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _kLandingSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8FB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.detailDescription,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF334155),
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildInteractiveSandbox(),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, AppDimensions.minTouchTarget),
                      backgroundColor: _kLandingPrimaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: widget.onLoginPressed,
                    child: const Text(
                      'Masuk Sekarang',
                      style: TextStyle(fontWeight: FontWeight.w700),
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

class _HeroBuildingNotchClipper extends CustomClipper<Path> {
  const _HeroBuildingNotchClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const r = 24.0;
    const stepX = 200.0;
    const stepY = 48.0;

    final path = Path()
      ..moveTo(0, stepY + r)
      ..quadraticBezierTo(0, stepY, r, stepY)
      ..lineTo(stepX - r, stepY)
      ..quadraticBezierTo(stepX, stepY, stepX, stepY - r)
      ..lineTo(stepX, r)
      ..quadraticBezierTo(stepX, 0, stepX + r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _RoundedHeroClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(24),
        ),
      );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _TiltedPhoneIllustration extends StatelessWidget {
  final int tapCount;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _TiltedPhoneIllustration({
    required this.tapCount,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final isFlipped = tapCount.isOdd;

    return Semantics(
      button: true,
      label: 'Lihat sorotan HR Hub',
      child: GestureDetector(
        key: const Key('landing_phone_interactive'),
        onTap: onTap,
        child: SizedBox(
          width: 98,
          height: 112,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              CustomPaint(
                size: const Size(98, 98),
                painter: _OrbitRingPainter(),
              ),
              AnimatedScale(
                scale: isFlipped ? 1.06 : 1.0,
                duration: duration,
                curve: Curves.easeOutBack,
                child: AnimatedRotation(
                  turns: isFlipped ? -0.025 : 0.038,
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  child: Container(
                    width: 58,
                    height: 92,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_kLandingPrimaryBlue, _kLandingDarkNavy],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x360754D8),
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const HrHubLogo(size: 32, isSquircleCard: true),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                top: 38,
                child: AnimatedScale(
                  scale: isFlipped ? 1.15 : 1.0,
                  duration: duration,
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: _kLandingGreenAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x3319C47B),
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.check,
                      size: 13,
                      color: Colors.white,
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
}

class _OrbitRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7DD3FC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(4, size.height * 0.44, size.width - 8, 34);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.18);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawArc(rect, 0.15, 2.85, false, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AmbientBlob extends StatelessWidget {
  final double size;
  final List<Color> colors;

  const _AmbientBlob({
    required this.size,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    );
  }
}

class _BentoEntrance extends StatelessWidget {
  final int delayMs;
  final bool reduceMotion;
  final Widget child;

  const _BentoEntrance({
    required this.delayMs,
    required this.reduceMotion,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 180 + delayMs.clamp(0, 120)),
      curve: Curves.easeOutCubic,
      builder: (context, t, builtChild) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 10 * (1.0 - t)),
            child: builtChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _BentoPressScale extends StatefulWidget {
  final bool reduceMotion;
  final bool enableElevationShift;
  final Widget child;

  const _BentoPressScale({
    required this.reduceMotion,
    this.enableElevationShift = false,
    required this.child,
  });

  @override
  State<_BentoPressScale> createState() => _BentoPressScaleState();
}

class _BentoPressScaleState extends State<_BentoPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final duration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    Widget content = AnimatedScale(
      scale: _pressed ? 0.975 : 1.0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: widget.child,
    );

    if (widget.enableElevationShift) {
      content = AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: _pressed
              ? const [
                  BoxShadow(
                    color: Color(0x140754D8),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: content,
      );
    }

    return Listener(
      onPointerDown: (_) {
        if (!_pressed) setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: content,
    );
  }
}
