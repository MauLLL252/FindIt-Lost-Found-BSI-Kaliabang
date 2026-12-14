import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/reward_repository.dart';
import '../domain/reward_model.dart';
import '../domain/reward_redemption_model.dart';

final rewardRepositoryProvider = Provider<RewardRepository>((ref) {
  return RewardRepository();
});

/// Mengambil katalog hadiah aktif untuk mahasiswa
final rewardCatalogProvider =
    FutureProvider.autoDispose<List<RewardModel>>((ref) async {
  final repo = ref.watch(rewardRepositoryProvider);
  return repo.fetchActiveRewards();
});

/// Mengambil riwayat kupon penukaran milik mahasiswa yang sedang login
final myRedemptionsProvider =
    FutureProvider.autoDispose<List<RewardRedemptionModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return [];
  final repo = ref.watch(rewardRepositoryProvider);
  return repo.fetchMyRedemptions(user.id);
});

/// Mengambil antrean penukaran hadiah yang perlu diserahkan oleh admin di loket
final adminPendingRedemptionsProvider =
    FutureProvider.autoDispose<List<RewardRedemptionModel>>((ref) async {
  final repo = ref.watch(rewardRepositoryProvider);
  return repo.fetchPendingRedemptions();
});

/// Mengambil seluruh hadiah untuk pengelolaan stok admin
final adminRewardsListProvider =
    FutureProvider.autoDispose<List<RewardModel>>((ref) async {
  final repo = ref.watch(rewardRepositoryProvider);
  return repo.fetchAllRewards();
});
