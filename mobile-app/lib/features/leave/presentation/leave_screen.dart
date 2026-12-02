import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../data/leave_models.dart';
import '../provider/leave_provider.dart';
import 'apply_leave_screen.dart';
import 'leave_action_dialogs.dart';
import 'leave_detail_screen.dart';

export 'leave_action_dialogs.dart' show LeaveStatusBadge;

class LeaveScreen extends ConsumerWidget {
  const LeaveScreen({super.key});

  Future<void> _openApplyLeave(BuildContext context, WidgetRef ref) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (context) => const ApplyLeaveScreen()),
    );
    if (created == true) {
      ref.invalidate(leaveBalanceProvider);
      ref.invalidate(leaveMyRequestsProvider);
      ref.invalidate(leaveApprovalsProvider);
    }
  }

  void _openDetail(
    BuildContext context,
    WidgetRef ref,
    LeaveRequestModel item, {
    required bool isApprovalView,
  }) {
    Navigator.of(context)
        .push<LeaveDetailResult>(
      MaterialPageRoute(
        builder: (_) => LeaveDetailScreen(
          item: item,
          isApprovalView: isApprovalView,
        ),
      ),
    )
        .then((result) {
      if (!context.mounted || result == null) return;
      ref.invalidate(leaveApprovalsProvider);
      ref.invalidate(leaveMyRequestsProvider);
      ref.invalidate(leaveBalanceProvider);
      final msg = result.message;
      if (msg == null || msg.isEmpty) return;
      final bg = result.outcome == 'rejected'
          ? const Color(0xFFB91C1C)
          : const Color(0xFF047857);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));
    });
  }

  bool _matchesLeaveDate(LeaveRequestModel item, String dateFilter) {
    final start = item.start_date.length >= 10
        ? item.start_date.substring(0, 10)
        : item.start_date;
    final end = item.end_date.length >= 10
        ? item.end_date.substring(0, 10)
        : item.end_date;
    if (start.isEmpty) return false;
    final effectiveEnd = end.isNotEmpty ? end : start;
    return start.compareTo(dateFilter) <= 0 &&
        effectiveEnd.compareTo(dateFilter) >= 0;
  }

  List<StatusFilterOption> _buildStatusOptions(
    AsyncValue<List<LeaveRequestModel>> allAsync,
  ) {
    final list = allAsync.valueOrNull ?? const <LeaveRequestModel>[];
    int countBy(LeaveStatus status) =>
        list.where((r) => r.status == status).length;
    int? nz(int count) => count > 0 ? count : null;

    return [
      StatusFilterOption(
        value: 'all',
        label: 'Semua',
        count: nz(list.length),
      ),
      StatusFilterOption(
        value: 'pending',
        label: 'Menunggu',
        count: nz(countBy(LeaveStatus.pending)),
        dotColor: AppColors.statusWarning,
      ),
      StatusFilterOption(
        value: 'approved',
        label: 'Disetujui',
        count: nz(countBy(LeaveStatus.approved)),
        dotColor: AppColors.statusSuccess,
      ),
      StatusFilterOption(
        value: 'rejected',
        label: 'Ditolak',
        count: nz(countBy(LeaveStatus.rejected)),
        dotColor: AppColors.statusDanger,
      ),
      StatusFilterOption(
        value: 'cancelled',
        label: 'Dibatalkan',
        count: nz(countBy(LeaveStatus.cancelled)),
        dotColor: AppColors.textMuted,
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final canApprove = auth.canApproveRequests;
    final hasEmployeeProfile = auth.user == null || auth.hasEmployeeProfile;

    if (auth.user != null && !canApprove && !hasEmployeeProfile) {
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
                const SoftBentoHeader(title: 'Pengajuan Cuti'),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.space24),
                      child: AppEmptyState(
                        icon: LucideIcons.calendarCheck2,
                        title: 'Profil Karyawan Belum Terhubung',
                        description:
                            'Akun Anda (${auth.roleLabel}) belum terhubung dengan data karyawan.',
                        actionText: 'Keluar & Ganti Akun',
                        onAction: () =>
                            ref.read(authStateProvider.notifier).logout(),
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

    final rawTab = ref.watch(leaveViewTabProvider);
    final activeTab = canApprove ? (rawTab ?? 'approvals') : 'my-requests';
    final isApprovalView = canApprove && activeTab == 'approvals';
    final showModeSwitcher = canApprove && hasEmployeeProfile;

    final allApprovalsAsync =
        canApprove ? ref.watch(leaveApprovalsProvider(null)) : null;
    final pendingApprovalsCount = allApprovalsAsync?.valueOrNull
            ?.where((r) => r.status == LeaveStatus.pending)
            .length ??
        0;

    final currentFilter = ref.watch(
      isApprovalView ? leaveApprovalFilterProvider : leaveStatusFilterProvider,
    );
    final currentDateFilter = ref.watch(
      isApprovalView
          ? leaveApprovalDateFilterProvider
          : leaveDateFilterProvider,
    );
    final requestsAsync = ref.watch(
      isApprovalView
          ? leaveApprovalsProvider(currentFilter)
          : leaveMyRequestsProvider(currentFilter),
    );
    final allForCountsAsync = isApprovalView
        ? allApprovalsAsync!
        : ref.watch(leaveMyRequestsProvider(null));

    final fallbackEmployeeName = isApprovalView
        ? 'Karyawan'
        : (auth.userName.trim().isNotEmpty ? auth.userName.trim() : 'Karyawan');

    final headerSubtitle = auth.user != null
        ? (auth.userName.trim().isNotEmpty
            ? '${auth.userName.trim()} · ${auth.roleLabel}'
            : auth.roleLabel)
        : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: SoftBentoTokens.canvas,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: SoftBentoTokens.canvas,
        floatingActionButton: isApprovalView
            ? null
            : SoftBentoAddFab(
                heroTag: 'leave_add_fab',
                tooltip: 'Ajukan Cuti / Izin',
                onPressed: () => _openApplyLeave(context, ref),
              ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SoftBentoHeader(
                title: 'Pengajuan Cuti',
                subtitle: headerSubtitle,
              ),
              Expanded(
                child: ResponsivePageBody(
                  builder: (context, _, hPad) => RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      if (isApprovalView) {
                        ref.invalidate(leaveApprovalsProvider);
                      } else {
                        ref.invalidate(leaveBalanceProvider);
                        ref.invalidate(leaveMyRequestsProvider);
                      }
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 108),
                      children: [
                        if (showModeSwitcher) ...[
                          SoftBentoModeSwitcher(
                            isApprovalSelected: activeTab == 'approvals',
                            pendingBadgeCount: pendingApprovalsCount,
                            onSelectApproval: (approval) {
                              ref.read(leaveViewTabProvider.notifier).state =
                                  approval ? 'approvals' : 'my-requests';
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                isApprovalView
                                    ? 'Daftar Permohonan Staf'
                                    : 'Riwayat Pengajuan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusFilterButton(
                              currentFilter: currentFilter,
                              currentDate: currentDateFilter,
                              datePickerHelpText: 'Pilih Tanggal Cuti / Izin',
                              options: _buildStatusOptions(allForCountsAsync),
                              onApply: (status, date) {
                                final normalized =
                                    (status == null || status == 'all')
                                        ? null
                                        : status;
                                if (isApprovalView) {
                                  ref
                                      .read(
                                          leaveApprovalFilterProvider.notifier)
                                      .state = normalized;
                                  ref
                                      .read(leaveApprovalDateFilterProvider
                                          .notifier)
                                      .state = date;
                                } else {
                                  ref
                                      .read(leaveStatusFilterProvider.notifier)
                                      .state = normalized;
                                  ref
                                      .read(leaveDateFilterProvider.notifier)
                                      .state = date;
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        requestsAsync.when(
                          loading: () => const Column(
                            children: [
                              AppSkeleton(
                                height: 180,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20)),
                              ),
                              SizedBox(height: 12),
                              AppSkeleton(
                                height: 180,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20)),
                              ),
                              SizedBox(height: 12),
                              AppSkeleton(
                                height: 180,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20)),
                              ),
                            ],
                          ),
                          error: (error, _) => AppErrorState(
                            isCard: true,
                            title: isApprovalView
                                ? 'Gagal Memuat Daftar Persetujuan Cuti'
                                : 'Gagal Memuat Riwayat Cuti',
                            message: formatApiError(error),
                            retryText: 'Coba Lagi',
                            onRetry: () => ref.invalidate(
                              isApprovalView
                                  ? leaveApprovalsProvider(currentFilter)
                                  : leaveMyRequestsProvider(currentFilter),
                            ),
                          ),
                          data: (rawRequests) {
                            final requests = currentDateFilter == null
                                ? rawRequests
                                : rawRequests
                                    .where((r) =>
                                        _matchesLeaveDate(r, currentDateFilter))
                                    .toList();

                            if (requests.isEmpty) {
                              final isUnfiltered = currentFilter == null &&
                                  currentDateFilter == null;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 32,
                                ),
                                decoration:
                                    SoftBentoTokens.cardDecoration(radius: 20),
                                child: AppEmptyState(
                                  icon: isApprovalView
                                      ? LucideIcons.clipboardList
                                      : LucideIcons.calendar,
                                  title: isApprovalView
                                      ? 'Belum Ada Pengajuan Cuti Staf'
                                      : 'Belum Ada Pengajuan',
                                  description: isApprovalView
                                      ? (isUnfiltered
                                          ? 'Seluruh permohonan cuti dan izin yang diajukan karyawan akan muncul di sini untuk Anda tinjau.'
                                          : 'Tidak ada permohonan cuti karyawan dengan filter ini.')
                                      : (isUnfiltered
                                          ? 'Anda belum pernah mengajukan cuti atau izin. Tekan tombol + untuk membuat pengajuan baru.'
                                          : 'Tidak ada pengajuan cuti dengan filter ini.'),
                                  actionText: (!isApprovalView && isUnfiltered)
                                      ? 'Ajukan Cuti'
                                      : null,
                                  onAction: (!isApprovalView && isUnfiltered)
                                      ? () => _openApplyLeave(context, ref)
                                      : null,
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: requests.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final item = requests[index];
                                return _LeaveListCard(
                                  item: item,
                                  fallbackEmployeeName: fallbackEmployeeName,
                                  onTap: () => _openDetail(
                                    context,
                                    ref,
                                    item,
                                    isApprovalView: isApprovalView,
                                  ),
                                );
                              },
                            );
                          },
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
}

class _LeaveListCard extends StatefulWidget {
  final LeaveRequestModel item;
  final String fallbackEmployeeName;
  final VoidCallback onTap;

  const _LeaveListCard({
    required this.item,
    required this.fallbackEmployeeName,
    required this.onTap,
  });

  @override
  State<_LeaveListCard> createState() => _LeaveListCardState();
}

class _LeaveListCardState extends State<_LeaveListCard> {
  bool _pressed = false;

  ({Color bg, Color fg}) _statusAvatarColors(LeaveStatus status) {
    return switch (status) {
      LeaveStatus.pending => (
        bg: const Color(0xFFFEF3C7),
        fg: const Color(0xFF92400E),
      ),
      LeaveStatus.approved => (
        bg: const Color(0xFFDCFCE7),
        fg: const Color(0xFF166534),
      ),
      LeaveStatus.rejected => (
        bg: const Color(0xFFFEE2E2),
        fg: const Color(0xFF991B1B),
      ),
      LeaveStatus.cancelled => (
        bg: const Color(0xFFE2E8F0),
        fg: const Color(0xFF475569),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final rawEmpName = item.employee_name?.trim();
    final displayName = (rawEmpName != null && rawEmpName.isNotEmpty)
        ? rawEmpName
        : widget.fallbackEmployeeName;
    final startDateText = formatRequestDisplayDate(item.start_date);
    final rawEndDate =
        item.end_date.trim().isNotEmpty ? item.end_date : item.start_date;
    final endDateText = formatRequestDisplayDate(rawEndDate);
    final avatarColors = _statusAvatarColors(item.status);

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Container(
        key: Key('leave_card_${item.id_leave_requests}'),
        decoration: SoftBentoTokens.cardDecoration(radius: 20),
        child: Semantics(
          button: true,
          label:
              'Buka rincian pengajuan ${item.displayRequestNumber}, status ${item.status.label}',
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (active) {
                if (_pressed != active) {
                  setState(() => _pressed = active);
                }
              },
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: avatarColors.bg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            requestInitialsOf(displayName),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: avatarColors.fg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.displayRequestNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkPrimary,
                                  letterSpacing: -0.2,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (item.leave_type_name.trim().isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  item.leave_type_name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 17,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: SoftBentoTokens.wellDecoration(radius: 14),
                      child: LayoutBuilder(
                        builder: (context, bodyConstraints) {
                          final stackPairs =
                              (bodyConstraints.maxWidth / textScale) < 230;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RequestListCardField(
                                label: 'Permintaan Untuk',
                                value: displayName,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 10),
                              RequestTwoColumnPair(
                                stack: stackPairs,
                                horizontalGap: 12,
                                left: RequestListCardField(
                                  label: 'Tanggal Mulai',
                                  value: startDateText,
                                  tabular: true,
                                ),
                                right: RequestListCardField(
                                  label: 'Tanggal Berakhir',
                                  value: endDateText,
                                  tabular: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              RequestTwoColumnPair(
                                stack: stackPairs,
                                horizontalGap: 12,
                                left: RequestListCardField(
                                  label: 'Jenis Cuti',
                                  value: item.leave_type_name,
                                  maxLines: 1,
                                ),
                                right: RequestListCardField(
                                  label: 'Durasi',
                                  value: '${item.total_days} hari',
                                  tabular: true,
                                ),
                              ),
                              const SizedBox(height: 10),
                              RequestListCardField(
                                label: 'Keterangan',
                                value:
                                    item.reason.isNotEmpty ? item.reason : '-',
                                maxLines: 2,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: LeaveStatusBadge(status: item.status),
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
