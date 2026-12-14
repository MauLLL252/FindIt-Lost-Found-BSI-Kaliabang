import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/domain/user_profile.dart';
import '../domain/user_points.dart';

class ProfileRepository {
  final SupabaseClient _client;

  ProfileRepository(this._client);

  Future<UserProfile?> getProfile(String userId) async {
    try {
      final response = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) return null;
      return UserProfile.fromJson(response);
    } catch (_) {
      return null;
    }
  }

  Future<UserProfile> ensureProfile(User user) async {
    try {
      final existing = await getProfile(user.id);
      if (existing != null) return existing;

      final metadata = user.userMetadata ?? {};
      final appMetadata = user.appMetadata;
      final role =
          (appMetadata['role'] ?? metadata['role'] ?? 'user').toString();

      final initialProfile = UserProfile(
        id: user.id,
        fullName: metadata['full_name'] as String? ??
            user.email?.split('@').first ??
            'Mahasiswa UBSI',
        nim: metadata['nim'] as String?,
        email: user.email,
        jurusan: metadata['jurusan'] as String?,
        role: role,
      );

      try {
        await _client
            .from(AppConstants.tableProfiles)
            .insert(initialProfile.toJson());
      } catch (_) {}

      try {
        await _client.from(AppConstants.tableUserPoints).insert({
          'user_id': user.id,
          'balance': 0,
          'lifetime_earned': 0,
        });
      } catch (_) {}

      return initialProfile;
    } catch (_) {
      final metadata = user.userMetadata ?? {};
      final appMetadata = user.appMetadata;
      final role =
          (appMetadata['role'] ?? metadata['role'] ?? 'user').toString();

      return UserProfile(
        id: user.id,
        fullName: metadata['full_name'] as String? ??
            user.email?.split('@').first ??
            'Mahasiswa UBSI',
        nim: metadata['nim'] as String?,
        email: user.email,
        jurusan: metadata['jurusan'] as String?,
        role: role,
      );
    }
  }

  /// Upload foto profil ke Supabase Storage bucket 'avatars'
  /// (menggunakan uploadBinary agar kompatibel di Web & Mobile)
  /// dan mengembalikan URL publik dengan cache-buster.
  Future<String> uploadAvatar({
    required String userId,
    required XFile imageFile,
  }) async {
    try {
      final bytes = await imageFile.readAsBytes();
      if (bytes.length > AppConstants.maxImageSizeBytes) {
        throw const AppException(
          message: 'Ukuran foto profil melebihi batas maksimal 5MB.',
        );
      }

      final rawName = imageFile.name.isNotEmpty ? imageFile.name : imageFile.path;
      final rawExt = rawName.contains('.')
          ? rawName.split('.').last.toLowerCase()
          : 'jpg';
      final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'gif')
          ? rawExt
          : 'jpg';
      final mimeType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';

      final filePath = '$userId/avatar.$ext';

      await _client.storage.from(AppConstants.bucketAvatars).uploadBinary(
            filePath,
            bytes,
            fileOptions: FileOptions(
              contentType: mimeType,
              upsert: true,
            ),
          );

      final publicUrl =
          _client.storage.from(AppConstants.bucketAvatars).getPublicUrl(filePath);

      return '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Update profil lengkap: nama, NIM, jurusan, dan avatar URL.
  Future<void> updateProfile({
    required String userId,
    required String fullName,
    String? nim,
    String? jurusan,
    String? avatarUrl,
    bool updateJurusan = true,
  }) async {
    try {
      final data = <String, dynamic>{
        'full_name': fullName.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (nim != null) {
        data['nim'] = nim.trim().isEmpty ? null : nim.trim();
      }
      if (updateJurusan) {
        data['jurusan'] =
            (jurusan == null || jurusan.trim().isEmpty) ? null : jurusan.trim();
      }
      if (avatarUrl != null) {
        data['avatar_url'] = avatarUrl;
      }

      await _client
          .from(AppConstants.tableProfiles)
          .update(data)
          .eq('id', userId);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<UserPoints> getUserPoints(String userId) async {
    try {
      final response = await _client
          .from(AppConstants.tableUserPoints)
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) {
        return UserPoints(userId: userId, balance: 0, lifetimeEarned: 0);
      }
      return UserPoints.fromJson(response);
    } catch (e) {
      return UserPoints(userId: userId, balance: 0, lifetimeEarned: 0);
    }
  }
}
