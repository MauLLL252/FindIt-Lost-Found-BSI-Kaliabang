import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../reports/domain/report_model.dart';
import '../../../reports/presentation/widgets/report_network_image.dart';
import '../../../reports/presentation/widgets/share_report_sheet.dart';

/// Kartu feed laporan besar di Beranda Neo-Brutalism yang menonjolkan gambar barang,
/// badge lokasi di atas gambar, stempel waktu, dan tombol aksi cepat (Klaim / Temukan).
class HomeFeedCard extends ConsumerWidget {
  final ReportModel report;
  final VoidCallback onCardTap;
  final VoidCallback onPrimaryAction;

  const HomeFeedCard({
    super.key,
    required this.report,
    required this.onCardTap,
    required this.onPrimaryAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imagePath = report.primaryImagePath;

    final isLost = report.isLost;
    final locationBadgeBg = isLost
        ? AppColors.error
        : (report.status == 'matched'
            ? AppColors.accentSky
            : AppColors.accentYellow);
    final locationBadgeFg = isLost ? Colors.white : AppColors.neoBorder;

    final primaryLabel = isLost
        ? (report.status == 'active'
            ? 'SAYA MENEMUKAN INI'
            : 'LIHAT PROGRES KASUS')
        : (report.status == 'active' || report.status == 'matched'
            ? 'KLAIM BARANG INI'
            : 'LIHAT DETAIL');

    final primaryBg = isLost ? const Color(0xFF0F766E) : AppColors.primary;
    final primaryIcon = isLost
        ? Icons.front_hand_rounded
        : Icons.verified_user_outlined;

    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 18,
        borderWidth: 2,
        shadowOffset: const Offset(4, 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCardTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large Top Image Banner with overlays
              Stack(
                children: [
                  Container(
                    height: 175,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      border: Border(
                        bottom: BorderSide(color: AppColors.neoBorder, width: 2),
                      ),
                    ),
                    child: imagePath != null && imagePath.isNotEmpty
                        ? ReportNetworkImage(
                            storagePath: imagePath,
                            fit: BoxFit.cover,
                            fallbackBuilder: (_) =>
                                _PlaceholderArtwork(report: report),
                          )
                        : _PlaceholderArtwork(report: report),
                  ),

                  // Top-Left Location Overlay Pill
                  Positioned(
                    left: 10,
                    top: 10,
                    right: 90,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: AppColors.neoBox(
                          color: locationBadgeBg,
                          radius: 8,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(1.5, 1.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isLost
                                  ? Icons.warning_amber_rounded
                                  : Icons.place_rounded,
                              size: 13,
                              color: locationBadgeFg,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${isLost ? 'HILANG' : 'DITEMUKAN'}: ${report.location.toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: locationBadgeFg,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Top-Right Category Badge (if available)
                  if (report.categoryName != null)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellowLight,
                          radius: 8,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(1.5, 1.5),
                        ),
                        child: Text(
                          report.categoryName!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      ),
                    ),

                  // Bottom-Right Time Stamp Pill
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.surface,
                        radius: 8,
                        borderWidth: 1.5,
                        shadowOffset: const Offset(1.5, 1.5),
                      ),
                      child: Text(
                        DateFormatter.timeAgo(report.incidentAt),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Card Body
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            report.itemName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppStatusChip(
                          status: report.status,
                          reportType: report.reportType,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      report.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Action Row: Primary Button + Share Box
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 44,
                            decoration: AppColors.neoBox(
                              color: primaryBg,
                              radius: 12,
                              borderWidth: 2,
                              shadowOffset: const Offset(3, 3),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: onPrimaryAction,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      primaryIcon,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        primaryLabel,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: AppColors.neoBox(
                            color: AppColors.surface,
                            radius: 12,
                            borderWidth: 2,
                            shadowOffset: const Offset(3, 3),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => showShareReportSheet(context, report),
                              child: const Icon(
                                Icons.share_outlined,
                                size: 20,
                                color: AppColors.neoBorder,
                              ),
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
        ),
      ),
    );
  }
}

class _PlaceholderArtwork extends StatelessWidget {
  final ReportModel report;

  const _PlaceholderArtwork({required this.report});

  @override
  Widget build(BuildContext context) {
    final bg = report.isLost
        ? AppColors.errorContainer
        : AppColors.infoContainer;
    final fg = report.isLost ? AppColors.error : AppColors.primary;

    return Container(
      color: bg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              padding: const EdgeInsets.all(6),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 16,
                borderWidth: 2,
                shadowOffset: const Offset(3, 3),
              ),
              child: Image.asset(
                report.isLost
                    ? AppConstants.iconLaporHilang
                    : AppConstants.iconTitipTemuan,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              report.reportCode,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
