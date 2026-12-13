import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../features/profile/presentation/team_members_screen.dart';
import '../constants/app_dimensions.dart';
import '../utils/app_utils.dart';
import 'bento_motion.dart';

class DashboardWelcomeHeader extends StatelessWidget {
  final String userName;
  final String companyName;
  final String? avatarUrl;
  final int unreadCount;
  final bool reduceMotion;
  final Key bellButtonKey;
  final VoidCallback onBellTap;
  final VoidCallback? onAvatarTap;

  const DashboardWelcomeHeader({
    super.key,
    required this.userName,
    required this.companyName,
    this.avatarUrl,
    required this.unreadCount,
    required this.reduceMotion,
    required this.bellButtonKey,
    required this.onBellTap,
    this.onAvatarTap,
  });

  TeamMemberItem? _matchTeamMember(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final member in kGroupTeamMembers) {
      final memberName = member.name.toLowerCase();
      if (memberName == normalized ||
          normalized.contains(memberName) ||
          memberName.contains(normalized)) {
        return member;
      }
    }
    return null;
  }

  Widget _buildFallbackAvatar(TeamMemberItem? matchedMember, String initials) {
    if (matchedMember != null) {
      return Image.asset(
        matchedMember.assetPath,
        fit: BoxFit.cover,
        alignment: matchedMember.imageAlignment,
        errorBuilder: (_, _, _) => _buildInitialsAvatar(initials),
      );
    }
    return _buildInitialsAvatar(initials);
  }

  Widget _buildInitialsAvatar(String initials) {
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0A1F4D),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchedMember = _matchTeamMember(userName);
    final initials = extractInitials(userName, fallback: 'HR');

    final avatar = Container(
      width: 52,
      height: 52,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE5F0FF),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipOval(
              child: (avatarUrl != null && avatarUrl!.isNotEmpty)
                  ? Image.network(
                      avatarUrl!,
                      key: ValueKey(avatarUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _buildFallbackAvatar(matchedMember, initials),
                    )
                  : _buildFallbackAvatar(matchedMember, initials),
            ),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.2),
              ),
            ),
          ),
        ],
      ),
    );

    return ClipRect(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF4F6FA),
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _HeaderCornerAccentPainter(),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.space16,
                14,
                12,
                14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (onAvatarTap != null)
                    BentoTactileScale(
                      reduceMotion: reduceMotion,
                      scaleOnPress: 0.94,
                      child: Semantics(
                        button: true,
                        label: 'Profil $userName',
                        child: InkWell(
                          onTap: onAvatarTap,
                          customBorder: const CircleBorder(),
                          child: avatar,
                        ),
                      ),
                    )
                  else
                    avatar,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Hi, Selamat Datang 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF526585),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1F4D),
                            letterSpacing: -0.4,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          companyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF526585),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  BentoTactileScale(
                    reduceMotion: reduceMotion,
                    scaleOnPress: 0.93,
                    child: SizedBox(
                      width: AppDimensions.minTouchTarget,
                      height: AppDimensions.minTouchTarget,
                      child: Center(
                        child: IconButton(
                          key: bellButtonKey,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: AppDimensions.minTouchTarget,
                            minHeight: AppDimensions.minTouchTarget,
                          ),
                          tooltip: unreadCount > 0
                              ? 'Notifikasi ($unreadCount belum dibaca)'
                              : 'Notifikasi',
                          onPressed: onBellTap,
                          icon: Semantics(
                            label: unreadCount > 0
                                ? 'Notifikasi, $unreadCount belum dibaca'
                                : 'Notifikasi',
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0x100A1F4D),
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x0D0A1F4D),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Icon(
                                      LucideIcons.bell,
                                      color: Color(0xFF0A1F4D),
                                      size: 19,
                                    ),
                                    if (unreadCount > 0)
                                      Positioned(
                                        top: -5,
                                        right: -7,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFDC2626),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                          ),
                                          constraints: const BoxConstraints(
                                            minWidth: 16,
                                            minHeight: 16,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            unreadCount > 99
                                                ? '99+'
                                                : '$unreadCount',
                                            style: const TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                              fontFeatures: [
                                                FontFeature.tabularFigures(),
                                              ],
                                              height: 1.0,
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
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCornerAccentPainter extends CustomPainter {
  const _HeaderCornerAccentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final primaryArc = Paint()
      ..color = const Color(0x224DA3FF)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * -0.18),
      size.height * 0.95,
      primaryArc,
    );

    final secondaryArc = Paint()
      ..color = const Color(0x180066FF)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 1.02, size.height * 0.12),
      size.height * 0.72,
      secondaryArc,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderCornerAccentPainter oldDelegate) => false;
}
