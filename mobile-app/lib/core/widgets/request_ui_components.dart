import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import 'hr_hub_logo.dart';

String formatRequestDisplayDate(String raw, {bool isTimestamp = false}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '-';
  if (isTimestamp) {
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return trimmed;
    return DateFormat('d MMM yyyy', 'id_ID').format(parsed.toLocal());
  }
  final isoOnly = trimmed.length >= 10 ? trimmed.substring(0, 10) : trimmed;
  final parsed = DateTime.tryParse(isoOnly) ?? DateTime.tryParse(trimmed);
  if (parsed == null) return trimmed;
  return DateFormat('d MMM yyyy', 'id_ID').format(parsed);
}

String extractAttachmentFileName(String url, {String fallback = 'Lampiran'}) {
  final uri = Uri.tryParse(url.trim());
  if (uri != null && uri.pathSegments.isNotEmpty) {
    final last = uri.pathSegments.last.trim();
    if (last.isNotEmpty) return last;
  }
  return fallback;
}

bool isImageAttachmentUrl(String url) {
  final clean = url.split('?').first.toLowerCase();
  return clean.endsWith('.jpg') ||
      clean.endsWith('.jpeg') ||
      clean.endsWith('.png') ||
      clean.endsWith('.gif') ||
      clean.endsWith('.webp');
}

String requestInitialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .toList();
  if (parts.isEmpty) return 'KR';
  return parts.map((p) => p[0].toUpperCase()).join();
}

PreferredSizeWidget buildBrandAppBar({
  required String title,
  bool showPipe = false,
  double logoSize = 24,
  double titleFontSize = 18,
  List<Widget>? actions,
}) {
  return AppBar(
    backgroundColor: AppColors.surfaceCard,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1.0),
      child: Container(color: AppColors.borderSubtle, height: 1.0),
    ),
    title: Row(
      children: [
        HrHubLogo(size: logoSize),
        const SizedBox(width: 10),
        if (showPipe) ...[
          Container(width: 1, height: 16, color: AppColors.borderStrong),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.inkPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    ),
  );
}

