import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/bento_motion.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import 'team_members_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.statusDangerBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.statusDangerBorder),
              ),
              child: const Icon(
                LucideIcons.logOut,
                color: AppColors.statusDanger,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Keluar Akun',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari sesi aplikasi HR Hub pada perangkat ini?',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textBody,
            height: 1.45,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(80, AppDimensions.minTouchTarget),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDanger,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(100, AppDimensions.minTouchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authStateProvider.notifier).logout();
            },
            child: const Text(
              'Keluar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final userName = auth.userName;
    final userEmail = auth.userEmail;
    final roleLabel = auth.roleLabel;
    final jobPosition = auth.jobPositionName ?? roleLabel;
    final companyName = auth.companyName;
    final department = auth.departmentName?.trim();
    final branch = auth.branchName?.trim();
    final nik = auth.employeeNik?.trim();
    final phone = auth.employeePhone?.trim();
    final statusLabel = auth.employmentStatusLabel;
    final bankName = auth.bankName?.trim();
    final bankAccount = auth.bankAccountNumber?.trim();

    final initials = extractInitials(userName, fallback: 'U');

    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);

    final infoItems = <_ProfileInfoItem>[
      if (userEmail.isNotEmpty)
        _ProfileInfoItem(
          icon: LucideIcons.mail,
          label: 'Email',
          value: userEmail,
        ),
      if (branch != null && branch.isNotEmpty)
        _ProfileInfoItem(
          icon: LucideIcons.building2,
          label: 'Kantor Cabang',
          value: branch,
        )
      else if (companyName.isNotEmpty && companyName != 'HR Hub Workspace')
        _ProfileInfoItem(
          icon: LucideIcons.building2,
          label: 'Perusahaan',
          value: companyName,
        ),
      if (department != null && department.isNotEmpty)
        _ProfileInfoItem(
          icon: LucideIcons.network,
          label: 'Departemen',
          value: department,
        ),
      if (phone != null && phone.isNotEmpty)
        _ProfileInfoItem(
          icon: LucideIcons.phone,
          label: 'Telepon',
          value: phone,
        ),
      if (bankName != null && bankName.isNotEmpty)
        _ProfileInfoItem(
          icon: LucideIcons.landmark,
          label: 'Rekening',
          value: (bankAccount != null && bankAccount.isNotEmpty)
              ? '$bankName · $bankAccount'
              : bankName,
        ),
      _ProfileInfoItem(
        icon: LucideIcons.shieldCheck,
        label: 'Peran',
        value: roleLabel,
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: SoftBentoTokens.canvas,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: SoftBentoTokens.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SoftBentoHeader(
                title: 'Profil Saya',
                subtitle: companyName.isNotEmpty ? companyName : null,
              ),
              Expanded(
                child: ResponsivePageBody(
                  builder: (context, _, hPad) => RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      await ref
                          .read(authStateProvider.notifier)
                          .refreshProfile();
                    },
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 108),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 20,
                          ),
                          decoration: SoftBentoTokens.cardDecoration(radius: 20),
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.primary,
                                      Color(0xFF1D4ED8),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x4D003893),
                                      blurRadius: 16,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initials,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                userName,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                jobPosition,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryContainer,
                                ),
                              ),
                              if (statusLabel != null ||
                                  (nik != null && nik.isNotEmpty)) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (statusLabel != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFF10B981),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              statusLabel,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF047857),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (nik != null && nik.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: SoftBentoTokens.softWell,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'NIK: $nik',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF475569),
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: SoftBentoTokens.cardDecoration(radius: 20),
                          child: Column(
                            children: [
                              for (int i = 0; i < infoItems.length; i++) ...[
                                if (i > 0) const SizedBox(height: 6),
                                _buildInfoTile(
                                  icon: infoItems[i].icon,
                                  label: infoItems[i].label,
                                  value: infoItems[i].value,
                                  textScale: textScale,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildTeamMembersMenuCard(context),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.statusDangerBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.statusDangerBorder,
                              width: 1.0,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => _showLogoutDialog(context, ref),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: AppDimensions.minTouchTarget,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: AppDimensions.space16,
                                    vertical: 14,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        LucideIcons.logOut,
                                        color: Color(0xFFB91C1C),
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Keluar dari Akun',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFB91C1C),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text(
                            'HR Hub Mobile v1.0.2',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF94A3B8),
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
        ),
      ),
    );
  }

  Widget _buildTeamMembersMenuCard(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return BentoTactileScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.98,
      child: Semantics(
        button: true,
        label: 'Anggota Kelompok, ${kGroupTeamMembers.length} anggota tim',
        child: Container(
          decoration: SoftBentoTokens.cardDecoration(radius: 20),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              key: const Key('profile_team_members_btn'),
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    transitionDuration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    reverseTransitionDuration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        const TeamMembersScreen(),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      if (reduceMotion) return child;
                      final curved = CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                        reverseCurve: Curves.easeInCubic,
                      );
                      return FadeTransition(
                        opacity: curved,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.06, 0.0),
                            end: Offset.zero,
                          ).animate(curved),
                          child: child,
                        ),
                      );
                    },
                  ),
                );
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.users,
                          size: 17,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Anggota Kelompok',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${kGroupTeamMembers.length} anggota tim pengembang',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF475569),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 17,
                        color: AppColors.inkMuted,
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

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    double textScale = 1.0,
  }) {
    return Container(
      decoration: SoftBentoTokens.wellDecoration(radius: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppDimensions.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final effectiveWidth = constraints.maxWidth / textScale;
              final iconBadge = Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 15,
                  color: AppColors.primaryContainer,
                ),
              );

              if (effectiveWidth < 250) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    iconBadge,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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

              return Row(
                children: [
                  iconBadge,
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileInfoItem {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}
