import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../core/widgets/status_chip.dart';
import '../../reports/presentation/widgets/report_network_image.dart';
import 'admin_providers.dart';

class AdminActiveReportsScreen extends ConsumerStatefulWidget {
  const AdminActiveReportsScreen({super.key});

  @override
  ConsumerState<AdminActiveReportsScreen> createState() =>
      _AdminActiveReportsScreenState();
}

class _AdminActiveReportsScreenState
    extends ConsumerState<AdminActiveReportsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentFilter = ref.watch(activeReportsFilterProvider);
    final activeAsync = ref.watch(adminActiveReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Laporan Aktif Kampus'),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(adminActiveReportsProvider);
              ref.invalidate(adminStatsProvider);
            },
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      ref
                          .read(activeReportsSearchProvider.notifier)
                          .setQuery(val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama barang aktif...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(activeReportsSearchProvider.notifier)
                                    .setQuery('');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        _FilterChipTab(
                          label: 'Semua',
                          isSelected: currentFilter == 'all',
                          onTap: () => ref
                              .read(activeReportsFilterProvider.notifier)
                              .setFilter('all'),
                        ),
                        _FilterChipTab(
                          label: 'Barang Hilang',
                          isSelected: currentFilter == 'lost',
                          onTap: () => ref
                              .read(activeReportsFilterProvider.notifier)
                              .setFilter('lost'),
                        ),
                        _FilterChipTab(
                          label: 'Barang Temuan',
                          isSelected: currentFilter == 'found',
                          onTap: () => ref
                              .read(activeReportsFilterProvider.notifier)
                              .setFilter('found'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: activeAsync.when(
                loading: () =>
                    const LoadingView(message: 'Memuat laporan aktif...'),
                error: (e, _) => ErrorView(
                  message: 'Gagal memuat laporan aktif: $e',
                  onRetry: () => ref.invalidate(adminActiveReportsProvider),
                ),
                data: (reports) {
                  if (reports.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(adminActiveReportsProvider);
                        await ref.read(adminActiveReportsProvider.future);
                      },
                      child: ListView(
                        children: const [
                          SizedBox(height: 60),
                          EmptyState(
                            title: 'Belum Ada Laporan Aktif',
                            description:
                                'Laporan yang sudah disetujui admin akan muncul di daftar ini.',
                            icon: Icons.inventory_2_outlined,
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(adminActiveReportsProvider);
                      await ref.read(adminActiveReportsProvider.future);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: reports.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        final imagePath = report.primaryImagePath;

                        return InkWell(
                          onTap: () =>
                              context.push('/admin/reports/${report.id}'),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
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
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    AppStatusChip(
                                      status: report.status,
                                      reportType: report.reportType,
                                    ),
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
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (imagePath != null &&
                                        imagePath.isNotEmpty) ...[
                                      Container(
                                        width: 64,
                                        height: 64,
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
                                            'Pelapor: ${report.authorProfile?.fullName ?? 'Mahasiswa'} • ${DateFormatter.formatDate(report.incidentAt)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

class _FilterChipTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipTab({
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
