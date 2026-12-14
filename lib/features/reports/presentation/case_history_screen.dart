import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../domain/report_model.dart';
import 'report_providers.dart';
import 'widgets/report_network_image.dart';

/// Halaman Riwayat Kasus Kampus untuk Mahasiswa:
/// Menampilkan transparansi kasus kehilangan & penemuan barang yang
/// berhasil ditemukan/dikembalikan maupun yang belum ditemukan sampai sekarang.
class CaseHistoryScreen extends ConsumerWidget {
  const CaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outcomeFilter = ref.watch(caseHistoryOutcomeFilterProvider);
    final typeFilter = ref.watch(caseHistoryTypeFilterProvider);
    final reportsAsync = ref.watch(caseHistoryReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Riwayat Kasus Kampus'),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(caseHistoryReportsProvider),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: reportsAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat riwayat kasus kampus...'),
            error: (e, _) => ErrorView(
              message: 'Gagal memuat riwayat kasus: $e',
              onRetry: () => ref.invalidate(caseHistoryReportsProvider),
            ),
            data: (allReports) {
              final resolvedCount = allReports
                  .where((r) => r.status == 'completed' || r.status == 'matched')
                  .length;
              final unresolvedCount = allReports
                  .where((r) => r.status == 'active' || r.status == 'closed')
                  .length;
              final successRate = allReports.isEmpty
                  ? 0
                  : ((resolvedCount / allReports.length) * 100).round();

              final filtered = allReports.where((r) {
                if (outcomeFilter == 'resolved') {
                  return r.status == 'completed' || r.status == 'matched';
                }
                if (outcomeFilter == 'unresolved') {
                  return r.status == 'active' || r.status == 'closed';
                }
                return true;
              }).toList();

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(caseHistoryReportsProvider);
                  await ref.read(caseHistoryReportsProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Banner Transparansi Mahasiswa (Neo-Brutalism Cobalt Blue)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppColors.neoBox(
                        color: AppColors.primary,
                        radius: 18,
                        borderWidth: 2,
                        shadowOffset: const Offset(4, 4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Transparansi Penyelesaian Kasus',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pantau barang temuan dan laporan kehilangan yang berhasil kembali maupun yang masih dalam pencarian.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _BannerMetric(
                                label: 'Berhasil Ketemu',
                                value: '$resolvedCount',
                              ),
                              const SizedBox(width: 8),
                              _BannerMetric(
                                label: 'Belum Ketemu',
                                value: '$unresolvedCount',
                              ),
                              const SizedBox(width: 8),
                              _BannerMetric(
                                label: 'Keberhasilan',
                                value: '$successRate%',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Filter Hasil Kasus (Single-line Neo-Brutalist Pills)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _OutcomePill(
                            label: 'Semua (${allReports.length})',
                            isSelected: outcomeFilter == 'all',
                            onTap: () => ref
                                .read(caseHistoryOutcomeFilterProvider.notifier)
                                .setOutcome('all'),
                          ),
                          const SizedBox(width: 8),
                          _OutcomePill(
                            label: 'Berhasil Ditemukan ($resolvedCount)',
                            isSelected: outcomeFilter == 'resolved',
                            onTap: () => ref
                                .read(caseHistoryOutcomeFilterProvider.notifier)
                                .setOutcome('resolved'),
                          ),
                          const SizedBox(width: 8),
                          _OutcomePill(
                            label: 'Belum Ditemukan ($unresolvedCount)',
                            isSelected: outcomeFilter == 'unresolved',
                            onTap: () => ref
                                .read(caseHistoryOutcomeFilterProvider.notifier)
                                .setOutcome('unresolved'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Filter Tipe Laporan
                    Row(
                      children: [
                        _TypeChip(
                          label: 'Semua Tipe',
                          selected: typeFilter == 'all',
                          onTap: () => ref
                              .read(caseHistoryTypeFilterProvider.notifier)
                              .setType('all'),
                        ),
                        const SizedBox(width: 8),
                        _TypeChip(
                          label: 'Kehilangan',
                          selected: typeFilter == 'lost',
                          onTap: () => ref
                              .read(caseHistoryTypeFilterProvider.notifier)
                              .setType('lost'),
                        ),
                        const SizedBox(width: 8),
                        _TypeChip(
                          label: 'Temuan',
                          selected: typeFilter == 'found',
                          onTap: () => ref
                              .read(caseHistoryTypeFilterProvider.notifier)
                              .setType('found'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 32),
                        child: EmptyState(
                          icon: Icons.history_toggle_off_rounded,
                          title: 'Belum Ada Riwayat pada Filter Ini',
                          description:
                              'Coba pilih filter hasil lain untuk melihat riwayat barang di kampus.',
                        ),
                      )
                    else
                      ...filtered.map(
                        (report) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CaseOutcomeCard(
                            report: report,
                            onTap: () => context.push('/report/${report.id}'),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BannerMetric extends StatelessWidget {
  final String label;
  final String value;

  const _BannerMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neoBorder, width: 1.6),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutcomePill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _OutcomePill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: AppColors.neoBox(
          color: isSelected ? AppColors.primary : AppColors.surface,
          radius: 999,
          borderWidth: 1.8,
          shadowOffset: const Offset(2, 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: AppColors.neoBox(
            color: selected ? AppColors.accentYellowLight : AppColors.surface,
            radius: 11,
            borderWidth: 1.8,
            shadowOffset: const Offset(2, 2),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: AppColors.neoBorder,
            ),
          ),
        ),
      ),
    );
  }
}

class _CaseOutcomeCard extends StatelessWidget {
  final ReportModel report;
  final VoidCallback onTap;

  const _CaseOutcomeCard({
    required this.report,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = report.status == 'completed';
    final isMatched = report.status == 'matched';
    final isClosed = report.status == 'closed';
    final imagePath = report.primaryImagePath;

    final Color badgeBg;
    final Color badgeFg;
    final String badgeText;
    final IconData badgeIcon;

    if (isCompleted) {
      badgeBg = AppColors.successContainer;
      badgeFg = AppColors.success;
      badgeText = 'Berhasil Ditemukan & Kembali';
      badgeIcon = Icons.check_circle_rounded;
    } else if (isMatched) {
      badgeBg = AppColors.infoContainer;
      badgeFg = AppColors.primary;
      badgeText = 'Ditemukan • Proses Serah Terima';
      badgeIcon = Icons.handshake_rounded;
    } else if (isClosed) {
      badgeBg = AppColors.errorContainer;
      badgeFg = AppColors.error;
      badgeText = 'Tidak Ditemukan (Ditutup)';
      badgeIcon = Icons.highlight_off_rounded;
    } else {
      badgeBg = AppColors.warningContainer;
      badgeFg = AppColors.warning;
      badgeText = report.isLost
          ? 'Belum Ditemukan Hingga Kini'
          : 'Menunggu Pemilik Mengklaim';
      badgeIcon = Icons.hourglass_bottom_rounded;
    }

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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                          border:
                              Border.all(color: AppColors.neoBorder, width: 1.2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(badgeIcon, size: 13, color: badgeFg),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                badgeText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: badgeFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      report.isLost ? 'KEHILANGAN' : 'TEMUAN',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color:
                            report.isLost ? AppColors.error : AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (imagePath != null && imagePath.isNotEmpty) ...[
                      Container(
                        width: 58,
                        height: 58,
                        decoration: AppColors.neoBox(
                          color: AppColors.surfaceContainerLow,
                          radius: 10,
                          borderWidth: 1.6,
                          shadowOffset: const Offset(1.5, 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ReportNetworkImage(
                          storagePath: imagePath,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            report.itemName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${report.location} • ${DateFormatter.formatDateOnly(report.incidentAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (report.adminNote != null &&
                              report.adminNote!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              report.adminNote!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.neoBorder,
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
