class AdminStatsModel {
  final int pendingReportsCount;
  final int activeReportsCount;
  final int pendingClaimsCount;
  final int pendingRewardsCount;

  const AdminStatsModel({
    required this.pendingReportsCount,
    required this.activeReportsCount,
    required this.pendingClaimsCount,
    required this.pendingRewardsCount,
  });

  factory AdminStatsModel.empty() {
    return const AdminStatsModel(
      pendingReportsCount: 0,
      activeReportsCount: 0,
      pendingClaimsCount: 0,
      pendingRewardsCount: 0,
    );
  }
}
