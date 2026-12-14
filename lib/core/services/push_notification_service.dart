import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../config/supabase_config.dart';
import 'local_notification_service.dart';

/// Handler top-level wajib beranotasi vm:entry-point untuk pesan FCM saat app
/// berada di background atau tertutup total (terminated).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Layanan Firebase Cloud Messaging (FCM) agar pop-up notifikasi tetap masuk
/// ke HP user secara instan meskipun aplikasi tidak sedang dibuka.
class PushNotificationService {
  PushNotificationService._();

  static bool _initialized = false;
  static bool _permissionPromptedThisSession = false;
  static String? _lastSyncedUserId;
  static String? _lastSyncedToken;

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Saat aplikasi aktif (foreground), tampilkan pop-up dengan logo FindIt
      // jika belum ditampilkan oleh Supabase Realtime listener.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        final title =
            notif?.title ?? message.data['title']?.toString() ?? '';
        final body = notif?.body ?? message.data['body']?.toString() ?? '';
        if (title.isEmpty && body.isEmpty) return;

        final relId = message.data['related_report_id']?.toString() ?? '';
        final type = message.data['type']?.toString() ?? '';
        final normalizedStatus = type.toLowerCase().startsWith('report_')
            ? type.toLowerCase().substring('report_'.length)
            : type.toLowerCase();
        final dedupKey = message.data['dedup_key']?.toString() ??
            (relId.isNotEmpty && normalizedStatus.isNotEmpty
                ? '${relId}_$normalizedStatus'
                : (message.messageId ?? ''));

        if (!LocalNotificationService.tryAcquireDedupKey(dedupKey)) {
          return;
        }

        LocalNotificationService.showReportStatusNotification(
          reportCode: relId,
          itemName: '',
          reportType: 'lost',
          newStatus: normalizedStatus,
          customTitle: title.isNotEmpty ? title : 'Pemberitahuan FindIt',
          customBody: body,
        );
      });

      // Otomatis perbarui token di Supabase saat token FCM di-refresh oleh OS
      messaging.onTokenRefresh.listen((newToken) {
        final uid = _lastSyncedUserId;
        if (uid != null && uid.isNotEmpty) {
          _saveTokenToSupabase(userId: uid, token: newToken);
        }
      });

      _initialized = true;
    } catch (_) {
      // Aman di environment test atau bila Firebase belum dikonfigurasi
    }
  }

  /// Meminta izin notifikasi Android 13+ / iOS setelah layar utama tampil (Activity aktif).
  static Future<bool> ensurePermissionRequested({bool force = false}) async {
    if (kIsWeb) return true;
    if (_permissionPromptedThisSession && !force) {
      return LocalNotificationService.isPermissionGranted();
    }
    _permissionPromptedThisSession = true;

    final localGranted = await LocalNotificationService.requestPermission();
    try {
      if (!_initialized) {
        await initialize();
      }
      if (_initialized) {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    } catch (_) {}

    return localGranted;
  }

  /// Menyimpan FCM token perangkat ke Supabase untuk user yang sedang login.
  static Future<void> syncTokenForUser(String userId) async {
    if (kIsWeb || userId.isEmpty || !SupabaseConfig.isConfigured) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      if (_lastSyncedUserId == userId && _lastSyncedToken == token) return;
      await _saveTokenToSupabase(userId: userId, token: token);
    } catch (_) {
      // Abaikan kegagalan sementara jaringan/izin agar tidak mengganggu UI
    }
  }

  static Future<void> _saveTokenToSupabase({
    required String userId,
    required String token,
  }) async {
    if (!SupabaseConfig.isConfigured || token.isEmpty) return;
    try {
      await SupabaseConfig.client.rpc(
        'upsert_my_push_token',
        params: {
          'p_token': token,
          'p_platform': defaultTargetPlatform.name.toLowerCase(),
        },
      );
      _lastSyncedUserId = userId;
      _lastSyncedToken = token;
    } catch (_) {}
  }

  /// Menghapus token perangkat saat user logout agar tidak menerima notif akun lama.
  static Future<void> removeTokenOnSignOut() async {
    if (kIsWeb || !SupabaseConfig.isConfigured || !_initialized) {
      _lastSyncedUserId = null;
      _lastSyncedToken = null;
      return;
    }
    try {
      final token =
          _lastSyncedToken ?? await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await SupabaseConfig.client.rpc(
          'remove_my_push_token',
          params: {'p_token': token},
        );
      }
    } catch (_) {
    } finally {
      _lastSyncedUserId = null;
      _lastSyncedToken = null;
    }
  }
}
