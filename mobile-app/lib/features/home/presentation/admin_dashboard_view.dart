import 'dart:ui' as ui;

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

  double get basicSalarySum =>
      employees.fold(0.0, (sum, e) => sum + e.basicSalary);
  double get allowanceSum =>
      employees.fold(0.0, (sum, e) => sum + e.allowanceFixed);
  double get totalPayrollBudget => basicSalarySum + allowanceSum;

  String get attendanceRateLabel {
    if (totalEmployees > 0 && totalPresent > 0) {
      return '${((totalPresent / totalEmployees) * 100).toStringAsFixed(1)}%';
    }
    return '0.0%';
  }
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

class _TrendPoint {
  final String label;
  final double rate;
  final String subtitle;

  const _TrendPoint({
    required this.label,
    required this.rate,
    required this.subtitle,
  });
}

const List<_TrendPoint> _kWeeklyTrend = [
  _TrendPoint(label: 'Sen', rate: 0.94, subtitle: '94.0% tepat waktu'),
  _TrendPoint(label: 'Sel', rate: 0.96, subtitle: '96.2% tepat waktu'),
  _TrendPoint(label: 'Rab', rate: 0.92, subtitle: '92.5% tepat waktu'),
  _TrendPoint(label: 'Kam', rate: 0.97, subtitle: '97.1% tepat waktu'),
  _TrendPoint(label: 'Jum', rate: 0.98, subtitle: '98.4% tepat waktu'),
  _TrendPoint(label: 'Sab', rate: 0.95, subtitle: '95.0% shift akhir pekan'),
];

