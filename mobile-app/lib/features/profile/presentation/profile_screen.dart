import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/bento_motion.dart';
import '../../../core/widgets/bento_ui_accents.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../../notification/presentation/notification_sheet.dart';
import '../../notification/provider/notification_provider.dart';
import 'team_members_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isUpdatingPhoto = false;

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    if (_isUpdatingPhoto) return;

    final picker = ref.read(profileImagePickerProvider);
    final XFile? picked;
    try {
      picked = await picker(source);
    } catch (_) {
      if (!mounted) return;
      _showFeedbackSnackBar(
        'Gagal membuka kamera atau galeri. Periksa izin perangkat.',
        isError: true,
      );
      return;
    }

    if (picked == null || !mounted) return;

    setState(() => _isUpdatingPhoto = true);

    String? errorMsg;
    try {
      final String? filePath = kIsWeb ? null : picked.path;
      final Uint8List? fileBytes =
          (filePath == null || filePath.isEmpty) ? await picked.readAsBytes() : null;
      final fileName =
          picked.name.trim().isNotEmpty ? picked.name : 'profile_photo.jpg';

      errorMsg = await ref.read(authStateProvider.notifier).uploadProfilePhoto(
            filePath: filePath,
            fileBytes: fileBytes,
            fileName: fileName,
          );
    } catch (_) {
      errorMsg = 'Gagal memproses berkas foto profil.';
    }

    if (!mounted) return;
    setState(() => _isUpdatingPhoto = false);

    if (errorMsg != null) {
      _showFeedbackSnackBar(errorMsg, isError: true);
    } else {
      _showFeedbackSnackBar('Foto profil berhasil diperbarui.');
    }
  }

  Future<void> _deleteProfilePhoto() async {
    if (_isUpdatingPhoto) return;
    setState(() => _isUpdatingPhoto = true);

    final errorMsg =
        await ref.read(authStateProvider.notifier).deleteProfilePhoto();

    if (!mounted) return;
    setState(() => _isUpdatingPhoto = false);

    if (errorMsg != null) {
      _showFeedbackSnackBar(errorMsg, isError: true);
    } else {
      _showFeedbackSnackBar('Foto profil berhasil dihapus.');
    }
  }

  void _showFeedbackSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.statusDanger : AppColors.statusSuccess,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  void _showPhotoPickerSheet(BuildContext context, {required bool hasPhoto}) {
    if (_isUpdatingPhoto) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Foto Profil',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih sumber foto profil Anda (JPG/PNG/WEBP, maks. 2 MB).',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF526585),
                ),
              ),
              const SizedBox(height: 16),
              _PhotoOptionTile(
                tapKey: const Key('profile_photo_camera_option'),
                icon: Icons.photo_camera_outlined,
                title: 'Ambil Foto dengan Kamera',
                subtitle: 'Gunakan kamera depan atau belakang perangkat',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickAndUploadPhoto(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
              _PhotoOptionTile(
                tapKey: const Key('profile_photo_gallery_option'),
                icon: Icons.photo_library_outlined,
                title: 'Pilih dari Galeri',
                subtitle: 'Unggah foto tersimpan dari perangkat Anda',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
              if (hasPhoto) ...[
                const SizedBox(height: 8),
                _PhotoOptionTile(
                  tapKey: const Key('profile_photo_delete_option'),
                  icon: Icons.delete_outline_rounded,
                  title: 'Hapus Foto Profil',
                  subtitle: 'Kembali ke avatar inisial default',
                  isDanger: true,
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    _deleteProfilePhoto();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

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
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final userName = auth.userName;
    final userEmail = auth.userEmail;
    final roleLabel = auth.roleLabel;
    final companyName = auth.companyName;
    final department = auth.departmentName?.trim();
    final branch = auth.branchName?.trim();
    final nik = auth.employeeNik?.trim();
    final phone = auth.employeePhone?.trim();
    final bankName = auth.bankName?.trim();
    final bankAccount = auth.bankAccountNumber?.trim();
    final profilePhotoUrl = auth.profilePhotoUrl;
    final hasPhoto = profilePhotoUrl != null && profilePhotoUrl.isNotEmpty;

    final initials = extractInitials(userName, fallback: 'U');

    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final unreadCount = isTestEnvironment
        ? 0
        : (ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0);

    final infoItems = <_ProfileInfoItem>[
      if (userEmail.isNotEmpty)
        _ProfileInfoItem(
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          value: userEmail,
        ),
      if (branch != null && branch.isNotEmpty)
        _ProfileInfoItem(
          icon: Icons.business_rounded,
          label: 'Kantor Cabang',
          value: branch,
        )
      else if (companyName.isNotEmpty && companyName != 'HR Hub Workspace')
        _ProfileInfoItem(
          icon: Icons.business_rounded,
          label: 'Perusahaan',
          value: companyName,
        ),
      if (department != null && department.isNotEmpty)
        _ProfileInfoItem(
          icon: Icons.account_tree_outlined,
          label: 'Departemen',
          value: department,
        ),
      if (phone != null && phone.isNotEmpty)
        _ProfileInfoItem(
          icon: Icons.phone_outlined,
          label: 'Telepon',
          value: phone,
        ),
      if (bankName != null && bankName.isNotEmpty)
        _ProfileInfoItem(
          icon: Icons.account_balance_outlined,
          label: 'Rekening',
          value: (bankAccount != null && bankAccount.isNotEmpty)
              ? '$bankName · $bankAccount'
              : bankName,
        ),
      _ProfileInfoItem(
        icon: Icons.verified_user_outlined,
        label: 'Peran',
        value: roleLabel,
        isPillValue: true,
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
          child: Stack(
            children: [
              // Subtle top-right pale cobalt wave ambient accent
              const Positioned(
                top: -36,
                right: -28,
                child: IgnorePointer(
                  child: SizedBox(
                    width: 230,
                    height: 160,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.topRight,
                          radius: 1.0,
                          colors: [
                            Color(0x3D93C5FD),
                            Color(0x00F4F6FA),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  // Top Brand + Title + Bell Header
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                        child: Row(
                          children: [
                            const HrHubLogo(size: 38, isSquircleCard: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (companyName.isNotEmpty) ...[
                                    Text(
                                      companyName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF526585),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                  ],
                                  const Text(
                                    'Profil Saya',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.inkPrimary,
                                      letterSpacing: -0.35,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _ProfileBellButton(
                              unreadCount: unreadCount,
                              reduceMotion: reduceMotion,
                              onTap: () async {
                                HapticFeedback.selectionClick();
                                await NotificationSheet.show(context);
                                if (!isTestEnvironment) {
                                  ref.invalidate(unreadNotificationCountProvider);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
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
                          padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 108),
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            // 1. Hero Profile Wave Card (zero inner bordered containers!)
                            Container(
                              clipBehavior: Clip.antiAlias,
                              decoration:
                                  SoftBentoTokens.cardDecoration(radius: 22),
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    height: 106,
                                    child: IgnorePointer(
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          gradient: kHeroWaveGradient,
                                        ),
                                        child: const CustomPaint(
                                          painter: _ProfileHeroWavePainter(),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: double.infinity,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        18,
                                        22,
                                        18,
                                        20,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                        // Centered interactive circular avatar (zero inner bordered containers!)
                                        Semantics(
                                          button: true,
                                          label: hasPhoto
                                              ? 'Ubah foto profil'
                                              : 'Tambah foto profil',
                                          child: Tooltip(
                                            message: hasPhoto
                                                ? 'Ubah Foto Profil'
                                                : 'Tambah Foto Profil',
                                            child: Material(
                                              color: Colors.transparent,
                                              shape: const CircleBorder(),
                                              child: InkWell(
                                                key: const Key(
                                                  'profile_avatar_btn',
                                                ),
                                                customBorder:
                                                    const CircleBorder(),
                                                onTap: _isUpdatingPhoto
                                                    ? null
                                                    : () {
                                                        HapticFeedback
                                                            .selectionClick();
                                                        _showPhotoPickerSheet(
                                                          context,
                                                          hasPhoto: hasPhoto,
                                                        );
                                                      },
                                                child: SizedBox(
                                                  width: 84,
                                                  height: 84,
                                                  child: Stack(
                                                    clipBehavior: Clip.none,
                                                    alignment: Alignment.center,
                                                    children: [
                                                      Container(
                                                        width: 82,
                                                        height: 82,
                                                        decoration:
                                                            const BoxDecoration(
                                                          color: Colors.white,
                                                          shape:
                                                              BoxShape.circle,
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: Color(
                                                                0x22041438,
                                                              ),
                                                              blurRadius: 14,
                                                              offset:
                                                                  Offset(0, 5),
                                                            ),
                                                          ],
                                                        ),
                                                        alignment:
                                                            Alignment.center,
                                                        child: Container(
                                                          width: 72,
                                                          height: 72,
                                                          clipBehavior:
                                                              Clip.antiAlias,
                                                          decoration:
                                                              const BoxDecoration(
                                                            gradient:
                                                                LinearGradient(
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                              colors: [
                                                                Color(
                                                                  0xFF0066FF,
                                                                ),
                                                                Color(
                                                                  0xFF0052D4,
                                                                ),
                                                              ],
                                                            ),
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          alignment:
                                                              Alignment.center,
                                                          child: Stack(
                                                            fit: StackFit.expand,
                                                            alignment:
                                                                Alignment.center,
                                                            children: [
                                                              if (hasPhoto)
                                                                Image.network(
                                                                  profilePhotoUrl,
                                                                  fit: BoxFit
                                                                      .cover,
                                                                  errorBuilder: (
                                                                    _,
                                                                    _,
                                                                    _,
                                                                  ) =>
                                                                      Center(
                                                                    child: Text(
                                                                      initials,
                                                                      style:
                                                                          const TextStyle(
                                                                        fontSize:
                                                                            23,
                                                                        fontWeight:
                                                                            FontWeight.w700,
                                                                        color: Colors
                                                                            .white,
                                                                        letterSpacing:
                                                                            0.5,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                )
                                                              else
                                                                Center(
                                                                  child: Text(
                                                                    initials,
                                                                    style:
                                                                        const TextStyle(
                                                                      fontSize:
                                                                          23,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700,
                                                                      color: Colors
                                                                          .white,
                                                                      letterSpacing:
                                                                          0.5,
                                                                    ),
                                                                  ),
                                                                ),
                                                              if (_isUpdatingPhoto)
                                                                Container(
                                                                  color: const Color(
                                                                    0x88041438,
                                                                  ),
                                                                  alignment:
                                                                      Alignment
                                                                          .center,
                                                                  child:
                                                                      const SizedBox(
                                                                    width: 22,
                                                                    height: 22,
                                                                    child:
                                                                        CircularProgressIndicator(
                                                                      strokeWidth:
                                                                          2.4,
                                                                      valueColor:
                                                                          AlwaysStoppedAnimation<
                                                                              Color>(
                                                                        Colors
                                                                            .white,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      // Camera badge on bottom-right
                                                      Positioned(
                                                        right: 1,
                                                        bottom: 1,
                                                        child: Container(
                                                          width: 26,
                                                          height: 26,
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: Colors.white,
                                                            shape:
                                                                BoxShape.circle,
                                                            boxShadow: [
                                                              BoxShadow(
                                                                color: Color(
                                                                  0x1F041438,
                                                                ),
                                                                blurRadius: 6,
                                                                offset: Offset(
                                                                  0,
                                                                  2,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          alignment:
                                                              Alignment.center,
                                                          child: Container(
                                                            width: 21,
                                                            height: 21,
                                                            decoration:
                                                                const BoxDecoration(
                                                              color: Color(
                                                                0xFF0066FF,
                                                              ),
                                                              shape: BoxShape
                                                                  .circle,
                                                            ),
                                                            alignment: Alignment
                                                                .center,
                                                            child: const Icon(
                                                              Icons
                                                                  .camera_alt_rounded,
                                                              size: 12,
                                                              color:
                                                                  Colors.white,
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
                                        const SizedBox(height: 12),
                                        Text(
                                          userName,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.inkPrimary,
                                            letterSpacing: -0.35,
                                          ),
                                        ),
                                        if (nik != null && nik.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              'NIK: $nik',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF475569),
                                                fontFeatures: [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 2. Detail Informasi Bento Card (clean white card + hairline dividers)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              decoration:
                                  SoftBentoTokens.cardDecoration(radius: 20),
                              child: Column(
                                children: [
                                  for (int i = 0; i < infoItems.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: Color(0x0F0A1F4D),
                                      ),
                                    _buildInfoTile(
                                      icon: infoItems[i].icon,
                                      label: infoItems[i].label,
                                      value: infoItems[i].value,
                                      isPillValue: infoItems[i].isPillValue,
                                      textScale: textScale,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // 3. Anggota Kelompok Bento Menu Card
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
                                            fontWeight: FontWeight.w700,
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
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEAF2FF),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.users,
                          size: 18,
                          color: Color(0xFF0066FF),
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
    bool isPillValue = false,
    double textScale = 1.0,
  }) {
    Widget buildValueWidget(TextAlign align) {
      if (isPillValue) {
        return Align(
          alignment: align == TextAlign.right
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0052D4),
              ),
            ),
          ),
        );
      }

      return Text(
        value,
        textAlign: align,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.inkPrimary,
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppDimensions.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 2,
          vertical: 11,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final effectiveWidth = constraints.maxWidth / textScale;
            final iconBadge = Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF2FF),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 16,
                color: const Color(0xFF0066FF),
              ),
            );

            if (effectiveWidth < 250) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  iconBadge,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF526585),
                          ),
                        ),
                        const SizedBox(height: 3),
                        buildValueWidget(TextAlign.left),
                      ],
                    ),
                  ),
                ],
              );
            }

            return Row(
              children: [
                iconBadge,
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF526585),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: buildValueWidget(TextAlign.right),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileInfoItem {
  final IconData icon;
  final String label;
  final String value;
  final bool isPillValue;

  const _ProfileInfoItem({
    required this.icon,
    required this.label,
    required this.value,
    this.isPillValue = false,
  });
}

class _ProfileHeroWavePainter extends CustomPainter {
  const _ProfileHeroWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final subtleStripePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    final stripePath = Path()
      ..moveTo(size.width * 0.52, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.72)
      ..lineTo(size.width * 0.38, size.height * 0.72)
      ..close();
    canvas.drawPath(stripePath, subtleStripePaint);

    // Arched white wave cutout transitioning cleanly into the card body
    final whiteWavePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final wavePath = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.42,
        size.width * 0.64,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.88,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wavePath, whiteWavePaint);
  }

  @override
  bool shouldRepaint(covariant _ProfileHeroWavePainter oldDelegate) => false;
}

class _ProfileBellButton extends StatefulWidget {
  final int unreadCount;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _ProfileBellButton({
    required this.unreadCount,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_ProfileBellButton> createState() => _ProfileBellButtonState();
}

class _ProfileBellButtonState extends State<_ProfileBellButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final dur = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 120);

    return Tooltip(
      message: 'Notifikasi',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: SizedBox(
          width: AppDimensions.minTouchTarget,
          height: AppDimensions.minTouchTarget,
          child: Center(
            child: AnimatedScale(
              scale: _isPressed && !widget.reduceMotion ? 0.94 : 1.0,
              duration: dur,
              curve: Curves.easeOutCubic,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x100A1F4D)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D0A1F4D),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 20,
                      color: AppColors.inkPrimary,
                    ),
                  ),
                  if (widget.unreadCount > 0)
                    Positioned(
                      right: 1,
                      top: 1,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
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

class _PhotoOptionTile extends StatelessWidget {
  final Key tapKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDanger;
  final VoidCallback onTap;

  const _PhotoOptionTile({
    required this.tapKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.isDanger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDanger ? const Color(0xFFFEF2F2) : const Color(0xFFF4F6FA);
    final iconBg = isDanger ? const Color(0xFFFEE2E2) : const Color(0xFFEAF2FF);
    final iconColor = isDanger ? const Color(0xFFB91C1C) : const Color(0xFF0066FF);
    final titleColor = isDanger ? const Color(0xFFB91C1C) : AppColors.inkPrimary;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: tapKey,
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppDimensions.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 19, color: iconColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF526585),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: isDanger
                        ? const Color(0xFFB91C1C)
                        : AppColors.inkMuted,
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
