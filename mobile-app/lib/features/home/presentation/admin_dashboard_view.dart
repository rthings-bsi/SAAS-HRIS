import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_provider.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/bento_motion.dart';
import '../../../core/widgets/hr_hub_logo.dart';
import '../../auth/provider/auth_provider.dart';
import '../../notification/presentation/notification_sheet.dart';
import '../../notification/provider/notification_provider.dart';
import 'home_screen.dart';

class AdminEmployeeSummary {
  final int id;
  final String name;
  final String nik;
  final String department;
  final String position;
  final bool isActive;
  final double basicSalary;
  final double allowanceFixed;

  const AdminEmployeeSummary({
    required this.id,
    required this.name,
    required this.nik,
    required this.department,
    required this.position,
    required this.isActive,
    required this.basicSalary,
    required this.allowanceFixed,
  });

  factory AdminEmployeeSummary.fromMap(Map<String, dynamic> map) {
    final user = map['user'] is Map ? map['user'] as Map : const {};
    final dept = map['department'] is Map ? map['department'] as Map : const {};
    final pos = (map['job_position'] ?? map['jobPosition']) is Map
        ? (map['job_position'] ?? map['jobPosition']) as Map
        : const {};

    double parseMoney(dynamic v) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    return AdminEmployeeSummary(
      id: (map['id_employees'] ?? map['id'] ?? 0) is int
          ? (map['id_employees'] ?? map['id'] ?? 0) as int
          : int.tryParse('${map['id_employees'] ?? map['id'] ?? 0}') ?? 0,
      name: (user['name'] ?? map['full_name'] ?? map['name'] ?? 'Karyawan')
          .toString(),
      nik: (map['nik'] ?? '-').toString(),
      department: (dept['name'] ?? map['department_name'] ?? 'Operasional')
          .toString(),
      position: (pos['name'] ?? map['job_position_name'] ?? 'Staf').toString(),
      isActive: user['is_active'] != false,
      basicSalary: parseMoney(map['basic_salary']),
      allowanceFixed: parseMoney(map['allowance_fixed']),
    );
  }
}

class AdminAttendanceEntry {
  final String employeeName;
  final String department;
  final String clockIn;
  final String clockOut;
  final bool isLate;
  final int lateMinutes;

  const AdminAttendanceEntry({
    required this.employeeName,
    required this.department,
    required this.clockIn,
    required this.clockOut,
    required this.isLate,
    required this.lateMinutes,
  });

  factory AdminAttendanceEntry.fromMap(Map<String, dynamic> map) {
    final emp = map['employee'] is Map ? map['employee'] as Map : const {};
    final user = emp['user'] is Map ? emp['user'] as Map : const {};
    final dept = emp['department'] is Map ? emp['department'] as Map : const {};
    final status = (map['status'] ?? '').toString().toLowerCase();
    final lateMin = (map['late_duration_minutes'] ?? map['late_minutes'] ?? 0)
            is int
        ? (map['late_duration_minutes'] ?? map['late_minutes'] ?? 0) as int
        : int.tryParse(
                '${map['late_duration_minutes'] ?? map['late_minutes'] ?? 0}',
              ) ??
            0;

    return AdminAttendanceEntry(
      employeeName: (map['employee_name'] ??
              user['name'] ??
              emp['full_name'] ??
              'Karyawan')
          .toString(),
      department: (map['department_name'] ?? dept['name'] ?? 'Operasional')
          .toString(),
      clockIn: (map['clock_in_time'] ?? map['clock_in'] ?? '--:--').toString(),
      clockOut:
          (map['clock_out_time'] ?? map['clock_out'] ?? '--:--').toString(),
      isLate: status == 'late' || lateMin > 0,
      lateMinutes: lateMin,
    );
  }
}

class AdminDashboardSummary {
  final List<AdminEmployeeSummary> employees;
  final int totalPresent;
  final int totalLate;
  final int pendingLeavesCount;
  final int pendingOvertimeCount;
  final List<AdminAttendanceEntry> todayAttendances;

  const AdminDashboardSummary({
    required this.employees,
    required this.totalPresent,
    required this.totalLate,
    required this.pendingLeavesCount,
    required this.pendingOvertimeCount,
    required this.todayAttendances,
  });

