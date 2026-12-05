import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_provider.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/bento_ui_accents.dart';
import '../../../core/widgets/responsive_page_body.dart';

class AdminAttendanceRecapItem {
  final int id;
  final String employeeName;
  final String nik;
  final String clockIn;
  final String clockOut;
  final String status;
  final int lateMinutes;
  final int earlyLeaveMinutes;

  const AdminAttendanceRecapItem({
    required this.id,
    required this.employeeName,
    required this.nik,
    required this.clockIn,
    required this.clockOut,
    required this.status,
    required this.lateMinutes,
    required this.earlyLeaveMinutes,
  });

  bool get isLate => status.toLowerCase() == 'late' || lateMinutes > 0;
  bool get isEarlyLeave =>
      status.toLowerCase() == 'early_leave' || earlyLeaveMinutes > 0;

  factory AdminAttendanceRecapItem.fromMap(Map<String, dynamic> map) {
    final emp = map['employee'] is Map ? map['employee'] as Map : const {};
    final user = emp['user'] is Map ? emp['user'] as Map : const {};

    int parseInt(dynamic raw) {
      if (raw is int) return raw;
      return int.tryParse('$raw') ?? 0;
    }

    String formatClock(dynamic raw) {
      final value = raw?.toString().trim() ?? '';
      if (value.isEmpty || value == 'null') return '--:--';
      if (value.length >= 5 && value.contains(':')) {
        return value.substring(0, 5);
      }
      return value;
    }

    return AdminAttendanceRecapItem(
      id: parseInt(map['id_attendances'] ?? map['id']),
      employeeName: (map['employee_name'] ??
              user['name'] ??
              emp['full_name'] ??
              'Karyawan')
          .toString(),
      nik: (emp['nik'] ?? map['nik'] ?? '').toString(),
      clockIn: formatClock(map['clock_in_time'] ?? map['clock_in']),
      clockOut: formatClock(map['clock_out_time'] ?? map['clock_out']),
      status: (map['status'] ?? 'on_time').toString(),
      lateMinutes: parseInt(
        map['late_duration_minutes'] ?? map['late_minutes'],
      ),
      earlyLeaveMinutes: parseInt(map['early_leave_minutes']),
    );
  }
}

class AdminAttendanceRecapData {
  final String period;
  final int totalEmployees;
  final int totalPresent;
  final int onTimeCount;
  final int lateCount;
  final int earlyLeaveCount;
  final List<AdminAttendanceRecapItem> attendances;

  const AdminAttendanceRecapData({
    required this.period,
    required this.totalEmployees,
    required this.totalPresent,
    required this.onTimeCount,
    required this.lateCount,
    required this.earlyLeaveCount,
    required this.attendances,
  });

  int get absentCount =>
      totalEmployees > totalPresent ? totalEmployees - totalPresent : 0;

  factory AdminAttendanceRecapData.fromResponse(
    dynamic response,
    String fallbackDate,
  ) {
    final map = (response is Map && response['data'] is Map)
        ? Map<String, dynamic>.from(response['data'] as Map)
        : (response is Map
            ? Map<String, dynamic>.from(response)
            : <String, dynamic>{});

    int parseInt(dynamic raw) {
      if (raw is int) return raw;
      return int.tryParse('$raw') ?? 0;
    }

    final rawList = map['attendances'] is List ? map['attendances'] as List : [];
    final items = rawList
        .whereType<Map>()
        .map(
          (e) => AdminAttendanceRecapItem.fromMap(Map<String, dynamic>.from(e)),
        )
        .toList();

    return AdminAttendanceRecapData(
      period: (map['period'] ?? fallbackDate).toString(),
      totalEmployees: parseInt(map['total_employees']),
      totalPresent: parseInt(map['total_present']),
      onTimeCount: parseInt(map['on_time']),
      lateCount: parseInt(map['late'] ?? map['total_late']),
      earlyLeaveCount: parseInt(map['early_leave']),
      attendances: items,
    );
  }
}