PreferredSizeWidget buildBackTitleAppBar(
  BuildContext context, {
  required String title,
  Key? backButtonKey,
  double titleFontSize = 16,
  bool balanceTrailingSpace = false,
}) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  return AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: AppColors.surfaceCard,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    titleSpacing: 4,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1.0),
      child: Container(color: AppColors.borderSubtle, height: 1.0),
    ),
    title: Row(
      children: [
        TextButton.icon(
          key: backButtonKey,
          onPressed: () => Navigator.of(context).maybePop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.inkPrimary,
            minimumSize: const Size(44, AppDimensions.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          icon: const Icon(LucideIcons.chevronLeft, size: 20),
          label: const Text(
            'Kembali',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
        if (balanceTrailingSpace) ...[
          if (screenWidth >= 380) const SizedBox(width: 72),
        ] else
          SizedBox(width: screenWidth >= 380 ? 16 : 8),
      ],
    ),
  );
}

class ModeTabButton extends StatelessWidget {
  final String label;
  final int? badgeCount;
  final bool isSelected;
  final VoidCallback onTap;

  const ModeTabButton({
    super.key,
    required this.label,
    this.badgeCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(
          minHeight: AppDimensions.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected
                  ? AppColors.primaryContainer
                  : Colors.transparent,
              width: 2.0,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primaryContainer
                      : const Color(0xFF475569),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (badgeCount != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SoftBentoTokens {
  SoftBentoTokens._();

  static const Color canvas = Color(0xFFEEF1F6);
  static const Color track = Color(0xFFE6EBF2);
  static const Color softWell = Color(0xFFF6F8FB);
  static const Color subtleBorder = Color(0x0E0F172A);
  static const Color crispShadow = Color(0x0A0F172A);
  static const Color pillShadow = Color(0x140F172A);

  static BoxDecoration cardDecoration({
    Color color = Colors.white,
    double radius = 20,
    bool showShadow = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: subtleBorder, width: 1.0),
      boxShadow: showShadow
          ? const [
              BoxShadow(
                color: crispShadow,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ]
          : null,
    );
  }

  static BoxDecoration wellDecoration({
    Color color = softWell,
    double radius = 14,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    );
  }
}

class SoftBentoHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SoftBentoHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleText = subtitle?.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const HrHubLogo(size: 36, isSquircleCard: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (subtitleText != null && subtitleText.isNotEmpty) ...[
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 1),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkPrimary,
                      letterSpacing: -0.4,
                      height: 1.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class SoftBentoModeSwitcher extends StatelessWidget {
  final bool isApprovalSelected;
  final String approvalLabel;
  final String personalLabel;
  final int pendingBadgeCount;
  final ValueChanged<bool> onSelectApproval;

  const SoftBentoModeSwitcher({
    super.key,
    required this.isApprovalSelected,
    this.approvalLabel = 'Persetujuan Staf',
    this.personalLabel = 'Pengajuan Saya',
    this.pendingBadgeCount = 0,
    required this.onSelectApproval,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SoftBentoTokens.track,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: duration,
                curve: Curves.easeOutCubic,
                left: isApprovalSelected ? 0 : pillWidth,
                top: 0,
                bottom: 0,
                width: pillWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: const [
                      BoxShadow(
                        color: SoftBentoTokens.pillShadow,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _SoftBentoSegmentItem(
                      label: approvalLabel,
                      badgeCount: pendingBadgeCount > 0 ? pendingBadgeCount : null,
                      isSelected: isApprovalSelected,
                      duration: duration,
                      onTap: () => onSelectApproval(true),
                    ),
                  ),
                  Expanded(
                    child: _SoftBentoSegmentItem(
                      label: personalLabel,
                      isSelected: !isApprovalSelected,
                      duration: duration,
                      onTap: () => onSelectApproval(false),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SoftBentoSegmentItem extends StatelessWidget {
  final String label;
  final int? badgeCount;
  final bool isSelected;
  final Duration duration;
  final VoidCallback onTap;

  const _SoftBentoSegmentItem({
    required this.label,
    this.badgeCount,
    required this.isSelected,
    required this.duration,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primaryContainer
                        : const Color(0xFF475569),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (badgeCount != null) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFFEF3C7)
                        : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SoftBentoAddFab extends StatelessWidget {
  final Object heroTag;
  final String tooltip;
  final VoidCallback onPressed;

  const SoftBentoAddFab({
    super.key,
    required this.heroTag,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: heroTag,
      tooltip: tooltip,
      onPressed: onPressed,
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: Colors.white,
      elevation: 4,
      highlightElevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(LucideIcons.plus, size: 24),
    );
  }
}

class RequestStatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const RequestStatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class RequestListCardField extends StatelessWidget {
  final String label;
  final String value;
  final int? maxLines;
  final bool tabular;

  const RequestListCardField({
    super.key,
    required this.label,
    required this.value,
    this.maxLines,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: maxLines,
          overflow: maxLines != null ? TextOverflow.ellipsis : null,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.inkPrimary,
            height: 1.35,
            fontFeatures:
                tabular ? const [FontFeature.tabularFigures()] : null,
          ),
        ),
      ],
    );
  }
}

class StatusFilterOption {
  final String value;
  final String label;
  final int? count;
  final Color? dotColor;

  const StatusFilterOption({
    required this.value,
    required this.label,
    this.count,
    this.dotColor,
  });
}

class StatusFilterButton extends StatelessWidget {
  final String? currentFilter;
  final String? currentDate;
  final List<StatusFilterOption> options;
  final String datePickerHelpText;
  final void Function(String? status, String? date) onApply;

  const StatusFilterButton({
    super.key,
    required this.currentFilter,
    required this.currentDate,
    required this.options,
    required this.datePickerHelpText,
    required this.onApply,
  });

  Future<void> _openFilterDialog(BuildContext context) async {
    final result = await showDialog<({String? status, String? date})>(
      context: context,
      builder: (_) => _RequestFilterDialog(
        initialStatus: currentFilter,
        initialDate: currentDate,
        options: options,
        datePickerHelpText: datePickerHelpText,
      ),
    );
    if (result != null) {
      onApply(result.status, result.date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final normalizedCurrent =
        (currentFilter == null || currentFilter == 'all')
            ? 'all'
            : currentFilter!;
    final isFiltered = normalizedCurrent != 'all' ||
        (currentDate != null && currentDate!.isNotEmpty);

    return Semantics(
      button: true,
      label: 'Filter',
      child: Tooltip(
        message: 'Filter Tanggal & Status',
        child: InkWell(
          onTap: () => _openFilterDialog(context),
          borderRadius: BorderRadius.circular(13),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isFiltered
                          ? AppColors.corporateChipBg
                          : Colors.white,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isFiltered
                            ? AppColors.primaryContainer
                            : SoftBentoTokens.subtleBorder,
                      ),
                      boxShadow: isFiltered
                          ? null
                          : const [
                              BoxShadow(
                                color: SoftBentoTokens.crispShadow,
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.filter,
                      size: 17,
                      color: isFiltered
                          ? AppColors.primaryContainer
                          : AppColors.textBody,
                    ),
                  ),
                  if (isFiltered)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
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
}

class _RequestFilterDialog extends StatefulWidget {
  final String? initialStatus;
  final String? initialDate;
  final List<StatusFilterOption> options;
  final String datePickerHelpText;

  const _RequestFilterDialog({
    required this.initialStatus,
    required this.initialDate,
    required this.options,
    required this.datePickerHelpText,
  });

  @override
  State<_RequestFilterDialog> createState() => _RequestFilterDialogState();
}

class _RequestFilterDialogState extends State<_RequestFilterDialog> {
  late String _selectedStatus;
  String? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedStatus =
        (widget.initialStatus == null || widget.initialStatus == 'all')
            ? 'all'
            : widget.initialStatus!;
    _selectedDate = widget.initialDate;
  }

  String _formatDateLabel(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'Semua Tanggal';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    DateTime initial = now;
    if (_selectedDate != null && _selectedDate!.isNotEmpty) {
      initial = DateTime.tryParse(_selectedDate!) ?? now;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      helpText: widget.datePickerHelpText,
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Text(
              'Filter Pengajuan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              LucideIcons.x,
              size: 18,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tanggal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppDimensions.minTouchTarget,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedDate != null
                        ? const Color(0xFFEFF6FF)
                        : SoftBentoTokens.softWell,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedDate != null
                          ? AppColors.primaryContainer
                          : SoftBentoTokens.subtleBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.calendar,
                        size: 16,
                        color: _selectedDate != null
                            ? AppColors.primaryContainer
                            : const Color(0xFF475569),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatDateLabel(_selectedDate),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: _selectedDate != null
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: _selectedDate != null
                                ? AppColors.inkPrimary
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                      if (_selectedDate != null)
                        GestureDetector(
                          onTap: () => setState(() => _selectedDate = null),
                          child: const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(
                              LucideIcons.x,
                              size: 16,
                              color: Color(0xFF475569),
                            ),
                          ),
                        )
                      else
                        const Icon(
                          LucideIcons.chevronDown,
                          size: 16,
                          color: Color(0xFF475569),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Status',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.options.map((opt) {
                final isSelected = opt.value == _selectedStatus;
                return InkWell(
                  onTap: () => setState(() => _selectedStatus = opt.value),
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryContainer
                            : SoftBentoTokens.softWell,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryContainer
                              : SoftBentoTokens.subtleBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (opt.dotColor != null && !isSelected) ...[
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: opt.dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            opt.count != null
                                ? '${opt.label} (${opt.count})'
                                : opt.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textBody,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            Navigator.of(context).pop((status: 'all', date: null));
          },
          child: const Text(
            'Reset',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(96, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            Navigator.of(context).pop(
              (status: _selectedStatus, date: _selectedDate),
            );
          },
          child: const Text(
            'Terapkan',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class RequestTwoColumnPair extends StatelessWidget {
  final bool stack;
  final Widget left;
  final Widget right;
  final double verticalGap;
  final double horizontalGap;

  const RequestTwoColumnPair({
    super.key,
    required this.stack,
    required this.left,
    required this.right,
    this.verticalGap = 10,
    this.horizontalGap = 16,
  });

  @override
  Widget build(BuildContext context) {
    if (stack) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          SizedBox(height: verticalGap),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        SizedBox(width: horizontalGap),
        Expanded(child: right),
      ],
    );
  }
}

class PersonIdentityBlock extends StatelessWidget {
  final String label;
  final String name;
  final String? position;
  final String initials;

  const PersonIdentityBlock({
    super.key,
    required this.label,
    required this.name,
    required this.position,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.surfaceMuted,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkPrimary,
                      height: 1.25,
                    ),
                  ),
                  if (position != null && position!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      position!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        height: 1.25,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class CalendarMetaColumn extends StatelessWidget {
  final String label;
  final String value;

  const CalendarMetaColumn({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(
              LucideIcons.calendar,
              size: 15,
              color: Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class DetailMetaColumn extends StatelessWidget {
  final String label;
  final String value;
  final bool mutedValue;

  const DetailMetaColumn({
    super.key,
    required this.label,
    required this.value,
    this.mutedValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: mutedValue ? FontWeight.w500 : FontWeight.w600,
            color: mutedValue ? const Color(0xFF475569) : AppColors.inkPrimary,
            height: 1.35,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class RequestStatusBanner extends StatelessWidget {
  final String statusName;
  final String? approverName;
  final String? reasonNote;

  const RequestStatusBanner({
    super.key,
    required this.statusName,
    this.approverName,
    this.reasonNote,
  });

  static bool shouldShow({
    required String statusName,
    String? approverName,
    String? reasonNote,
  }) {
    if (statusName == 'approved') {
      return approverName != null && approverName.trim().isNotEmpty;
    }
    if (statusName == 'rejected' || statusName == 'cancelled') {
      return reasonNote != null && reasonNote.trim().isNotEmpty;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (statusName == 'approved' &&
        approverName != null &&
        approverName!.trim().isNotEmpty) {
      return _BannerTile(
        backgroundColor: AppColors.successBg,
        foregroundColor: const Color(0xFF047857),
        icon: LucideIcons.circleCheck,
        text: 'Disetujui oleh: $approverName',
        bold: true,
      );
    }

    if (statusName == 'rejected' &&
        reasonNote != null &&
        reasonNote!.trim().isNotEmpty) {
      return _BannerTile(
        backgroundColor: AppColors.dangerBg,
        foregroundColor: const Color(0xFFB91C1C),
        icon: LucideIcons.info,
        text: 'Alasan penolakan: $reasonNote',
      );
    }

    if (statusName == 'cancelled' &&
        reasonNote != null &&
        reasonNote!.trim().isNotEmpty) {
      return _BannerTile(
        backgroundColor: AppColors.surfaceMuted,
        foregroundColor: const Color(0xFF475569),
        icon: LucideIcons.circleX,
        text: 'Alasan pembatalan: $reasonNote',
      );
    }

    return const SizedBox.shrink();
  }
}

class _BannerTile extends StatelessWidget {
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String text;
  final bool bold;

  const _BannerTile({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.text,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment:
            bold ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: bold ? 0 : 1),
            child: Icon(icon, size: 16, color: foregroundColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                color: foregroundColor,
                height: bold ? null : 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showAttachmentPreviewModal(
  BuildContext context, {
  required String rawUrl,
  required Key copyButtonKey,
  String fallbackName = 'Lampiran',
}) async {
  final url = rawUrl.trim();
  final filename = extractAttachmentFileName(url, fallback: fallbackName);
  final isImg = isImageAttachmentUrl(url);

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          const Icon(
            LucideIcons.paperclip,
            size: 18,
            color: AppColors.actionAccent,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Lampiran Pengajuan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.of(dialogCtx).pop(),
            constraints: const BoxConstraints(
              minWidth: AppDimensions.minTouchTarget,
              minHeight: AppDimensions.minTouchTarget,
            ),
            icon: const Icon(
              LucideIcons.x,
              size: 18,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isImg) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        height: 140,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            LucideIcons.imageOff,
                            size: 18,
                            color: Color(0xFF475569),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pratinjau gambar tidak tersedia saat ini.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Text(
              'Nama Berkas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              filename,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Tautan Berkas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 2),
            SelectableText(
              url,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF475569),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        OutlinedButton.icon(
          key: copyButtonKey,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (!dialogCtx.mounted) return;
            Navigator.of(dialogCtx).pop();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('Tautan lampiran disalin.'),
                  backgroundColor: AppColors.inkPrimary,
                ),
              );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.actionAccent,
            side: const BorderSide(color: AppColors.borderNeutral),
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(LucideIcons.copy, size: 15),
          label: const Text(
            'Salin Tautan',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogCtx).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.actionAccent,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Tutup',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class RequestAttachmentRow extends StatelessWidget {
  final Key buttonKey;
  final Key copyButtonKey;
  final String attachmentUrl;
  final String fallbackName;

  const RequestAttachmentRow({
    super.key,
    required this.buttonKey,
    required this.copyButtonKey,
    required this.attachmentUrl,
    this.fallbackName = 'Lampiran',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Lampiran',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 6),
        Material(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            key: buttonKey,
            onTap: () => showAttachmentPreviewModal(
              context,
              rawUrl: attachmentUrl,
              copyButtonKey: copyButtonKey,
              fallbackName: fallbackName,
            ),
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppDimensions.minTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.paperclip,
                      size: 16,
                      color: AppColors.actionAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        extractAttachmentFileName(
                          attachmentUrl,
                          fallback: fallbackName,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Lihat',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.actionAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RequestStickyBottomBar extends StatelessWidget {
  final Widget child;

  const RequestStickyBottomBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Align(
          heightFactor: 1.0,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        ),
      ),
    );
  }
}

class RequestApprovalBottomBar extends StatelessWidget {
  final Key approveButtonKey;
  final Key rejectButtonKey;
  final double textScale;
  final bool isLoading;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const RequestApprovalBottomBar({
    super.key,
    required this.approveButtonKey,
    required this.rejectButtonKey,
    required this.textScale,
    required this.isLoading,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return RequestStickyBottomBar(
      child: LayoutBuilder(
        builder: (context, footerConstraints) {
          final stackActions = (footerConstraints.maxWidth / textScale) < 260;

          final rejectBtn = OutlinedButton.icon(
            key: rejectButtonKey,
            onPressed: isLoading ? null : onReject,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB91C1C),
              backgroundColor: AppColors.dangerBg,
              side: const BorderSide(color: AppColors.dangerBorder),
              minimumSize: const Size(0, AppDimensions.minTouchTarget),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(LucideIcons.x, size: 16),
            label: const Text('Tolak'),
          );

          final approveBtn = ElevatedButton.icon(
            key: approveButtonKey,
            onPressed: isLoading ? null : onApprove,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAccent,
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
            icon: isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(LucideIcons.check, size: 16),
            label: const Text('Setujui'),
          );

          if (stackActions) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                approveBtn,
                const SizedBox(height: 10),
                rejectBtn,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: rejectBtn),
              const SizedBox(width: 12),
              Expanded(child: approveBtn),
            ],
          );
        },
      ),
    );
  }
}

class RequestApprovalDialog extends StatefulWidget {
  final bool isApprove;
  final String title;
  final String description;
  final String rejectHintText;

  const RequestApprovalDialog({
    super.key,
    required this.isApprove,
    required this.title,
    required this.description,
    required this.rejectHintText,
  });

  @override
  State<RequestApprovalDialog> createState() => _RequestApprovalDialogState();
}

class _RequestApprovalDialogState extends State<RequestApprovalDialog> {
  final TextEditingController _notesController = TextEditingController();
  String? _validationError;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Icon(
            widget.isApprove ? LucideIcons.circleCheck : LucideIcons.circleX,
            color: widget.isApprove
                ? const Color(0xFF047857)
                : const Color(0xFFB91C1C),
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(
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
              widget.description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.isApprove
                  ? 'Catatan Persetujuan (Opsional):'
                  : 'Alasan Penolakan (Wajib Diisi):',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _notesController,
              maxLines: 2,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                hintText: widget.isApprove
                    ? 'Tambahkan catatan jika diperlukan...'
                    : widget.rejectHintText,
                errorText: _validationError,
                hintStyle: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF475569),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.borderNeutral),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.borderNeutral),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(
                    color: AppColors.actionAccent,
                    width: 1.5,
                  ),
                ),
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
            'Batal',
            style: TextStyle(
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.isApprove
                ? AppColors.actionAccent
                : const Color(0xFFB91C1C),
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () {
            final text = _notesController.text.trim();
            if (!widget.isApprove && text.isEmpty) {
              setState(() {
                _validationError = 'Alasan penolakan wajib diisi.';
              });
              return;
            }
            Navigator.of(context).pop(text);
          },
          child: Text(
            widget.isApprove ? 'Ya, Setujui' : 'Tolak Pengajuan',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class FormFieldLabel extends StatelessWidget {
  final String text;

  const FormFieldLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.inkPrimary,
      ),
    );
  }
}

class RequestReadOnlyOwnerField extends StatelessWidget {
  final String employeeName;

  const RequestReadOnlyOwnerField({super.key, required this.employeeName});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FormFieldLabel(text: 'Permintaan Untuk'),
        const SizedBox(height: 6),
        InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceCanvas,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderNeutral),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.borderNeutral),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  employeeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                LucideIcons.user,
                size: 18,
                color: Color(0xFF475569),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

InputDecoration requestFormInputDecoration({
  String? hintText,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  ),
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      color: Color(0xFF475569),
      fontSize: 14,
    ),
    filled: true,
    fillColor: Colors.white,
    contentPadding: contentPadding,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.borderNeutral),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: AppColors.borderNeutral),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(
        color: AppColors.actionAccent,
        width: 1.5,
      ),
    ),
  );
}

class FormDatePickerBox extends StatelessWidget {
  final Key? fieldKey;
  final String label;
  final String? valueText;
  final String? errorText;
  final VoidCallback onTap;

  const FormDatePickerBox({
    super.key,
    this.fieldKey,
    required this.label,
    required this.valueText,
    this.errorText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = valueText != null && valueText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormFieldLabel(text: label),
        const SizedBox(height: 6),
        MergeSemantics(
          child: InkWell(
            key: fieldKey,
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppDimensions.minTouchTarget,
              ),
              child: InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  errorText: errorText,
                  errorMaxLines: 2,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: AppColors.borderNeutral),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: AppColors.borderNeutral),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Color(0xFFB91C1C)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        hasValue ? valueText! : 'Pilih tanggal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              hasValue ? FontWeight.w500 : FontWeight.w400,
                          color: hasValue
                              ? AppColors.inkPrimary
                              : const Color(0xFF475569),
                          fontFeatures: hasValue
                              ? const [FontFeature.tabularFigures()]
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      LucideIcons.calendar,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;

  const DashedRoundedRectPainter({
    this.color = AppColors.borderNeutral,
    this.strokeWidth = 1.2,
    this.radius = 10,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
