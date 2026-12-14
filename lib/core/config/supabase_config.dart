import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_constants.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    AppConstants.envSupabaseUrl,
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    AppConstants.envSupabaseAnonKey,
  );

  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    if (!isConfigured) {
      debugPrint(
        'WARNING: Supabase credentials not found. Provide them via --dart-define:\n'
        '  --dart-define=${AppConstants.envSupabaseUrl}=https://YOUR_PROJECT.supabase.co\n'
        '  --dart-define=${AppConstants.envSupabaseAnonKey}=YOUR_ANON_KEY',
      );
      return;
    }

    await Supabase.initialize(
      url: supabaseUrl.trim(),
      publishableKey: supabaseAnonKey.trim(),
    );
  }
}
