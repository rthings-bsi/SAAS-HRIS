import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../../../core/widgets/responsive_page_body.dart';
import '../../auth/provider/auth_provider.dart';
import '../data/leave_models.dart';
import '../provider/leave_provider.dart';
import 'apply_leave_screen.dart';
import 'leave_action_dialogs.dart';

typedef LeaveDetailResult = ({String outcome, String? message});

class LeaveDetailScreen extends ConsumerWidget {
  final LeaveRequestModel item;
  final bool isApprovalView;

  const LeaveDetailScreen({
    super.key,
    required this.item,
    this.isApprovalView = false,
  });

  DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final isoOnly = trimmed.length >= 10 ? trimmed.substring(0, 10) : trimmed;
    return DateTime.tryParse(isoOnly) ?? DateTime.tryParse(trimmed);
  }

  void _completeWithOutcome(
    BuildContext context, {
    required String outcome,
    required String message,
    required Color snackColor,
  }) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop<LeaveDetailResult>((outcome: outcome, message: message));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), backgroundColor: snackColor));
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
        title: isApprove ? 'Setujui Cuti Staf?' : 'Tolak Cuti Staf?',
        description: isApprove
            ? 'Anda akan menyetujui pengajuan ${item.leave_type_name} dari $empName selama ${item.total_days} hari (${item.start_date} s/d ${item.end_date}).'
            : 'Anda akan menolak pengajuan ${item.leave_type_name} dari $empName (${item.start_date} s/d ${item.end_date}).',
        rejectHintText: 'Tuliskan alasan penolakan cuti...',
      ),
    );
    if (notesResult == null || !context.mounted) return;

    final success =
        await ref.read(leaveActionProvider.notifier).processApproval(
              id: item.id_leave_requests,
              action: isApprove ? 'approved' : 'rejected',
              notes: notesResult.isNotEmpty ? notesResult : null,
            );
    if (!context.mounted) return;

    final actionState = ref.read(leaveActionProvider);
    if (success) {
      final fallbackMsg = isApprove
          ? 'Pengajuan cuti berhasil disetujui.'
          : 'Pengajuan cuti telah ditolak.';
      _completeWithOutcome(
        context,
        outcome: isApprove ? 'approved' : 'rejected',
        message: actionState.successMessage ?? fallbackMsg,
        snackColor:
            isApprove ? const Color(0xFF047857) : const Color(0xFFB91C1C),
      );
    } else if (actionState.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(actionState.errorMessage!),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final auth = ref.watch(authStateProvider);
    final actionState = ref.watch(leaveActionProvider);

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
    } else if (item.employee_nik != null &&
        item.employee_nik!.trim().isNotEmpty) {
      empPos = item.employee_nik!.trim();
    } else {
      empPos = null;
    }

    final startDateLabel = formatRequestDisplayDate(item.start_date);
    final rawEndDate =
        item.end_date.trim().isNotEmpty ? item.end_date : item.start_date;
    final endDateLabel = formatRequestDisplayDate(rawEndDate);
    final requestDateLabel =
        (item.created_at != null && item.created_at!.trim().isNotEmpty)
            ? formatRequestDisplayDate(item.created_at!, isTimestamp: true)
            : startDateLabel;

    final parsedStart = _parseDate(item.start_date);
    final parsedEnd = _parseDate(rawEndDate) ?? parsedStart;
    final int? workingDays = (parsedStart != null && parsedEnd != null)
        ? calculateWorkingDays(parsedStart, parsedEnd)
        : null;
    final periodSummary = startDateLabel == endDateLabel
        ? startDateLabel
        : '$startDateLabel - $endDateLabel';

    final resolvedAttachmentUrl = item.resolvedAttachmentUrl;
    final showBanner = RequestStatusBanner.shouldShow(
      statusName: item.status.name,
      approverName: item.approver_name,
      reasonNote: item.rejection_note,
    );
    final showManagerActions =
        isApprovalView && item.status == LeaveStatus.pending;
    final initials = extractInitials(empName);

    return Scaffold(
      backgroundColor: SoftBentoTokens.canvas,
      appBar: buildBackTitleAppBar(
        context,
        title: 'Rincian Pengajuan Cuti',
        backButtonKey: const Key('leave_detail_back_btn'),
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
                decoration: SoftBentoTokens.cardDecoration(radius: 12),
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
                        child: LeaveStatusBadge(status: item.status),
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
                            child: LeaveStatusBadge(status: item.status),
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
                        label: 'Jenis Cuti',
                        value: item.leave_type_name,
                      ),
                      right: DetailMetaColumn(
                        label: 'Kategori Upah',
                        value: item.categoryLabel,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DetailMetaColumn(
                      label: 'Keterangan',
                      value: item.reason.isNotEmpty ? item.reason : '-',
                    ),
                    if (resolvedAttachmentUrl != null) ...[
                      const SizedBox(height: 14),
                      RequestAttachmentRow(
                        buttonKey: const Key('leave_detail_attachment_btn'),
                        copyButtonKey: const Key('leave_attachment_copy_btn'),
                        attachmentUrl: resolvedAttachmentUrl,
                        fallbackName: 'Lampiran Cuti',
                      ),
                    ],
                    if (showBanner) ...[
                      const SizedBox(height: 14),
                      RequestStatusBanner(
                        statusName: item.status.name,
                        approverName: item.approver_name,
                        reasonNote: item.rejection_note,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                key: const Key('leave_detail_summary_box'),
                padding: const EdgeInsets.all(16),
                decoration: SoftBentoTokens.cardDecoration(radius: 12),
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
                                'DETAIL PENGAJUAN CUTI',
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
                    Text(
                      periodSummary,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.leave_type_name} (${item.categoryLabel})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 14),
                    RequestTwoColumnPair(
                      stack: stackPairs,
                      left: DetailMetaColumn(
                        label: 'Durasi Kalender',
                        value: '${item.total_days} hari',
                      ),
                      right: DetailMetaColumn(
                        label: 'Hari Kerja Efektif',
                        value: workingDays != null
                            ? '$workingDays hari kerja'
                            : '-',
                      ),
                    ),
                    if (item.approver_name != null &&
                        item.approver_name!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DetailMetaColumn(
                        label: 'Ditinjau Oleh',
                        value: item.approver_name!.trim(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            ),
          );
        },
      ),
      bottomNavigationBar: showManagerActions
          ? RequestApprovalBottomBar(
              approveButtonKey: const Key('leave_detail_approve_btn'),
              rejectButtonKey: const Key('leave_detail_reject_btn'),
              textScale: textScale,
              isLoading: actionState.isLoading,
              onApprove: () => _handleApproval(context, ref, isApprove: true),
              onReject: () => _handleApproval(context, ref, isApprove: false),
            )
          : null,
    );
  }
}
