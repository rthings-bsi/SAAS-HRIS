import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../auth/presentation/login_screen.dart';

class _ShowcaseChoice {
  final String buttonLabel;
  final String statusTitle;
  final String statusDescription;
  final IconData statusIcon;
  final Color bgColor;
  final Color borderColor;
  final Color accentColor;

  const _ShowcaseChoice({
    required this.buttonLabel,
    required this.statusTitle,
    required this.statusDescription,
    required this.statusIcon,
    required this.bgColor,
    required this.borderColor,
    required this.accentColor,
  });
}

class MobileLandingScreen extends StatefulWidget {
  const MobileLandingScreen({super.key});

  @override
  State<MobileLandingScreen> createState() => _MobileLandingScreenState();
}

class _MobileLandingScreenState extends State<MobileLandingScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _berandaKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openLoginScreen() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(returnToRootOnSuccess: true),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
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
                'Akun HRIS SPINDO diterbitkan oleh administrator HR PT Steel Pipe Industry of Indonesia sesuai nomor induk karyawan aktif.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF475569),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 12),
              _buildHelpContactRow(
                icon: Icons.mail_outline_rounded,
                title: 'Email Helpdesk HR',
                value: 'admin.hr@spindo.com',
              ),
              const SizedBox(height: 10),
              _buildHelpContactRow(
                icon: Icons.phone_outlined,
                title: 'Ext. IT & HR Operations',
                value: '+62 31 740-2345 (Ext. 104)',
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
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
        Icon(icon, size: 18, color: const Color(0xFF0044CC)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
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
    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewportConstraints) {
            final horizontalPad = viewportConstraints.maxWidth < 340
                ? 14.0
                : 20.0;

            return Column(
              children: [
                _buildStickyNavbar(horizontalPad),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPad,
                            vertical: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              KeyedSubtree(
                                key: _berandaKey,
                                child: _buildHeroSection(),
                              ),
                              const SizedBox(height: 20),
                              _buildValueStripCard(),
                              const SizedBox(height: 20),
                              _buildFooter(),
                              const SizedBox(height: 8),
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
    );
  }

  Widget _buildStickyNavbar(double horizontalPad) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1.0),
        ),
      ),
      padding: EdgeInsets.fromLTRB(horizontalPad, 10, horizontalPad, 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Row(
            children: [
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: HrHubLogo(size: 38, isSquircleCard: true),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: 'Login',
                onTap: _openLoginScreen,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    key: const Key('landing_top_login_btn'),
                    onTap: _openLoginScreen,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0A0F172A),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.login_rounded,
                            size: 15,
                            color: Color(0xFF0044CC),
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Login',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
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
      ),
    );
  }

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              height: 1.16,
              letterSpacing: -0.6,
            ),
            children: [
              TextSpan(text: 'Selamat Datang\ndi '),
              TextSpan(
                text: 'HRIS SPINDO',
                style: TextStyle(color: Color(0xFF0044CC)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Sistem informasi HR yang terintegrasi untuk mendukung produktivitas dan pengelolaan SDM yang lebih efektif.',
          style: TextStyle(
            fontSize: 13.5,
            color: Color(0xFF475569),
            height: 1.48,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0044CC), Color(0xFF1A5CE6)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x280044CC),
                    blurRadius: 12,
                    offset: Offset(0, 4),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Masuk Sekarang',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.white,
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
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.play_circle_fill_rounded,
                        size: 17,
                        color: Color(0xFF0044CC),
                      ),
                      SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Pelajari Lebih Lanjut',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 165, maxHeight: 220),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE6F0FF), Color(0xFFD6E6FF)],
              ),
            ),
            child: Image.asset(
              'assets/images/spindo-hero-building.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (context, error, stackTrace) => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: HrHubLogo(size: 48, showText: true),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValueStripCard() {
    const items = [
      _ShowcaseChoice(
        buttonLabel: '01',
        statusIcon: LucideIcons.shieldCheck,
        accentColor: Color(0xFF003893),
        bgColor: Color(0xFFF0F5FF),
        borderColor: Color(0xFFF8FAFC),
        statusTitle: 'Aman & Terpercaya',
        statusDescription:
            'Data Anda terlindungi dengan sistem keamanan berstandar tinggi.',
      ),
      _ShowcaseChoice(
        buttonLabel: '02',
        statusIcon: LucideIcons.zap,
        accentColor: Color(0xFF003893),
        bgColor: Color(0xFFF0F5FF),
        borderColor: Color(0xFFF8FAFC),
        statusTitle: 'Akses Mudah',
        statusDescription: 'Kelola informasi kapan saja, di mana saja.',
      ),
      _ShowcaseChoice(
        buttonLabel: '03',
        statusIcon: LucideIcons.layers,
        accentColor: Color(0xFF003893),
        bgColor: Color(0xFFF0F5FF),
        borderColor: Color(0xFFF8FAFC),
        statusTitle: 'Terintegrasi',
        statusDescription: 'Satu platform untuk berbagai kebutuhan HR.',
      ),
      _ShowcaseChoice(
        buttonLabel: '04',
        statusIcon: LucideIcons.headset,
        accentColor: Color(0xFF003893),
        bgColor: Color(0xFFF0F5FF),
        borderColor: Color(0xFFF8FAFC),
        statusTitle: 'Dukungan Profesional',
        statusDescription:
            'Tim support siap membantu kapan pun Anda butuhkan.',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x040F172A),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSingleCol = constraints.maxWidth < 310;
          if (isSingleCol) {
            return Column(
              children: List.generate(items.length, (i) {
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: _buildValueStripTile(items[i]),
                    ),
                    if (i < items.length - 1)
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  ],
                );
              }),
            );
          }

          return Column(
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 14, 15),
                        child: _buildValueStripTile(items[0]),
                      ),
                    ),
                    Container(width: 1, color: const Color(0xFFF1F5F9)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 16, 16, 15),
                        child: _buildValueStripTile(items[1]),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 15, 14, 16),
                        child: _buildValueStripTile(items[2]),
                      ),
                    ),
                    Container(width: 1, color: const Color(0xFFF1F5F9)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 15, 16, 16),
                        child: _buildValueStripTile(items[3]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildValueStripTile(_ShowcaseChoice item) {
    return Semantics(
      label: '${item.buttonLabel}: ${item.statusTitle} (${item.statusIcon.codePoint})',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CustomPaint(
                  painter: _ArchitecturalFeatureGlyphPainter(
                    indexCode: item.buttonLabel,
                    primaryColor: const Color(0xFF0F172A),
                    accentColor: item.accentColor,
                    tintColor: item.bgColor,
                    hairlineColor: item.borderColor,
                  ),
                ),
              ),
              Text(
                item.buttonLabel,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            item.statusTitle,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.25,
              color: Color(0xFF0F172A),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.statusDescription,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF64748B),
              height: 1.44,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        const SizedBox(height: 10),
        TextButton(
          key: const Key('landing_help_btn'),
          onPressed: _showAccountHelpSheet,
          child: const Text(
            'Butuh bantuan akses akun?',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0044CC),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '© 2025 PT Steel Pipe Industry of Indonesia. All rights reserved.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _ArchitecturalFeatureGlyphPainter extends CustomPainter {
  final String indexCode;
  final Color primaryColor;
  final Color accentColor;
  final Color tintColor;
  final Color hairlineColor;

  _ArchitecturalFeatureGlyphPainter({
    required this.indexCode,
    required this.primaryColor,
    required this.accentColor,
    required this.tintColor,
    required this.hairlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final primaryStroke = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentStroke = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentFill = Paint()
      ..color = tintColor
      ..style = PaintingStyle.fill;

    switch (indexCode) {
      case '01':
        // Architectural Vault Lock + Cobalt Verification Node
        final bodyRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.14, s * 0.38, s * 0.72, s * 0.50),
          Radius.circular(s * 0.14),
        );
        canvas.drawRRect(bodyRect, accentFill);
        canvas.drawRRect(bodyRect, primaryStroke);

        final shacklePath = Path()
          ..moveTo(s * 0.30, s * 0.38)
          ..lineTo(s * 0.30, s * 0.25)
          ..arcToPoint(
            Offset(s * 0.70, s * 0.25),
            radius: Radius.circular(s * 0.20),
          )
          ..lineTo(s * 0.70, s * 0.38);
        canvas.drawPath(shacklePath, primaryStroke);

        final checkPath = Path()
          ..moveTo(s * 0.37, s * 0.63)
          ..lineTo(s * 0.47, s * 0.72)
          ..lineTo(s * 0.64, s * 0.54);
        canvas.drawPath(checkPath, accentStroke);
        break;

      case '02':
        // Precision Command Sliders / Instant Access Controls
        canvas.drawLine(
          Offset(s * 0.12, s * 0.26),
          Offset(s * 0.88, s * 0.26),
          primaryStroke,
        );
        canvas.drawLine(
          Offset(s * 0.12, s * 0.52),
          Offset(s * 0.88, s * 0.52),
          primaryStroke,
        );
        canvas.drawLine(
          Offset(s * 0.12, s * 0.78),
          Offset(s * 0.88, s * 0.78),
          primaryStroke,
        );

        for (final center in [
          Offset(s * 0.64, s * 0.26),
          Offset(s * 0.34, s * 0.52),
          Offset(s * 0.70, s * 0.78),
        ]) {
          canvas.drawCircle(center, s * 0.10, Paint()..color = hairlineColor);
          canvas.drawCircle(center, s * 0.10, accentStroke);
        }
        break;

      case '03':
        // Interlocking Modular Bento Grid
        final topLeft = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.12, s * 0.12, s * 0.33, s * 0.33),
          Radius.circular(s * 0.08),
        );
        final bottomLeft = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.12, s * 0.55, s * 0.33, s * 0.33),
          Radius.circular(s * 0.08),
        );
        final bottomRight = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.55, s * 0.55, s * 0.33, s * 0.33),
          Radius.circular(s * 0.08),
        );
        final activeModule = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.55, s * 0.12, s * 0.33, s * 0.33),
          Radius.circular(s * 0.08),
        );
        canvas.drawRRect(topLeft, primaryStroke);
        canvas.drawRRect(bottomLeft, primaryStroke);
        canvas.drawRRect(bottomRight, primaryStroke);
        canvas.drawRRect(activeModule, accentFill);
        canvas.drawRRect(activeModule, accentStroke);
        break;

      default:
        // Architectural Live SLA Dialogue Terminal & Pulse Wave
        final framePath = Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(s * 0.12, s * 0.16, s * 0.76, s * 0.58),
              Radius.circular(s * 0.14),
            ),
          );
        canvas.drawPath(framePath, accentFill);
        canvas.drawPath(framePath, primaryStroke);

        final pulsePath = Path()
          ..moveTo(s * 0.26, s * 0.45)
          ..lineTo(s * 0.38, s * 0.45)
          ..lineTo(s * 0.45, s * 0.31)
          ..lineTo(s * 0.55, s * 0.58)
          ..lineTo(s * 0.62, s * 0.45)
          ..lineTo(s * 0.74, s * 0.45);
        canvas.drawPath(pulsePath, accentStroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ArchitecturalFeatureGlyphPainter oldDelegate) {
    return oldDelegate.indexCode != indexCode ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}
