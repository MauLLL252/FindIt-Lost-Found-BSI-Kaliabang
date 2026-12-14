import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../rewards/domain/reward_redemption_model.dart';
import '../../rewards/presentation/reward_providers.dart';
import 'admin_providers.dart';

class AdminRewardQueueScreen extends ConsumerStatefulWidget {
  const AdminRewardQueueScreen({super.key});

  @override
  ConsumerState<AdminRewardQueueScreen> createState() =>
      _AdminRewardQueueScreenState();
}

class _AdminRewardQueueScreenState
    extends ConsumerState<AdminRewardQueueScreen> {
  bool _isProcessing = false;

  void _showFulfillDialog(
    BuildContext context,
    RewardRedemptionModel redemption,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Validasi & Serahkan Hadiah?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pastikan mahasiswa menunjukkan KTM asli dan kode voucher sesuai:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Penerima: ${redemption.user?.fullName ?? 'Mahasiswa'} (${redemption.user?.nim ?? '-'})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hadiah: ${redemption.reward?.name ?? 'Cinderamata'}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kode Voucher: ${redemption.redemptionCode}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Setelah diverifikasi, status kupon akan ditandai "Sudah Diambil" dan tidak dapat dibatalkan.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: _isProcessing
                ? null
                : () async {
                    Navigator.of(ctx).pop();
                    await _executeFulfill(redemption.id);
                  },
            child: const Text('Konfirmasi Penyerahan'),
          ),
        ],
      ),
    );
  }

  Future<void> _executeFulfill(String redemptionId) async {
    setState(() => _isProcessing = true);
    try {
      final repo = ref.read(rewardRepositoryProvider);
      await repo.fulfillRedemption(redemptionId: redemptionId);

      ref.invalidate(adminPendingRedemptionsProvider);
      ref.invalidate(adminStatsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hadiah berhasil diserahterimakan ke mahasiswa!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal validasi hadiah: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingRedemptionsAsync =
        ref.watch(adminPendingRedemptionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Validasi Penukaran Hadiah'),
        actions: [
          IconButton(
            tooltip: 'Kelola Stok Hadiah',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () => context.push('/admin/rewards/manage'),
          ),
          IconButton(
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(adminPendingRedemptionsProvider),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminPendingRedemptionsProvider);
          },
          child: pendingRedemptionsAsync.when(
            loading: () =>
                const LoadingView(message: 'Memuat antrean voucher...'),
            error: (e, _) => ErrorView(
              message: 'Gagal memuat: $e',
              onRetry: () => ref.invalidate(adminPendingRedemptionsProvider),
            ),
            data: (redemptions) {
              if (redemptions.isEmpty) {
                return ListView(
                  children: [
                    const SizedBox(height: 60),
                    EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Tidak Ada Antrean Penukaran',
                      message:
                          'Semua kupon hadiah mahasiswa telah diserahkan di loket.',
                      actionLabel: 'Kelola Stok Hadiah',
                      onAction: () => context.push('/admin/rewards/manage'),
                    ),
                  ],
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: redemptions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final redemption = redemptions[index];
                  final reward = redemption.reward;
                  final user = redemption.user;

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
                        // Header: Code and Date
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.infoContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                redemption.redemptionCode,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            Text(
                              DateFormatter.formatTimeAgo(redemption.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Reward name
                        Text(
                          reward?.name ?? 'Cinderamata Kampus',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Poin Ditebus: ${redemption.pointsSpent} Poin',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Student Info
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person_pin_circle_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Mahasiswa: ${user?.fullName ?? 'Mahasiswa'} (${user?.nim ?? '-'})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Fulfill Action Button
                        AppButton(
                          label: 'Validasi & Serahkan Hadiah',
                          icon: const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          isLoading: _isProcessing,
                          onPressed: () =>
                              _showFulfillDialog(context, redemption),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}
