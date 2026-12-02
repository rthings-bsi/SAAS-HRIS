import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../data/overtime_models.dart';
import '../provider/overtime_provider.dart';
import 'apply_overtime_form_screen.dart';
import 'overtime_action_dialogs.dart';

typedef OvertimeDetailResult = ({String outcome, String? message});

class OvertimeDetailScreen extends ConsumerWidget {
  final OvertimeRequestModel item;
  final bool isApprovalView;

  const OvertimeDetailScreen({
    super.key,
    required this.item,
    this.isApprovalView = false,
  });

  String _isoDateOnly(String raw) {
    final trimmed = raw.trim();
    return trimmed.length >= 10 ? trimmed.substring(0, 10) : trimmed;
  }

  String _formatShortDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '-';
    final parsed =
        DateTime.tryParse(_isoDateOnly(trimmed)) ?? DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    return DateFormat('d MMM', 'id_ID').format(parsed);
  }

  String _resolveClockOutShortDate(
    String dayIso,
    String? clockInHm,
    String? clockOutHm,
  ) {
    if (clockInHm != null &&
        clockOutHm != null &&
        clockOutHm.compareTo(clockInHm) < 0) {
      final parsed = DateTime.tryParse(dayIso);
      if (parsed != null) {
        return DateFormat('d MMM', 'id_ID')
            .format(parsed.add(const Duration(days: 1)));
      }
    }
    return _formatShortDate(dayIso);
  }

  List<({String dayIso, List<OvertimeRequestItemModel> slots})>
      _groupItemsByDate(OvertimeRequestModel req) {
    final sorted = [...req.effectiveItems]..sort((a, b) {
        final dateCmp = _isoDateOnly(a.date).compareTo(_isoDateOnly(b.date));
        if (dateCmp != 0) return dateCmp;
        return a.start_time.compareTo(b.start_time);
      });

    final grouped = <String, List<OvertimeRequestItemModel>>{};
    for (final entry in sorted) {
      final key = _isoDateOnly(entry.date);
      grouped.putIfAbsent(key, () => []).add(entry);
    }

    return grouped.entries
        .map((e) => (dayIso: e.key, slots: e.value))
        .toList();
  }

  void _completeWithOutcome(
    BuildContext context, {
    required String outcome,
    required String message,
    required Color snackColor,
  }) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop<OvertimeDetailResult>((outcome: outcome, message: message));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), backgroundColor: snackColor));
  }

  Future<void> _handleRevise(BuildContext context, WidgetRef ref) async {
    final submitted = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => ApplyOvertimeFormScreen(existingRequest: item),
      ),
    );
    if (!context.mounted) return;
    if (submitted == true) {
      ref.invalidate(myOvertimeListProvider);
      ref.invalidate(overtimeApprovalsProvider);
      _completeWithOutcome(
        context,
        outcome: 'revised',
        message: 'Revisi pengajuan lembur berhasil disimpan.',
        snackColor: AppColors.successText,
      );
    }
  }

  Future<void> _handleCancel(BuildContext context, WidgetRef ref) async {
    final reasonResult = await showDialog<String>(
      context: context,
      builder: (_) => CancelOvertimeDialog(item: item),
    );
    if (reasonResult == null || !context.mounted) return;

    final success =
        await ref.read(overtimeActionProvider.notifier).cancelOvertime(
              id: item.id_overtime_requests,
              reason: reasonResult.isNotEmpty ? reasonResult : null,
            );
    if (!context.mounted) return;

    final actionState = ref.read(overtimeActionProvider);
    if (success) {
      _completeWithOutcome(
        context,
        outcome: 'cancelled',
        message:
            actionState.successMessage ?? 'Pengajuan lembur berhasil dibatalkan.',
        snackColor: AppColors.successText,
      );
    } else if (actionState.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(actionState.errorMessage!),
            backgroundColor: AppColors.dangerText,
          ),
        );
    }
  }

  Future<void> _handleApproval(
    BuildContext context,
    WidgetRef ref, {
    required bool isApprove,
  }) async {
    final empName =
        (item.employee_name != null && item.employee_name!.isNotEmpty)
            ? item.employee_name!
            : 'Karyawan';
    final notesResult = await showDialog<String>(
      context: context,
      builder: (_) => RequestApprovalDialog(
        isApprove: isApprove,
        title: isApprove ? 'Setujui Lembur Staf?' : 'Tolak Lembur Staf?',
        description: isApprove
            ? 'Anda akan menyetujui lembur dari $empName pada tanggal ${item.date} (${item.formattedDuration}).'
            : 'Anda akan menolak pengajuan lembur dari $empName pada tanggal ${item.date}.',
        rejectHintText: 'Tuliskan alasan penolakan lembur...',
      ),
    );
    if (notesResult == null || !context.mounted) return;

    final success =
        await ref.read(overtimeActionProvider.notifier).processApproval(
              id: item.id_overtime_requests,
              action: isApprove ? 'approved' : 'rejected',
              notes: notesResult.isNotEmpty ? notesResult : null,
            );
    if (!context.mounted) return;

    final actionState = ref.read(overtimeActionProvider);
    if (success) {
      final fallbackMsg = isApprove
          ? 'Pengajuan lembur berhasil disetujui.'
          : 'Pengajuan lembur telah ditolak.';
      _completeWithOutcome(
        context,
        outcome: isApprove ? 'approved' : 'rejected',
        message: actionState.successMessage ?? fallbackMsg,
        snackColor: isApprove ? AppColors.successText : AppColors.dangerText,
      );
    } else if (actionState.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(actionState.errorMessage!),
            backgroundColor: AppColors.dangerText,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final auth = ref.watch(authStateProvider);
    final actionState = ref.watch(overtimeActionProvider);

    final dayGroups = _groupItemsByDate(item);
    final firstIsoDate =
        dayGroups.isNotEmpty ? dayGroups.first.dayIso : _isoDateOnly(item.date);
    final lastIsoDate =
        dayGroups.isNotEmpty ? dayGroups.last.dayIso : _isoDateOnly(item.date);
    final dayContextRange = (startDate: firstIsoDate, endDate: lastIsoDate);

    final dayContextAsync = isApprovalView
        ? null
        : ref.watch(overtimeDayContextProvider(dayContextRange));
    final dayContext = dayContextAsync?.valueOrNull;

    final rawItemName = item.employee_name?.trim();
    final empName = (rawItemName != null && rawItemName.isNotEmpty)
        ? rawItemName
        : (!isApprovalView && auth.userName.isNotEmpty
            ? auth.userName
            : 'Karyawan');

    final rawItemPos = item.employee_position?.trim();
    final rawItemDept = item.employee_department?.trim();
    final String? empPos;
    if (rawItemPos != null && rawItemPos.isNotEmpty) {
      empPos = rawItemPos;
    } else if (rawItemDept != null && rawItemDept.isNotEmpty) {
      empPos = rawItemDept;
    } else if (!isApprovalView) {
      empPos = auth.jobPositionName ?? auth.departmentName;
    } else {
      empPos = null;
    }

    final rawShiftName = item.shift_name?.trim();
    final resolvedShiftName = (rawShiftName != null && rawShiftName.isNotEmpty)
        ? rawShiftName
        : (!isApprovalView ? dayContext?.shiftName?.trim() : null);
    final resolvedShiftRange = item.formattedShiftRange ??
        (!isApprovalView ? dayContext?.formattedShiftRange : null);

    final startDateLabel = formatRequestDisplayDate(item.date);
    final endDateLabel = formatRequestDisplayDate(item.effectiveEndDate);
    final requestDateLabel =
        (item.created_at != null && item.created_at!.trim().isNotEmpty)
            ? formatRequestDisplayDate(item.created_at!, isTimestamp: true)
            : startDateLabel;

    final shiftLine = [
      if (resolvedShiftName != null && resolvedShiftName.isNotEmpty)
        resolvedShiftName,
      if (resolvedShiftRange != null && resolvedShiftRange.isNotEmpty)
        resolvedShiftRange,
    ].join(' ');

    final attachmentUrl = item.attachment_url?.trim();
    final hasAttachment = attachmentUrl != null && attachmentUrl.isNotEmpty;
    final overtimeTypeValue =
        (item.overtime_type != null && item.overtime_type!.trim().isNotEmpty)
            ? item.overtime_type!.trim()
            : '-';
    final reasonCatValue = (item.reason_category != null &&
            item.reason_category!.trim().isNotEmpty)
        ? item.reason_category!.trim()
        : '-';

    final firstSlot =
        dayGroups.isNotEmpty ? dayGroups.first.slots.first : null;
    final firstHasActual = OvertimeRequestModel.trimHm(
          firstSlot?.actual_clock_in ?? item.actual_clock_in,
        ) !=
        null;
    final showOwnLoadingSkeleton = !isApprovalView &&
        dayContextAsync != null &&
        dayContextAsync.isLoading &&
        resolvedShiftName == null &&
        !firstHasActual;
    final showOwnContextError = !isApprovalView &&
        dayContextAsync != null &&
        dayContextAsync.hasError &&
        resolvedShiftName == null &&
        !firstHasActual;

    final showBanner = RequestStatusBanner.shouldShow(
      statusName: item.status.name,
      approverName: item.approver_name,
      reasonNote: item.rejected_reason,
    );
    final initials = extractInitials(empName);

    return Scaffold(
      backgroundColor: SoftBentoTokens.canvas,
      appBar: buildBackTitleAppBar(
        context,
        title: 'Rincian Pengajuan Lembur',
        backButtonKey: const Key('overtime_detail_back_btn'),
      ),
      body: ResponsivePageBody(
        compactMidPadding: false,
        builder: (context, viewportConstraints, hPad) {
          final effWidth =
              (viewportConstraints.maxWidth - (hPad * 2)) / textScale;
          final stackPairs = effWidth < 260;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: SoftBentoTokens.cardDecoration(radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stackPairs) ...[
                      DetailMetaColumn(
                        label: 'Nomor Pengajuan',
                        value: item.displayRequestNumber,
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OvertimeStatusBadge(status: item.status),
                      ),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DetailMetaColumn(
                              label: 'Nomor Pengajuan',
                              value: item.displayRequestNumber,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: OvertimeStatusBadge(status: item.status),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    DetailMetaColumn(
                      label: 'Tanggal Pengajuan',
                      value: requestDateLabel,
                    ),
                    const SizedBox(height: 16),
                    RequestTwoColumnPair(
                      stack: stackPairs,
                      left: PersonIdentityBlock(
                        label: 'Permintaan Untuk',
                        name: empName,
                        position: empPos,
                        initials: initials,
                      ),
                      right: PersonIdentityBlock(
                        label: 'Diajukan Oleh',
                        name: empName,
                        position: empPos,
                        initials: initials,
                      ),
                    ),
                    const SizedBox(height: 16),
                    RequestTwoColumnPair(
                      stack: stackPairs,
                      left: CalendarMetaColumn(
                        label: 'Tanggal Mulai',
                        value: startDateLabel,
                      ),
                      right: CalendarMetaColumn(
                        label: 'Tanggal Berakhir',
                        value: endDateLabel,
                      ),
                    ),
                    const SizedBox(height: 14),
                    RequestTwoColumnPair(
                      stack: stackPairs,
                      left: DetailMetaColumn(
                        label: 'Tipe Lembur',
                        value: overtimeTypeValue,
                      ),
                      right: DetailMetaColumn(
                        label: 'Alasan Lembur',
                        value: reasonCatValue,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DetailMetaColumn(
                      label: 'Keterangan',
                      value: item.reason,
                    ),
                    if (hasAttachment) ...[
                      const SizedBox(height: 14),
                      RequestAttachmentRow(
                        buttonKey: const Key('overtime_detail_attachment_btn'),
                        copyButtonKey:
                            const Key('overtime_attachment_copy_btn'),
                        attachmentUrl: attachmentUrl,
                        fallbackName: 'Lampiran Lembur',
                      ),
                    ],
                    if (showBanner) ...[
                      const SizedBox(height: 14),
                      RequestStatusBanner(
                        statusName: item.status.name,
                        approverName: item.approver_name,
                        reasonNote: item.rejected_reason,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                key: const Key('overtime_detail_schedule_box'),
                padding: const EdgeInsets.all(16),
                decoration: SoftBentoTokens.cardDecoration(radius: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, headerConstraints) {
                        final maxTitleWidth =
                            (headerConstraints.maxWidth - 28)
                                .clamp(80.0, headerConstraints.maxWidth);
                        return Row(
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: maxTitleWidth,
                              ),
                              child: const Text(
                                'DETAIL PENGAJUAN LEMBUR',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                  letterSpacing: 0.45,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Divider(
                                height: 1,
                                thickness: 1,
                                color: AppColors.borderSubtle,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    if (showOwnLoadingSkeleton) ...[
                      const AppSkeleton(height: 18),
                      const SizedBox(height: 10),
                      const AppSkeleton(height: 14),
                      const SizedBox(height: 14),
                    ] else ...[
                      if (showOwnContextError) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warningBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Gagal memuat jadwal shift & presensi aktual.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => ref.invalidate(
                                  overtimeDayContextProvider(dayContextRange),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.actionAccent,
                                  minimumSize: const Size(0, 44),
                                ),
                                child: const Text(
                                  'Muat Ulang',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      for (int dayIdx = 0;
                          dayIdx < dayGroups.length;
                          dayIdx++) ...[
                        if (dayIdx > 0) ...[
                          const SizedBox(height: 16),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.borderSubtle,
                          ),
                          const SizedBox(height: 16),
                        ],
                        ..._buildDayGroupWidgets(
                          group: dayGroups[dayIdx],
                          dayContext: dayContext,
                          shiftLine: shiftLine,
                          stackPairs: stackPairs,
                        ),
                      ],
                      if (item.effectiveItems.length > 1) ...[
                        const SizedBox(height: 16),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.borderSubtle,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Total Diajukan (${dayGroups.length} hari, ${item.effectiveItems.length} sesi)',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              item.formattedRequestedDurationLong,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkPrimary,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
            ),
          );
        },
      ),
      bottomNavigationBar: item.status == OvertimeStatus.pending
          ? (isApprovalView
              ? RequestApprovalBottomBar(
                  approveButtonKey: const Key('overtime_detail_approve_btn'),
                  rejectButtonKey: const Key('overtime_detail_reject_btn'),
                  textScale: textScale,
                  isLoading: actionState.isLoading,
                  onApprove: () => _handleApproval(context, ref, isApprove: true),
                  onReject: () => _handleApproval(context, ref, isApprove: false),
                )
              : _buildEmployeeBottomBar(
                  context: context,
                  ref: ref,
                  textScale: textScale,
                  isLoading: actionState.isLoading,
                ))
          : null,
    );
  }

  List<Widget> _buildDayGroupWidgets({
    required ({String dayIso, List<OvertimeRequestItemModel> slots}) group,
    required OvertimeDayContext? dayContext,
    required String shiftLine,
    required bool stackPairs,
  }) {
    final dayIso = group.dayIso;
    final slots = group.slots;
    final dayDateLabel = formatRequestDisplayDate(dayIso);
    final dayShortDate = _formatShortDate(dayIso);

    String? itemClockIn;
    String? itemClockOut;
    for (final slot in slots) {
      itemClockIn ??= OvertimeRequestModel.trimHm(slot.actual_clock_in);
      itemClockOut ??= OvertimeRequestModel.trimHm(slot.actual_clock_out);
    }
    if (dayIso == _isoDateOnly(item.date)) {
      itemClockIn ??= OvertimeRequestModel.trimHm(item.actual_clock_in);
      itemClockOut ??= OvertimeRequestModel.trimHm(item.actual_clock_out);
    }

    final resolvedDayClockIn = itemClockIn ??
        (!isApprovalView
            ? OvertimeRequestModel.trimHm(
                dayContext?.attendanceByDate[dayIso]?.clockIn,
              )
            : null);
    final resolvedDayClockOut = itemClockOut ??
        (!isApprovalView
            ? OvertimeRequestModel.trimHm(
                dayContext?.attendanceByDate[dayIso]?.clockOut,
              )
            : null);

    final actualInText = resolvedDayClockIn != null
        ? '$resolvedDayClockIn | $dayShortDate'
        : '--:--';
    final clockOutShortDate = _resolveClockOutShortDate(
      dayIso,
      resolvedDayClockIn,
      resolvedDayClockOut,
    );
    final actualOutText = resolvedDayClockOut != null
        ? '$resolvedDayClockOut | $clockOutShortDate'
        : '--:--';

    return [
      Text(
        dayDateLabel,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.inkPrimary,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      if (shiftLine.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(
          shiftLine,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
      const SizedBox(height: 14),
      const Text(
        'Kehadiran Aktual',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.inkPrimary,
        ),
      ),
      const SizedBox(height: 8),
      RequestTwoColumnPair(
        stack: stackPairs,
        left: DetailMetaColumn(
          label: 'Jam Masuk',
          value: actualInText,
          mutedValue: resolvedDayClockIn == null,
        ),
        right: DetailMetaColumn(
          label: 'Jam Keluar',
          value: actualOutText,
          mutedValue: resolvedDayClockOut == null,
        ),
      ),
      for (int sIdx = 0; sIdx < slots.length; sIdx++) ...[
        const SizedBox(height: 16),
        Text(
          'Overtime ${sIdx + 1}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        RequestTwoColumnPair(
          stack: stackPairs,
          left: DetailMetaColumn(
            label: 'Mulai Lembur',
            value:
                '${OvertimeRequestModel.trimHm(slots[sIdx].start_time) ?? slots[sIdx].start_time} | ${_formatShortDate(slots[sIdx].date)}',
          ),
          right: DetailMetaColumn(
            label: 'Lembur Berakhir',
            value:
                '${OvertimeRequestModel.trimHm(slots[sIdx].end_time) ?? slots[sIdx].end_time} | ${_formatShortDate(slots[sIdx].effectiveEndDate)}',
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Durasi diajukan ${slots[sIdx].formattedRequestedDurationLong}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ];
  }

  Widget _buildEmployeeBottomBar({
    required BuildContext context,
    required WidgetRef ref,
    required double textScale,
    required bool isLoading,
  }) {
    return RequestStickyBottomBar(
      child: LayoutBuilder(
        builder: (context, footerConstraints) {
          final stackActions = (footerConstraints.maxWidth / textScale) < 260;

          final reviseBtn = OutlinedButton.icon(
            key: const Key('overtime_detail_revise_btn'),
            onPressed: isLoading ? null : () => _handleRevise(context, ref),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.inkPrimary,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.borderNeutral),
              minimumSize: const Size(0, AppDimensions.minTouchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(LucideIcons.pencil, size: 16),
            label: const Text('Revisi'),
          );

          final cancelBtn = ElevatedButton(
            key: const Key('overtime_detail_cancel_btn'),
            onPressed: isLoading ? null : () => _handleCancel(context, ref),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerText,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, AppDimensions.minTouchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Batalkan'),
          );

          if (stackActions) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                reviseBtn,
                const SizedBox(height: 10),
                cancelBtn,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: reviseBtn),
              const SizedBox(width: 12),
              Expanded(child: cancelBtn),
            ],
          );
        },
      ),
    );
  }
}
