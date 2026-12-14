import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Layanan notifikasi lokal di HP dengan logo FindIt untuk mengabarkan
/// perubahan progres laporan kehilangan / penemuan barang pengguna.
class LocalNotificationService {
  LocalNotificationService._();

  static const String channelId = 'findit_report_progress';
  static const String channelName = 'Progres Laporan FindIt';
  static const String channelDescription =
      'Pemberitahuan perubahan status laporan kehilangan & temuan barang UBSI Kaliabang.';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static int _nextId = 1000;
  static final Set<String> _recentDedupKeys = {};

  /// Mencegah notifikasi ganda jika event datang bersamaan dari Realtime & FCM.
  static bool tryAcquireDedupKey(String dedupKey) {
    if (dedupKey.isEmpty) return true;
    if (_recentDedupKeys.contains(dedupKey)) return false;
    _recentDedupKeys.add(dedupKey);
    Timer(const Duration(seconds: 15), () => _recentDedupKeys.remove(dedupKey));
    return true;
  }

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _plugin.initialize(settings: settings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      // Buat channel high-importance agar FCM background & foreground tampil sebagai pop-up
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );

      // Minta izin notifikasi pada Android 13+ (API 33+)
      await androidImpl?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {
      // Aman di lingkungan test / platform tanpa plugin
    }
  }

  /// Mengecek apakah izin notifikasi HP sudah aktif.
  static Future<bool> isPermissionGranted() async {
    if (kIsWeb) return true;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        return await androidImpl.areNotificationsEnabled() ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Meminta izin notifikasi sistem (harus dipanggil setelah Activity/UI tampil).
  static Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    try {
      if (!_initialized) {
        await initialize();
      }
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        if (granted != null) return granted;
        return await androidImpl.areNotificationsEnabled() ?? true;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Menampilkan notifikasi progres laporan sesuai tutur bahasa FindIt.
  static Future<void> showReportStatusNotification({
    required String reportCode,
    required String itemName,
    required String reportType, // 'lost' | 'found'
    required String newStatus,
    String? customTitle,
    String? customBody,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) {
      await initialize();
    }
    if (!_initialized) return;

    final copy = buildStatusCopy(
      reportCode: reportCode,
      itemName: itemName,
      reportType: reportType,
      newStatus: newStatus,
    );

    final title = customTitle ?? copy.title;
    final body = customBody ?? copy.body;

    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        largeIcon: DrawableResourceAndroidBitmap('findit_logo'),
        styleInformation: BigTextStyleInformation(''),
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: reportCode,
      );
    } catch (_) {
      // Abaikan jika plugin tidak tersedia (misalnya di test)
    }
  }

  /// Menghasilkan judul & pesan notifikasi ramah sesuai tutur bahasa FindIt.
  static ({String title, String body}) buildStatusCopy({
    required String reportCode,
    required String itemName,
    required String reportType,
    required String newStatus,
  }) {
    final isLost = reportType.toLowerCase() == 'lost';
    switch (newStatus.toLowerCase()) {
      case 'active':
        return isLost
            ? (
                title: 'Laporan Kehilangan Aktif • $reportCode',
                body:
                    'Laporan "$itemName" telah diverifikasi Pos BAAK dan kini sedang dicari bersama civitas kampus.',
              )
            : (
                title: 'Titipan Temuan Tayang • $reportCode',
                body:
                    'Barang temuan "$itemName" telah diterima Pos BAAK dan siap diklaim pemiliknya. (+10 Poin Kejujuran)',
              );
      case 'matched':
        return isLost
            ? (
                title: 'Kabar Baik! Barang Anda Ditemukan • $reportCode',
                body:
                    '"$itemName" sudah ditemukan atau cocok dengan data Pos BAAK. Segera cek progres & konfirmasi di Pos BAAK Lt. 1!',
              )
            : (
                title: 'Ada Pengaju Klaim / Kecocokan • $reportCode',
                body:
                    'Barang temuan "$itemName" sedang dalam proses pencocokan oleh petugas Pos BAAK.',
              );
      case 'completed':
        return isLost
            ? (
                title: 'Barang Kembali & Kasus Selesai • $reportCode',
                body:
                    'Alhamdulillah! Serah terima "$itemName" telah selesai dicatat oleh Pos BAAK.',
              )
            : (
                title: 'Serah Terima Selesai • $reportCode',
                body:
                    'Terima kasih atas kejujuran Anda! "$itemName" telah kembali ke pemiliknya. (+20 Poin Kejujuran)',
              );
      case 'rejected':
        return (
          title: 'Laporan Perlu Perbaikan • $reportCode',
          body:
              'Laporan "$itemName" belum dapat disetujui Pos BAAK. Silakan cek catatan petugas di detail laporan.',
        );
      case 'closed':
        return (
          title: 'Kasus Laporan Ditutup • $reportCode',
          body:
              'Laporan "$itemName" telah ditutup oleh Pos BAAK Kaliabang.',
        );
      default:
        return (
          title: 'Pembaruan Status Laporan • $reportCode',
          body: 'Status laporan "$itemName" diperbarui menjadi $newStatus.',
        );
    }
  }
}
