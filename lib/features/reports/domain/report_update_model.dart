class ReportUpdateModel {
  final String id;
  final String reportId;
  final String? oldStatus;
  final String newStatus;
  final String? note;
  final String? changedBy;
  final DateTime? createdAt;

  const ReportUpdateModel({
    required this.id,
    required this.reportId,
    this.oldStatus,
    required this.newStatus,
    this.note,
    this.changedBy,
    this.createdAt,
  });

  factory ReportUpdateModel.fromJson(Map<String, dynamic> json) {
    return ReportUpdateModel(
      id: json['id'] as String,
      reportId: json['report_id'] as String,
      oldStatus: json['old_status'] as String?,
      newStatus: json['new_status'] as String? ?? 'pending',
      note: json['note'] as String?,
      changedBy: json['changed_by'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'report_id': reportId,
      'old_status': oldStatus,
      'new_status': newStatus,
      'note': note,
      'changed_by': changedBy,
    };
  }
}
