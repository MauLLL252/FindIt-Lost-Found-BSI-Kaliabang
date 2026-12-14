import '../../auth/domain/user_profile.dart';
import 'reward_model.dart';

class RewardRedemptionModel {
  final String id;
  final String redemptionCode;
  final String userId;
  final String rewardId;
  final int pointsSpent;
  final String status; // 'pending' | 'fulfilled' | 'cancelled'
  final String? processedBy;
  final DateTime? processedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined relations
  final RewardModel? reward;
  final UserProfile? user;

  const RewardRedemptionModel({
    required this.id,
    required this.redemptionCode,
    required this.userId,
    required this.rewardId,
    required this.pointsSpent,
    required this.status,
    this.processedBy,
    this.processedAt,
    required this.createdAt,
    required this.updatedAt,
    this.reward,
    this.user,
  });

  bool get isPending => status == 'pending';
  bool get isFulfilled => status == 'fulfilled';
  bool get isCancelled => status == 'cancelled';

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Siap Diambil';
      case 'fulfilled':
        return 'Sudah Diambil';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  factory RewardRedemptionModel.fromJson(Map<String, dynamic> json) {
    return RewardRedemptionModel(
      id: json['id'] as String,
      redemptionCode: json['redemption_code'] as String? ?? 'RWD-N/A',
      userId: json['user_id'] as String,
      rewardId: json['reward_id'] as String,
      pointsSpent: (json['points_spent'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'pending',
      processedBy: json['processed_by'] as String?,
      processedAt: json['processed_at'] != null
          ? DateTime.tryParse(json['processed_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      reward: json['rewards'] != null
          ? RewardModel.fromJson(json['rewards'] as Map<String, dynamic>)
          : null,
      user: json['profiles'] != null
          ? UserProfile.fromJson(json['profiles'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'redemption_code': redemptionCode,
      'user_id': userId,
      'reward_id': rewardId,
      'points_spent': pointsSpent,
      'status': status,
    };
  }
}
