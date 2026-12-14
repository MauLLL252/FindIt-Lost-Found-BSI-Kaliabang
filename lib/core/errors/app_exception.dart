class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const AppException({
    required this.message,
    this.code,
    this.originalError,
  });

  @override
  String toString() => message;

  factory AppException.fromSupabase(dynamic error) {
    final errStr = error.toString().toLowerCase();

    if (errStr.contains('invalid login credentials') ||
        errStr.contains('invalid_credentials')) {
      return const AppException(
        message: 'Email atau kata sandi tidak sesuai.',
        code: 'invalid_credentials',
      );
    }

    if (errStr.contains('user already registered') ||
        errStr.contains('email already in use') ||
        errStr.contains('already been registered')) {
      return const AppException(
        message: 'Email sudah terdaftar. Silakan gunakan email lain atau masuk.',
        code: 'email_exists',
      );
    }

    if (errStr.contains('email rate limit') ||
        errStr.contains('rate limit') ||
        errStr.contains('too many requests') ||
        errStr.contains('over_email_send_rate_limit')) {
      return const AppException(
        message:
            'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.',
        code: 'rate_limit',
      );
    }

    if (errStr.contains('signup is disabled') ||
        errStr.contains('signups not allowed')) {
      return const AppException(
        message:
            'Pendaftaran akun baru sedang dinonaktifkan oleh administrator.',
        code: 'signup_disabled',
      );
    }

    if (errStr.contains('password') && errStr.contains('too short')) {
      return const AppException(
        message: 'Kata sandi terlalu pendek. Minimal 6 karakter.',
        code: 'weak_password',
      );
    }

    if (errStr.contains('network') ||
        errStr.contains('socket') ||
        errStr.contains('failed host lookup') ||
        errStr.contains('connection refused') ||
        errStr.contains('timeout')) {
      return const AppException(
        message:
            'Koneksi internet bermasalah. Periksa koneksi Anda dan coba lagi.',
        code: 'network_error',
      );
    }

    if (errStr.contains('row-level security') ||
        errStr.contains('permission denied') ||
        errStr.contains('policy')) {
      return const AppException(
        message: 'Akses ditolak oleh kebijakan keamanan server (RLS).',
        code: 'permission_denied',
      );
    }

    if (errStr.contains('trigger') ||
        errStr.contains('function') ||
        errStr.contains('handle_new_user') ||
        errStr.contains('database error saving new user')) {
      return const AppException(
        message:
            'Terjadi kesalahan saat menyimpan profil. Hubungi administrator.',
        code: 'db_trigger_error',
      );
    }

    if (errStr.contains('email not confirmed') ||
        errStr.contains('not confirmed')) {
      return const AppException(
        message:
            'Email belum dikonfirmasi. Silakan cek inbox email Anda.',
        code: 'email_not_confirmed',
      );
    }

    // Fallback: tampilkan pesan asli dari Supabase agar bisa di-debug
    String rawMessage = error.toString();
    if (rawMessage.contains('AuthException')) {
      // Extract message from AuthException(message: xxx, ...)
      final msgMatch =
          RegExp(r'message:\s*(.+?)(?:,|\))').firstMatch(rawMessage);
      if (msgMatch != null) {
        rawMessage = msgMatch.group(1)?.trim() ?? rawMessage;
      }
    }

    return AppException(
      message: 'Gagal: $rawMessage',
      originalError: error,
    );
  }
}
