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
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/hr_hub_logo.dart';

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

String _initialsFromUserName(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HR';
  if (parts.length == 1) {
    return parts.first
        .substring(0, parts.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

class AdminAttendanceRecapView extends StatelessWidget {
  const AdminAttendanceRecapView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
        ),
        title: const Row(
          children: [
            HrHubLogo(size: 26),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Absensi Karyawan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      body: const AdminAttendanceRecapBody(),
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

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: LayoutBuilder(
          builder: (context, viewportConstraints) {
            final double hPad = viewportConstraints.maxWidth < 310
                ? 12
                : (viewportConstraints.maxWidth < 470
                    ? AppDimensions.space16
                    : 20);

            return RefreshIndicator(
              color: AppColors.primary,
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
                padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
                children: [
                  _buildDateSelector(),
                  const SizedBox(height: 14),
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
                    data: (recap) => _buildRecapBody(recap),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('admin_attendance_prev_day'),
            icon: const Icon(LucideIcons.chevronLeft, size: 18),
            color: AppColors.textPrimary,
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
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.calendar,
                      size: 15,
                      color: AppColors.navActive,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _formatDateLabel(_selectedDate),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (_isToday) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Hari Ini',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navActive,
                          ),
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
            icon: const Icon(LucideIcons.chevronRight, size: 18),
            color: _isToday ? AppColors.borderStrong : AppColors.textPrimary,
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
        AppSkeleton(height: 112),
        SizedBox(height: 14),
        AppSkeleton(height: 36, width: 220),
        SizedBox(height: 12),
        AppSkeleton(height: 76),
        SizedBox(height: 8),
        AppSkeleton(height: 76),
        SizedBox(height: 8),
        AppSkeleton(height: 76),
      ],
    );
  }

  Widget _buildRecapBody(AdminAttendanceRecapData recap) {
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
        // 2x2 Summary KPI Card
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _RecapKpiCell(
                      label: 'Hadir',
                      value: '${recap.totalPresent}/${recap.totalEmployees}',
                      accentColor: AppColors.navActive,
                    ),
                  ),
                  Container(width: 1, height: 64, color: AppColors.borderSubtle),
                  Expanded(
                    child: _RecapKpiCell(
                      label: 'Tepat Waktu',
                      value: '${recap.onTimeCount}',
                      accentColor: AppColors.successText,
                    ),
                  ),
                ],
              ),
              const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
              Row(
                children: [
                  Expanded(
                    child: _RecapKpiCell(
                      label: 'Terlambat',
                      value: '${recap.lateCount}',
                      accentColor: AppColors.warningText,
                    ),
                  ),
                  Container(width: 1, height: 64, color: AppColors.borderSubtle),
                  Expanded(
                    child: _RecapKpiCell(
                      label: 'Belum Hadir',
                      value: '${recap.absentCount}',
                      accentColor: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Filter Pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterPill(
                label: 'Semua (${recap.attendances.length})',
                selected: _filter == _RecapFilter.all,
                onTap: () => setState(() => _filter = _RecapFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Tepat Waktu (${recap.onTimeCount})',
                selected: _filter == _RecapFilter.onTime,
                onTap: () => setState(() => _filter = _RecapFilter.onTime),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Terlambat (${recap.lateCount})',
                selected: _filter == _RecapFilter.late,
                onTap: () => setState(() => _filter = _RecapFilter.late),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Attendance List or Empty State
        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSubtle),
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
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              children: [
                for (int i = 0; i < filtered.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFF1F5F9),
                    ),
                  _AttendanceEntryRow(
                    item: filtered[i],
                    initials: _initialsFromUserName(filtered[i].employeeName),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _RecapKpiCell extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;

  const _RecapKpiCell({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.time(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.navActive : AppColors.surfaceCard,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.navActive : AppColors.borderSubtle,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textBody,
            ),
          ),
        ),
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
        ? AppColors.warningBg
        : AppColors.successBg;
    final Color badgeText = item.isLate || item.isEarlyLeave
        ? AppColors.warningText
        : AppColors.successText;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.navActive,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.employeeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    Text(
                      'Masuk ${item.clockIn}',
                      style: AppTextStyle.time(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    Text(
                      'Pulang ${item.clockOut}',
                      style: AppTextStyle.time(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: badgeText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
