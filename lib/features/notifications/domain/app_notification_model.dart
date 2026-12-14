class AppNotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type;
  final String? relatedReportId;
  final bool isRead;
  final bool isLocalFallback;
  final DateTime createdAt;

  const AppNotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedReportId,
    this.isRead = false,
    this.isLocalFallback = false,
    required this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final rawCreated = json['created_at']?.toString();
    final parsedCreated = rawCreated != null && rawCreated.isNotEmpty
        ? DateTime.parse(rawCreated).toLocal()
        : DateTime.now();

    return AppNotificationModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Pemberitahuan FindIt',
      body: json['body']?.toString() ?? '',
      type: json['type']?.toString() ?? 'info',
      relatedReportId: json['related_report_id']?.toString(),
      isRead: json['is_read'] as bool? ?? false,
      isLocalFallback: false,
      createdAt: parsedCreated,
    );
  }

  /// Normalisasi status kunci (mis. 'report_matched' -> 'matched')
  String get normalizedStatus {
    final lower = type.toLowerCase();
    if (lower.startsWith('report_')) {
      return lower.substring('report_'.length);
    }
    return lower;
  }

  AppNotificationModel copyWith({
    bool? isRead,
  }) {
    return AppNotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      relatedReportId: relatedReportId,
      isRead: isRead ?? this.isRead,
      isLocalFallback: isLocalFallback,
      createdAt: createdAt,
    );
  }
}
