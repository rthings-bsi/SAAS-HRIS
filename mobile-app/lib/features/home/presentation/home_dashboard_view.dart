import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/bento_motion.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../../core/widgets/ios_glass_menu_icon.dart';
import '../../attendance/data/attendance_models.dart';
import '../../attendance/presentation/attendance_screen.dart';
import '../../attendance/presentation/camera_screen.dart';
import '../../attendance/presentation/history_screen.dart';
import '../../attendance/provider/attendance_provider.dart';
import '../../auth/provider/auth_provider.dart';
import '../../notification/presentation/notification_sheet.dart';
import '../../notification/provider/notification_provider.dart';
import '../../payroll/presentation/payroll_screen.dart';
import 'admin_dashboard_view.dart';
import 'home_screen.dart';

class FavoriteMenuDefinition {
  final String id;
  final String gridLabel;
  final String title;
  final String subtitle;
  final Color iconColor;

  const FavoriteMenuDefinition({
    required this.id,
    required this.gridLabel,
    required this.title,
    required this.subtitle,
    required this.iconColor,
  });
}

const List<FavoriteMenuDefinition> kAllFavoriteMenus = [
  FavoriteMenuDefinition(
    id: 'overtime',
    gridLabel: 'Pengajuan\nLembur',
    title: 'Pengajuan Lembur',
    subtitle: 'Ajukan dan pantau jam lembur kerja',
    iconColor: Color(0xFF1D4ED8),
  ),
  FavoriteMenuDefinition(
    id: 'leave',
    gridLabel: 'Pengajuan\nCuti',
    title: 'Pengajuan Cuti & Izin',
    subtitle: 'Kelola cuti tahunan dan izin karyawan',
    iconColor: Color(0xFF059669),
  ),
  FavoriteMenuDefinition(
    id: 'payroll',
    gridLabel: 'Slip Gaji\nKaryawan',
    title: 'Slip Gaji Karyawan',
    subtitle: 'Rincian gaji dan potongan bulanan',
    iconColor: Color(0xFF0D9488),
  ),
  FavoriteMenuDefinition(
    id: 'attendance_camera',
    gridLabel: 'Presensi\nKamera GPS',
    title: 'Presensi Kamera GPS',
    subtitle: 'Rekam kehadiran swafoto & lokasi',
    iconColor: Color(0xFF0284C7),
  ),
  FavoriteMenuDefinition(
    id: 'on_duty',
    gridLabel: 'Tugas Luar\n(On Duty)',
    title: 'Tugas Luar (On Duty)',
    subtitle: 'Surat tugas dinas di luar area kantor',
    iconColor: Color(0xFFEA580C),
  ),
  FavoriteMenuDefinition(
    id: 'profile',
    gridLabel: 'Profil &\nData Diri',
    title: 'Profil & Data Diri',
    subtitle: 'Informasi kepegawaian dan akun',
    iconColor: Color(0xFF4338CA),
  ),
  FavoriteMenuDefinition(
    id: 'attendance_history',
    gridLabel: 'Riwayat\nPresensi',
    title: 'Riwayat Presensi',
    subtitle: 'Daftar jam masuk dan pulang harian',
    iconColor: Color(0xFF6D28D9),
  ),
  FavoriteMenuDefinition(
    id: 'shift_schedule',
    gridLabel: 'Jadwal\nShift Kerja',
    title: 'Jadwal Shift Kerja',
    subtitle: 'Jam operasional dan toleransi shift',
    iconColor: Color(0xFF0891B2),
  ),
  FavoriteMenuDefinition(
    id: 'company_policy',
    gridLabel: 'Pedoman &\nRegulasi',
    title: 'Pedoman & Regulasi',
    subtitle: 'Tata tertib kerja dan prosedur K3',
    iconColor: Color(0xFF1E293B),
  ),
];

const List<String> kDefaultFavoriteMenuIds = [
  'overtime',
  'leave',
  'payroll',
  'attendance_camera',
  'on_duty',
  'profile',
];

class FavoriteMenuNotifier extends StateNotifier<List<String>> {
  static const String _storageKey = 'hr_hub_favorite_menu_ids_v1';

  FavoriteMenuNotifier() : super(kDefaultFavoriteMenuIds) {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_storageKey);
      if (saved != null && saved.isNotEmpty) {
        final validIds = kAllFavoriteMenus.map((m) => m.id).toSet();
        final filtered = saved.where(validIds.contains).toList();
        if (filtered.isNotEmpty) {
          state = filtered;
        }
      }
    } catch (_) {
      // Fallback to default in test/isolated environments
    }
  }

  Future<void> updateFavorites(List<String> newIds) async {
    if (newIds.isEmpty) return;
    state = List<String>.unmodifiable(newIds);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_storageKey, state);
    } catch (_) {}
  }
}

final favoriteMenuIdsProvider =
    StateNotifierProvider<FavoriteMenuNotifier, List<String>>((ref) {
  return FavoriteMenuNotifier();
});

String getInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts[0].isEmpty) return 'HR';
  if (parts.length == 1) {
    final first = parts[0];
    return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

class HomeDashboardView extends ConsumerWidget {
  final void Function(int index) onNavigateToTab;

  const HomeDashboardView({
    super.key,
    required this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final isAdminView = auth.isAdministrator ||
        (auth.user != null &&
            !auth.hasEmployeeProfile &&
            auth.canApproveRequests);
    if (isAdminView) {
      return AdminDashboardView(onNavigateToTab: onNavigateToTab);
    }

    final userName = auth.userName.trim().isNotEmpty
        ? auth.userName.trim()
        : 'Karyawan';

    final companyName = auth.companyName.isNotEmpty
        ? auth.companyName
        : 'HR Hub Workspace';

    final String userRole;
    if (auth.jobPositionName != null &&
        auth.jobPositionName!.isNotEmpty &&
        auth.departmentName != null &&
        auth.departmentName!.isNotEmpty) {
      userRole = '${auth.jobPositionName} • ${auth.departmentName}';
    } else if (auth.jobPositionName != null &&
        auth.jobPositionName!.isNotEmpty) {
      userRole = auth.jobPositionName!;
    } else if (auth.departmentName != null &&
        auth.departmentName!.isNotEmpty) {
      userRole = auth.departmentName!;
    } else {
      userRole = auth.roleLabel;
    }

    final initials = getInitials(userName);

    final todayAttendanceAsync = ref.watch(todayAttendanceProvider);
    final todayData = todayAttendanceAsync.valueOrNull;

    final shiftName = (todayData != null && todayData.shiftName.isNotEmpty)
        ? todayData.shiftName
        : 'Shift Reguler Pagi';

    final shiftHours = (todayData != null &&
            todayData.startTime.isNotEmpty &&
            todayData.endTime.isNotEmpty)
        ? '${todayData.startTime} - ${todayData.endTime}'
        : '08:00 - 17:00';
    final clockInTime = (todayData != null &&
            todayData.clockInTime != null &&
            todayData.clockInTime!.isNotEmpty)
        ? todayData.clockInTime!
        : '--:--';

    final clockOutTime = (todayData != null &&
            todayData.clockOutTime != null &&
            todayData.clockOutTime!.isNotEmpty)
        ? todayData.clockOutTime!
        : '--:--';

    final actionState = ref.watch(attendanceActionProvider);
    final hasClockedIn = todayData != null && todayData.hasClockedIn;
    final hasClockedOut = todayData != null && todayData.hasClockedOut;
    final isCompleted = hasClockedIn && hasClockedOut;
    final isClockInAction = !hasClockedIn;
    final unreadNotificationCount = ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;
    final favoriteMenuIds = ref.watch(favoriteMenuIdsProvider);
    final activeFavoriteMenus = favoriteMenuIds
        .map((id) => kAllFavoriteMenus.where((m) => m.id == id).firstOrNull)
        .whereType<FavoriteMenuDefinition>()
        .toList();

    // Listen for attendance actions feedback (Clock In / Clock Out)
    ref.listen<AttendanceActionState>(attendanceActionProvider, (previous, next) {
      if (next.errorMessage != null && next.errorMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.dangerText,
            duration: const Duration(seconds: 4),
          ),
        );
      } else if (next.successMessage != null && next.successMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.successMessage!),
            backgroundColor: AppColors.successText,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    });

    String todayFormatted;
    try {
      todayFormatted =
          DateFormat('E, dd MMM yyyy', 'id_ID').format(DateTime.now());
    } catch (_) {
      todayFormatted =
          DateFormat('E, dd MMM yyyy', 'en_US').format(DateTime.now());
    }

    const canvasBg = Color(0xFFEEF1F6);
    const brandNavy = Color(0xFF003893);
    const wellBg = Color(0xFFF6F8FB);
    const tabularNums = [FontFeature.tabularFigures()];

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: canvasBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Container(
        color: canvasBg,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: brandNavy,
            backgroundColor: Colors.white,
            onRefresh: () async {
              ref.invalidate(todayAttendanceProvider);
              ref.invalidate(unreadNotificationCountProvider);
              await Future.wait<void>([
                ref
                    .read(todayAttendanceProvider.future)
                    .then((_) {})
                    .catchError((_) {}),
                ref
                    .read(unreadNotificationCountProvider.future)
                    .then((_) {})
                    .catchError((_) {}),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                BentoStaggeredEntrance(
                  delayMs: 0,
                  reduceMotion: reduceMotion,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.space16,
                      12,
                      AppDimensions.space16,
                      12,
                    ),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const HrHubLogo(size: 38, isSquircleCard: true),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  companyName,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF475569),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  userName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Semantics(
                            button: true,
                            label: 'Cari layanan HR',
                            child: Tooltip(
                              message: 'Cari Layanan HR',
                              child: SizedBox(
                                width: AppDimensions.minTouchTarget,
                                height: AppDimensions.minTouchTarget,
                                child: Center(
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0x0E0F172A),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x0A0F172A),
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: BentoTactileScale(
                                      reduceMotion: reduceMotion,
                                      scaleOnPress: 0.93,
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius: BorderRadius.circular(14),
                                        child: InkWell(
                                          key: const Key('home_quick_search_btn'),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            _showSearchDialog(
                                              context,
                                              shiftName: shiftName,
                                              shiftHours: shiftHours,
                                            );
                                          },
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: const Icon(
                                            LucideIcons.search,
                                            color: Color(0xFF0F172A),
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          BentoTactileScale(
                            reduceMotion: reduceMotion,
                            scaleOnPress: 0.93,
                            child: SizedBox(
                              width: AppDimensions.minTouchTarget,
                              height: AppDimensions.minTouchTarget,
                              child: Center(
                                child: IconButton(
                                  key: const Key('home_notification_bell_btn'),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: AppDimensions.minTouchTarget,
                                    minHeight: AppDimensions.minTouchTarget,
                                  ),
                                  icon: Semantics(
                                    label: unreadNotificationCount > 0
                                        ? 'Notifikasi, $unreadNotificationCount belum dibaca'
                                        : 'Notifikasi',
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0x0E0F172A),
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x0A0F172A),
                                            blurRadius: 6,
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
                                              color: Color(0xFF0F172A),
                                              size: 18,
                                            ),
                                            if (unreadNotificationCount > 0)
                                              Positioned(
                                                top: -6,
                                                right: -8,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 4,
                                                    vertical: 1.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFDC2626),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                  constraints:
                                                      const BoxConstraints(
                                                    minWidth: 16,
                                                    minHeight: 16,
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: Text(
                                                    unreadNotificationCount > 99
                                                        ? '99+'
                                                        : '$unreadNotificationCount',
                                                    style: const TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.white,
                                                      fontFeatures: tabularNums,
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
                                  tooltip: unreadNotificationCount > 0
                                      ? 'Notifikasi ($unreadNotificationCount belum dibaca)'
                                      : 'Notifikasi',
                                  onPressed: () async {
                                    HapticFeedback.selectionClick();
                                    await NotificationSheet.show(
                                      context,
                                      onNavigateToTab: onNavigateToTab,
                                    );
                                    ref.invalidate(
                                      unreadNotificationCountProvider,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: brandNavy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              userRole,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          BentoTactileScale(
                            reduceMotion: reduceMotion,
                            scaleOnPress: 0.94,
                            child: Semantics(
                              button: true,
                              label: 'Lihat detail presensi hari ini',
                              child: Material(
                                color: isCompleted
                                    ? const Color(0xFFDBEAFE)
                                    : (hasClockedIn
                                        ? const Color(0xFFDCFCE7)
                                        : const Color(0xFFFEF3C7)),
                                borderRadius: BorderRadius.circular(999),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _showAttendanceDetailSheet(
                                      context,
                                      shiftName,
                                      shiftHours,
                                      clockInTime,
                                      clockOutTime,
                                      todayData,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: isCompleted
                                                ? brandNavy
                                                : (hasClockedIn
                                                    ? const Color(0xFF16A34A)
                                                    : const Color(0xFFD97706)),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          isCompleted
                                              ? 'Selesai'
                                              : (hasClockedIn
                                                  ? 'Aktif Kerja'
                                                  : 'Belum Hadir'),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: isCompleted
                                                ? brandNavy
                                                : (hasClockedIn
                                                    ? const Color(0xFF166534)
                                                    : const Color(0xFF92400E)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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

                BentoStaggeredEntrance(
                  delayMs: 50,
                  reduceMotion: reduceMotion,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(
                      AppDimensions.space16,
                      0,
                      AppDimensions.space16,
                      16,
                    ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0x0E0F172A),
                      width: 1.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A0F172A),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(
                      builder: (context, cardConstraints) {
                        final double hPad;
                        final double vPad;
                        if (cardConstraints.maxWidth < 310) {
                          hPad = 12;
                          vPad = 12;
                        } else if (cardConstraints.maxWidth < 470) {
                          hPad = 16;
                          vPad = 14;
                        } else {
                          hPad = 20;
                          vPad = 16;
                        }

                        final textScale = MediaQuery.textScalerOf(context)
                            .scale(1.0)
                            .clamp(1.0, 2.0);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Zone 1: Flush Interactive Shift Header (zero inner bordered containers)
                            Semantics(
                              button: true,
                              label: 'Lihat rincian shift hari ini',
                              child: InkWell(
                                onTap: () => _showShiftScheduleDialog(
                                  context,
                                  shiftName,
                                  shiftHours,
                                ),
                                hoverColor: const Color(0xFFF8FAFC),
                                splashColor: const Color(0x14003893),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: AppDimensions.minTouchTarget,
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: hPad,
                                      vertical: vPad,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEFF6FF),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            LucideIcons.calendarDays,
                                            size: 18,
                                            color: brandNavy,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Hari Ini · $todayFormatted',
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF0F172A),
                                                  fontFeatures: tabularNums,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Shift: $shiftName [$shiftHours]',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: Color(0xFF475569),
                                                  fontFeatures: tabularNums,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          LucideIcons.chevronRight,
                                          size: 18,
                                          color: Color(0xFF64748B),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: Color(0xFFF2F4F7),
                            ),

                            // Zone 2: Soft Bento Attendance Wells & Primary CTA
                            Padding(
                              padding: EdgeInsets.all(hPad),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  LayoutBuilder(
                                    builder: (context, attendanceConstraints) {
                                      final effectiveWidth =
                                          attendanceConstraints.maxWidth /
                                              textScale;
                                      final stackAttendance =
                                          effectiveWidth < 280;

                                      final clockInColumn = BentoTactileScale(
                                        reduceMotion: reduceMotion,
                                        scaleOnPress: 0.965,
                                        child: Semantics(
                                          button: true,
                                          label:
                                              'Lihat rincian Clock In hari ini',
                                        child: Material(
                                          color: wellBg,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            splashColor: const Color(0x12003893),
                                            highlightColor:
                                                const Color(0x08003893),
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              _showAttendanceDetailSheet(
                                                context,
                                                shiftName,
                                                shiftHours,
                                                clockInTime,
                                                clockOutTime,
                                                todayData,
                                              );
                                            },
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight:
                                                    AppDimensions.minTouchTarget,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      width: 32,
                                                      height: 32,
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFDCFCE7,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: const Icon(
                                                        LucideIcons.logIn,
                                                        size: 16,
                                                        color:
                                                            Color(0xFF15803D),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          const Text(
                                                            'Clock In',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: Color(
                                                                0xFF475569,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 1,
                                                          ),
                                                          Row(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .baseline,
                                                            textBaseline:
                                                                TextBaseline
                                                                    .alphabetic,
                                                            children: [
                                                              Flexible(
                                                                child: Text(
                                                                  clockInTime,
                                                                  maxLines: 1,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis,
                                                                  style:
                                                                      const TextStyle(
                                                                    fontSize:
                                                                        15.5,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    color: Color(
                                                                      0xFF0F172A,
                                                                    ),
                                                                    fontFeatures:
                                                                        tabularNums,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 2,
                                                              ),
                                                              const Text(
                                                                'WIB',
                                                                style:
                                                                    TextStyle(
                                                                  fontSize:
                                                                      10.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: Color(
                                                                    0xFF475569,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            hasClockedIn
                                                                ? (todayData
                                                                            .isLate ==
                                                                        true
                                                                    ? '+${todayData.lateMinutes}m terlambat'
                                                                    : 'Tepat Waktu')
                                                                : 'Belum presensi',
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: hasClockedIn
                                                                  ? (todayData
                                                                              .isLate ==
                                                                          true
                                                                      ? const Color(
                                                                          0xFF92400E,
                                                                        )
                                                                      : const Color(
                                                                          0xFF166534,
                                                                        ))
                                                                  : const Color(
                                                                      0xFF475569,
                                                                    ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        ),
                                      );

                                      final clockOutColumn = BentoTactileScale(
                                        reduceMotion: reduceMotion,
                                        scaleOnPress: 0.965,
                                        child: Semantics(
                                          button: true,
                                          label:
                                              'Lihat rincian Clock Out hari ini',
                                        child: Material(
                                          color: wellBg,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            splashColor: const Color(0x12003893),
                                            highlightColor:
                                                const Color(0x08003893),
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              _showAttendanceDetailSheet(
                                                context,
                                                shiftName,
                                                shiftHours,
                                                clockInTime,
                                                clockOutTime,
                                                todayData,
                                              );
                                            },
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                minHeight:
                                                    AppDimensions.minTouchTarget,
                                              ),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.all(10),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Container(
                                                      width: 32,
                                                      height: 32,
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFDBEAFE,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(10),
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: const Icon(
                                                        LucideIcons.logOut,
                                                        size: 16,
                                                        color: brandNavy,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          const Text(
                                                            'Clock Out',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: Color(
                                                                0xFF475569,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 1,
                                                          ),
                                                          Row(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .baseline,
                                                            textBaseline:
                                                                TextBaseline
                                                                    .alphabetic,
                                                            children: [
                                                              Flexible(
                                                                child: Text(
                                                                  clockOutTime,
                                                                  maxLines: 1,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .ellipsis,
                                                                  style:
                                                                      const TextStyle(
                                                                    fontSize:
                                                                        15.5,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    color: Color(
                                                                      0xFF0F172A,
                                                                    ),
                                                                    fontFeatures:
                                                                        tabularNums,
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                width: 2,
                                                              ),
                                                              const Text(
                                                                'WIB',
                                                                style:
                                                                    TextStyle(
                                                                  fontSize:
                                                                      10.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: Color(
                                                                    0xFF475569,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Text(
                                                            hasClockedOut
                                                                ? 'Selesai Kerja'
                                                                : (hasClockedIn
                                                                    ? 'Sedang Bekerja'
                                                                    : 'Belum jam pulang'),
                                                            maxLines: 2,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color: hasClockedOut
                                                                  ? const Color(
                                                                      0xFF166534,
                                                                    )
                                                                  : (hasClockedIn
                                                                      ? brandNavy
                                                                      : const Color(
                                                                          0xFF475569,
                                                                        )),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        ),
                                      );

                                      if (stackAttendance) {
                                        return Column(
                                          children: [
                                            clockInColumn,
                                            const SizedBox(height: 8),
                                            clockOutColumn,
                                          ],
                                        );
                                      }

                                      return IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(child: clockInColumn),
                                            const SizedBox(width: 8),
                                            Expanded(child: clockOutColumn),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  SizedBox(height: vPad),

                                  // Primary Presensi Action Button (Tactile Soft Bento)
                                  AnimatedSwitcher(
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 200),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: actionState.isLoading
                                        ? ConstrainedBox(
                                            key: const ValueKey('cta_loading'),
                                            constraints: const BoxConstraints(
                                              minHeight:
                                                  AppDimensions.minTouchTarget,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 12,
                                              ),
                                              decoration: BoxDecoration(
                                                color: wellBg,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: const Center(
                                                child: SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.2,
                                                    color: brandNavy,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : (isCompleted
                                            ? ConstrainedBox(
                                                key: const ValueKey(
                                                  'cta_completed',
                                                ),
                                                constraints:
                                                    const BoxConstraints(
                                                  minHeight: AppDimensions
                                                      .minTouchTarget,
                                                ),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 12,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFECFDF5),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        LucideIcons.circleCheck,
                                                        color:
                                                            Color(0xFF166534),
                                                        size: 18,
                                                      ),
                                                      SizedBox(width: 8),
                                                      Flexible(
                                                        child: Text(
                                                          'Presensi Hari Ini Selesai',
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 13,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: Color(
                                                              0xFF166534,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            : BentoTactileScale(
                                                key:
                                                    const ValueKey('cta_ready'),
                                                reduceMotion: reduceMotion,
                                                scaleOnPress: 0.97,
                                                child: ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                    minHeight: AppDimensions
                                                        .minTouchTarget,
                                                    minWidth: double.infinity,
                                                  ),
                                                  child: ElevatedButton.icon(
                                                    onPressed: () async {
                                                      HapticFeedback
                                                          .lightImpact();
                                                      final result =
                                                          await Navigator.of(
                                                        context,
                                                      ).push<bool>(
                                                        MaterialPageRoute(
                                                          builder: (_) =>
                                                              CameraScreen(
                                                            isClockIn:
                                                                isClockInAction,
                                                          ),
                                                        ),
                                                      );
                                                      if (result == true) {
                                                        ref.invalidate(
                                                          todayAttendanceProvider,
                                                        );
                                                      }
                                                    },
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          brandNavy,
                                                      foregroundColor:
                                                          Colors.white,
                                                      elevation: 0,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(14),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 16,
                                                        vertical: 13,
                                                      ),
                                                    ),
                                                    icon: Icon(
                                                      isClockInAction
                                                          ? LucideIcons.logIn
                                                          : LucideIcons.logOut,
                                                      size: 18,
                                                    ),
                                                    label: Text(
                                                      isClockInAction
                                                          ? 'Clock In Sekarang'
                                                          : 'Clock Out Sekarang',
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        letterSpacing: -0.15,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              )),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: Color(0xFFF2F4F7),
                            ),

                            // Zone 3: Footer Quick Utility Actions
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: BentoTactileScale(
                                      reduceMotion: reduceMotion,
                                      scaleOnPress: 0.96,
                                      child: InkWell(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const AttendanceScreen(),
                                            ),
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(10),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight:
                                                AppDimensions.minTouchTarget,
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  LucideIcons.camera,
                                                  size: 15,
                                                  color: brandNavy,
                                                ),
                                                SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    'Kamera & GPS',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: brandNavy,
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
                                  const SizedBox(width: 4),
                                  Container(
                                    height: 18,
                                    width: 1,
                                    color: const Color(0xFFE7ECF3),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: BentoTactileScale(
                                      reduceMotion: reduceMotion,
                                      scaleOnPress: 0.96,
                                      child: InkWell(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _showAttendanceDetailSheet(
                                            context,
                                            shiftName,
                                            shiftHours,
                                            clockInTime,
                                            clockOutTime,
                                            todayData,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(10),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight:
                                                AppDimensions.minTouchTarget,
                                          ),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  LucideIcons.clock,
                                                  size: 15,
                                                  color: Color(0xFF475569),
                                                ),
                                                SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    'Rincian Shift',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Color(0xFF475569),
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
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                ),

                BentoStaggeredEntrance(
                  delayMs: 90,
                  reduceMotion: reduceMotion,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.space16,
                      0,
                      AppDimensions.space16,
                      8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Favorite Menu',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            BentoTactileScale(
                              reduceMotion: reduceMotion,
                              scaleOnPress: 0.93,
                              child: InkWell(
                                key: const Key('favorite_menu_edit_btn'),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _showEditFavoriteDialog(context, ref);
                                },
                                borderRadius: BorderRadius.circular(12),
                                hoverColor: Colors.transparent,
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: AppDimensions.minTouchTarget,
                                    minHeight: AppDimensions.minTouchTarget,
                                  ),
                                  child: Center(
                                    widthFactor: 1.0,
                                    heightFactor: 1.0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0x0A0F172A),
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x0B0F172A),
                                            blurRadius: 8,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            LucideIcons.slidersHorizontal,
                                            size: 13.5,
                                            color: brandNavy,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Edit',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Content-driven responsive menu rows across phone, tablet, and desktop widths
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final int columns;
                            final double horizontalGap;
                            final double verticalGap;
                            final double labelFontSize;

                            if (constraints.maxWidth < 310) {
                              columns = 3;
                              horizontalGap = 8;
                              verticalGap = 10;
                              labelFontSize = 11;
                            } else if (constraints.maxWidth < 470) {
                              columns = 4;
                              horizontalGap = 8;
                              verticalGap = 12;
                              labelFontSize = 11.5;
                            } else if (constraints.maxWidth < 550) {
                              columns = 5;
                              horizontalGap = 10;
                              verticalGap = 12;
                              labelFontSize = 12;
                            } else {
                              columns = 6;
                              horizontalGap = 12;
                              verticalGap = 12;
                              labelFontSize = 12;
                            }

                            final int rowCount =
                                (activeFavoriteMenus.length / columns).ceil();
                            final menuSignature = activeFavoriteMenus
                                .map((m) => m.id)
                                .join(',');

                            return AnimatedSwitcher(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: Column(
                                key: ValueKey<String>(
                                  '${columns}_$menuSignature',
                                ),
                                children: [
                                  for (int r = 0; r < rowCount; r++) ...[
                                    if (r > 0) SizedBox(height: verticalGap),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (int c = 0; c < columns; c++) ...[
                                          if (c > 0)
                                            SizedBox(width: horizontalGap),
                                          Expanded(
                                            child: (r * columns + c) <
                                                    activeFavoriteMenus.length
                                                ? () {
                                                    final itemIndex =
                                                        r * columns + c;
                                                    final menu =
                                                        activeFavoriteMenus[
                                                            itemIndex];
                                                    return BentoStaggeredEntrance(
                                                      delayMs:
                                                          100 + (itemIndex * 24),
                                                      slideY: 8.0,
                                                      beginScale: 0.92,
                                                      reduceMotion: reduceMotion,
                                                      child:
                                                          _IosFavoriteMenuTile(
                                                        menuId: menu.id,
                                                        label: menu.gridLabel,
                                                        accentColor:
                                                            menu.iconColor,
                                                        labelFontSize:
                                                            labelFontSize,
                                                        onTap: () =>
                                                            _handleFavoriteMenuTap(
                                                          context,
                                                          menu.id,
                                                          shiftName: shiftName,
                                                          shiftHours:
                                                              shiftHours,
                                                        ),
                                                      ),
                                                    );
                                                  }()
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                BentoStaggeredEntrance(
                  delayMs: 145,
                  reduceMotion: reduceMotion,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.space16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(
                              child: Text(
                                'Informasi Perusahaan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            BentoTactileScale(
                              reduceMotion: reduceMotion,
                              scaleOnPress: 0.95,
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _showCompanyInfoListDialog(context);
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: AppDimensions.minTouchTarget,
                                    minHeight: AppDimensions.minTouchTarget,
                                  ),
                                  child: const Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 6),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Lihat Semua',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: brandNavy,
                                          ),
                                        ),
                                        SizedBox(width: 2),
                                        Icon(
                                          LucideIcons.chevronRight,
                                          size: 15,
                                          color: brandNavy,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        BentoTactileScale(
                          reduceMotion: reduceMotion,
                          scaleOnPress: 0.98,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0x0E0F172A),
                                width: 1.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x0A0F172A),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Semantics(
                              button: true,
                              label: 'Informasi Perusahaan: $companyName',
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _showCompanyInfoDetailDialog(context);
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                companyName,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF0F172A),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 3),
                                              const Text(
                                                'Pedoman kerja, tata tertib, dan pengumuman resmi',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: Color(0xFF475569),
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEFF6FF),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            LucideIcons.building2,
                                            size: 26,
                                            color: AppColors.actionAccent,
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
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSearchDialog(
    BuildContext context, {
    required String shiftName,
    required String shiftHours,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _QuickHrSearchSheet(
        onSelectMenu: (menuId) {
          Navigator.pop(ctx);
          _handleFavoriteMenuTap(
            context,
            menuId,
            shiftName: shiftName,
            shiftHours: shiftHours,
          );
        },
      ),
    );
  }


  void _showShiftScheduleDialog(
    BuildContext context,
    String shiftName,
    String shiftHours,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.cardBorderRadius,
        ),
        title: Row(
          children: [
            const Icon(LucideIcons.calendarDays, color: AppColors.actionAccent),
            const SizedBox(width: 8),
            const Text(
              'Rincian Shift Kerja',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kode Shift: $shiftName',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              'Jam Operasional: $shiftHours',
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
            const SizedBox(height: 6),
            const Text(
              'Toleransi Keterlambatan: 15 Menit',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jika terjadi ketidaksesuaian jadwal shift, hubungi supervisor atau supervisor HR bagian penjadwalan.',
              style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showAttendanceDetailSheet(
    BuildContext context,
    String shiftName,
    String shiftHours,
    String clockIn,
    String clockOut,
    TodayAttendanceData? todayData,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Detail Presensi Hari Ini',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _detailRow('Jadwal Shift', '$shiftName ($shiftHours)'),
            _detailRow('Jam Masuk (Clock-In)', clockIn),
            _detailRow('Jam Pulang (Clock-Out)', clockOut),
            _detailRow(
              'Status Hadir',
              todayData?.status ?? (clockIn != '--:--' ? 'Hadir' : 'Belum Hadir'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.actionAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(LucideIcons.camera, size: 18),
                label: const Text(
                  'Buka Presensi Kerja (Kamera & GPS)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AttendanceScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _handleFavoriteMenuTap(
    BuildContext context,
    String menuId, {
    required String shiftName,
    required String shiftHours,
  }) {
    switch (menuId) {
      case 'overtime':
        onNavigateToTab(HomeTabIndex.overtime);
        break;
      case 'leave':
        onNavigateToTab(HomeTabIndex.leave);
        break;
      case 'payroll':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const PayrollScreen(),
          ),
        );
        break;
      case 'attendance_camera':
        onNavigateToTab(HomeTabIndex.attendance);
        break;
      case 'on_duty':
        _showOnDutyRequestDialog(context);
        break;
      case 'profile':
        onNavigateToTab(HomeTabIndex.profile);
        break;
      case 'attendance_history':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const HistoryScreen(),
          ),
        );
        break;
      case 'shift_schedule':
        _showShiftScheduleDialog(context, shiftName, shiftHours);
        break;
      case 'company_policy':
        _showCompanyInfoDetailDialog(context);
        break;
    }
  }

  void _showEditFavoriteDialog(BuildContext context, WidgetRef ref) {
    final currentIds = List<String>.from(ref.read(favoriteMenuIdsProvider));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetCtx) => _EditFavoriteMenuSheet(
        initialSelectedIds: currentIds,
        onSave: (updatedIds) async {
          await ref
              .read(favoriteMenuIdsProvider.notifier)
              .updateFavorites(updatedIds);
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Susunan Favorite Menu berhasil disimpan.'),
                backgroundColor: AppColors.actionAccent,
                duration: Duration(seconds: 2),
              ),
            );
          }
        },
      ),
    );
  }

  void _showOnDutyRequestDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.cardBorderRadius,
        ),
        title: const Text(
          'Pengajuan Dinas Luar (On Duty)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: const Text(
          'Dinas luar digunakan saat penugasan kerja di luar area perimeter kantor/pabrik utama. Permintaan Anda akan diteruskan ke atasan langsung.',
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showCompanyInfoListDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.cardBorderRadius,
        ),
        title: const Text(
          'Daftar Informasi Perusahaan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.fileText, color: AppColors.actionAccent),
              title: const Text('Pedoman & Tata Tertib Kerja Karyawan', style: TextStyle(fontSize: 13)),
              subtitle: const Text('Versi 2026 / HR Corporate', style: TextStyle(fontSize: 11)),
              onTap: () {
                Navigator.pop(ctx);
                _showCompanyInfoDetailDialog(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showCompanyInfoDetailDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.cardBorderRadius,
        ),
        title: const Row(
          children: [
            Icon(LucideIcons.bookOpen, color: AppColors.actionAccent, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pedoman & Tata Tertib Kerja',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan Regulasi Kerja:',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              SizedBox(height: 6),
              Text(
                '1. Seluruh karyawan wajib melakukan pencatatan presensi masuk dan pulang sesuai shift kerja yang ditetapkan.\n'
                '2. Keterlambatan melebihi toleransi wajib menyertakan konfirmasi supervisor.\n'
                '3. Penggunaan APD (Alat Pelindung Diri) wajib dipatuhi di area operasional pabrik dan gudang.\n'
                '4. Pengajuan izin dan cuti dilakukan selambat-lambatnya 3 hari kerja sebelum tanggal pelaksanaan.',
                style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkPrimary),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }
}

class _IosFavoriteMenuTile extends StatefulWidget {
  final String menuId;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;
  final double labelFontSize;

  const _IosFavoriteMenuTile({
    required this.menuId,
    required this.label,
    required this.accentColor,
    required this.onTap,
    this.labelFontSize = 11.5,
  });

  @override
  State<_IosFavoriteMenuTile> createState() => _IosFavoriteMenuTileState();
}

class _IosFavoriteMenuTileState extends State<_IosFavoriteMenuTile> {
  bool _isPressed = false;
  bool _isHovered = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() {
      _isPressed = value;
    });
  }

  void _setHovered(bool value) {
    if (_isHovered == value) return;
    setState(() {
      _isHovered = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 140);
    final isActive = _isPressed || _isHovered;

    return Semantics(
      button: true,
      label: widget.label.replaceAll('\n', ' '),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          onHover: _setHovered,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          borderRadius: BorderRadius.circular(14),
          hoverColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: 78,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  AnimatedSlide(
                    offset: _isHovered && !_isPressed && !reduceMotion
                        ? const Offset(0, -0.04)
                        : Offset.zero,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: AnimatedScale(
                      scale: _isPressed
                          ? 0.94
                          : (_isHovered && !reduceMotion ? 1.03 : 1.0),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: IosGlassMenuIcon(
                        menuId: widget.menuId,
                        size: 52,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      fontSize: widget.labelFontSize,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive
                          ? widget.accentColor
                          : const Color(0xFF1E293B),
                      height: 1.24,
                      letterSpacing: -0.15,
                    ),
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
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
}

class _EditFavoriteMenuSheet extends StatefulWidget {
  final List<String> initialSelectedIds;
  final ValueChanged<List<String>> onSave;

  const _EditFavoriteMenuSheet({
    required this.initialSelectedIds,
    required this.onSave,
  });

  @override
  State<_EditFavoriteMenuSheet> createState() => _EditFavoriteMenuSheetState();
}

class _EditFavoriteMenuSheetState extends State<_EditFavoriteMenuSheet> {
  late List<String> _selectedIds;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedIds = List<String>.from(widget.initialSelectedIds);
  }

  void _toggleMenu(String id) {
    setState(() {
      _validationError = null;
      if (_selectedIds.contains(id)) {
        if (_selectedIds.length <= 1) {
          _validationError = 'Minimal 1 menu favorit harus tetap aktif.';
          return;
        }
        _selectedIds.remove(id);
      } else {
        if (_selectedIds.length >= 8) {
          _validationError = 'Maksimal 8 menu favorit dapat ditampilkan.';
          return;
        }
        _selectedIds.add(id);
      }
    });
  }

  void _moveItem(int currentIndex, int delta) {
    final targetIndex = currentIndex + delta;
    if (targetIndex < 0 || targetIndex >= _selectedIds.length) return;
    setState(() {
      _validationError = null;
      final item = _selectedIds.removeAt(currentIndex);
      _selectedIds.insert(targetIndex, item);
    });
  }

  void _resetDefault() {
    setState(() {
      _validationError = null;
      _selectedIds = List<String>.from(kDefaultFavoriteMenuIds);
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeMenus = _selectedIds
        .map((id) => kAllFavoriteMenus.where((m) => m.id == id).firstOrNull)
        .whereType<FavoriteMenuDefinition>()
        .toList();
    final inactiveMenus = kAllFavoriteMenus
        .where((m) => !_selectedIds.contains(m.id))
        .toList();
    final orderedMenus = [...activeMenus, ...inactiveMenus];

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atur Favorite Menu',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih dan urutkan pintasan layanan di beranda Anda',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _resetDefault,
                    icon: const Icon(LucideIcons.rotateCcw, size: 15),
                    label: const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                  ),
                ],
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.info,
                        size: 16,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _validationError!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: orderedMenus.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final menu = orderedMenus[index];
                    final selectedIndex = _selectedIds.indexOf(menu.id);
                    final isSelected = selectedIndex != -1;

                    return Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFEFF6FF)
                            : const Color(0xFFF6F8FA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _toggleMenu(menu.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              IosGlassMenuIcon(
                                menuId: menu.id,
                                size: 42,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      menu.title,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      menu.subtitle,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected) ...[
                                IconButton(
                                  tooltip: 'Geser ke atas',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    LucideIcons.chevronUp,
                                    size: 18,
                                    color: selectedIndex > 0
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                  onPressed: selectedIndex > 0
                                      ? () => _moveItem(selectedIndex, -1)
                                      : null,
                                ),
                                IconButton(
                                  tooltip: 'Geser ke bawah',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    LucideIcons.chevronDown,
                                    size: 18,
                                    color: selectedIndex <
                                            _selectedIds.length - 1
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                  onPressed: selectedIndex <
                                          _selectedIds.length - 1
                                      ? () => _moveItem(selectedIndex, 1)
                                      : null,
                                ),
                              ],
                              Checkbox(
                                value: isSelected,
                                activeColor: const Color(0xFF2563EB),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                onChanged: (_) => _toggleMenu(menu.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onSave(_selectedIds);
                      },
                      child: Text(
                        'Simpan (${_selectedIds.length} Menu)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
}

class _QuickHrSearchSheet extends StatefulWidget {
  final ValueChanged<String> onSelectMenu;

  const _QuickHrSearchSheet({
    required this.onSelectMenu,
  });

  @override
  State<_QuickHrSearchSheet> createState() => _QuickHrSearchSheetState();
}

class _QuickHrSearchSheetState extends State<_QuickHrSearchSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final normalized = _query.trim().toLowerCase();
    final matches = kAllFavoriteMenus.where((menu) {
      if (normalized.isEmpty) return true;
      return menu.title.toLowerCase().contains(normalized) ||
          menu.subtitle.toLowerCase().contains(normalized);
    }).toList();

    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight + bottomInset),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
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
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Cari Layanan HR',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup pencarian',
                    constraints: const BoxConstraints(
                      minWidth: AppDimensions.minTouchTarget,
                      minHeight: AppDimensions.minTouchTarget,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      LucideIcons.x,
                      size: 18,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Ketik layanan (cuti, lembur, slip gaji, shift)...',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  filled: true,
                  fillColor: const Color(0xFFF2F4F7),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: matches.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Layanan yang dicari tidak ditemukan',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: matches.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final menu = matches[index];
                          return Semantics(
                            button: true,
                            label: menu.title,
                            child: Material(
                              color: const Color(0xFFF6F8FA),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => widget.onSelectMenu(menu.id),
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
                                      children: [
                                        IosGlassMenuIcon(
                                          menuId: menu.id,
                                          size: 38,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                menu.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF0F172A),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                menu.subtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: Color(0xFF475569),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          LucideIcons.chevronRight,
                                          size: 16,
                                          color: Color(0xFF475569),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