final adminAttendanceRecapProvider =
    FutureProvider.autoDispose.family<AdminAttendanceRecapData, String>(
  (ref, dateIso) async {
    final client = ref.watch(apiClientProvider);
    final response = await client.get(
      ApiEndpoints.attendanceRecap,
      queryParameters: {'date': dateIso},
    );
    return AdminAttendanceRecapData.fromResponse(response, dateIso);
  },
);

enum _RecapFilter { all, onTime, late }

class AdminAttendanceRecapView extends StatelessWidget {
  const AdminAttendanceRecapView({super.key});

  @override
  Widget build(BuildContext context) {
    const canvasBg = Color(0xFFF4F6FA);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: canvasBg,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: canvasBg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: Row(
                      children: [
                        ModernBentoSquircleIcon(
                          icon: Icons.fact_check_rounded,
                          iconColor: Color(0xFF0066FF),
                          size: 38,
                          iconSize: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pantauan Harian',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF33476B),
                                ),
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Absensi Karyawan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0A1F4D),
                                  letterSpacing: -0.35,
                                  height: 1.15,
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
              const Expanded(child: AdminAttendanceRecapBody()),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminAttendanceRecapBody extends ConsumerStatefulWidget {
  const AdminAttendanceRecapBody({super.key});

  @override
  ConsumerState<AdminAttendanceRecapBody> createState() =>
      _AdminAttendanceRecapBodyState();
}

class _AdminAttendanceRecapBodyState
    extends ConsumerState<AdminAttendanceRecapBody> {
  late DateTime _selectedDate;
  _RecapFilter _filter = _RecapFilter.all;

  static const Color _kCanvasBg = Color(0xFFF4F6FA);
  static const Color _kCardBg = Color(0xFFFFFFFF);
  static const Color _kWellBg = Color(0xFFF4F6FA);
  static const Color _kBrandNavy = Color(0xFF0066FF);
  static const Color _kInkPrimary = Color(0xFF0A1F4D);
  static const Color _kInkSecondary = Color(0xFF33476B);
  static const Color _kInkMuted = Color(0xFF526585);

  static const List<FontFeature> _tabularNums = [
    ui.FontFeature.tabularFigures(),
  ];

  static const BoxDecoration _kBentoCardDecoration = BoxDecoration(
    color: _kCardBg,
    borderRadius: BorderRadius.all(Radius.circular(20)),
    border: Border.fromBorderSide(
      BorderSide(color: Color(0x120A1F4D), width: 1.0),
    ),
    boxShadow: [
      BoxShadow(
        color: Color(0x0A0A1F4D),
        blurRadius: 6,
        offset: Offset(0, 2),
      ),
    ],
  );

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  DateTime get _todayDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get _isToday =>
      _selectedDate.year == _todayDate.year &&
      _selectedDate.month == _todayDate.month &&
      _selectedDate.day == _todayDate.day;

  String get _dateIso => DateFormat('yyyy-MM-dd').format(_selectedDate);

  String _formatDateLabel(DateTime date) {
    try {
      return DateFormat('EEE, d MMM yyyy', 'id_ID').format(date);
    } catch (_) {
      return DateFormat('yyyy-MM-dd').format(date);
    }
  }

  void _shiftDate(int deltaDays) {
    final candidate = _selectedDate.add(Duration(days: deltaDays));
    if (candidate.isAfter(_todayDate)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = candidate;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: _todayDate,
      helpText: 'Pilih Tanggal Rekap Absensi',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recapAsync = ref.watch(adminAttendanceRecapProvider(_dateIso));
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return ResponsivePageBody(
      builder: (context, _, hPad) => RefreshIndicator(
        color: _kBrandNavy,
        backgroundColor: _kCardBg,
        onRefresh: () async {
          ref.invalidate(adminAttendanceRecapProvider(_dateIso));
          await ref
              .read(adminAttendanceRecapProvider(_dateIso).future)
              .catchError(
                (_) => AdminAttendanceRecapData(
                  period: _dateIso,
                  totalEmployees: 0,
                  totalPresent: 0,
                  onTimeCount: 0,
                  lateCount: 0,
                  earlyLeaveCount: 0,
                  attendances: const [],
                ),
              );
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
          children: [
            _buildDateSelector(),
            const SizedBox(height: 10),
            recapAsync.when(
              loading: () => _buildLoadingState(),
              error: (err, _) {
                final msg = err is ApiException
                    ? err.userFriendlyMessage
                    : 'Gagal memuat rekap absensi karyawan.';
                return AppErrorState(
                  isCard: true,
                  title: 'Gagal Memuat Absensi',
                  message: msg,
                  retryText: 'Muat Ulang',
                  onRetry: () => ref.invalidate(
                    adminAttendanceRecapProvider(_dateIso),
                  ),
                );
              },
              data: (recap) => _buildRecapBody(
                recap: recap,
                animDuration: animDuration,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      decoration: _kBentoCardDecoration,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Row(
        children: [
          IconButton(
            key: const Key('admin_attendance_prev_day'),
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _kWellBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.chevronLeft,
                size: 17,
                color: _kInkSecondary,
              ),
            ),
            tooltip: 'Hari sebelumnya',
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            onPressed: () => _shiftDate(-1),
          ),
          Expanded(
            child: InkWell(
              key: const Key('admin_attendance_pick_date'),
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.calendar,
                          size: 14,
                          color: _kBrandNavy,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _formatDateLabel(_selectedDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _kInkPrimary,
                              fontFeatures: _tabularNums,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_isToday) ...[
                      const SizedBox(height: 1),
                      const Text(
                        'Hari Ini',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: _kBrandNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('admin_attendance_next_day'),
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _isToday ? _kCanvasBg : _kWellBg,
                borderRadius: BorderRadius.circular(11),
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.chevronRight,
                size: 17,
                color: _isToday ? const Color(0xFFCBD5E1) : _kInkSecondary,
              ),
            ),
            tooltip: 'Hari berikutnya',
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            onPressed: _isToday ? null : () => _shiftDate(1),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppSkeleton(
                height: 76,
                borderRadius: BorderRadius.all(Radius.circular(18)),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: AppSkeleton(
                height: 76,
                borderRadius: BorderRadius.all(Radius.circular(18)),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: AppSkeleton(
                height: 76,
                borderRadius: BorderRadius.all(Radius.circular(18)),
              ),
            ),
          ],
        ),
        SizedBox(height: 10),
        AppSkeleton(
          height: 220,
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ],
    );
  }

  Widget _buildRecapBody({
    required AdminAttendanceRecapData recap,
    required Duration animDuration,
  }) {
    final filtered = recap.attendances.where((item) {
      switch (_filter) {
        case _RecapFilter.all:
          return true;
        case _RecapFilter.onTime:
          return !item.isLate;
        case _RecapFilter.late:
          return item.isLate;
      }
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A. 3-Column Soft Bento Metrics Row (Tepat Waktu, Terlambat, Belum Hadir)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _RecapBentoMetricCard(
                  icon: Icons.check_circle_rounded,
                  label: 'Tepat Waktu',
                  value: '${recap.onTimeCount}',
                  accentColor: const Color(0xFF0F766E),
                  bgTop: const Color(0xFFE6FAF3),
                  bgBottom: const Color(0xFFD5F5EA),
                  borderColor: const Color(0x3010B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RecapBentoMetricCard(
                  icon: Icons.watch_later_rounded,
                  label: 'Terlambat',
                  value: '${recap.lateCount}',
                  accentColor: const Color(0xFFB45309),
                  bgTop: const Color(0xFFFEF9EC),
                  bgBottom: const Color(0xFFFEF3C7),
                  borderColor: const Color(0x30F59E0B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RecapBentoMetricCard(
                  icon: Icons.person_off_rounded,
                  label: 'Belum Hadir',
                  value: '${recap.absentCount}',
                  accentColor: _kInkMuted,
                  bgTop: const Color(0xFFF1F5FA),
                  bgBottom: const Color(0xFFE2E8F0),
                  borderColor: const Color(0x180A1F4D),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // B. Soft Bento Feed Card with Sliding Pill Segmented Filter
        Container(
          padding: const EdgeInsets.all(14),
          decoration: _kBentoCardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: _kBrandNavy,
                        ),
                        SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'Daftar Kehadiran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: _kInkPrimary,
                              letterSpacing: -0.15,
                            ),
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
                      color: const Color(0xFFEDF4FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Hadir ',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _kBrandNavy,
                          ),
                        ),
                        Text(
                          '${recap.totalPresent}/${recap.totalEmployees}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _kBrandNavy,
                            fontFeatures: _tabularNums,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildSegmentedFilterLabel(
                      target: _RecapFilter.all,
                      label: 'Semua (${recap.attendances.length})',
                      animDuration: animDuration,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSegmentedFilterLabel(
                      target: _RecapFilter.onTime,
                      label: 'Tepat (${recap.onTimeCount})',
                      animDuration: animDuration,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSegmentedFilterLabel(
                      target: _RecapFilter.late,
                      label: 'Telat (${recap.lateCount})',
                      animDuration: animDuration,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _kWellBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AppEmptyState(
                    icon: LucideIcons.clock,
                    title: _filter == _RecapFilter.all
                        ? 'Belum Ada Catatan Absensi'
                        : 'Tidak Ada Data Sesuai Filter',
                    description: _filter == _RecapFilter.all
                        ? 'Catatan presensi masuk dan pulang karyawan pada tanggal ${_formatDateLabel(_selectedDate)} akan tampil di sini.'
                        : 'Coba pilih filter Semua atau ganti tanggal untuk melihat data presensi lainnya.',
                    actionText: !_isToday ? 'Kembali ke Hari Ini' : null,
                    onAction: !_isToday
                        ? () => setState(() {
                              _selectedDate = _todayDate;
                              _filter = _RecapFilter.all;
                            })
                        : null,
                  ),
                )
              else
                Column(
                  children: [
                    for (int i = 0; i < filtered.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _AttendanceEntryRow(
                        item: filtered[i],
                        initials: extractInitials(
                          filtered[i].employeeName,
                          fallback: 'HR',
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentedFilterLabel({
    required _RecapFilter target,
    required String label,
    required Duration animDuration,
  }) {
    return BentoFilterPill(
      label: label,
      isSelected: _filter == target,
      duration: animDuration,
      onTap: () {
        if (_filter != target) {
          HapticFeedback.selectionClick();
          setState(() => _filter = target);
        }
      },
    );
  }
}

class _RecapBentoMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color bgTop;
  final Color bgBottom;
  final Color borderColor;

  const _RecapBentoMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.bgTop,
    required this.bgBottom,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(18)),
        border: Border.fromBorderSide(
          BorderSide(color: Color(0x120A1F4D), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A0A1F4D),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ModernBentoSquircleIcon(
            icon: icon,
            iconColor: accentColor,
            bgTop: bgTop,
            bgBottom: bgBottom,
            borderColor: borderColor,
            size: 30,
            iconSize: 15,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF526585),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceEntryRow extends StatelessWidget {
  final AdminAttendanceRecapItem item;
  final String initials;

  const _AttendanceEntryRow({
    required this.item,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel = item.isLate
        ? (item.lateMinutes > 0
            ? 'Terlambat ${item.lateMinutes}m'
            : 'Terlambat')
        : (item.isEarlyLeave ? 'Pulang Awal' : 'Tepat Waktu');

    final Color badgeBg = item.isLate || item.isEarlyLeave
        ? const Color(0xFFFEF3C7)
        : const Color(0xFFD5F5EA);
    final Color badgeText = item.isLate || item.isEarlyLeave
        ? const Color(0xFF92400E)
        : const Color(0xFF0F766E);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Color(0xFFE5F0FF),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0066FF),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.employeeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    Text(
                      'Masuk ${item.clockIn}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'Pulang ${item.clockOut}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkMuted,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: badgeText,
                fontFeatures: const [ui.FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
