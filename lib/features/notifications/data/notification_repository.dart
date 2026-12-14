import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/local_notification_service.dart';
import '../domain/app_notification_model.dart';

class NotificationRepository {
  final SupabaseClient? _client;

  NotificationRepository([this._client]);

  /// Mengambil daftar notifikasi milik pengguna dari tabel `notifications`,
  /// serta melengkapi progres status dari `report_updates` laporan milik user
  /// dengan copy yang identik dengan notifikasi HP FindIt.
  Future<List<AppNotificationModel>> fetchMyNotifications(String userId) async {
    if (!SupabaseConfig.isConfigured || userId.isEmpty) {
      return const [];
    }
    final client = _client ?? SupabaseConfig.client;

    final rows = await client
        .from(AppConstants.tableNotifications)
        .select('*')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(60);

    final notifications = (rows as List)
        .map((e) => AppNotificationModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final coveredKeys = <String>{
      for (final n in notifications)
        if (n.relatedReportId != null && n.relatedReportId!.isNotEmpty)
          '${n.relatedReportId}_${n.normalizedStatus}',
    };

    // Sinkronisasi tambahan dari riwayat status laporan user apabila update
    // terjadi sebelum trigger DB aktif agar isi daftar notifikasi tetap konsisten.
    try {
      final userReportsRows = await client
          .from(AppConstants.tableReports)
          .select('id, report_code, item_name, report_type, status')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(30);

      final reportsById = <String, Map<String, dynamic>>{};
      for (final raw in (userReportsRows as List)) {
        final r = Map<String, dynamic>.from(raw);
        final rid = r['id']?.toString() ?? '';
        if (rid.isNotEmpty) {
          reportsById[rid] = r;
        }
      }

      if (reportsById.isNotEmpty) {
        final updatesRows = await client
            .from(AppConstants.tableReportUpdates)
            .select('id, report_id, new_status, created_at')
            .inFilter('report_id', reportsById.keys.toList())
            .order('created_at', ascending: false)
            .limit(60);

        for (final raw in (updatesRows as List)) {
          final upd = Map<String, dynamic>.from(raw);
          final reportId = upd['report_id']?.toString() ?? '';
          final newStatus = (upd['new_status']?.toString() ?? '').toLowerCase();
          if (reportId.isEmpty || newStatus.isEmpty || newStatus == 'pending') {
            continue;
          }

          final key = '${reportId}_$newStatus';
          if (coveredKeys.contains(key)) continue;
          coveredKeys.add(key);

          final report = reportsById[reportId];
          if (report == null) continue;

          final copy = LocalNotificationService.buildStatusCopy(
            reportCode: report['report_code']?.toString() ?? 'FINDIT',
            itemName: report['item_name']?.toString() ?? 'Barang',
            reportType: report['report_type']?.toString() ?? 'lost',
            newStatus: newStatus,
          );

          final rawCreated = upd['created_at']?.toString();
          final createdAt = rawCreated != null && rawCreated.isNotEmpty
              ? DateTime.parse(rawCreated).toLocal()
              : DateTime.now();

          notifications.add(
            AppNotificationModel(
              id: 'upd_${upd['id']?.toString() ?? '${reportId}_$newStatus'}',
              userId: userId,
              title: copy.title,
              body: copy.body,
              type: 'report_$newStatus',
              relatedReportId: reportId,
              isRead: false,
              isLocalFallback: true,
              createdAt: createdAt,
            ),
          );
        }
      }
    } catch (_) {
      // Tetap tampilkan data dari tabel notifications jika query fallback gagal
    }

    notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return notifications;
  }

  Future<void> markAsRead(String notificationId) async {
    if (!SupabaseConfig.isConfigured ||
        notificationId.isEmpty ||
        notificationId.startsWith('upd_')) {
      return;
    }
    final client = _client ?? SupabaseConfig.client;
    await client
        .from(AppConstants.tableNotifications)
        .update({'is_read': true}).eq('id', notificationId);
  }

  Future<void> markAllAsRead(String userId) async {
    if (!SupabaseConfig.isConfigured || userId.isEmpty) return;
    final client = _client ?? SupabaseConfig.client;
    await client
        .from(AppConstants.tableNotifications)
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}
