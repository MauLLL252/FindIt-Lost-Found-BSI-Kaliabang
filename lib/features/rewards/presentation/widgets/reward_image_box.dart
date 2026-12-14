import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../reward_providers.dart';

/// Widget reusable untuk menampilkan gambar hadiah dari Supabase Storage (`reward-images`)
/// maupun fallback ikon kartu hadiah apabila belum ada gambar / gagal dimuat.
class RewardImageBox extends ConsumerWidget {
  final String? imagePath;
  final double size;
  final double radius;

  const RewardImageBox({
    super.key,
    required this.imagePath,
    this.size = 64,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trimmed = imagePath?.trim();
    String? resolvedUrl;
    if (trimmed != null && trimmed.isNotEmpty) {
      resolvedUrl = ref.read(rewardRepositoryProvider).getPublicRewardImageUrl(trimmed);
    }

    return Container(
      width: size,
      height: size,
      decoration: AppColors.neoBox(
        color: AppColors.infoContainer,
        radius: radius,
        borderWidth: 1.8,
        shadowOffset: const Offset(2, 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: resolvedUrl != null && resolvedUrl.isNotEmpty
          ? Image.network(
              resolvedUrl,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
              errorBuilder: (_, _, _) => _fallbackIcon(),
            )
          : _fallbackIcon(),
    );
  }

  Widget _fallbackIcon() {
    return Center(
      child: Icon(
        Icons.card_giftcard_rounded,
        color: AppColors.primary,
        size: size * 0.48,
      ),
    );
  }
}