  int get totalEmployees => employees.length;
  int get activeEmployees => employees.where((e) => e.isActive).length;
}

List<dynamic> _extractDataList(dynamic response) {
  if (response is List) return response;
  if (response is Map) {
    final data = response['data'];
    if (data is List) return data;
    if (data is Map && data['data'] is List) {
      return data['data'] as List<dynamic>;
    }
  }
  return const [];
}

final adminDashboardSummaryProvider =
    FutureProvider.autoDispose<AdminDashboardSummary>((ref) async {
  final client = ref.watch(apiClientProvider);
  final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());

  final results = await Future.wait<dynamic>([
    client.get('/employees').catchError((_) => <String, dynamic>{}),
    client
        .get(
          ApiEndpoints.attendanceRecap,
          queryParameters: {'date': todayIso},
        )
        .catchError((_) => <String, dynamic>{}),
    client
        .get(
          ApiEndpoints.leaveApprovals,
          queryParameters: {'status': 'pending'},
        )
        .catchError((_) => <String, dynamic>{}),
    client
        .get(
          ApiEndpoints.overtimeApprovals,
          queryParameters: {'status': 'pending'},
        )
        .catchError((_) => <String, dynamic>{}),
  ]);

  final rawEmployees = _extractDataList(results[0]);
  final employees = rawEmployees
      .whereType<Map>()
      .map((m) => AdminEmployeeSummary.fromMap(Map<String, dynamic>.from(m)))
      .toList();

  int totalPresent = 0;
  int totalLate = 0;
  final List<AdminAttendanceEntry> attendances = [];

  final recapResp = results[1];
  final recapMap = (recapResp is Map && recapResp['data'] is Map)
      ? Map<String, dynamic>.from(recapResp['data'] as Map)
      : (recapResp is Map
          ? Map<String, dynamic>.from(recapResp)
          : <String, dynamic>{});

  totalPresent = int.tryParse('${recapMap['total_present'] ?? 0}') ?? 0;
  totalLate =
      int.tryParse('${recapMap['late'] ?? recapMap['total_late'] ?? 0}') ?? 0;

  if (recapMap['attendances'] is List) {
    for (final item in recapMap['attendances'] as List) {
      if (item is Map) {
        attendances.add(
          AdminAttendanceEntry.fromMap(Map<String, dynamic>.from(item)),
        );
      }
    }
  }

  final pendingLeaves = _extractDataList(results[2]);
  final pendingOvertime = _extractDataList(results[3]);

  return AdminDashboardSummary(
    employees: employees,
    totalPresent: totalPresent,
    totalLate: totalLate,
    pendingLeavesCount: pendingLeaves.length,
    pendingOvertimeCount: pendingOvertime.length,
    todayAttendances: attendances,
  );
});

class AdminDashboardView extends ConsumerStatefulWidget {
  final void Function(int index) onNavigateToTab;

  const AdminDashboardView({
    super.key,
    required this.onNavigateToTab,
  });

