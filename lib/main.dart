import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi locale data untuk format tanggal bahasa Indonesia
  await initializeDateFormatting('id_ID', null);

  // Inisialisasi notifikasi lokal HP (logo FindIt) & Firebase Cloud Messaging
  await LocalNotificationService.initialize();
  await PushNotificationService.initialize();

  // Inisialisasi Supabase menggunakan kredensial dari --dart-define
  await SupabaseConfig.initialize();

  runApp(
    const ProviderScope(
      child: FindItApp(),
    ),
  );
}
