import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../../core/services/local_notification_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../features/admin/presentation/admin_providers.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/claims/presentation/claim_providers.dart';
import '../../features/leaderboard/presentation/leaderboard_providers.dart';
import '../../features/notifications/presentation/notification_providers.dart';
import '../../features/reports/presentation/report_providers.dart';

/// Provider global untuk menyinkronkan data User <-> Admin secara real-time
/// menggunakan Supabase Postgres Changes (dengan debounce agar efisien)
/// sekaligus memunculkan notifikasi lokal di HP saat status laporan user berubah.
final realtimeSyncProvider = Provider<void>((ref) {
  if (!SupabaseConfig.isConfigured) return;

  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return;

  // Daftarkan / perbarui FCM token perangkat ini untuk menerima push saat app ditutup
  PushNotificationService.syncTokenForUser(user.id);

  final client = ref.watch(supabaseClientProvider);
  Timer? reportsDebounce;
  Timer? claimsDebounce;
  final Set<String> changedReportIds = {};
  final Map<String, String> lastSeenStatusById = {};

  void markAndNotify({
    required String dedupKey,
    required String reportCode,
    required String itemName,
    required String reportType,
    required String newStatus,
    String? customTitle,
    String? customBody,
  }) {
    if (!LocalNotificationService.tryAcquireDedupKey(dedupKey)) return;

    LocalNotificationService.showReportStatusNotification(
      reportCode: reportCode,
      itemName: itemName,
      reportType: reportType,
      newStatus: newStatus,
      customTitle: customTitle,
      customBody: customBody,
    );
  }

  // Jika user baru login kembali (mis. setelah ganti akun di HP yang sama)
  // dan ada notifikasi belum dibaca yang masuk saat logout, tampilkan pop-up sekali.
  Future.microtask(() async {
    try {
      final items = await ref.read(rawUserNotificationsProvider.future);
      final latestUnread = items.where((n) => !n.isRead && !n.isLocalFallback);
      if (latestUnread.isNotEmpty) {
        final n = latestUnread.first;
        markAndNotify(
          dedupKey: '${n.relatedReportId ?? n.id}_${n.normalizedStatus}',
          reportCode: n.relatedReportId ?? n.id,
          itemName: '',
          reportType: 'lost',
          newStatus: n.normalizedStatus,
          customTitle: n.title,
          customBody: n.body,
        );
      }
    } catch (_) {}
  });

  void scheduleReportsRefresh([String? reportId]) {
    if (reportId != null && reportId.isNotEmpty) {
      changedReportIds.add(reportId);
    }
    reportsDebounce?.cancel();
    reportsDebounce = Timer(const Duration(milliseconds: 350), () {
      ref.invalidate(publicReportsProvider);
      ref.invalidate(userReportsProvider);
      ref.invalidate(caseHistoryReportsProvider);
      ref.invalidate(rawUserNotificationsProvider);
      ref.invalidate(adminStatsProvider);
      ref.invalidate(pendingReportsQueueProvider);
      ref.invalidate(adminActiveReportsProvider);
      ref.invalidate(adminAnalyticsReportsProvider);
      ref.invalidate(adminOccupiedLockersProvider);
      ref.invalidate(adminLockerInventoryProvider);
      ref.invalidate(adminRecentHandoversProvider);
      for (final id in changedReportIds) {
        ref.invalidate(reportDetailProvider(id));
        ref.invalidate(reportUpdatesProvider(id));
      }
      changedReportIds.clear();
    });
  }

  void scheduleClaimsRefresh() {
    claimsDebounce?.cancel();
    claimsDebounce = Timer(const Duration(milliseconds: 350), () {
      ref.invalidate(myClaimsProvider);
      ref.invalidate(pendingClaimsQueueProvider);
      ref.invalidate(adminStatsProvider);
      ref.invalidate(currentUserPointsProvider);
      ref.invalidate(leaderboardListProvider);
    });
  }

  RealtimeChannel? channel;
  try {
    channel = client
        .channel('findit_realtime_sync_${user.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'reports',
          callback: (payload) {
            final newRec = payload.newRecord;
            final oldRec = payload.oldRecord;
            final newId = newRec['id']?.toString();
            final oldId = oldRec['id']?.toString();
            scheduleReportsRefresh(newId ?? oldId);

            // Munculkan notifikasi di HP apabila laporan milik user ini berubah statusnya
            if (payload.eventType == PostgresChangeEvent.update &&
                newRec['user_id']?.toString() == user.id) {
              final reportKey = newId ?? '';
              final newStatus = newRec['status']?.toString() ?? '';
              final oldStatus = oldRec['status']?.toString() ??
                  lastSeenStatusById[reportKey] ??
                  '';
              if (reportKey.isNotEmpty && newStatus.isNotEmpty) {
                lastSeenStatusById[reportKey] = newStatus;
              }
              if (newStatus.isNotEmpty &&
                  newStatus != 'pending' &&
                  newStatus != oldStatus) {
                final reportCode = newRec['report_code']?.toString() ?? 'FINDIT';
                final itemName = newRec['item_name']?.toString() ?? 'Barang';
                final reportType = newRec['report_type']?.toString() ?? 'lost';
                markAndNotify(
                  dedupKey: '${newId ?? reportCode}_$newStatus',
                  reportCode: reportCode,
                  itemName: itemName,
                  reportType: reportType,
                  newStatus: newStatus,
                );
              }
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          callback: (payload) {
            final rec = payload.newRecord;
            final oldRec = payload.oldRecord;
            final targetUserId =
                rec['user_id']?.toString() ?? oldRec['user_id']?.toString();
            if (targetUserId != user.id) return;

            ref.invalidate(rawUserNotificationsProvider);

            if (payload.eventType == PostgresChangeEvent.insert) {
              final relId = rec['related_report_id']?.toString() ??
                  rec['id']?.toString() ??
                  '';
              final title =
                  rec['title']?.toString() ?? 'Pemberitahuan FindIt';
              final body = rec['body']?.toString() ?? '';
              final type = rec['type']?.toString() ?? '';
              final normalized = type.toLowerCase().startsWith('report_')
                  ? type.toLowerCase().substring('report_'.length)
                  : type.toLowerCase();
              markAndNotify(
                dedupKey: '${relId}_$normalized',
                reportCode: relId,
                itemName: '',
                reportType: 'lost',
                newStatus: normalized,
                customTitle: title,
                customBody: body,
              );
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'claims',
          callback: (_) => scheduleClaimsRefresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'user_points',
          callback: (_) {
            ref.invalidate(currentUserPointsProvider);
            ref.invalidate(leaderboardListProvider);
          },
        )
        .subscribe();
  } catch (_) {
    // Abaikan error socket sementara / environment test
  }

  ref.onDispose(() {
    reportsDebounce?.cancel();
    claimsDebounce?.cancel();
    if (channel != null) {
      try {
        client.removeChannel(channel);
      } catch (_) {}
    }
  });
});
