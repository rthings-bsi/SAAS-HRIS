import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../data/attendance_models.dart';
import '../provider/attendance_provider.dart';
import 'admin_attendance_recap_view.dart';
import 'camera_screen.dart';
import 'history_screen.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  Timer? _timer;
  late DateTime _currentTime;
  int _activeSubTab = 0;

  static const Color _kCanvasBg = Color(0xFFEEF1F6);
  static const Color _kCardBg = Color(0xFFFFFFFF);
  static const Color _kWellBg = Color(0xFFF6F8FB);
  static const Color _kTrackBg = Color(0xFFE6EBF2);
  static const Color _kBrandNavy = Color(0xFF003893);
  static const Color _kInkPrimary = Color(0xFF0F172A);
  static const Color _kInkSecondary = Color(0xFF475569);
  static const Color _kInkMuted = Color(0xFF64748B);

  static const List<FontFeature> _tabularNums = [
    ui.FontFeature.tabularFigures(),
  ];

  static const BoxDecoration _kBentoCardDecoration = BoxDecoration(
    color: _kCardBg,
    borderRadius: BorderRadius.all(Radius.circular(20)),
    border: Border.fromBorderSide(
      BorderSide(color: Color(0x0E0F172A), width: 1.0),
    ),
    boxShadow: [
      BoxShadow(
        color: Color(0x0A0F172A),
        blurRadius: 6,
        offset: Offset(0, 2),
      ),
    ],
  );

  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();

    // Avoid starting a periodic timer inside widget tests so pumpAndSettle finishes.
    if (!isTestEnvironment) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {
            _currentTime = DateTime.now();
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final canViewRecap = auth.canApproveRequests;
    final hasEmployeeProfile = auth.user == null || auth.hasEmployeeProfile;

    if (auth.user != null && !hasEmployeeProfile) {
      if (canViewRecap) {
        return const AdminAttendanceRecapView();
      }
      return Scaffold(
        backgroundColor: _kCanvasBg,
        appBar: buildBrandAppBar(title: 'Presensi Kerja'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.space24),
            child: AppEmptyState(
              icon: LucideIcons.shieldAlert,
              title: 'Presensi Khusus Karyawan',
              description:
                  'Akun Anda (${auth.roleLabel}) terdaftar sebagai pengelola tanpa profil karyawan operasional. Aplikasi mobile diperuntukkan bagi karyawan untuk melakukan pencatatan kehadiran. Silakan gunakan Web Admin untuk memonitor presensi tim atau ganti ke akun karyawan.',
              actionText: 'Keluar & Ganti Akun',
              onAction: () => ref.read(authStateProvider.notifier).logout(),
            ),
          ),
        ),
      );
    }

    final showModeSwitcher = canViewRecap && hasEmployeeProfile;
    final isStaffRecap = showModeSwitcher && _activeSubTab == 1;

    final todayAsync = ref.watch(todayAttendanceProvider);
    final historyAsync = ref.watch(attendanceHistoryProvider);
    final actionState = ref.watch(attendanceActionProvider);

    String todayFormatted;
    String monthYearLabel;
    try {
      todayFormatted =
          DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_currentTime);
      monthYearLabel = DateFormat('MMMM yyyy', 'id_ID').format(_currentTime);
    } catch (_) {
      todayFormatted = DateFormat('yyyy-MM-dd').format(_currentTime);
      monthYearLabel = DateFormat('yyyy-MM').format(_currentTime);
    }

    final clockString = DateFormat('HH:mm:ss').format(_currentTime);

    ref.listen<AttendanceActionState>(attendanceActionProvider, (previous, next) {
      if (next.errorMessage != null && next.errorMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.statusDanger,
            duration: const Duration(seconds: 4),
          ),
        );
      } else if (next.successMessage != null &&
          next.successMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.successMessage!),
            backgroundColor: AppColors.statusSuccess,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    });

    final userName = auth.user?['name'] as String? ?? 'Karyawan';
    final userRole = auth.roleLabel;
    final locationLabel =
        auth.branchName != null && auth.branchName!.isNotEmpty
            ? auth.branchName!
            : 'Lokasi Kantor Terdaftar';
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final canPop = Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _kCanvasBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _kCanvasBg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Airy Soft Bento Header
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
                    child: Row(
                      children: [
                        if (canPop) ...[
                          _TactileIconCardButton(
                            icon: LucideIcons.chevronLeft,
                            tooltip: 'Kembali',
                            reduceMotion: reduceMotion,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(width: 10),
                        ] else ...[
                          const HrHubLogo(size: 36, isSquircleCard: true),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$userName · $userRole',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: _kInkSecondary,
                                ),
                              ),
                              const SizedBox(height: 1),
                              const Text(
                                'Absensi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _kInkPrimary,
                                  letterSpacing: -0.35,
                                  height: 1.15,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isStaffRecap)
                          _TactileIconCardButton(
                            icon: LucideIcons.history,
                            tooltip: 'Riwayat Kehadiran',
                            reduceMotion: reduceMotion,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const HistoryScreen(),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              if (showModeSwitcher)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                      child: _buildModeSwitcher(reduceMotion),
                    ),
                  ),
                ),

              Expanded(
                child: isStaffRecap
                    ? const AdminAttendanceRecapBody()
                    : ResponsivePageBody(
                        builder: (context, viewportConstraints, hPad) {
                          final double vPad = viewportConstraints.maxWidth < 310
                              ? 12
                              : (viewportConstraints.maxWidth < 470 ? 14 : 16);

                          return RefreshIndicator(
                            color: _kBrandNavy,
                            backgroundColor: _kCardBg,
                            onRefresh: () async {
                              ref.invalidate(todayAttendanceProvider);
                              ref.invalidate(attendanceHistoryProvider);
                            },
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(
                                hPad,
                                4,
                                hPad,
                                AppDimensions.space24,
                              ),
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    todayAsync.when(
                                      loading: () => const Column(
                                        children: [
                                          AppSkeleton(
                                            height: 240,
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(20),
                                            ),
                                          ),
                                          SizedBox(height: 12),
                                          AppSkeleton(
                                            height: 132,
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(20),
                                            ),
                                          ),
                                        ],
                                      ),
                                      error: (error, _) => AppErrorState(
                                        isCard: true,
                                        title: 'Gagal Memuat Status Presensi',
                                        message: formatApiError(error),
                                        retryText: 'Coba Lagi',
                                        onRetry: () => ref.invalidate(
                                          todayAttendanceProvider,
                                        ),
                                      ),
                                      data: (data) =>
                                          _buildTodayAttendanceBento(
                                        context: context,
                                        data: data,
                                        actionState: actionState,
                                        todayFormatted: todayFormatted,
                                        clockString: clockString,
                                        locationLabel: locationLabel,
                                        hPad: hPad,
                                        vPad: vPad,
                                        textScale: textScale,
                                        reduceMotion: reduceMotion,
                                      ),
                                    ),

                                    const SizedBox(height: 12),

                                    historyAsync.maybeWhen(
                                      data: (history) => _buildSummaryBentoRow(
                                        history: history,
                                        monthYearLabel: monthYearLabel,
                                        textScale: textScale,
                                      ),
                                      orElse: () => const SizedBox.shrink(),
                                    ),

                                    const SizedBox(height: 14),

                                    _buildHistoryHeader(context),
                                    const SizedBox(height: 8),

                                    historyAsync.when(
                                      loading: () => Column(
                                        children: List.generate(
                                          3,
                                          (_) => const Padding(
                                            padding: EdgeInsets.only(bottom: 8),
                                            child: AppSkeleton(
                                              height: 68,
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(18),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      error: (error, _) => AppErrorState(
                                        isCard: true,
                                        title: 'Gagal Memuat Riwayat',
                                        message:
                                            'Gagal memuat riwayat kehadiran.',
                                        retryText: 'Coba Lagi',
                                        onRetry: () => ref.invalidate(
                                          attendanceHistoryProvider,
                                        ),
                                      ),
                                      data: (history) =>
                                          _buildRecentHistoryBentoCard(
                                        history: history,
                                        hPad: hPad,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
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

  Widget _buildModeSwitcher(bool reduceMotion) {
    final dur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _kTrackBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: dur,
            curve: Curves.easeOutCubic,
            alignment:
                _activeSubTab == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1.0,
              child: Container(
                decoration: BoxDecoration(
                  color: _kCardBg,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const Key('attendance_tab_personal'),
                  onTap: () {
                    if (_activeSubTab != 0) {
                      HapticFeedback.selectionClick();
                      setState(() => _activeSubTab = 0);
                    }
                  },
                  borderRadius: BorderRadius.circular(11),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: dur,
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: _activeSubTab == 0
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color:
                            _activeSubTab == 0 ? _kBrandNavy : _kInkMuted,
                      ),
                      child: const Text(
                        'Absensi Saya',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  key: const Key('attendance_tab_recap'),
                  onTap: () {
                    if (_activeSubTab != 1) {
                      HapticFeedback.selectionClick();
                      setState(() => _activeSubTab = 1);
                    }
                  },
                  borderRadius: BorderRadius.circular(11),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: dur,
                      curve: Curves.easeOutCubic,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: _activeSubTab == 1
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color:
                            _activeSubTab == 1 ? _kBrandNavy : _kInkMuted,
                      ),
                      child: const Text(
                        'Rekap Staf',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTodayAttendanceBento({
    required BuildContext context,
    required TodayAttendanceData data,
    required AttendanceActionState actionState,
    required String todayFormatted,
    required String clockString,
    required String locationLabel,
    required double hPad,
    required double vPad,
    required double textScale,
    required bool reduceMotion,
  }) {
    final badge = data.badgeStatus;
    final hasClockedIn = data.hasClockedIn;
    final hasClockedOut = data.hasClockedOut;
    final isCompleted = hasClockedIn && hasClockedOut;
    final isClockInAction = !hasClockedIn;

    final buttonText = isCompleted
        ? 'Presensi Selesai'
        : (isClockInAction ? 'Clock In Sekarang' : 'Clock Out Sekarang');

    final buttonIcon = isCompleted
        ? LucideIcons.circleCheck
        : (isClockInAction ? LucideIcons.camera : LucideIcons.logOut);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A. Tactile Clock & Action Bento Card (statusCard - zero inner borders)
        Container(
          padding: EdgeInsets.all(hPad > 14 ? 14 : hPad),
          decoration: _kBentoCardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, headerConstraints) {
                  final effectiveHeaderWidth =
                      headerConstraints.maxWidth / textScale;
                  final compactHeader = effectiveHeaderWidth < 260;

                  final leftIdentity = Row(
                    mainAxisSize:
                        compactHeader ? MainAxisSize.max : MainAxisSize.min,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: badge.backgroundColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          hasClockedOut
                              ? LucideIcons.badgeCheck
                              : (hasClockedIn
                                  ? LucideIcons.checkCheck
                                  : LucideIcons.timer),
                          size: 16,
                          color: badge.textColor,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Flexible(
                        child: Text(
                          'Status Kehadiran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _kInkSecondary,
                          ),
                        ),
                      ),
                    ],
                  );

                  final badgePill = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badge.backgroundColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badge.textColor,
                      ),
                    ),
                  );

                  if (compactHeader) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        leftIdentity,
                        const SizedBox(height: 8),
                        badgePill,
                      ],
                    );
                  }

                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: leftIdentity),
                      const SizedBox(width: 8),
                      Flexible(child: badgePill),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // Live Clock Display (Centered Apple Health / Tactile Style)
              Center(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            clockString,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: _kInkPrimary,
                              letterSpacing: -0.9,
                              height: 1.0,
                              fontFeatures: _tabularNums,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'WIB',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _kInkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      todayFormatted,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: _kInkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Dual Soft Bento Time Wells (zero borders)
              LayoutBuilder(
                builder: (context, timeConstraints) {
                  final effectiveWidth = timeConstraints.maxWidth / textScale;
                  final stackTimes = effectiveWidth < 270;

                  final clockInMetric = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _kWellBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: _AttendanceTimeReadout(
                      icon: LucideIcons.logIn,
                      iconBg: const Color(0xFFDCFCE7),
                      iconColor: const Color(0xFF15803D),
                      label: 'Masuk (Clock In)',
                      value: data.clockInTime ?? '--:--',
                      valueColor: hasClockedIn ? _kInkPrimary : _kInkMuted,
                    ),
                  );

                  final clockOutMetric = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _kWellBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: _AttendanceTimeReadout(
                      icon: LucideIcons.logOut,
                      iconBg: const Color(0xFFDBEAFE),
                      iconColor: _kBrandNavy,
                      label: 'Pulang (Clock Out)',
                      value: data.clockOutTime ?? '--:--',
                      valueColor: hasClockedOut ? _kBrandNavy : _kInkMuted,
                    ),
                  );

                  if (stackTimes) {
                    return Column(
                      children: [
                        clockInMetric,
                        const SizedBox(height: 8),
                        clockOutMetric,
                      ],
                    );
                  }

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: clockInMetric),
                        const SizedBox(width: 8),
                        Expanded(child: clockOutMetric),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Large Tactile Thumb CTA
              _BentoPrimaryActionButton(
                text: buttonText,
                icon: buttonIcon,
                isLoading: actionState.isLoading,
                isCompleted: isCompleted,
                isClockOut: !isClockInAction && !isCompleted,
                reduceMotion: reduceMotion,
                onPressed: isCompleted
                    ? null
                    : () async {
                        final result = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) =>
                                CameraScreen(isClockIn: isClockInAction),
                          ),
                        );
                        if (result == true) {
                          ref.invalidate(todayAttendanceProvider);
                          ref.invalidate(attendanceHistoryProvider);
                        }
                      },
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // B. Shift Aktif Soft Bento Card (shiftCard - zero inner borders)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: hPad > 14 ? 14 : hPad,
            vertical: 12,
          ),
          decoration: _kBentoCardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.clock,
                      size: 16,
                      color: _kBrandNavy,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      data.shiftName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _kInkPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Shift Aktif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _kBrandNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _kWellBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: LayoutBuilder(
                  builder: (context, metricConstraints) {
                    final effectiveWidth =
                        metricConstraints.maxWidth / textScale;

                    if (effectiveWidth < 275) {
                      return Column(
                        children: [
                          _ShiftDetailRow(
                            icon: LucideIcons.logIn,
                            label: 'Jam Masuk',
                            value: data.startTime,
                          ),
                          const SizedBox(height: 8),
                          _ShiftDetailRow(
                            icon: LucideIcons.logOut,
                            label: 'Jam Pulang',
                            value: data.endTime,
                          ),
                          const SizedBox(height: 8),
                          _ShiftDetailRow(
                            icon: LucideIcons.hourglass,
                            label: 'Toleransi',
                            value: '${data.lateToleranceMinutes} Menit',
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(
                          child: _ShiftDetailItem(
                            icon: LucideIcons.logIn,
                            label: 'Jam Masuk',
                            value: data.startTime,
                          ),
                        ),
                        Expanded(
                          child: _ShiftDetailItem(
                            icon: LucideIcons.logOut,
                            label: 'Jam Pulang',
                            value: data.endTime,
                          ),
                        ),
                        Expanded(
                          child: _ShiftDetailItem(
                            icon: LucideIcons.hourglass,
                            label: 'Toleransi',
                            value: '${data.lateToleranceMinutes} Menit',
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.mapPin,
                        size: 13.5,
                        color: _kInkMuted,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _kInkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.locateFixed,
                          size: 12,
                          color: Color(0xFF047857),
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Verifikasi GPS aktif',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryBentoRow({
    required List<AttendanceRecord> history,
    required String monthYearLabel,
    required double textScale,
  }) {
    int onTimeCount = 0;
    int lateCount = 0;
    int leaveCount = 0;

    for (final item in history) {
      if (item.badgeStatus == AttendanceBadgeStatus.tepatWaktu ||
          item.status == 'on_time') {
        onTimeCount++;
      } else if (item.badgeStatus == AttendanceBadgeStatus.terlambat ||
          item.status == 'late') {
        lateCount++;
      } else if (item.status == 'leave' || item.status == 'permit') {
        leaveCount++;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text(
                'Ringkasan Presensi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _kInkPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              monthYearLabel,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: _kInkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, summaryConstraints) {
            final effectiveWidth = summaryConstraints.maxWidth / textScale;
            if (effectiveWidth < 295) {
              return Container(
                decoration: _kBentoCardDecoration,
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    _SummaryMetricRow(
                      icon: LucideIcons.circleCheck,
                      label: 'Tepat Waktu',
                      value: '$onTimeCount',
                      color: const Color(0xFF047857),
                      bgColor: const Color(0xFFECFDF5),
                    ),
                    const SizedBox(height: 6),
                    _SummaryMetricRow(
                      icon: LucideIcons.clockAlert,
                      label: 'Terlambat',
                      value: '$lateCount',
                      color: const Color(0xFFB45309),
                      bgColor: const Color(0xFFFEF3C7),
                    ),
                    const SizedBox(height: 6),
                    _SummaryMetricRow(
                      icon: LucideIcons.calendarCheck,
                      label: 'Izin / Cuti',
                      value: '$leaveCount',
                      color: _kBrandNavy,
                      bgColor: const Color(0xFFEFF6FF),
                    ),
                  ],
                ),
              );
            }

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _BentoSummaryTile(
                      icon: LucideIcons.circleCheck,
                      label: 'Tepat Waktu',
                      value: '$onTimeCount',
                      accentColor: const Color(0xFF047857),
                      iconBg: const Color(0xFFECFDF5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BentoSummaryTile(
                      icon: LucideIcons.clockAlert,
                      label: 'Terlambat',
                      value: '$lateCount',
                      accentColor: const Color(0xFFB45309),
                      iconBg: const Color(0xFFFEF3C7),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BentoSummaryTile(
                      icon: LucideIcons.calendarCheck,
                      label: 'Izin / Cuti',
                      value: '$leaveCount',
                      accentColor: _kBrandNavy,
                      iconBg: const Color(0xFFEFF6FF),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHistoryHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Flexible(
          child: Text(
            'Riwayat Presensi Bulan Ini',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _kInkPrimary,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppDimensions.minTouchTarget,
            minHeight: AppDimensions.minTouchTarget,
          ),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
            borderRadius: BorderRadius.circular(10),
            child: const Center(
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppDimensions.space8,
                  vertical: AppDimensions.space4,
                ),
                child: Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _kBrandNavy,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentHistoryBentoCard({
    required List<AttendanceRecord> history,
    required double hPad,
  }) {
    if (history.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: _kBentoCardDecoration,
        child: const AppEmptyState(
          icon: LucideIcons.history,
          title: 'Belum Ada Riwayat',
          description: 'Belum ada riwayat kehadiran tercatat.',
        ),
      );
    }

    final recentHistory = history.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _kBentoCardDecoration,
      child: Column(
        children: [
          for (int index = 0; index < recentHistory.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            () {
              final item = recentHistory[index];
              final badge = item.badgeStatus;
              final inTime = item.clockIn ?? '--:--';
              final outTime = item.clockOut ?? '--:--';

              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad > 14 ? 12 : 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _kWellBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _kInkPrimary,
                              fontFeatures: _tabularNums,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 10,
                            runSpacing: 2,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(
                                      text: 'Masuk: ',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: _kInkMuted,
                                      ),
                                    ),
                                    TextSpan(
                                      text: inTime,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _kInkPrimary,
                                        fontFeatures: _tabularNums,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(
                                      text: 'Pulang: ',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: _kInkMuted,
                                      ),
                                    ),
                                    TextSpan(
                                      text: outTime,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _kInkPrimary,
                                        fontFeatures: _tabularNums,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: badge.backgroundColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: badge.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }(),
          ],
        ],
      ),
    );
  }
}

class _TactileIconCardButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _TactileIconCardButton({
    required this.icon,
    required this.tooltip,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_TactileIconCardButton> createState() => _TactileIconCardButtonState();
}

class _TactileIconCardButtonState extends State<_TactileIconCardButton> {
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
      message: widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: SizedBox(
          width: AppDimensions.minTouchTarget,
          height: AppDimensions.minTouchTarget,
          child: Center(
            child: AnimatedScale(
              scale: _isPressed && !widget.reduceMotion ? 0.94 : 1.0,
              duration: dur,
              curve: Curves.easeOutCubic,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0x0E0F172A)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  widget.icon,
                  size: 18,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BentoPrimaryActionButton extends StatefulWidget {
  final String text;
  final IconData icon;
  final bool isLoading;
  final bool isCompleted;
  final bool isClockOut;
  final bool reduceMotion;
  final VoidCallback? onPressed;

  const _BentoPrimaryActionButton({
    required this.text,
    required this.icon,
    required this.isLoading,
    required this.isCompleted,
    required this.isClockOut,
    required this.reduceMotion,
    required this.onPressed,
  });

  @override
  State<_BentoPrimaryActionButton> createState() =>
      _BentoPrimaryActionButtonState();
}

class _BentoPrimaryActionButtonState extends State<_BentoPrimaryActionButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled =
        widget.onPressed == null || widget.isLoading || widget.isCompleted;
    final dur = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 120);

    final List<Color> gradientColors;
    final Color foreground;
    final List<BoxShadow>? shadows;

    if (widget.isCompleted) {
      gradientColors = const [Color(0xFFECFDF5), Color(0xFFECFDF5)];
      foreground = const Color(0xFF166534);
      shadows = null;
    } else if (isDisabled) {
      gradientColors = const [Color(0xFFE2E8F0), Color(0xFFE2E8F0)];
      foreground = const Color(0xFF64748B);
      shadows = null;
    } else if (widget.isClockOut) {
      gradientColors = const [Color(0xFF0F172A), Color(0xFF334155)];
      foreground = Colors.white;
      shadows = const [
        BoxShadow(
          color: Color(0x280F172A),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ];
    } else {
      gradientColors = const [Color(0xFF003893), Color(0xFF1D4ED8)];
      foreground = Colors.white;
      shadows = const [
        BoxShadow(
          color: Color(0x36003893),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ];
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: AppDimensions.minTouchTarget,
      ),
      child: AnimatedScale(
        scale: _isPressed && !isDisabled && !widget.reduceMotion ? 0.97 : 1.0,
        duration: dur,
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: shadows,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isDisabled
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      widget.onPressed?.call();
                    },
              onTapDown: isDisabled ? null : (_) => _setPressed(true),
              onTapUp: isDisabled ? null : (_) => _setPressed(false),
              onTapCancel: isDisabled ? null : () => _setPressed(false),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: widget.isLoading
                    ? Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              foreground,
                            ),
                          ),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(widget.icon, size: 18, color: foreground),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: foreground,
                                letterSpacing: -0.1,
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
    );
  }
}

class _AttendanceTimeReadout extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;

  const _AttendanceTimeReadout({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BentoSummaryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color iconBg;

  const _BentoSummaryTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(18)),
        border: Border.fromBorderSide(
          BorderSide(color: Color(0x0E0F172A), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 14.5, color: accentColor),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: accentColor,
              height: 1.05,
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _SummaryMetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [ui.FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShiftDetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ShiftDetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: const Color(0xFF64748B)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
            fontFeatures: [ui.FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ShiftDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ShiftDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF64748B)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
            fontFeatures: [ui.FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
