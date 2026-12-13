import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/bento_motion.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';

class TeamMemberItem {
  final int order;
  final String name;
  final String nim;
  final String role;
  final String assetPath;
  final Alignment imageAlignment;
  final bool isLeader;

  const TeamMemberItem({
    required this.order,
    required this.name,
    required this.nim,
    required this.role,
    required this.assetPath,
    this.imageAlignment = Alignment.center,
    this.isLeader = false,
  });
}

const List<TeamMemberItem> kGroupTeamMembers = [
  TeamMemberItem(
    order: 1,
    name: 'Ricky Satria',
    nim: '19231771',
    role: 'Ketua',
    assetPath: 'assets/images/team/member_0.jpg',
    imageAlignment: Alignment(0.0, -0.18),
    isLeader: true,
  ),
  TeamMemberItem(
    order: 2,
    name: 'Siti Muniroh',
    nim: '19230755',
    role: 'Anggota',
    assetPath: 'assets/images/team/member_1.jpg',
    imageAlignment: Alignment(0.0, -0.80),
  ),
  TeamMemberItem(
    order: 3,
    name: 'Abdul Rohman',
    nim: '19230866',
    role: 'Anggota',
    assetPath: 'assets/images/team/member_2.jpg',
    imageAlignment: Alignment.center,
  ),
  TeamMemberItem(
    order: 4,
    name: 'Tasya Salsya Bila',
    nim: '19231545',
    role: 'Anggota',
    assetPath: 'assets/images/team/member_3.jpg',
    imageAlignment: Alignment(0.0, -0.18),
  ),
  TeamMemberItem(
    order: 5,
    name: 'Norman Alaik',
    nim: '19230189',
    role: 'Anggota',
    assetPath: 'assets/images/team/member_4.jpg',
    imageAlignment: Alignment(0.0, -0.15),
  ),
  TeamMemberItem(
    order: 6,
    name: 'Adrilla Windralia',
    nim: '19230191',
    role: 'Anggota',
    assetPath: 'assets/images/team/member_5.jpg',
    imageAlignment: Alignment(0.0, -0.52),
  ),
];

class TeamMembersScreen extends StatelessWidget {
  const TeamMembersScreen({super.key});

  void _showMemberPreviewSheet(BuildContext context, TeamMemberItem member) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final maxPreviewHeight =
            (MediaQuery.sizeOf(ctx).height * 0.56).clamp(220.0, 460.0);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxPreviewHeight),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        member.assetPath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 240,
                          height: 240,
                          color: const Color(0xFFEDF4FF),
                          alignment: Alignment.center,
                          child: const Icon(
                            LucideIcons.user,
                            size: 40,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF4FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#${member.order}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'NIM ${member.nim} · ${member.role}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF33476B),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(
                    AppDimensions.minTouchTarget,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);

    return Scaffold(
      backgroundColor: SoftBentoTokens.canvas,
      appBar: buildBackTitleAppBar(
        context,
        title: 'Anggota Kelompok',
        backButtonKey: const Key('team_members_back_btn'),
        balanceTrailingSpace: true,
      ),
      body: SafeArea(
        top: false,
        child: ResponsivePageBody(
          builder: (context, _, hPad) => ListView(
            padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 28),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final effectiveWidth = constraints.maxWidth / textScale;
                  final singleColumn = effectiveWidth < 280;

                  if (singleColumn) {
                    return Column(
                      children: [
                        for (int i = 0; i < kGroupTeamMembers.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          BentoStaggeredEntrance(
                            delayMs: 40 + (i * 35),
                            reduceMotion: reduceMotion,
                            child: _WideTeamMemberCard(
                              member: kGroupTeamMembers[i],
                              reduceMotion: reduceMotion,
                              onTap: () => _showMemberPreviewSheet(
                                context,
                                kGroupTeamMembers[i],
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  }

                  return Column(
                    children: [
                      for (int i = 0; i < kGroupTeamMembers.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: BentoStaggeredEntrance(
                                delayMs: 35 + (i * 35),
                                reduceMotion: reduceMotion,
                                child: _GridTeamMemberCard(
                                  member: kGroupTeamMembers[i],
                                  reduceMotion: reduceMotion,
                                  onTap: () => _showMemberPreviewSheet(
                                    context,
                                    kGroupTeamMembers[i],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: (i + 1) < kGroupTeamMembers.length
                                  ? BentoStaggeredEntrance(
                                      delayMs: 35 + ((i + 1) * 35),
                                      reduceMotion: reduceMotion,
                                      child: _GridTeamMemberCard(
                                        member: kGroupTeamMembers[i + 1],
                                        reduceMotion: reduceMotion,
                                        onTap: () => _showMemberPreviewSheet(
                                          context,
                                          kGroupTeamMembers[i + 1],
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridTeamMemberCard extends StatelessWidget {
  final TeamMemberItem member;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _GridTeamMemberCard({
    required this.member,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BentoTactileScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.97,
      child: Semantics(
        button: true,
        label: '${member.name}, ${member.role}',
        child: Container(
          decoration: SoftBentoTokens.cardDecoration(radius: 12),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: Key('team_member_card_${member.order}'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 1.0,
                        child: Image.asset(
                          member.assetPath,
                          fit: BoxFit.cover,
                          alignment: member.imageAlignment,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            color: const Color(0xFFEDF4FF),
                            alignment: Alignment.center,
                            child: const Icon(
                              LucideIcons.user,
                              size: 28,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'NIM ${member.nim} · ${member.role}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF33476B),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WideTeamMemberCard extends StatelessWidget {
  final TeamMemberItem member;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _WideTeamMemberCard({
    required this.member,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BentoTactileScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.97,
      child: Semantics(
        button: true,
        label: '${member.name}, ${member.role}',
        child: Container(
          decoration: SoftBentoTokens.cardDecoration(radius: 12),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: Key('team_member_card_${member.order}'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 68,
                          height: 68,
                          child: Image.asset(
                            member.assetPath,
                            fit: BoxFit.cover,
                            alignment: member.imageAlignment,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: const Color(0xFFEDF4FF),
                              alignment: Alignment.center,
                              child: const Icon(
                                LucideIcons.user,
                                size: 24,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    member.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkPrimary,
                                    ),
                                  ),
                                ),
                                if (member.isLeader) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5F0FF),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'Ketua',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'NIM ${member.nim} · ${member.role}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF33476B),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 16,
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
}
