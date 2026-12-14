import '../../auth/domain/user_profile.dart';
import '../../reports/domain/report_model.dart';

class ClaimModel {
  final String id;
  final String reportId;
  final String claimantId;
  final String proofDescription;
  final String? proofStoragePath;
  final String status; // 'pending' | 'approved' | 'rejected' | 'completed'
  final String? adminNote;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined relations
  final ReportModel? report;
  final UserProfile? claimant;
  final UserProfile? reviewer;

  const ClaimModel({
    required this.id,
    required this.reportId,
    required this.claimantId,
    required this.proofDescription,
    this.proofStoragePath,
    required this.status,
    this.adminNote,
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
    required this.updatedAt,
    this.report,
    this.claimant,
    this.reviewer,
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isCompleted => status == 'completed';

  String get statusDisplay {
    switch (status) {
      case 'pending':
        return 'Menunggu Pemeriksaan';
      case 'approved':
        return 'Disetujui';
      case 'rejected':
        return 'Ditolak';
      case 'completed':
        return 'Selesai';
      default:
        return status;
    }
  }

  factory ClaimModel.fromJson(Map<String, dynamic> json) {
    return ClaimModel(
      id: json['id'] as String,
      reportId: json['report_id'] as String,
      claimantId: json['claimant_id'] as String,
      proofDescription: json['proof_description'] as String? ?? '',
      proofStoragePath: json['proof_storage_path'] as String?,
      status: json['status'] as String? ?? 'pending',
      adminNote: json['admin_note'] as String?,
      reviewedBy: json['reviewed_by'] as String?,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      report: json['reports'] != null
          ? ReportModel.fromJson(json['reports'] as Map<String, dynamic>)
          : null,
      claimant: json['claimant'] != null
          ? UserProfile.fromJson(json['claimant'] as Map<String, dynamic>)
          : null,
      reviewer: json['reviewer'] != null
          ? UserProfile.fromJson(json['reviewer'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'report_id': reportId,
      'claimant_id': claimantId,
      'proof_description': proofDescription,
      if (proofStoragePath != null) 'proof_storage_path': proofStoragePath,
      'status': status,
      if (adminNote != null) 'admin_note': adminNote,
      if (reviewedBy != null) 'reviewed_by': reviewedBy,
      if (reviewedAt != null) 'reviewed_at': reviewedAt!.toIso8601String(),
    };
  }
}
