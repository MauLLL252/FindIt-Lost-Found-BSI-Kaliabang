import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../claims/domain/claim_model.dart';
import '../../reports/domain/report_model.dart';
import '../data/admin_repository.dart';
import '../domain/admin_stats_model.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});

/// Metrik ringkasan antrean admin
final adminStatsProvider =
    FutureProvider.autoDispose<AdminStatsModel>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchAdminStats();
});

/// Filter tipe laporan di antrean admin: 'all' | 'lost' | 'found'
class PendingReportsFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) {
    state = filter;
  }
}

final pendingReportsFilterProvider =
    NotifierProvider.autoDispose<PendingReportsFilterNotifier, String>(
  PendingReportsFilterNotifier.new,
);

/// Daftar laporan berstatus pending yang perlu dimoderasi admin
final pendingReportsQueueProvider =
    FutureProvider.autoDispose<List<ReportModel>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  final filter = ref.watch(pendingReportsFilterProvider);
  return repo.fetchPendingReports(filterType: filter);
});

/// Filter tipe laporan aktif untuk admin: 'all' | 'lost' | 'found'
class ActiveReportsFilterNotifier extends Notifier<String> {
  @override
  String build() => 'all';

  void setFilter(String filter) {
    state = filter;
  }
}

final activeReportsFilterProvider =
    NotifierProvider<ActiveReportsFilterNotifier, String>(
  ActiveReportsFilterNotifier.new,
);

/// Query pencarian laporan aktif admin
class ActiveReportsSearchNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }
}

final activeReportsSearchProvider =
    NotifierProvider<ActiveReportsSearchNotifier, String>(
  ActiveReportsSearchNotifier.new,
);

/// Daftar laporan aktif yang sudah tayang di kampus
final adminActiveReportsProvider =
    FutureProvider.autoDispose<List<ReportModel>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  final filter = ref.watch(activeReportsFilterProvider);
  final query = ref.watch(activeReportsSearchProvider);
  return repo.fetchActiveReports(filterType: filter, searchQuery: query);
});

/// Seluruh laporan untuk analitik & rekap bulanan/tahunan admin
final adminAnalyticsReportsProvider =
    FutureProvider.autoDispose<List<ReportModel>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchAllReportsForAnalytics();
});

/// Daftar klaim kepemilikan berstatus pending yang menunggu verifikasi admin
final pendingClaimsQueueProvider =
    FutureProvider.autoDispose<List<ClaimModel>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchPendingClaims();
});

/// Detail klaim untuk admin
final adminClaimDetailProvider =
    FutureProvider.autoDispose.family<ClaimModel, String>((ref, claimId) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchClaimDetails(claimId);
});

/// Daftar kode loker fisik BAAK (BOX 01..BOX 08) yang sedang terisi
final adminOccupiedLockersProvider =
    FutureProvider.autoDispose<Set<String>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchOccupiedLockers();
});

/// Peta isi loker BAAK (BOX 01..BOX 08 -> ReportModel yang menempati loker)
final adminLockerInventoryProvider =
    FutureProvider.autoDispose<Map<String, ReportModel>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchLockerInventory();
});

/// Log serah terima barang terbaru untuk Dashboard Pos BAAK
final adminRecentHandoversProvider =
    FutureProvider.autoDispose<List<HandoverLogItem>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchRecentHandovers();
});

/// Catatan serah terima shift petugas BAAK
final adminShiftNoteProvider =
    FutureProvider.autoDispose<ShiftNoteData>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  return repo.fetchLatestShiftNote();
});