  @override
  ConsumerState<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends ConsumerState<AdminDashboardView> {
  String _attendanceFilter = 'all';

  static const List<FontFeature> _tabularNums = [
    FontFeature.tabularFigures(),
  ];

  static const Color _kCanvasBg = Color(0xFFEEF1F6);
  static const Color _kCardBg = Color(0xFFFFFFFF);
  static const Color _kWellBg = Color(0xFFF6F8FB);
  static const Color _kTrackBg = Color(0xFFE6EBF2);
  static const Color _kBrandNavy = Color(0xFF003893);
  static const Color _kInkPrimary = Color(0xFF0F172A);
  static const Color _kInkSecondary = Color(0xFF475569);
  static const Color _kInkMuted = Color(0xFF64748B);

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

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'SA';
    if (parts.length == 1) {
      final first = parts[0];
      return first.substring(0, first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  void _showEmployeeDirectorySheet(
    BuildContext context,
    List<AdminEmployeeSummary> employees,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => _EmployeeDirectorySheet(
        employees: employees,
      ),
    );
  }

  void _showAbsentEmployeesSheet(
    BuildContext context,
    AdminDashboardSummary summary,
  ) {
    HapticFeedback.lightImpact();
    final presentNames = summary.todayAttendances
        .map((e) => e.employeeName.trim().toLowerCase())
        .toSet();
    final absentEmployees = summary.employees
        .where(
          (emp) =>
              emp.isActive &&
              !presentNames.contains(emp.name.trim().toLowerCase()),
        )
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => _AbsentEmployeesSheet(
        absentEmployees: absentEmployees,
        onOpenRecap: () {
          Navigator.of(ctx).pop();
          widget.onNavigateToTab(HomeTabIndex.attendance);
        },
      ),
    );
  }

  void _showAttendanceEntrySheet(
    BuildContext context,
    AdminAttendanceEntry entry,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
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
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: entry.isLate
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _getInitials(entry.employeeName),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: entry.isLate
                            ? const Color(0xFF92400E)
                            : _kBrandNavy,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.employeeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: _kInkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.department,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _kInkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: entry.isLate
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      entry.isLate
                          ? '+${entry.lateMinutes}m telat'
                          : 'Tepat Waktu',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: _tabularNums,
                        color: entry.isLate
                            ? const Color(0xFF92400E)
                            : const Color(0xFF166534),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _kWellBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Clock In',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _kInkSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${entry.clockIn} WIB',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kInkPrimary,
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _kWellBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Clock Out',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _kInkSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${entry.clockOut} WIB',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kInkPrimary,
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  widget.onNavigateToTab(HomeTabIndex.attendance);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _kBrandNavy,
                  minimumSize: const Size.fromHeight(
                    AppDimensions.minTouchTarget,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(LucideIcons.clipboardList, size: 17),
                label: const Text(
                  'Buka Rekap Presensi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final summaryAsync = ref.watch(adminDashboardSummaryProvider);
    final unreadCount =
        ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;

    final userName = auth.userName.trim().isNotEmpty
        ? auth.userName.trim()
        : 'Pengelola HR';
    final companyName = auth.companyName.isNotEmpty
        ? auth.companyName
        : 'HR Hub Workspace';
    final roleLabel = auth.roleLabel;

    String shortDateLabel;
    try {
      shortDateLabel = DateFormat('EEE, dd MMM', 'id_ID').format(DateTime.now());
    } catch (_) {
      shortDateLabel = DateFormat('dd MMM').format(DateTime.now());
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _kCanvasBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Container(
        color: _kCanvasBg,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: _kBrandNavy,
            backgroundColor: _kCardBg,
            onRefresh: () async {
              ref.invalidate(adminDashboardSummaryProvider);
              ref.invalidate(unreadNotificationCountProvider);
              await Future.wait<void>([
                ref
                    .read(adminDashboardSummaryProvider.future)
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  child: Row(
                    children: [
                      const HrHubLogo(size: 36, isSquircleCard: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    companyName,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: _kInkSecondary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 5),
                                  child: Text(
                                    '·',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: _kInkMuted,
                                    ),
                                  ),
                                ),
                                Text(
                                  roleLabel,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _kBrandNavy,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _kInkPrimary,
                                letterSpacing: -0.35,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      _TactilePressScale(
                        reduceMotion: reduceMotion,
                        scaleOnPress: 0.94,
                        onTap: () async {
                          await NotificationSheet.show(
                            context,
                            onNavigateToTab: widget.onNavigateToTab,
                          );
                          ref.invalidate(unreadNotificationCountProvider);
                        },
                        child: Semantics(
                          button: true,
                          label: unreadCount > 0
                              ? 'Notifikasi, $unreadCount belum dibaca'
                              : 'Notifikasi',
                          child: SizedBox(
                            key: const Key('admin_notification_bell_btn'),
                            width: AppDimensions.minTouchTarget,
                            height: AppDimensions.minTouchTarget,
                            child: Center(
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: _kCardBg,
                                  borderRadius: BorderRadius.circular(13),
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
                                        color: _kInkPrimary,
                                        size: 18,
                                      ),
                                      if (unreadCount > 0)
                                        Positioned(
                                          top: -5,
                                          right: -6,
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
                                                color: _kCardBg,
                                                width: 1.5,
                                              ),
                                            ),
                                            constraints: const BoxConstraints(
                                              minWidth: 15,
                                              minHeight: 15,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              unreadCount > 99
                                                  ? '99+'
                                                  : '$unreadCount',
                                              style: const TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                                fontFeatures: _tabularNums,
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
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.space16,
                  ),
                  child: summaryAsync.when(
                    loading: () => const Column(
                      children: [
                        AppSkeleton(
                          height: 124,
                          borderRadius: BorderRadius.all(Radius.circular(22)),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: AppSkeleton(
                                height: 120,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(20),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: AppSkeleton(
                                height: 120,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(20),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        AppSkeleton(
                          height: 168,
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                        SizedBox(height: 12),
                        AppSkeleton(
                          height: 176,
                          borderRadius: BorderRadius.all(Radius.circular(20)),
                        ),
                      ],
                    ),
                    error: (err, _) => AppErrorState(
                      isCard: true,
                      title: 'Gagal memuat data operasional',
                      message: err is ApiException
                          ? err.userFriendlyMessage
                          : err.toString().replaceFirst('Exception: ', ''),
                      retryText: 'Muat ulang',
                      onRetry: () =>
                          ref.invalidate(adminDashboardSummaryProvider),
                    ),
                    data: (summary) => _buildDashboardBody(
                      context,
                      summary,
                      shortDateLabel,
                      animDuration,
                      reduceMotion,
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

  Widget _buildDashboardBody(
    BuildContext context,
    AdminDashboardSummary summary,
    String shortDateLabel,
    Duration animDuration,
    bool reduceMotion,
  ) {
    final filteredAttendances = summary.todayAttendances.where((entry) {
      if (_attendanceFilter == 'ontime') return !entry.isLate;
      if (_attendanceFilter == 'late') return entry.isLate;
      return true;
    }).toList();

    final attendanceRatio = summary.totalEmployees > 0
        ? (summary.totalPresent / summary.totalEmployees).clamp(0.0, 1.0)
        : 0.0;
    final onTimeCount = (summary.totalPresent - summary.totalLate)
        .clamp(0, summary.totalPresent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A. Hero Bento Tile: Live Team Attendance + Circular Progress Ring
        _StaggeredEntrance(
          delayMs: 0,
          reduceMotion: reduceMotion,
          child: _HeroAttendanceBentoCard(
            dateLabel: shortDateLabel,
            totalPresent: summary.totalPresent,
            totalEmployees: summary.totalEmployees,
            onTimeCount: onTimeCount,
            totalLate: summary.totalLate,
            ratio: attendanceRatio,
            activeFilter: _attendanceFilter,
            reduceMotion: reduceMotion,
            onTap: () => widget.onNavigateToTab(HomeTabIndex.attendance),
            onTapOnTime: () {
              HapticFeedback.selectionClick();
              setState(() {
                _attendanceFilter =
                    _attendanceFilter == 'ontime' ? 'all' : 'ontime';
              });
            },
            onTapLate: () {
              HapticFeedback.selectionClick();
              setState(() {
                _attendanceFilter =
                    _attendanceFilter == 'late' ? 'all' : 'late';
              });
            },
            onTapAbsent: () => _showAbsentEmployeesSheet(context, summary),
          ),
        ),

        const SizedBox(height: 10),

        // B. 2-Up Tactile Action Bento Tiles (Lembur & Cuti, matching Style 2 proportions)
        _StaggeredEntrance(
          delayMs: 35,
          reduceMotion: reduceMotion,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 290;
              final kpiOvertime = _BentoKpiTile(
                icon: LucideIcons.clockArrowUp,
                iconBg: const Color(0xFFEFF6FF),
                iconColor: _kBrandNavy,
                title: 'Persetujuan Lembur',
                value: '${summary.pendingOvertimeCount}',
                subtitle: summary.pendingOvertimeCount > 0
                    ? 'Menunggu tinjauan'
                    : 'Semua diproses',
                badgeText: summary.pendingOvertimeCount > 0 ? 'Baru' : null,
                badgeBg: const Color(0xFFDBEAFE),
                badgeFg: _kBrandNavy,
                reduceMotion: reduceMotion,
                onTap: () => widget.onNavigateToTab(HomeTabIndex.overtime),
              );
              final kpiLeave = _BentoKpiTile(
                icon: LucideIcons.calendarCheck2,
                iconBg: const Color(0xFFFEF3C7),
                iconColor: const Color(0xFFB45309),
                title: 'Persetujuan Cuti',
                value: '${summary.pendingLeavesCount}',
                subtitle: summary.pendingLeavesCount > 0
                    ? 'Menunggu tinjauan'
                    : 'Semua diproses',
                badgeText: summary.pendingLeavesCount > 0 ? 'Baru' : null,
                badgeBg: const Color(0xFFFEF3C7),
                badgeFg: const Color(0xFF92400E),
                reduceMotion: reduceMotion,
                onTap: () => widget.onNavigateToTab(HomeTabIndex.leave),
              );

              if (isNarrow) {
                return Column(
                  children: [
                    kpiOvertime,
                    const SizedBox(height: 10),
                    kpiLeave,
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: kpiOvertime),
                    const SizedBox(width: 10),
                    Expanded(child: kpiLeave),
                  ],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        // C. Compact Asymmetric Bento Strip: Total Karyawan & Directory Trigger
        _StaggeredEntrance(
          delayMs: 60,
          reduceMotion: reduceMotion,
          child: _BentoDirectoryStrip(
            totalEmployees: summary.totalEmployees,
            activeEmployees: summary.activeEmployees,
            reduceMotion: reduceMotion,
            onTap: () =>
                _showEmployeeDirectorySheet(context, summary.employees),
          ),
        ),

        const SizedBox(height: 10),

        // D. Pantauan Presensi Hari Ini (Above-the-fold Activity Bento Card)
        _StaggeredEntrance(
          delayMs: 85,
          reduceMotion: reduceMotion,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: _kBentoCardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Pantauan Presensi Hari Ini',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _kInkPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () =>
                          widget.onNavigateToTab(HomeTabIndex.attendance),
                      borderRadius: BorderRadius.circular(10),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: AppDimensions.minTouchTarget,
                          minHeight: AppDimensions.minTouchTarget,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Semua',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: _kBrandNavy,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 14,
                                color: _kBrandNavy,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Soft Pill Segmented Track (Borderless)
                Container(
                  height: 36,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: _kTrackBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        alignment: switch (_attendanceFilter) {
                          'ontime' => Alignment.center,
                          'late' => Alignment.centerRight,
                          _ => Alignment.centerLeft,
                        },
                        child: FractionallySizedBox(
                          widthFactor: 1 / 3,
                          heightFactor: 1.0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: _kCardBg,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x100F172A),
                                  blurRadius: 3,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _buildSegmentedTabLabel(
                              id: 'all',
                              label:
                                  'Semua (${summary.todayAttendances.length})',
                              animDuration: animDuration,
                            ),
                          ),
                          Expanded(
                            child: _buildSegmentedTabLabel(
                              id: 'ontime',
                              label:
                                  'Tepat (${summary.todayAttendances.where((e) => !e.isLate).length})',
                              animDuration: animDuration,
                            ),
                          ),
                          Expanded(
                            child: _buildSegmentedTabLabel(
                              id: 'late',
                              label:
                                  'Terlambat (${summary.todayAttendances.where((e) => e.isLate).length})',
                              animDuration: animDuration,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedSize(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: animDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: filteredAttendances.isEmpty
                        ? Padding(
                            key: ValueKey<String>('empty_$_attendanceFilter'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _kWellBg,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    LucideIcons.clock,
                                    size: 16,
                                    color: _kInkMuted,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _attendanceFilter == 'ontime'
                                            ? 'Belum ada staf tepat waktu'
                                            : (_attendanceFilter == 'late'
                                                ? 'Tidak ada keterlambatan hari ini'
                                                : 'Belum ada aktivitas presensi tercatat'),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: _kInkPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Log kehadiran staf muncul otomatis saat Clock In',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _kInkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_attendanceFilter != 'all') ...[
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _attendanceFilter = 'all');
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: _kBrandNavy,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      minimumSize: const Size(
                                        AppDimensions.minTouchTarget,
                                        AppDimensions.minTouchTarget,
                                      ),
                                    ),
                                    child: const Text(
                                      'Reset',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          )
                        : Column(
                            key: ValueKey<String>('list_$_attendanceFilter'),
                            children: [
                              for (int i = 0;
                                  i < filteredAttendances.length;
                                  i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _showAttendanceEntrySheet(
                                      context,
                                      filteredAttendances[i],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    splashColor: const Color(0x10003893),
                                    highlightColor: const Color(0x06003893),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight:
                                            AppDimensions.minTouchTarget,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 9,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 34,
                                              height: 34,
                                              decoration: BoxDecoration(
                                                color: filteredAttendances[i]
                                                        .isLate
                                                    ? const Color(0xFFFEF3C7)
                                                    : const Color(0xFFDBEAFE),
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                _getInitials(
                                                  filteredAttendances[i]
                                                      .employeeName,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: filteredAttendances[i]
                                                          .isLate
                                                      ? const Color(0xFF92400E)
                                                      : _kBrandNavy,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    filteredAttendances[i]
                                                        .employeeName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: _kInkPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 1),
                                                  Text(
                                                    '${filteredAttendances[i].department} · ${filteredAttendances[i].clockIn} - ${filteredAttendances[i].clockOut}',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: _kInkMuted,
                                                      fontFeatures:
                                                          _tabularNums,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: filteredAttendances[i]
                                                        .isLate
                                                    ? const Color(0xFFFEF3C7)
                                                    : const Color(0xFFDCFCE7),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                filteredAttendances[i].isLate
                                                    ? '+${filteredAttendances[i].lateMinutes}m telat'
                                                    : 'Tepat Waktu',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  fontFeatures: _tabularNums,
                                                  color: filteredAttendances[i]
                                                          .isLate
                                                      ? const Color(0xFF92400E)
                                                      : const Color(0xFF166534),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(
                                              LucideIcons.chevronRight,
                                              size: 14,
                                              color: _kInkMuted,
                                            ),
                                          ],
                                        ),
                                      ),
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
        ),

      ],
    );
  }

  Widget _buildSegmentedTabLabel({
    required String id,
    required String label,
    required Duration animDuration,
  }) {
    final isSelected = _attendanceFilter == id;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _attendanceFilter = id);
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedDefaultTextStyle(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? _kInkPrimary : const Color(0xFF475569),
                fontFeatures: _tabularNums,
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TactilePressScale extends StatefulWidget {
  final bool reduceMotion;
  final double scaleOnPress;
  final VoidCallback onTap;
  final Widget child;

  const _TactilePressScale({
    required this.reduceMotion,
    required this.onTap,
    required this.child,
    this.scaleOnPress = 0.97,
  });

  @override
  State<_TactilePressScale> createState() => _TactilePressScaleState();
}

class _TactilePressScaleState extends State<_TactilePressScale> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 130);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _isPressed && !widget.reduceMotion ? widget.scaleOnPress : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _HeroAttendanceBentoCard extends StatelessWidget {
  final String dateLabel;
  final int totalPresent;
  final int totalEmployees;
  final int onTimeCount;
  final int totalLate;
  final double ratio;
  final String activeFilter;
  final bool reduceMotion;
  final VoidCallback onTap;
  final VoidCallback? onTapOnTime;
  final VoidCallback? onTapLate;
  final VoidCallback? onTapAbsent;

  const _HeroAttendanceBentoCard({
    required this.dateLabel,
    required this.totalPresent,
    required this.totalEmployees,
    required this.onTimeCount,
    required this.totalLate,
    required this.ratio,
    required this.activeFilter,
    required this.reduceMotion,
    required this.onTap,
    this.onTapOnTime,
    this.onTapLate,
    this.onTapAbsent,
  });

  @override
  Widget build(BuildContext context) {
    final pctInt = (ratio * 100).round();
    final pctText = (ratio * 100).toStringAsFixed(1);
    final notPresentCount =
        (totalEmployees - totalPresent).clamp(0, totalEmployees);
    final summaryLine = totalPresent > 0
        ? '$pctText% kehadiran tim tercatat hari ini'
        : 'Belum ada presensi tercatat hari ini';

    return _TactilePressScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.98,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: 'Hadir Hari Ini, $totalPresent dari $totalEmployees karyawan',
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF003893),
                Color(0xFF1D4ED8),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33003893),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Hadir Hari Ini',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xE8FFFFFF),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x2BFFFFFF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          dateLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: Color(0xCCFFFFFF),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$totalPresent',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: -1.0,
                                height: 1.0,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '/ $totalEmployees',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xC8FFFFFF),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          summaryLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xE6FFFFFF),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: ratio),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedRatio, _) {
                        return CustomPaint(
                          painter: _AttendanceProgressRingPainter(
                            progress: animatedRatio,
                          ),
                          child: Center(
                            child: Text(
                              '$pctInt%',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 6,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0x28FFFFFF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: totalEmployees > 0
                    ? Row(
                        children: [
                          if (onTimeCount > 0)
                            Expanded(
                              flex: onTimeCount,
                              child: Container(color: const Color(0xFF34D399)),
                            ),
                          if (totalLate > 0)
                            Expanded(
                              flex: totalLate,
                              child: Container(color: const Color(0xFFFBBF24)),
                            ),
                          if (notPresentCount > 0)
                            Expanded(
                              flex: notPresentCount,
                              child: const SizedBox.shrink(),
                            ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _HeroMetricLegendChip(
                    dotColor: const Color(0xFF34D399),
                    label: '$onTimeCount Tepat',
                    isSelected: activeFilter == 'ontime',
                    reduceMotion: reduceMotion,
                    onTap: onTapOnTime,
                  ),
                  _HeroMetricLegendChip(
                    dotColor: const Color(0xFFFBBF24),
                    label: '$totalLate Telat',
                    isSelected: activeFilter == 'late',
                    reduceMotion: reduceMotion,
                    onTap: onTapLate,
                  ),
                  _HeroMetricLegendChip(
                    dotColor: const Color(0xB3FFFFFF),
                    label: '$notPresentCount Belum',
                    showChevron: true,
                    reduceMotion: reduceMotion,
                    onTap: onTapAbsent,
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

class _HeroMetricLegendChip extends StatelessWidget {
  final Color dotColor;
  final String label;
  final bool isSelected;
  final bool showChevron;
  final bool reduceMotion;
  final VoidCallback? onTap;

  const _HeroMetricLegendChip({
    required this.dotColor,
    required this.label,
    this.isSelected = false,
    this.showChevron = false,
    this.reduceMotion = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pill = AnimatedContainer(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0x36FFFFFF)
            : const Color(0x18FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isSelected
              ? const Color(0x66FFFFFF)
              : const Color(0x14FFFFFF),
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: const Color(0xF5FFFFFF),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (showChevron) ...[
            const SizedBox(width: 2),
            const Icon(
              LucideIcons.chevronRight,
              size: 12,
              color: Color(0xCCFFFFFF),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return pill;

    return BentoTactileScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.94,
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: pill,
        ),
      ),
    );
  }
}

class _AttendanceProgressRingPainter extends CustomPainter {
  final double progress;

  const _AttendanceProgressRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 4.5;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0) {
      final arcPaint = Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _BentoDirectoryStrip extends StatelessWidget {
  final int totalEmployees;
  final int activeEmployees;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _BentoDirectoryStrip({
    required this.totalEmployees,
    required this.activeEmployees,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _TactilePressScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.98,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: 'Total Karyawan, $totalEmployees total, $activeEmployees aktif',
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFFFF),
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
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  LucideIcons.users,
                  size: 17,
                  color: Color(0xFF047857),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Karyawan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$activeEmployees staf aktif · Lihat direktori',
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
              Text(
                '$totalEmployees',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: Color(0xFF475569),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoKpiTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String value;
  final String subtitle;
  final String? badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _BentoKpiTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _TactilePressScale(
      reduceMotion: reduceMotion,
      scaleOnPress: 0.97,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: '$title, $value, $subtitle',
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: Color(0xFFFFFFFF),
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
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 17,
                      color: iconColor,
                    ),
                  ),
                  if (badgeText != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    )
                  else
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.5,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
      ),
    );
  }
}

class _StaggeredEntrance extends StatelessWidget {
  final int delayMs;
  final bool reduceMotion;
  final Widget child;

  const _StaggeredEntrance({
    required this.delayMs,
    required this.reduceMotion,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return BentoStaggeredEntrance(
      delayMs: delayMs,
      reduceMotion: reduceMotion,
      child: child,
    );
  }
}

class _EmployeeDirectorySheet extends StatefulWidget {
  final List<AdminEmployeeSummary> employees;

  const _EmployeeDirectorySheet({
    required this.employees,
  });

  @override
  State<_EmployeeDirectorySheet> createState() =>
      _EmployeeDirectorySheetState();
}

class _EmployeeDirectorySheetState extends State<_EmployeeDirectorySheet> {
  String _searchQuery = '';
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = widget.employees.where((e) {
      if (_statusFilter == 'active' && !e.isActive) return false;
      if (_statusFilter == 'inactive' && e.isActive) return false;
      if (query.isEmpty) return true;
      return e.name.toLowerCase().contains(query) ||
          e.nik.toLowerCase().contains(query) ||
          e.department.toLowerCase().contains(query) ||
          e.position.toLowerCase().contains(query);
    }).toList();

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    return SafeArea(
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
                  Expanded(
                    child: Text(
                      'Direktori Karyawan (${filtered.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup direktori',
                    constraints: const BoxConstraints(
                      minWidth: AppDimensions.minTouchTarget,
                      minHeight: AppDimensions.minTouchTarget,
                    ),
                    icon: const Icon(
                      LucideIcons.x,
                      size: 18,
                      color: Color(0xFF475569),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama, NIK, atau departemen',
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
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final opt in const [
                    (id: 'all', label: 'Semua'),
                    (id: 'active', label: 'Aktif'),
                    (id: 'inactive', label: 'Nonaktif'),
                  ])
                    Semantics(
                      button: true,
                      selected: _statusFilter == opt.id,
                      label: 'Filter ${opt.label}',
                      child: InkWell(
                        onTap: () => setState(() => _statusFilter = opt.id),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _statusFilter == opt.id
                                ? const Color(0xFF003893)
                                : const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            opt.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: _statusFilter == opt.id
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _statusFilter == opt.id
                                  ? Colors.white
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Tidak ada karyawan yang sesuai dengan filter',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final emp = filtered[index];
                          final parts = emp.name
                              .trim()
                              .split(RegExp(r'\s+'))
                              .where((w) => w.isNotEmpty)
                              .take(2)
                              .toList();
                          final empInitials = parts.isEmpty
                              ? 'KR'
                              : parts.map((p) => p[0].toUpperCase()).join();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F8FA),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: emp.isActive
                                        ? const Color(0xFFDBEAFE)
                                        : const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    empInitials,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: emp.isActive
                                          ? const Color(0xFF003893)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        emp.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${emp.nik} · ${emp.position} (${emp.department})',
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: emp.isActive
                                        ? const Color(0xFFDCFCE7)
                                        : const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    emp.isActive ? 'Aktif' : 'Nonaktif',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: emp.isActive
                                          ? const Color(0xFF166534)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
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
}

class _AbsentEmployeesSheet extends StatelessWidget {
  final List<AdminEmployeeSummary> absentEmployees;
  final VoidCallback onOpenRecap;

  const _AbsentEmployeesSheet({
    required this.absentEmployees,
    required this.onOpenRecap,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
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
                  Expanded(
                    child: Text(
                      'Belum Presensi (${absentEmployees.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup daftar',
                    constraints: const BoxConstraints(
                      minWidth: AppDimensions.minTouchTarget,
                      minHeight: AppDimensions.minTouchTarget,
                    ),
                    icon: const Icon(
                      LucideIcons.x,
                      size: 20,
                      color: Color(0xFF475569),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (absentEmployees.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Icon(
                        LucideIcons.checkCircle2,
                        size: 28,
                        color: Color(0xFF16A34A),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Semua karyawan aktif sudah melakukan presensi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: absentEmployees.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F5F9),
                    ),
                    itemBuilder: (_, index) {
                      final emp = absentEmployees[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                _initials(emp.name),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    emp.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${emp.nik} · ${emp.department}',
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Belum Hadir',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onOpenRecap,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF003893),
                  minimumSize: const Size.fromHeight(
                    AppDimensions.minTouchTarget,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(LucideIcons.clipboardList, size: 17),
                label: const Text(
                  'Buka Rekap Presensi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
