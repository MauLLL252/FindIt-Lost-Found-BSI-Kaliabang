class PointTransactionModel {
  final String id;
  final String userId;
  final String? reportId;
  final String? redemptionId;
  final String transactionType; // 'earn_report_verified' | 'earn_returned' | 'redeem' | 'refund'
  final int points;
  final String? description;
  final String? createdBy;
  final DateTime createdAt;

  const PointTransactionModel({
    required this.id,
    required this.userId,
    this.reportId,
    this.redemptionId,
    required this.transactionType,
    required this.points,
    this.description,
    this.createdBy,
    required this.createdAt,
  });

  bool get isPositive => points > 0;

  String get formattedPoints => isPositive ? '+$points' : '$points';

  String get typeDisplay {
    switch (transactionType) {
      case 'earn_report_verified':
        return 'Laporan Temuan Terverifikasi';
      case 'earn_returned':
        return 'Barang Berhasil Dikembalikan';
      case 'redeem':
        return 'Penukaran Hadiah';
      case 'refund':
        return 'Pengembalian Poin (Refund)';
      default:
        return 'Transaksi Poin';
    }
  }

  factory PointTransactionModel.fromJson(Map<String, dynamic> json) {
    return PointTransactionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      reportId: json['report_id'] as String?,
      redemptionId: json['redemption_id'] as String?,
      transactionType: json['transaction_type'] as String? ?? 'earn_report_verified',
      points: (json['points'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}
