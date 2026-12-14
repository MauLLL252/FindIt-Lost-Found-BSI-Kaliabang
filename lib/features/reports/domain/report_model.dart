import '../../auth/domain/user_profile.dart';
import 'report_image_model.dart';

class ReportModel {
  final String id;
  final String reportCode;
  final String userId;
  final String reportType; // 'lost' | 'found'
  final String itemName;
  final String? categoryId;
  final String? categoryName;
  final String description;
  final String location;
  final DateTime incidentAt;
  final String status; // 'pending' | 'active' | 'matched' | 'completed' | 'rejected' | 'closed'
  final String? adminNote;
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final DateTime? searchStartedAt;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<ReportImageModel> images;
  final UserProfile? authorProfile;

  /// Kode loker penyimpanan barang (admin-only, contoh: 'BOX 03')
  final String? lockerCode;

  /// Catatan rahasia untuk validasi klaim (admin-only)
  final String? secretNote;

  /// ID laporan yang dicocokkan (lost ↔ found)
  final String? linkedReportId;

  const ReportModel({
    required this.id,
    required this.reportCode,
    required this.userId,
    required this.reportType,
    required this.itemName,
    this.categoryId,
    this.categoryName,
    required this.description,
    required this.location,
    required this.incidentAt,
    this.status = 'pending',
    this.adminNote,
    this.verifiedBy,
    this.verifiedAt,
    this.searchStartedAt,
    this.completedAt,
    this.createdAt,
    this.updatedAt,
    this.images = const [],
    this.authorProfile,
    this.lockerCode,
    this.secretNote,
    this.linkedReportId,
  });

  bool get isLost => reportType.toLowerCase() == 'lost';
  bool get isFound => reportType.toLowerCase() == 'found';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isActive => status.toLowerCase() == 'active';
  bool get isMatched => status.toLowerCase() == 'matched';
  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isClosed => status.toLowerCase() == 'closed';
  bool get isRejected => status.toLowerCase() == 'rejected';

  String get statusDisplay {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu Verifikasi';
      case 'active':
        return isLost ? 'Sedang Dicari' : 'Tersedia';
      case 'matched':
        return 'Ada Kecocokan';
      case 'completed':
        return 'Selesai';
      case 'rejected':
        return 'Ditolak';
      case 'closed':
        return 'Ditutup';
      default:
        return status;
    }
  }

  String? get primaryImagePath {
    if (images.isEmpty) return null;
    final primary = images.firstWhere(
      (img) => img.isPrimary,
      orElse: () => images.first,
    );
    return primary.storagePath;
  }

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    List<ReportImageModel> parsedImages = [];
    if (json['report_images'] != null && json['report_images'] is List) {
      parsedImages = (json['report_images'] as List)
          .map((item) => ReportImageModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    String? catName;
    if (json['categories'] != null && json['categories'] is Map) {
      catName = json['categories']['name'] as String?;
    }

    UserProfile? author;
    if (json['profiles'] != null && json['profiles'] is Map) {
      author = UserProfile.fromJson(json['profiles'] as Map<String, dynamic>);
    }

    return ReportModel(
      id: json['id'] as String,
      reportCode: json['report_code'] as String? ?? 'N/A',
      userId: json['user_id'] as String,
      reportType: json['report_type'] as String? ?? 'lost',
      itemName: json['item_name'] as String? ?? 'Barang',
      categoryId: json['category_id'] as String?,
      categoryName: catName,
      description: json['description'] as String? ?? '',
      location: json['location'] as String? ?? '',
      incidentAt: json['incident_at'] != null
          ? DateTime.parse(json['incident_at'] as String).toLocal()
          : DateTime.now(),
      status: json['status'] as String? ?? 'pending',
      adminNote: json['admin_note'] as String?,
      verifiedBy: json['verified_by'] as String?,
      verifiedAt: json['verified_at'] != null
          ? DateTime.tryParse(json['verified_at'] as String)?.toLocal()
          : null,
      searchStartedAt: json['search_started_at'] != null
          ? DateTime.tryParse(json['search_started_at'] as String)?.toLocal()
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)?.toLocal()
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)?.toLocal()
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)?.toLocal()
          : null,
      images: parsedImages,
      authorProfile: author,
      lockerCode: json['locker_code'] as String?,
      secretNote: json['secret_note'] as String?,
      linkedReportId: json['linked_report_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'report_code': reportCode,
      'user_id': userId,
      'report_type': reportType,
      'item_name': itemName,
      'category_id': categoryId,
      'description': description,
      'location': location,
      'incident_at': incidentAt.toUtc().toIso8601String(),
      'status': status,
    };
  }
}
