class LeaderboardEntryModel {
  final int rank;
  final String userId;
  final String fullName;
  final String? nim;
  final String? avatarUrl;
  final int returnedCount;
  final int points;

  const LeaderboardEntryModel({
    required this.rank,
    required this.userId,
    required this.fullName,
    this.nim,
    this.avatarUrl,
    required this.returnedCount,
    required this.points,
  });

  String get displayName {
    if (fullName.isEmpty) return 'Mahasiswa';
    final parts = fullName.trim().split(' ');
    if (parts.length > 2) {
      return '${parts[0]} ${parts[1]}';
    }
    return fullName;
  }

  factory LeaderboardEntryModel.fromJson(Map<String, dynamic> json, int rank) {
    return LeaderboardEntryModel(
      rank: rank,
      userId: json['user_id'] as String? ?? json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? 'Mahasiswa BSI',
      nim: json['nim'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      returnedCount: (json['returned_count'] as num?)?.toInt() ?? 0,
      points: (json['lifetime_earned'] as num?)?.toInt() ??
          (json['balance'] as num?)?.toInt() ??
          0,
    );
  }
}
