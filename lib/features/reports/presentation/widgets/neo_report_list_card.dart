import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/report_model.dart';
import 'report_network_image.dart';

/// Kartu laporan Neo-Brutalism ringkas dengan thumbnail di kiri,
/// kode + pill status, metadata lokasi & kategori, serta tombol CTA aksi.
class NeoReportListCard extends StatelessWidget {
  final ReportModel report;
  final VoidCallback onTap;
  final String? actionLabelOverride;
  final VoidCallback? onActionTap;

  const NeoReportListCard({
    super.key,
    required this.report,
    required this.onTap,
    this.actionLabelOverride,
    this.onActionTap,
  });

  String _shortCategoryTag() {
    final cat = report.categoryName?.trim().toUpperCase();
    if (cat == null || cat.isEmpty) {
      return report.isLost ? 'HILANG' : 'TEMU';
    }
    final firstWord = cat.split(' ').first;
    return firstWord.length > 6 ? firstWord.substring(0, 6) : firstWord;
  }

  ({String label, Color bg, Color fg}) _ctaStyle() {
    if (actionLabelOverride != null) {
      return (
        label: actionLabelOverride!,
        bg: AppColors.primary,
        fg: Colors.white,
      );
    }
    if (report.isLost) {
      return (
        label: report.status == 'active' ? 'Bantu Cari' : 'Lihat Detail',
        bg: AppColors.primary,
        fg: Colors.white,
      );
    }
    if (report.status == 'active' || report.status == 'matched') {
      return (
        label: 'Klaim Barang',
        bg: AppColors.accentYellow,
        fg: AppColors.neoBorder,
      );
    }
    return (
      label: 'Lihat Detail',
      bg: AppColors.surfaceContainerLow,
      fg: AppColors.neoBorder,
    );
  }

  ({String label, Color bg, Color dot, Color fg}) _statusBadgeStyle() {
    switch (report.status.toLowerCase()) {
      case 'pending':
        return (
          label: 'Verifikasi',
          bg: AppColors.warningContainer,
          dot: AppColors.warning,
          fg: const Color(0xFF92400E),
        );
      case 'active':
        return report.isLost
            ? (
                label: 'Sedang Dicari',
                bg: const Color(0xFFFEE2E2),
                dot: AppColors.error,
                fg: const Color(0xFF991B1B),
              )
            : (
                label: 'Siap Diambil',
                bg: const Color(0xFFDCFCE7),
                dot: AppColors.success,
                fg: const Color(0xFF166534),
              );
      case 'matched':
        return (
          label: 'Ada Kecocokan',
          bg: AppColors.infoContainer,
          dot: AppColors.primary,
          fg: AppColors.primaryDark,
        );
      case 'completed':
        return (
          label: 'Selesai',
          bg: const Color(0xFFDCFCE7),
          dot: AppColors.success,
          fg: const Color(0xFF166534),
        );
      case 'rejected':
        return (
          label: 'Ditolak',
          bg: const Color(0xFFFEE2E2),
          dot: AppColors.error,
          fg: const Color(0xFF991B1B),
        );
      default:
        return (
          label: report.statusDisplay,
          bg: AppColors.surfaceContainerLow,
          dot: AppColors.textSecondary,
          fg: AppColors.textPrimary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = report.primaryImagePath;
    final badge = _statusBadgeStyle();
    final cta = _ctaStyle();

    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 16,
        borderWidth: 2,
        shadowOffset: const Offset(3.5, 3.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Thumbnail + Details
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 84x84 Thumbnail with bottom-right tag pill
                    Stack(
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: AppColors.neoBox(
                            color: report.isLost
                                ? AppColors.accentYellowLight
                                : AppColors.infoContainer,
                            radius: 12,
                            borderWidth: 1.8,
                            shadowOffset: const Offset(2, 2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: imagePath != null && imagePath.isNotEmpty
                              ? ReportNetworkImage(
                                  storagePath: imagePath,
                                  fit: BoxFit.cover,
                                  fallbackBuilder: (_) => _ThumbFallback(
                                    isLost: report.isLost,
                                  ),
                                )
                              : _ThumbFallback(isLost: report.isLost),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.neoBorder,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              _shortCategoryTag(),
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),

                    // Details Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  report.reportCode,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: report.isLost
                                        ? AppColors.primary
                                        : const Color(0xFF047857),
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badge.bg,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.neoBorder,
                                    width: 1.3,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: badge.dot,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      badge.label,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: badge.fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            report.itemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                report.isFound
                                    ? Icons.verified_user_outlined
                                    : Icons.location_on_outlined,
                                size: 13.5,
                                color: report.isFound
                                    ? AppColors.primary
                                    : AppColors.error,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  report.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 13,
                                color: AppColors.textTertiary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${DateFormatter.formatDateOnly(report.incidentAt)}'
                                  '${report.categoryName != null ? ' • ${report.categoryName!.toUpperCase()}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),

                // Bottom Strip: Description Snippet + Action Pill Button
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: onActionTap ?? onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: AppColors.neoBox(
                          color: cta.bg,
                          radius: 10,
                          borderWidth: 1.8,
                          shadowOffset: const Offset(2, 2),
                        ),
                        child: Text(
                          cta.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: cta.fg,
                          ),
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
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  final bool isLost;

  const _ThumbFallback({required this.isLost});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Image.asset(
        isLost ? AppConstants.iconLaporHilang : AppConstants.iconTitipTemuan,
        fit: BoxFit.contain,
      ),
    );
  }
}
