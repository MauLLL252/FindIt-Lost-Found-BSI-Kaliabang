import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/report_repository.dart';
import '../domain/report_model.dart';
import '../domain/report_update_model.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return ReportRepository(client);
});

// Explore Filter Notifiers (Riverpod 3 API)
class ExploreFilterTypeNotifier extends Notifier<String> {
  @override
  String build() => 'all'; // 'all' | 'lost' | 'found'

  void setType(String val) => state = val;
}

final exploreFilterTypeProvider =
    NotifierProvider<ExploreFilterTypeNotifier, String>(
  ExploreFilterTypeNotifier.new,
);

class ExploreSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String val) => state = val;
}

final exploreSearchQueryProvider =
    NotifierProvider<ExploreSearchQueryNotifier, String>(
  ExploreSearchQueryNotifier.new,
);

class ExploreCategoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setCategory(String? catId) => state = catId;
}

final exploreCategoryFilterProvider =
    NotifierProvider<ExploreCategoryFilterNotifier, String?>(
  ExploreCategoryFilterNotifier.new,
);

final publicReportsProvider = FutureProvider<List<ReportModel>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  final type = ref.watch(exploreFilterTypeProvider);
  final query = ref.watch(exploreSearchQueryProvider);
  final categoryId = ref.watch(exploreCategoryFilterProvider);

  return repo.fetchPublicReports(
    reportType: type,
    searchQuery: query,
    categoryId: categoryId,
  );
});

// My Reports Filter Notifier
class MyReportsFilterTypeNotifier extends Notifier<String> {
  @override
  String build() => 'all'; // 'all' | 'lost' | 'found'

  void setType(String val) => state = val;
}

final myReportsFilterTypeProvider =
    NotifierProvider<MyReportsFilterTypeNotifier, String>(
  MyReportsFilterTypeNotifier.new,
);

final userReportsProvider = FutureProvider<List<ReportModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return [];

  final repo = ref.watch(reportRepositoryProvider);
  final type = ref.watch(myReportsFilterTypeProvider);

  return repo.fetchUserReports(
    userId: user.id,
    reportType: type,
  );
});

final reportDetailProvider =
    FutureProvider.family<ReportModel, String>((ref, reportId) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.fetchReportById(reportId);
});

final reportUpdatesProvider =
    FutureProvider.family<List<ReportUpdateModel>, String>((ref, reportId) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.fetchReportUpdates(reportId);
});

// Case History Filters (User Transparansi Kasus)
class CaseHistoryOutcomeNotifier extends Notifier<String> {
  @override
  String build() => 'all'; // 'all' | 'resolved' | 'unresolved'

  void setOutcome(String val) => state = val;
}

final caseHistoryOutcomeFilterProvider =
    NotifierProvider.autoDispose<CaseHistoryOutcomeNotifier, String>(
  CaseHistoryOutcomeNotifier.new,
);

class CaseHistoryTypeNotifier extends Notifier<String> {
  @override
  String build() => 'all'; // 'all' | 'lost' | 'found'

  void setType(String val) => state = val;
}

final caseHistoryTypeFilterProvider =
    NotifierProvider.autoDispose<CaseHistoryTypeNotifier, String>(
  CaseHistoryTypeNotifier.new,
);

final caseHistoryReportsProvider =
    FutureProvider.autoDispose<List<ReportModel>>((ref) async {
  final repo = ref.watch(reportRepositoryProvider);
  final type = ref.watch(caseHistoryTypeFilterProvider);
  return repo.fetchCaseHistoryReports(reportType: type);
});
