class UserPoints {
  final String userId;
  final int balance;
  final int lifetimeEarned;
  final DateTime? updatedAt;

  const UserPoints({
    required this.userId,
    this.balance = 0,
    this.lifetimeEarned = 0,
    this.updatedAt,
  });

  factory UserPoints.fromJson(Map<String, dynamic> json) {
    return UserPoints(
      userId: json['user_id'] as String,
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      lifetimeEarned: (json['lifetime_earned'] as num?)?.toInt() ?? 0,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'balance': balance,
      'lifetime_earned': lifetimeEarned,
    };
  }
}
