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
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../data/overtime_models.dart';
import '../provider/overtime_provider.dart';
import 'apply_overtime_form_screen.dart';
import 'overtime_action_dialogs.dart';
import 'overtime_detail_screen.dart';

export 'overtime_action_dialogs.dart' show OvertimeStatusBadge;

class OvertimeScreen extends ConsumerWidget {
  const OvertimeScreen({super.key});

  void _openApplyOvertime(
    BuildContext context,
    WidgetRef ref, {
    OvertimeDraftModel? draft,
  }) {
    Navigator.of(context)
        .push<Object?>(
      MaterialPageRoute(
        builder: (_) => ApplyOvertimeFormScreen(initialDraft: draft),
      ),
    )
        .then((result) {
      if (!context.mounted) return;
      if (result == true) {
        ref.invalidate(myOvertimeListProvider);
        ref.invalidate(overtimeApprovalsProvider);
        ref.invalidate(localOvertimeDraftsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengajuan lembur berhasil dikirim ke atasan.'),
            backgroundColor: AppColors.successText,
          ),
        );
      } else if (result == 'draft_saved') {
        ref.invalidate(localOvertimeDraftsProvider);
      }
    });
  }

  Future<void> _deleteLocalDraft(
    BuildContext context,
    WidgetRef ref,
    OvertimeDraftModel draft,
  ) async {
    final auth = ref.read(authStateProvider);
    final rawId = auth.user?['id_users'] ?? auth.user?['id'] ?? 0;
    final userId = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0;
    if (userId <= 0) return;

    await ref.read(overtimeDraftServiceProvider).deleteDraft(userId, draft.id);
    ref.invalidate(localOvertimeDraftsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Draf lembur dihapus.'),
          backgroundColor: AppColors.inkPrimary,
        ),
      );
    }
  }

  void _openDetail(
    BuildContext context,
    WidgetRef ref,
    OvertimeRequestModel item, {
    required bool isApprovalView,
  }) {
    Navigator.of(context)
        .push<OvertimeDetailResult>(
      MaterialPageRoute(
        builder: (_) => OvertimeDetailScreen(
          item: item,
          isApprovalView: isApprovalView,
        ),
      ),
    )
        .then((result) {
      if (!context.mounted || result == null) return;
      ref.invalidate(myOvertimeListProvider);
      ref.invalidate(overtimeApprovalsProvider);
      final msg = result.message;
      if (msg == null || msg.isEmpty) return;
      final bg = result.outcome == 'rejected'
          ? AppColors.dangerText
          : AppColors.successText;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg), backgroundColor: bg));
    });
  }

  List<StatusFilterOption> _buildStatusOptions(
    AsyncValue<List<OvertimeRequestModel>>? allApprovalsAsync,
  ) {
    final list = allApprovalsAsync?.valueOrNull;
    int? countBy(OvertimeStatus status) {
      if (list == null) return null;
      final count = list.where((r) => r.status == status).length;
      return count > 0 ? count : null;
    }

    return [
      StatusFilterOption(
        value: 'all',
        label: 'Semua',
        count: (list != null && list.isNotEmpty) ? list.length : null,
      ),
      StatusFilterOption(
        value: 'pending',
        label: 'Menunggu',
        count: countBy(OvertimeStatus.pending),
        dotColor: AppColors.statusWarning,
      ),
      StatusFilterOption(
        value: 'approved',
        label: 'Disetujui',
        count: countBy(OvertimeStatus.approved),
        dotColor: AppColors.statusSuccess,
      ),
      StatusFilterOption(
        value: 'rejected',
        label: 'Ditolak',
        count: countBy(OvertimeStatus.rejected),
        dotColor: AppColors.statusDanger,
      ),
      const StatusFilterOption(
        value: 'cancelled',
        label: 'Dibatalkan',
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
                const SoftBentoHeader(title: 'Pengajuan Lembur'),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppDimensions.space24),
                      child: AppEmptyState(
                        icon: LucideIcons.shieldAlert,
                        title: 'Profil Karyawan Belum Terhubung',
                        description:
                            'Akun Anda (${auth.roleLabel}) belum terhubung dengan data karyawan.',
                        actionText: 'Kembali',
                        onAction: () => Navigator.of(context).maybePop(),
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

    final rawTab = ref.watch(overtimeViewTabProvider);
    final activeTab = canApprove ? (rawTab ?? 'approvals') : 'my-requests';
    final isApprovalView = canApprove && activeTab == 'approvals';
    final showModeSwitcher = canApprove && hasEmployeeProfile;

    final allApprovalsAsync =
        canApprove ? ref.watch(overtimeApprovalsProvider(null)) : null;
    final pendingApprovalsCount = allApprovalsAsync?.valueOrNull
            ?.where((r) => r.status == OvertimeStatus.pending)
            .length ??
        0;

    final currentFilter = ref.watch(
      isApprovalView
          ? overtimeApprovalFilterProvider
          : overtimeStatusFilterProvider,
    );
    final currentDateFilter = ref.watch(
      isApprovalView
          ? overtimeApprovalDateFilterProvider
          : overtimeDateFilterProvider,
    );
    final overtimeAsync = ref.watch(
      isApprovalView
          ? overtimeApprovalsProvider(currentFilter)
          : myOvertimeListProvider(currentFilter),
    );
    final localDrafts = isApprovalView
        ? const <OvertimeDraftModel>[]
        : (ref.watch(localOvertimeDraftsProvider).valueOrNull ??
            const <OvertimeDraftModel>[]);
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
                heroTag: 'overtime_add_fab',
                tooltip: 'Ajukan Lembur Baru',
                onPressed: () => _openApplyOvertime(context, ref),
              ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SoftBentoHeader(
                title: 'Pengajuan Lembur',
                subtitle: headerSubtitle,
              ),
              Expanded(
                child: ResponsivePageBody(
                  builder: (context, _, hPad) => RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async {
                      if (isApprovalView) {
                        ref.invalidate(overtimeApprovalsProvider);
                      } else {
                        ref.invalidate(myOvertimeListProvider);
                        ref.invalidate(localOvertimeDraftsProvider);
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
                              ref.read(overtimeViewTabProvider.notifier).state =
                                  approval ? 'approvals' : 'my-requests';
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (!isApprovalView && localDrafts.isNotEmpty) ...[
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Draf Tersimpan di Perangkat',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              Text(
                                '${localDrafts.length} draf',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (int dIdx = 0;
                              dIdx < localDrafts.length;
                              dIdx++) ...[
                            if (dIdx > 0) const SizedBox(height: 10),
                            _LocalOvertimeDraftCard(
                              draft: localDrafts[dIdx],
                              onResume: () => _openApplyOvertime(
                                context,
                                ref,
                                draft: localDrafts[dIdx],
                              ),
                              onDelete: () => _deleteLocalDraft(
                                  context, ref, localDrafts[dIdx]),
                            ),
                          ],
                          const SizedBox(height: 18),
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
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusFilterButton(
                              currentFilter: currentFilter,
                              currentDate: currentDateFilter,
                              datePickerHelpText: 'Pilih Tanggal Lembur',
                              options: _buildStatusOptions(
                                isApprovalView ? allApprovalsAsync : null,
                              ),
                              onApply: (status, date) {
                                final normalized =
                                    (status == null || status == 'all')
                                        ? null
                                        : status;
                                if (isApprovalView) {
                                  ref
                                      .read(
                                          overtimeApprovalFilterProvider.notifier)
                                      .state = normalized;
                                  ref
                                      .read(overtimeApprovalDateFilterProvider
                                          .notifier)
                                      .state = date;
                                } else {
                                  ref
                                      .read(
                                          overtimeStatusFilterProvider.notifier)
                                      .state = normalized;
                                  ref
                                      .read(overtimeDateFilterProvider.notifier)
                                      .state = date;
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        overtimeAsync.when(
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
                          error: (err, _) => AppErrorState(
                            isCard: true,
                            title: isApprovalView
                                ? 'Gagal Memuat Daftar Persetujuan Lembur'
                                : 'Gagal Memuat Riwayat Lembur',
                            message: formatApiError(err),
                            retryText: 'Coba Lagi',
                            onRetry: () => ref.invalidate(
                              isApprovalView
                                  ? overtimeApprovalsProvider
                                  : myOvertimeListProvider,
                            ),
                          ),
                          data: (rawItems) {
                            final items = currentDateFilter == null
                                ? rawItems
                                : rawItems
                                    .where((r) =>
                                        r.coversIsoDate(currentDateFilter))
                                    .toList();

                            if (items.isEmpty) {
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
                                      : LucideIcons.clock,
                                  title: isApprovalView
                                      ? 'Belum Ada Pengajuan Lembur Staf'
                                      : 'Belum Ada Pengajuan Lembur',
                                  description: isApprovalView
                                      ? (isUnfiltered
                                          ? 'Seluruh pengajuan lembur dari karyawan akan muncul di sini untuk Anda verifikasi.'
                                          : 'Tidak ada data pengajuan lembur karyawan dengan filter ini.')
                                      : (isUnfiltered
                                          ? 'Anda belum pernah mengajukan jam lembur kerja. Tekan tombol + untuk membuat pengajuan baru.'
                                          : 'Tidak ada data pengajuan lembur dengan filter ini.'),
                                  actionText:
                                      isApprovalView ? null : 'Ajukan Lembur',
                                  onAction: isApprovalView
                                      ? null
                                      : () => _openApplyOvertime(context, ref),
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (ctx, idx) {
                                final item = items[idx];
                                return _OvertimeListCard(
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

class _OvertimeListCard extends StatefulWidget {
  final OvertimeRequestModel item;
  final String fallbackEmployeeName;
  final VoidCallback onTap;

  const _OvertimeListCard({
    required this.item,
    required this.fallbackEmployeeName,
    required this.onTap,
  });

  @override
  State<_OvertimeListCard> createState() => _OvertimeListCardState();
}

class _OvertimeListCardState extends State<_OvertimeListCard> {
  bool _pressed = false;

  ({Color bg, Color fg}) _statusAvatarColors(OvertimeStatus status) {
    return switch (status) {
      OvertimeStatus.pending => (
        bg: const Color(0xFFFEF3C7),
        fg: const Color(0xFF92400E),
      ),
      OvertimeStatus.approved => (
        bg: const Color(0xFFDCFCE7),
        fg: const Color(0xFF166534),
      ),
      OvertimeStatus.rejected => (
        bg: const Color(0xFFFEE2E2),
        fg: const Color(0xFF991B1B),
      ),
      OvertimeStatus.cancelled => (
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
    final startDateText = formatRequestDisplayDate(item.date);
    final endDateText = formatRequestDisplayDate(item.effectiveEndDate);
    final sessionCount = item.effectiveItems.length;
    final summaryLabel = sessionCount > 1
        ? '${item.distinctDaysCount} hari • $sessionCount sesi • ${item.formattedDuration}'
        : item.formattedDuration;
    final overtimeTypeText = item.overtime_type?.trim();
    final avatarColors = _statusAvatarColors(item.status);

    return AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Container(
        key: Key('overtime_card_${item.id_overtime_requests}'),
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
                              if (overtimeTypeText != null &&
                                  overtimeTypeText.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  overtimeTypeText,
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
                        builder: (context, dateConstraints) {
                          final stackDates =
                              (dateConstraints.maxWidth / textScale) < 230;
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
                                stack: stackDates,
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
                              RequestListCardField(
                                label: 'Keterangan',
                                value: item.reason,
                                maxLines: 2,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OvertimeStatusBadge(status: item.status),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: SoftBentoTokens.softWell,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            summaryLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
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

class _LocalOvertimeDraftCard extends StatelessWidget {
  final OvertimeDraftModel draft;
  final VoidCallback onResume;
  final VoidCallback onDelete;

  const _LocalOvertimeDraftCard({
    required this.draft,
    required this.onResume,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final fmt = DateFormat('d MMM yyyy', 'id_ID');
    final isSameDay = draft.startDate.year == draft.endDate.year &&
        draft.startDate.month == draft.endDate.month &&
        draft.startDate.day == draft.endDate.day;
    final rangeLabel = isSameDay
        ? fmt.format(draft.startDate)
        : '${fmt.format(draft.startDate)} - ${fmt.format(draft.endDate)}';

    final configuredCount = draft.configuredDayCount;
    final totalDays = draft.daySchedules.isNotEmpty
        ? draft.daySchedules.length
        : (draft.endDate.difference(draft.startDate).inDays + 1);

    final resumeBtn = ElevatedButton.icon(
      key: ValueKey('overtime_draft_resume_${draft.id}'),
      onPressed: onResume,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10),
        minimumSize: const Size(0, AppDimensions.minTouchTarget),
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(LucideIcons.pencil, size: 15),
      label: const Text(
        'Lanjutkan',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );

    final deleteBtn = OutlinedButton.icon(
      key: ValueKey('overtime_draft_delete_${draft.id}'),
      onPressed: onDelete,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10),
        minimumSize: const Size(0, AppDimensions.minTouchTarget),
        side: const BorderSide(color: AppColors.dangerBorder),
        backgroundColor: AppColors.dangerBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(
        LucideIcons.trash2,
        size: 15,
        color: Color(0xFFB91C1C),
      ),
      label: const Text(
        'Hapus',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFFB91C1C),
        ),
      ),
    );

    return Container(
      decoration: SoftBentoTokens.cardDecoration(radius: 20),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  rangeLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const RequestStatusPill(
                label: 'Draf',
                backgroundColor: AppColors.corporateChipBg,
                textColor: AppColors.actionAccent,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: SoftBentoTokens.wellDecoration(radius: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${draft.overtimeType} • ${draft.reasonCategory} • $configuredCount/$totalDays hari diatur',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
                if (draft.reason.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    draft.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF334155),
                      height: 1.4,
                    ),
                  ),
                ],
                if (draft.attachmentName != null &&
                    draft.attachmentName!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.paperclip,
                        size: 13,
                        color: Color(0xFF475569),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Lampiran draf: ${draft.attachmentName!}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, actionConstraints) {
              if ((actionConstraints.maxWidth / textScale) < 260) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    resumeBtn,
                    const SizedBox(height: 8),
                    deleteBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: deleteBtn),
                  const SizedBox(width: 8),
                  Expanded(child: resumeBtn),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
