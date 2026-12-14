import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../reports/presentation/report_providers.dart';
import '../../reports/presentation/widgets/report_network_image.dart';
import 'admin_providers.dart';

class AdminReportQueueScreen extends ConsumerStatefulWidget {
  const AdminReportQueueScreen({super.key});

  @override
  ConsumerState<AdminReportQueueScreen> createState() =>
      _AdminReportQueueScreenState();
}

class _AdminReportQueueScreenState
    extends ConsumerState<AdminReportQueueScreen> {
  final Set<String> _processingIds = {};

  void _showRejectDialog(
    BuildContext context,
    String reportId,
    String itemName,
  ) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Tolak Laporan "$itemName"?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Berikan alasan penolakan yang jelas agar mahasiswa dapat memperbaiki laporan:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Contoh: Deskripsi barang tidak jelas / indikasi spam...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alasan penolakan wajib diisi!')),
                );
                return;
              }
              Navigator.of(ctx).pop();
              setState(() => _processingIds.add(reportId));
              try {
                final repo = ref.read(adminRepositoryProvider);
                await repo.rejectReport(
                  reportId: reportId,
                  rejectionNote: reason,
                );
                ref.invalidate(pendingReportsQueueProvider);
                ref.invalidate(adminStatsProvider);
                ref.invalidate(adminActiveReportsProvider);
                ref.invalidate(publicReportsProvider);
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('Laporan berhasil ditolak.'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text('Gagal menolak laporan: $e')),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _processingIds.remove(reportId));
                }
              }
            },
            child: const Text('Tolak Laporan'),
          ),
        ],
      ),
    );
  }

  Future<void> _approveReportQuick(String reportId) async {
    setState(() => _processingIds.add(reportId));
    try {
      final repo = ref.read(adminRepositoryProvider);
      await repo.approveReport(
        reportId: reportId,
        adminNote: 'Laporan disetujui admin dan aktif dipublikasikan di kampus.',
      );
      ref.invalidate(pendingReportsQueueProvider);
      ref.invalidate(adminStatsProvider);
      ref.invalidate(adminActiveReportsProvider);
      ref.invalidate(publicReportsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan berhasil disetujui dan aktif dipublikasikan!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyetujui laporan: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingIds.remove(reportId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentFilter = ref.watch(pendingReportsFilterProvider);
    final queueAsync = ref.watch(pendingReportsQueueProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Verifikasi Laporan Masuk'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(pendingReportsQueueProvider);
              ref.invalidate(adminStatsProvider);
            },
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
        child: Column(
          children: [
            // Filter Tabs Segment
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _FilterTabItem(
                      label: 'Semua',
                      isSelected: currentFilter == 'all',
                      onTap: () => ref
                          .read(pendingReportsFilterProvider.notifier)
                          .setFilter('all'),
                    ),
                    _FilterTabItem(
                      label: 'Barang Hilang',
                      isSelected: currentFilter == 'lost',
                      onTap: () => ref
                          .read(pendingReportsFilterProvider.notifier)
                          .setFilter('lost'),
                    ),
                    _FilterTabItem(
                      label: 'Barang Temuan',
                      isSelected: currentFilter == 'found',
                      onTap: () => ref
                          .read(pendingReportsFilterProvider.notifier)
                          .setFilter('found'),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),

            // Queue List
            Expanded(
              child: queueAsync.when(
                loading: () =>
                    const LoadingView(message: 'Memuat antrean laporan...'),
                error: (e, _) => ErrorView(
                  message: 'Gagal memuat antrean: $e',
                  onRetry: () => ref.invalidate(pendingReportsQueueProvider),
                ),
                data: (reports) {
                  if (reports.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(pendingReportsQueueProvider);
                        await ref.read(pendingReportsQueueProvider.future);
                      },
                      child: ListView(
                        children: [
                          const SizedBox(height: 60),
                          EmptyState(
                            title: 'Tidak Ada Antrean Laporan',
                            description: currentFilter == 'all'
                                ? 'Semua laporan mahasiswa telah diperiksa oleh admin.'
                                : 'Tidak ada laporan berstatus pending untuk kategori filter ini.',
                            icon: Icons.task_alt_rounded,
                            actionLabel:
                                currentFilter != 'all' ? 'Tampilkan Semua' : null,
                            onAction: currentFilter != 'all'
                                ? () => ref
                                    .read(pendingReportsFilterProvider.notifier)
                                    .setFilter('all')
                                : null,
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(pendingReportsQueueProvider);
                      await ref.read(pendingReportsQueueProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        final imagePath = report.primaryImagePath;

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppColors.neoBox(
                            color: AppColors.surface,
                            radius: 16,
                            borderWidth: 2,
                            shadowOffset: const Offset(3.5, 3.5),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header: Report type pill & incident time
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: report.isLost
                                          ? AppColors.errorContainer
                                          : AppColors.successContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          report.isLost
                                              ? Icons.search_rounded
                                              : Icons.front_hand_rounded,
                                          size: 13,
                                          color: report.isLost
                                              ? AppColors.error
                                              : AppColors.success,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          report.isLost
                                              ? 'KEHILANGAN'
                                              : 'PENEMUAN',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: report.isLost
                                              ? AppColors.error
                                              : AppColors.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    report.createdAt != null
                                        ? DateFormatter.formatTimeAgo(report.createdAt!)
                                        : '-',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Item details & photo preview
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (imagePath != null &&
                                      imagePath.isNotEmpty) ...[
                                    Container(
                                      width: 70,
                                      height: 70,
                                      decoration: AppColors.neoBox(
                                        color: AppColors.surfaceContainerLow,
                                        radius: 10,
                                        borderWidth: 1.6,
                                        shadowOffset: const Offset(2, 2),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: ReportNetworkImage(
                                        storagePath: imagePath,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          report.itemName,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Lokasi: ${report.location}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Waktu: ${DateFormatter.formatDate(report.incidentAt)}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // Description snippet
                              Text(
                                report.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Reporter name & Code
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline_rounded,
                                    size: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      report.authorProfile?.fullName ?? 'Mahasiswa',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    report.reportCode,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),

                              // Action Row: Reject, Approve Quick, Detail
                              Builder(
                                builder: (context) {
                                  final isProcessing =
                                      _processingIds.contains(report.id);

                                  return Row(
                                    children: [
                                      Expanded(
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            OutlinedButton.icon(
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                                color: AppColors.error,
                                              ),
                                              label: const Text(
                                                'Tolak',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.error,
                                                ),
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 38),
                                                side: const BorderSide(
                                                  color: AppColors.error,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                              ),
                                              onPressed: isProcessing
                                                  ? null
                                                  : () => _showRejectDialog(
                                                        context,
                                                        report.id,
                                                        report.itemName,
                                                      ),
                                            ),
                                            FilledButton.tonalIcon(
                                              icon: isProcessing
                                                  ? const SizedBox(
                                                      width: 14,
                                                      height: 14,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: AppColors.success,
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.check_rounded,
                                                      size: 16,
                                                      color: AppColors.success,
                                                    ),
                                              label: Text(
                                                isProcessing
                                                    ? 'Memproses...'
                                                    : 'Setujui Cepat',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                              style: FilledButton.styleFrom(
                                                minimumSize: const Size(0, 38),
                                                backgroundColor:
                                                    AppColors.successContainer,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                              ),
                                              onPressed: isProcessing
                                                  ? null
                                                  : () => _approveReportQuick(
                                                        report.id,
                                                      ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Lihat Detail Penuh',
                                        icon: const Icon(
                                          Icons.arrow_forward_rounded,
                                          color: AppColors.primary,
                                        ),
                                        onPressed: isProcessing
                                            ? null
                                            : () => context.push(
                                                  '/admin/reports/${report.id}',
                                                ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _FilterTabItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterTabItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
