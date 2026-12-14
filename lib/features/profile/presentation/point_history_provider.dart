import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/point_transaction_repository.dart';
import '../domain/point_transaction_model.dart';

final pointTransactionRepositoryProvider =
    Provider<PointTransactionRepository>((ref) {
  return PointTransactionRepository();
});

/// Mengambil riwayat mutasi poin milik mahasiswa saat ini
final myPointTransactionsProvider =
    FutureProvider.autoDispose<List<PointTransactionModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return [];
  final repo = ref.watch(pointTransactionRepositoryProvider);
  return repo.fetchMyPointTransactions(user.id);
});
