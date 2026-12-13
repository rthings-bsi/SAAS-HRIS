import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/request_ui_components.dart';
import '../data/overtime_models.dart';

class OvertimeStatusBadge extends StatelessWidget {
  final OvertimeStatus status;

  const OvertimeStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return RequestStatusPill(
      label: status.label,
      backgroundColor: status.backgroundColor,
      textColor: status.textColor,
    );
  }
}

class CancelOvertimeDialog extends StatefulWidget {
  final OvertimeRequestModel item;

  const CancelOvertimeDialog({super.key, required this.item});

  @override
  State<CancelOvertimeDialog> createState() => _CancelOvertimeDialogState();
}

class _CancelOvertimeDialogState extends State<CancelOvertimeDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startHm =
        OvertimeRequestModel.trimHm(widget.item.start_time) ??
            widget.item.start_time;
    final endHm =
        OvertimeRequestModel.trimHm(widget.item.end_time) ??
            widget.item.end_time;

    return AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: const Row(
        children: [
          Icon(LucideIcons.circleX, color: AppColors.dangerText, size: 22),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Batalkan Lembur?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Apakah Anda yakin ingin membatalkan pengajuan lembur tanggal ${widget.item.date} ($startHm - $endHm)?',
              style: const TextStyle(fontSize: 13, color: AppColors.inkPrimary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Perhatian: Pengajuan lembur yang dibatalkan tidak dapat dikembalikan statusnya.',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF92400E),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Alasan Pembatalan (Opsional):',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: requestFormInputDecoration(
                hintText: 'Misal: Pekerjaan selesai lebih awal...',
                contentPadding: const EdgeInsets.all(10),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text(
            'Kembali',
            style: TextStyle(
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.dangerText,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            final text = _reasonController.text.trim();
            Navigator.of(context).pop(text.isNotEmpty ? text : '');
          },
          child: const Text(
            'Ya, Batalkan',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
