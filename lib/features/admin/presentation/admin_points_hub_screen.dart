import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../leaderboard/presentation/leaderboard_providers.dart';
import '../../rewards/presentation/reward_providers.dart';
import '../domain/admin_stats_model.dart';
import 'admin_providers.dart';

class AdminPointsHubScreen extends ConsumerWidget {
  const AdminPointsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats =
        ref.watch(adminStatsProvider).asData?.value ?? AdminStatsModel.empty();
    final lbAsync = ref.watch(leaderboardListProvider);
    final pendingRedemptionsAsync = ref.watch(adminPendingRedemptionsProvider);

    final lbEntries = lbAsync.asData?.value ?? [];
    final pendingRedemptions = pendingRedemptionsAsync.asData?.value ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const FindItLogo(size: 32, withHardShadow: false),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellow,
                          radius: 6,
                          borderWidth: 1.4,
                          shadowOffset: const Offset(1, 1),
                        ),
                        child: const Text(
                          'SUPERADMIN',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Poin, Hadiah & Rekap',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.neoBorder),
            onPressed: () {
              ref.invalidate(adminStatsProvider);
              ref.invalidate(leaderboardListProvider);
              ref.invalidate(adminPendingRedemptionsProvider);
            },
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminStatsProvider);
              ref.invalidate(leaderboardListProvider);
              ref.invalidate(adminPendingRedemptionsProvider);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. Hero Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.secondaryContainer,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.stars_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'APRESIASI KEJUJURAN CIVITAS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: AppColors.neoBox(
                              color: AppColors.accentYellow,
                              radius: 6,
                              borderWidth: 1.4,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: Text(
                              '${stats.pendingRewardsCount} VOUCHER PENDING',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        lbEntries.isNotEmpty
                            ? 'Peringkat #1: ${lbEntries.first.fullName} (${lbEntries.first.points} Pts)'
                            : 'Kelola Hadiah & Penukaran Poin Mahasiswa',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Validasi kode kupon mahasiswa di loket BAAK dan kelola stok hadiah kampus.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Menu Manajemen Poin & Analitik
                _HubActionCard(
                  icon: Icons.redeem_rounded,
                  iconBg: AppColors.accentYellowLight,
                  title: 'Validasi Penukaran Voucher',
                  subtitle:
                      'Verifikasi kupon hadiah mahasiswa yang menunggu diambil',
                  badgeText: pendingRedemptions.isNotEmpty
                      ? '${pendingRedemptions.length} Antrean'
                      : null,
                  badgeColor: AppColors.warning,
                  onTap: () => context.push('/admin/rewards'),
                ),
                const SizedBox(height: 12),

                _HubActionCard(
                  icon: Icons.inventory_2_outlined,
                  iconBg: AppColors.infoContainer,
                  title: 'Kelola Katalog & Stok Hadiah',
                  subtitle: 'Tambah hadiah baru, atur poin tukar & stok barang',
                  onTap: () => context.push('/admin/rewards/manage'),
                ),
                const SizedBox(height: 12),

                _HubActionCard(
                  icon: Icons.bar_chart_rounded,
                  iconBg: AppColors.successContainer,
                  title: 'Rekap & Statistik Kasus Kampus',
                  subtitle:
                      'Grafik laporan hilang & ditemukan per bulan/tahun',
                  onTap: () => context.push('/admin/analytics'),
                ),
                const SizedBox(height: 18),

                // 3. Top 5 Pahlawan Kejujuran List
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(3.5, 3.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 18,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Top 5 Pahlawan Kejujuran',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/leaderboard'),
                            child: const Text(
                              'Semua →',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (lbEntries.isEmpty)
                        const Text(
                          'Belum ada data kontributor poin kejujuran.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        )
                      else
                        ...lbEntries.take(5).map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: AppColors.neoBox(
                                color: entry.rank == 1
                                    ? AppColors.accentYellowLight
                                    : AppColors.surfaceContainerLow,
                                radius: 12,
                                borderWidth: 1.5,
                                shadowOffset: const Offset(1.5, 1.5),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    '#${entry.rank}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      entry.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${entry.points} Pts • ${entry.returnedCount} brg',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HubActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _HubActionCard({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppColors.neoBox(
                    color: iconBg,
                    radius: 12,
                    borderWidth: 1.6,
                    shadowOffset: const Offset(2, 2),
                  ),
                  child: Icon(icon, size: 22, color: AppColors.neoBorder),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor ?? AppColors.warning,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.neoBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      badgeText!,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.neoBorder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
