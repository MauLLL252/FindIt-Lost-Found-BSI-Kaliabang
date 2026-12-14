class AppConstants {
  AppConstants._();

  static const String appName = 'FindIt';
  static const String appSubtitle = 'Lost & Found BSI Kaliabang';
  static const String campusName = 'UBSI Kampus Kaliabang';

  // Environment variable keys for --dart-define
  static const String envSupabaseUrl = 'SUPABASE_URL';
  static const String envSupabaseAnonKey = 'SUPABASE_ANON_KEY';

  // Storage Buckets
  static const String bucketReportImages = 'report-images';
  static const String bucketClaimProofs = 'claim-proofs';
  static const String bucketRewardImages = 'reward-images';
  static const String bucketAvatars = 'avatars';

  // Local Assets
  static const String logoAsset = 'assets/images/findit_logo.png';
  static const String iconLaporHilang = 'assets/images/icon_lapor_hilang.png';
  static const String iconTitipTemuan = 'assets/images/icon_titip_temuan.png';

  // Daftar Program Studi / Jurusan UBSI Kampus Kaliabang
  static const List<String> campusMajors = [
    'Teknologi Informasi (S1)',
    'Sistem Informasi (S1)',
    'Teknik Informatika (S1)',
    'Rekayasa Perangkat Lunak (S1)',
    'Ilmu Komputer (S1)',
    'Teknologi Komputer (D3)',
    'Sistem Informasi Akuntansi (D3)',
    'Manajemen (S1)',
    'Akuntansi (S1)',
    'Ilmu Komunikasi (S1)',
    'Administrasi Bisnis (D3)',
    'Lainnya',
  ];

  // File Upload Limits
  static const int maxImageSizeBytes = 5 * 1024 * 1024; // 5MB

  // Database Tables
  static const String tableProfiles = 'profiles';
  static const String tableCategories = 'categories';
  static const String tableReports = 'reports';
  static const String tableReportImages = 'report_images';
  static const String tableReportUpdates = 'report_updates';
  static const String tableClaims = 'claims';
  static const String tableHandoverRecords = 'handover_records';
  static const String tableUserPoints = 'user_points';
  static const String tableRewards = 'rewards';
  static const String tableRewardRedemptions = 'reward_redemptions';
  static const String tablePointTransactions = 'point_transactions';
  static const String tableNotifications = 'notifications';
}
