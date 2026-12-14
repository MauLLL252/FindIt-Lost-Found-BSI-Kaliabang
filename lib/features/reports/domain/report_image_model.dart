class ReportImageModel {
  final String id;
  final String reportId;
  final String storagePath;
  final bool isPrimary;
  final DateTime? createdAt;

  const ReportImageModel({
    required this.id,
    required this.reportId,
    required this.storagePath,
    this.isPrimary = false,
    this.createdAt,
  });

  factory ReportImageModel.fromJson(Map<String, dynamic> json) {
    return ReportImageModel(
      id: json['id'] as String,
      reportId: json['report_id'] as String,
      storagePath: json['storage_path'] as String,
      isPrimary: json['is_primary'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'report_id': reportId,
      'storage_path': storagePath,
      'is_primary': isPrimary,
    };
  }
}