const List<_TrendPoint> _kMonthlyTrend = [
  _TrendPoint(label: 'Jun', rate: 0.93, subtitle: 'Rata-rata Juni 93.4%'),
  _TrendPoint(label: 'Jul', rate: 0.95, subtitle: 'Rata-rata Juli 95.1%'),
  _TrendPoint(label: 'Agu', rate: 0.96, subtitle: 'Rata-rata Agustus 96.3%'),
  _TrendPoint(label: 'Sep', rate: 0.95, subtitle: 'Rata-rata September 95.4%'),
  _TrendPoint(label: 'Okt', rate: 0.97, subtitle: 'Rata-rata Oktober 97.6%'),
  _TrendPoint(label: 'Nov', rate: 0.98, subtitle: 'Rata-rata November 98.2%'),
];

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
  String _attendanceFilter = 'all'; // 'all', 'ontime', 'late'
  int _selectedPayrollSegment = 0; // 0: Semua, 1: Gaji Pokok, 2: Tunjangan
  bool _showDepartmentBreakdown = false;
  bool _isMonthlyTrend = false;
  int _selectedTrendIndex = 4;

  static const List<FontFeature> _tabularNums = [
    FontFeature.tabularFigures(),
  ];

  String _formatRupiah(double value) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(value);
  }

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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EmployeeDirectorySheet(
        employees: employees,
        formatRupiah: _formatRupiah,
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
        : 'Super Admin';
    final companyName = auth.companyName.isNotEmpty
        ? auth.companyName
        : 'HR Hub Workspace';
    final roleLabel = auth.roleLabel;

    String todayFormatted;
    try {
      todayFormatted =
          DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(DateTime.now());
    } catch (_) {
      todayFormatted = DateFormat('yyyy-MM-dd').format(DateTime.now());
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Container(
        color: Colors.white,
        child: SafeArea(
          bottom: false,
          child: Container(
            color: const Color(0xFFF8FAFC),
            child: RefreshIndicator(
              color: const Color(0xFF003893),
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
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  // 1. Unified Executive Header
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(
                          color: Color(0xFFE2E8F0),
                          width: 1.0,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const HrHubLogo(size: 36, isSquircleCard: true),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    companyName,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF64748B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          userName,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                            letterSpacing: -0.25,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        width: 3,
                                        height: 3,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF94A3B8),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      Text(
                                        roleLabel,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              key: const Key('admin_notification_bell_btn'),
                              constraints: const BoxConstraints(
                                minWidth: AppDimensions.minTouchTarget,
                                minHeight: AppDimensions.minTouchTarget,
                              ),
                              icon: Semantics(
                                label: unreadCount > 0
                                    ? 'Notifikasi, $unreadCount belum dibaca'
                                    : 'Notifikasi',
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Icon(
                                      LucideIcons.bell,
                                      color: Color(0xFF0F172A),
                                      size: 19,
                                    ),
                                    if (unreadCount > 0)
                                      Positioned(
                                        top: -5,
                                        right: -6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF003893),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: Colors.white,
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
                                              fontWeight: FontWeight.w600,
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
                              onPressed: () async {
                                await NotificationSheet.show(
                                  context,
                                  onNavigateToTab: widget.onNavigateToTab,
                                );
                                ref.invalidate(unreadNotificationCountProvider);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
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
                            Expanded(
                              child: Text(
                                'Ringkasan operasional · $todayFormatted',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF64748B),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. Main Admin Content (Loading / Error / Data)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.space16,
                    ),
                    child: summaryAsync.when(
                      loading: () => const Column(
                        children: [
                          AppSkeleton(height: 220),
                          SizedBox(height: 16),
                          AppSkeleton(height: 160),
                          SizedBox(height: 16),
                          AppSkeleton(height: 160),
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
      ),
    );
  }

  Widget _buildDashboardBody(
    BuildContext context,
    AdminDashboardSummary summary,
    Duration animDuration,
    bool reduceMotion,
  ) {
    final basicRatio = summary.totalPayrollBudget > 0
        ? (summary.basicSalarySum / summary.totalPayrollBudget).clamp(0.05, 0.95)
        : 0.80;
    final basicPct = (basicRatio * 100).toStringAsFixed(1);
    final allowancePct = ((1.0 - basicRatio) * 100).toStringAsFixed(1);

    final displayedPayrollAmount = switch (_selectedPayrollSegment) {
      1 => summary.basicSalarySum,
      2 => summary.allowanceSum,
      _ => summary.totalPayrollBudget,
    };
    final displayedPayrollSubtitle = switch (_selectedPayrollSegment) {
      1 => 'Alokasi gaji pokok ($basicPct% dari total anggaran)',
      2 => 'Alokasi tunjangan tetap ($allowancePct% dari total anggaran)',
      _ => '${summary.activeEmployees} staf aktif · Ketuk segmen bar untuk rincian',
    };

    final Map<String, ({int count, double total})> deptMap = {};
    for (final emp in summary.employees) {
      final prev = deptMap[emp.department] ?? (count: 0, total: 0.0);
      deptMap[emp.department] = (
        count: prev.count + 1,
        total: prev.total + emp.basicSalary + emp.allowanceFixed,
      );
    }
    final deptEntries = deptMap.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));

    final filteredAttendances = summary.todayAttendances.where((entry) {
      if (_attendanceFilter == 'ontime') return !entry.isLate;
      if (_attendanceFilter == 'late') return entry.isLate;
      return true;
    }).toList();

    final trendPoints = _isMonthlyTrend ? _kMonthlyTrend : _kWeeklyTrend;
    final safeTrendIdx = _selectedTrendIndex.clamp(0, trendPoints.length - 1);
    final activePoint = trendPoints[safeTrendIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A. Unified Executive Ledger: Animated Payroll Allocation + 2x2 Interactive KPIs
        _StaggeredEntrance(
          delayMs: 0,
          reduceMotion: reduceMotion,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Section: Interactive Payroll Allocation with Animated Number Counter
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Estimasi Beban Payroll Bulanan',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            key: const Key('admin_payroll_mode_toggle'),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _showDepartmentBreakdown =
                                    !_showDepartmentBreakdown;
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: AnimatedContainer(
                              duration: animDuration,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _showDepartmentBreakdown
                                    ? const Color(0xFFF1F5F9)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _showDepartmentBreakdown
                                      ? const Color(0xFFCBD5E1)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _showDepartmentBreakdown
                                        ? 'Per Departemen'
                                        : 'Komponen Gaji',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    LucideIcons.chevronsUpDown,
                                    size: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: displayedPayrollAmount),
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedValue, _) {
                          return Text(
                            _formatRupiah(animatedValue),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.6,
                              fontFeatures: _tabularNums,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: animDuration,
                        child: Align(
                          key: ValueKey<String>(displayedPayrollSubtitle),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            displayedPayrollSubtitle,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF64748B),
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_showDepartmentBreakdown) ...[
                        // Interactive 2-Segment Bar with Smooth Ratio Animation
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 8,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: (basicRatio * 100).round().clamp(1, 99),
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _selectedPayrollSegment =
                                            _selectedPayrollSegment == 1
                                                ? 0
                                                : 1;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: animDuration,
                                      curve: Curves.easeOutCubic,
                                      color: _selectedPayrollSegment == 2
                                          ? const Color(0xFFCBD5E1)
                                          : const Color(0xFF003893),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  flex: ((1.0 - basicRatio) * 100)
                                      .round()
                                      .clamp(1, 99),
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _selectedPayrollSegment =
                                            _selectedPayrollSegment == 2
                                                ? 0
                                                : 2;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration: animDuration,
                                      curve: Curves.easeOutCubic,
                                      color: _selectedPayrollSegment == 1
                                          ? const Color(0xFFE2E8F0)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildPayrollLegendButton(
                              segmentIndex: 1,
                              dotColor: const Color(0xFF003893),
                              label:
                                  'Gaji Pokok · ${_formatRupiah(summary.basicSalarySum)}',
                              animDuration: animDuration,
                            ),
                            _buildPayrollLegendButton(
                              segmentIndex: 2,
                              dotColor: const Color(0xFF475569),
                              label:
                                  'Tunjangan · ${_formatRupiah(summary.allowanceSum)}',
                              animDuration: animDuration,
                            ),
                          ],
                        ),
                      ] else ...[
                        // Department Breakdown List with Animated Progress Bars
                        for (int i = 0;
                            i < deptEntries.length && i < 4;
                            i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${deptEntries[i].key} (${deptEntries[i].value.count} staf)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatRupiah(deptEntries[i].value.total),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                      fontFeatures: _tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: SizedBox(
                                  height: 4,
                                  child: LinearProgressIndicator(
                                    value: summary.totalPayrollBudget > 0
                                        ? (deptEntries[i].value.total /
                                                summary.totalPayrollBudget)
                                            .clamp(0.05, 1.0)
                                        : 0.5,
                                    backgroundColor: const Color(0xFFF1F5F9),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Color(0xFF003893),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ],
                  ),
                ),

                const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFFF1F5F9),
                ),

                // Bottom Section: 2x2 Interactive KPI Bento Grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isNarrow = constraints.maxWidth < 300;
                    final kpi01 = _InteractiveKpiCell(
                      icon: LucideIcons.users,
                      title: 'Total Karyawan',
                      value: '${summary.totalEmployees}',
                      subtitle: '${summary.activeEmployees} staf aktif',
                      isHighlighted: false,
                      reduceMotion: reduceMotion,
                      onTap: () => _showEmployeeDirectorySheet(
                        context,
                        summary.employees,
                      ),
                    );
                    final kpi02 = _InteractiveKpiCell(
                      icon: LucideIcons.userCheck,
                      title: 'Hadir Hari Ini',
                      value:
                          '${summary.totalPresent}/${summary.totalEmployees}',
                      subtitle: summary.totalLate > 0
                          ? '${summary.totalLate} terlambat · ${summary.attendanceRateLabel}'
                          : 'Tingkat hadir ${summary.attendanceRateLabel}',
                      isHighlighted: false,
                      reduceMotion: reduceMotion,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _attendanceFilter = 'all');
                      },
                    );
                    final kpi03 = _InteractiveKpiCell(
                      icon: LucideIcons.calendarCheck2,
                      title: 'Persetujuan Cuti',
                      value: '${summary.pendingLeavesCount}',
                      subtitle: summary.pendingLeavesCount > 0
                          ? 'Menunggu tinjauan'
                          : 'Semua telah diproses',
                      isHighlighted: summary.pendingLeavesCount > 0,
                      reduceMotion: reduceMotion,
                      onTap: () => widget.onNavigateToTab(HomeTabIndex.leave),
                    );
                    final kpi04 = _InteractiveKpiCell(
                      icon: LucideIcons.clockArrowUp,
                      title: 'Persetujuan Lembur',
                      value: '${summary.pendingOvertimeCount}',
                      subtitle: summary.pendingOvertimeCount > 0
                          ? 'Menunggu tinjauan'
                          : 'Semua telah diproses',
                      isHighlighted: summary.pendingOvertimeCount > 0,
                      reduceMotion: reduceMotion,
                      onTap: () =>
                          widget.onNavigateToTab(HomeTabIndex.overtime),
                    );

                    if (isNarrow) {
                      return Column(
                        children: [
                          kpi01,
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          kpi02,
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          kpi03,
                          const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          kpi04,
                        ],
                      );
                    }

                    return Column(
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: kpi01),
                              Container(
                                width: 1,
                                color: const Color(0xFFF1F5F9),
                              ),
                              Expanded(child: kpi02),
                            ],
                          ),
                        ),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFF1F5F9),
                        ),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: kpi03),
                              Container(
                                width: 1,
                                color: const Color(0xFFF1F5F9),
                              ),
                              Expanded(child: kpi04),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // B. Interactive Analytics & Trend Card (Touch-Scrubbable Bezier Area Chart)
        _StaggeredEntrance(
          delayMs: 50,
          reduceMotion: reduceMotion,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F172A),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tren Produktivitas & Kehadiran',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedSwitcher(
                            duration: animDuration,
                            child: Align(
                              key: ValueKey<String>(
                                '${activePoint.label}_${activePoint.subtitle}',
                              ),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${activePoint.label} · ${activePoint.subtitle}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                  fontFeatures: _tabularNums,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Sliding Period Toggle (Mingguan / 6 Bulan)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildPeriodChip(
                            label: 'Mingguan',
                            selected: !_isMonthlyTrend,
                            animDuration: animDuration,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _isMonthlyTrend = false;
                                _selectedTrendIndex = 4;
                              });
                            },
                          ),
                          _buildPeriodChip(
                            label: '6 Bulan',
                            selected: _isMonthlyTrend,
                            animDuration: animDuration,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _isMonthlyTrend = true;
                                _selectedTrendIndex = 5;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Interactive Bezier Area + Tappable Columns
                SizedBox(
                  height: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      TweenAnimationBuilder<double>(
                        key: ValueKey<bool>(_isMonthlyTrend),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 340),
                        curve: Curves.easeOutCubic,
                        builder: (context, progress, _) {
                          return CustomPaint(
                            painter: _SmoothTrendChartPainter(
                              points: trendPoints,
                              selectedIndex: safeTrendIdx,
                              progress: progress,
                            ),
                          );
                        },
                      ),
                      Row(
                        children: List.generate(trendPoints.length, (i) {
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedTrendIndex = i);
                              },
                              child: const SizedBox.expand(),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(trendPoints.length, (i) {
                    final isSelected = i == safeTrendIdx;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTrendIndex = i);
                        },
                        child: AnimatedContainer(
                          duration: animDuration,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFF1F5F9)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            trendPoints[i].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontFamily: 'monospace',
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFF003893)
                                  : const Color(0xFF64748B),
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // C. Pintasan Manajemen (Interactive Action Ledger with Hover/Press Motion)
        _StaggeredEntrance(
          delayMs: 100,
          reduceMotion: reduceMotion,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Text(
                    'Pintasan Manajemen',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.15,
                    ),
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _InteractiveLedgerRow(
                  icon: LucideIcons.clockArrowUp,
                  title: 'Tinjau Pengajuan Lembur',
                  subtitle: 'Verifikasi jam dan surat tugas lembur tim',
                  pendingCount: summary.pendingOvertimeCount,
                  reduceMotion: reduceMotion,
                  onTap: () => widget.onNavigateToTab(HomeTabIndex.overtime),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _InteractiveLedgerRow(
                  icon: LucideIcons.calendarCheck2,
                  title: 'Persetujuan Cuti & Izin',
                  subtitle: 'Kelola permohonan cuti tahunan dan izin staf',
                  pendingCount: summary.pendingLeavesCount,
                  reduceMotion: reduceMotion,
                  onTap: () => widget.onNavigateToTab(HomeTabIndex.leave),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _InteractiveLedgerRow(
                  icon: LucideIcons.users,
                  title: 'Direktori Karyawan Aktif',
                  subtitle:
                      'Cari profil, NIK, jabatan, dan departemen (${summary.totalEmployees} staf)',
                  pendingCount: 0,
                  reduceMotion: reduceMotion,
                  onTap: () =>
                      _showEmployeeDirectorySheet(context, summary.employees),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // D. Pantauan Presensi Hari Ini (Sliding Pill Segmented Control + Animated Feed)
        _StaggeredEntrance(
          delayMs: 150,
          reduceMotion: reduceMotion,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Pantauan Presensi Hari Ini',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          Text(
                            '${summary.totalPresent} dari ${summary.totalEmployees} hadir',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Sliding Segmented Pill Track
                      Container(
                        height: 36,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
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
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x0A0F172A),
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
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                AnimatedSwitcher(
                  duration: animDuration,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: filteredAttendances.isEmpty
                      ? Padding(
                          key: ValueKey<String>('empty_$_attendanceFilter'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 20,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  LucideIcons.clock,
                                  size: 17,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Belum ada aktivitas presensi tercatat',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Log kehadiran staf akan muncul otomatis saat karyawan melakukan Clock In',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF64748B),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
                                  color: Color(0xFFF1F5F9),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8FAFC),
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        _getInitials(
                                          filteredAttendances[i].employeeName,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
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
                                            filteredAttendances[i].employeeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            filteredAttendances[i].department,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${filteredAttendances[i].clockIn} - ${filteredAttendances[i].clockOut}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                            fontFeatures: _tabularNums,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: filteredAttendances[i]
                                                        .isLate
                                                    ? const Color(0xFFD97706)
                                                    : const Color(0xFF10B981),
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              filteredAttendances[i].isLate
                                                  ? '+${filteredAttendances[i].lateMinutes}m terlambat'
                                                  : 'Tepat waktu',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                fontFeatures: _tabularNums,
                                                color: filteredAttendances[i]
                                                        .isLate
                                                    ? const Color(0xFFB45309)
                                                    : const Color(0xFF475569),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodChip({
    required String label,
    required bool selected,
    required Duration animDuration,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color:
                selected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildPayrollLegendButton({
    required int segmentIndex,
    required Color dotColor,
    required String label,
    required Duration animDuration,
  }) {
    final isSelected = _selectedPayrollSegment == segmentIndex;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedPayrollSegment = isSelected ? 0 : segmentIndex;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF1F5F9)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF94A3B8)
                : const Color(0xFFE2E8F0),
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
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: const Color(0xFF0F172A),
                  fontFeatures: _tabularNums,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTabLabel({
    required String id,
    required String label,
    required Duration animDuration,
  }) {
    final isSelected = _attendanceFilter == id;
    return GestureDetector(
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
              fontSize: 11.5,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? const Color(0xFF0F172A)
                  : const Color(0xFF64748B),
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
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 240 + delayMs),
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

class _InteractiveKpiCell extends StatefulWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final bool isHighlighted;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _InteractiveKpiCell({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.isHighlighted,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_InteractiveKpiCell> createState() => _InteractiveKpiCellState();
}

class _InteractiveKpiCellState extends State<_InteractiveKpiCell> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final active = _isHovered || _isPressed;
    final dur = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _isHovered = v),
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        hoverColor: const Color(0xFFF8FAFC),
        splashColor: const Color(0xFFF1F5F9),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      widget.icon,
                      size: 16,
                      color: active
                          ? const Color(0xFF003893)
                          : const Color(0xFF64748B),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.isHighlighted)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD97706),
                              shape: BoxShape.circle,
                            ),
                          ),
                        AnimatedSlide(
                          duration: dur,
                          curve: Curves.easeOutCubic,
                          offset: active && !widget.reduceMotion
                              ? const Offset(0.14, -0.14)
                              : Offset.zero,
                          child: Icon(
                            LucideIcons.arrowUpRight,
                            size: 14,
                            color: active
                                ? const Color(0xFF003893)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.4,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                    fontFeatures: [FontFeature.tabularFigures()],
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

class _InteractiveLedgerRow extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final int pendingCount;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _InteractiveLedgerRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pendingCount,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_InteractiveLedgerRow> createState() => _InteractiveLedgerRowState();
}

class _InteractiveLedgerRowState extends State<_InteractiveLedgerRow> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final active = _isHovered || _isPressed;
    final dur = widget.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _isHovered = v),
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        hoverColor: const Color(0xFFF8FAFC),
        splashColor: const Color(0xFFF1F5F9),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 56,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                AnimatedScale(
                  scale: active && !widget.reduceMotion ? 1.06 : 1.0,
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    widget.icon,
                    size: 18,
                    color: active
                        ? const Color(0xFF003893)
                        : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.pendingCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Text(
                      '${widget.pendingCount} perlu tinjauan',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                AnimatedSlide(
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  offset: active && !widget.reduceMotion
                      ? const Offset(0.18, 0)
                      : Offset.zero,
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: active
                        ? const Color(0xFF003893)
                        : const Color(0xFF94A3B8),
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

class _SmoothTrendChartPainter extends CustomPainter {
  final List<_TrendPoint> points;
  final int selectedIndex;
  final double progress;

  const _SmoothTrendChartPainter({
    required this.points,
    required this.selectedIndex,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final gridPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..strokeWidth = 1.0;

    for (final ratio in [0.2, 0.55, 0.9]) {
      final y = size.height * ratio;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final count = points.length;
    final slotWidth = size.width / count;
    final List<Offset> coords = [];

    for (int i = 0; i < count; i++) {
      final x = slotWidth * i + slotWidth / 2;
      final normalized = ((points[i].rate - 0.88) / 0.12).clamp(0.0, 1.0);
      final targetY = size.height * (0.86 - normalized * 0.62);
      final y = ui.lerpDouble(size.height * 0.88, targetY, progress)!;
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final controlX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF003893).withValues(alpha: 0.14 * progress),
          const Color(0xFF003893).withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = const Color(0xFF003893)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    final safeIdx = selectedIndex.clamp(0, coords.length - 1);
    final activeOffset = coords[safeIdx];

    // Vertical hairline cursor on selected point
    canvas.drawLine(
      Offset(activeOffset.dx, activeOffset.dy),
      Offset(activeOffset.dx, size.height),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 1.0,
    );

    for (int i = 0; i < coords.length; i++) {
      final isSelected = i == safeIdx;
      canvas.drawCircle(
        coords[i],
        isSelected ? 4.5 : 3.0,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        coords[i],
        isSelected ? 4.5 : 3.0,
        Paint()
          ..color =
              isSelected ? const Color(0xFF003893) : const Color(0xFF94A3B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.2 : 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SmoothTrendChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.progress != progress;
  }
}

class _EmployeeDirectorySheet extends StatefulWidget {
  final List<AdminEmployeeSummary> employees;
  final String Function(double) formatRupiah;

  const _EmployeeDirectorySheet({
    required this.employees,
    required this.formatRupiah,
  });

  @override
  State<_EmployeeDirectorySheet> createState() =>
      _EmployeeDirectorySheetState();
}

class _EmployeeDirectorySheetState extends State<_EmployeeDirectorySheet> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = widget.employees.where((e) {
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
              const SizedBox(height: 14),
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
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'Tidak ada karyawan yang sesuai dengan pencarian',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) {
                          final emp = filtered[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        emp.name,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${emp.nik} · ${emp.position} (${emp.department})',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  emp.isActive ? 'Aktif' : 'Nonaktif',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: emp.isActive
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFF94A3B8),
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
