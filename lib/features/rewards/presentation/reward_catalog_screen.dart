import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/reward_model.dart';
import 'reward_providers.dart';
import 'widgets/reward_image_box.dart';

class RewardCatalogScreen extends ConsumerStatefulWidget {
  const RewardCatalogScreen({super.key});

  @override
  ConsumerState<RewardCatalogScreen> createState() =>
      _RewardCatalogScreenState();
}

class _RewardCatalogScreenState extends ConsumerState<RewardCatalogScreen> {
  bool _isProcessing = false;

  void _showRedeemConfirmDialog(
    BuildContext context,
    RewardModel reward,
    int userBalance,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Konfirmasi Penukaran Hadiah'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Anda akan menukarkan ${reward.pointsCost} Poin Kejujuran untuk:',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  RewardImageBox(imagePath: reward.imagePath, size: 46, radius: 10),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reward.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Biaya: ${reward.pointsCost} Poin • Sisa Saldo: ${userBalance - reward.pointsCost} Poin',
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
            ),
            const SizedBox(height: 14),
            const Text(
              'Setelah ditukar, Anda akan mendapatkan kode voucher unik untuk mengambil hadiah fisik di Loket BAAK Gedung A Lt. 1.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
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
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: _isProcessing
                ? null
                : () async {
                    Navigator.of(ctx).pop();
                    await _executeRedeem(reward);
                  },
            child: const Text('Tukarkan Poin'),
          ),
        ],
      ),
    );
  }

  Future<void> _executeRedeem(RewardModel reward) async {
    final user = ref.read(currentAuthUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi telah berakhir. Silakan login kembali.')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final repo = ref.read(rewardRepositoryProvider);
      final redemption = await repo.redeemReward(
        rewardId: reward.id,
        userId: user.id,
      );

      // Invalidate relevant states
      ref.invalidate(rewardCatalogProvider);
      ref.invalidate(myRedemptionsProvider);
      ref.invalidate(currentUserPointsProvider);

      if (mounted) {
        _showSuccessDialog(redemption.redemptionCode, reward.name);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSuccessDialog(String code, String rewardName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.successContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Penukaran Berhasil!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Anda berhasil menukarkan "$rewardName".',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  const Text(
                    'KODE VOUCHER PENGAMBILAN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    code,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tunjukkan kode voucher ini di Ruang Loket BAAK Gedung A Lt. 1 untuk mengambil hadiah fisik.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Lihat Kupon Saya',
              onPressed: () {
                Navigator.of(ctx).pop();
                context.push('/my-vouchers');
              },
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Tutup',
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(rewardCatalogProvider);
    final userPointsAsync = ref.watch(currentUserPointsProvider);

    final pointsBalance = userPointsAsync.asData?.value.balance ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Katalog Hadiah Kampus'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => context.push('/my-vouchers'),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: AppColors.neoBox(
                  color: AppColors.accentYellow,
                  radius: 10,
                  borderWidth: 1.8,
                  shadowOffset: const Offset(2, 2),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  size: 18,
                  color: AppColors.neoBorder,
                ),
              ),
            ),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(rewardCatalogProvider);
              ref.invalidate(currentUserPointsProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Saldo Header Card Neo-Brutalism
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppColors.neoBox(
                    color: AppColors.primary,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: AppColors.neoBox(
                          color: AppColors.primaryDark,
                          radius: 14,
                          borderWidth: 1.8,
                          shadowOffset: const Offset(2, 2),
                        ),
                        child: const Icon(
                          Icons.stars_rounded,
                          color: AppColors.accentYellow,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'SALDO POIN KEJUJURAN',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$pointsBalance Poin',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Kumpulkan poin dengan mengembalikan barang temuan.',
                              style:
                                  TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Title Section (tanpa terpotong!)
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pilihan Cinderamata',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => context.push('/my-vouchers'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.surface,
                          radius: 10,
                          borderWidth: 1.8,
                          shadowOffset: const Offset(2, 2),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.confirmation_number_outlined,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Kupon Saya',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

              // Catalog List
              catalogAsync.when(
                loading: () =>
                    const LoadingView(message: 'Memuat katalog hadiah...'),
                error: (e, _) => ErrorView(
                  message: 'Gagal memuat katalog: $e',
                  onRetry: () => ref.invalidate(rewardCatalogProvider),
                ),
                data: (rewards) {
                  if (rewards.isEmpty) {
                    return const EmptyState(
                      icon: Icons.redeem_outlined,
                      title: 'Katalog Belum Tersedia',
                      message:
                          'Admin kampus sedang memperbarui stok hadiah cinderamata.',
                    );
                  }

                  return Column(
                    children: rewards.map((reward) {
                      final isEnoughPoints = pointsBalance >= reward.pointsCost;
                      final isAvailable = reward.isAvailable;
                      final pointsNeeded = reward.pointsCost - pointsBalance;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RewardImageBox(
                                  imagePath: reward.imagePath,
                                  size: 70,
                                  radius: 12,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Stock badge & Points badge
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isEnoughPoints
                                                  ? AppColors.infoContainer
                                                  : AppColors.accentYellowLight,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: AppColors.neoBorder,
                                                width: 1.3,
                                              ),
                                            ),
                                            child: Text(
                                              isEnoughPoints
                                                  ? 'Poin Cukup'
                                                  : 'Butuh $pointsNeeded Poin Lagi',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.neoBorder,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            reward.stockDisplay,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        reward.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (reward.description != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          reward.description!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.stars_rounded,
                                            color: Colors.amber,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${reward.pointsCost} Poin',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            // Progress Bar if not enough
                            if (!isEnoughPoints && isAvailable) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (pointsBalance / reward.pointsCost)
                                      .clamp(0.0, 1.0),
                                  backgroundColor: AppColors.surfaceContainerLow,
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    AppColors.warning,
                                  ),
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            // Action Button
                            AppButton(
                              label: !isAvailable
                                  ? 'Stok Hadiah Habis'
                                  : isEnoughPoints
                                      ? 'Tukarkan Sekarang'
                                      : 'Poin Belum Cukup',
                              icon: isEnoughPoints && isAvailable
                                  ? const Icon(
                                      Icons.redeem_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    )
                                  : const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                              variant: isEnoughPoints && isAvailable
                                  ? AppButtonVariant.primary
                                  : AppButtonVariant.tonal,
                              onPressed: (isEnoughPoints && isAvailable && !_isProcessing)
                                  ? () => _showRedeemConfirmDialog(
                                        context,
                                        reward,
                                        pointsBalance,
                                      )
                                  : null,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Info Loket Pengambilan Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Loket Pengambilan Cinderamata',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tunjukkan Kode Kupon / QR ke Ruang BAAK Gedung A Lt. 1 ${AppConstants.campusName} pada jam operasional kerja (08.00 - 16.00 WIB) dengan membawa KTM aktif.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
