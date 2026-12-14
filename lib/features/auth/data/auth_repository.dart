import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/user_profile.dart';

class AuthRepository {
  final SupabaseClient _client;

  AuthRepository(this._client);

  User? get currentAuthUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<UserProfile?> fetchUserProfile(String userId) async {
    try {
      final response = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) {
        return null;
      }
      return UserProfile.fromJson(response);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return response;
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    String? nim,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          if (nim != null && nim.trim().isNotEmpty) 'nim': nim.trim(),
        },
      );

      // Jika signUp berhasil tapi belum ada session (email confirm wajib),
      // kita tidak throw error — biarkan UI menampilkan pesan sukses.
      // Jika user sudah terdaftar, Supabase mengembalikan user tanpa session.
      if (response.user != null &&
          response.user!.identities != null &&
          response.user!.identities!.isEmpty) {
        throw const AppException(
          message:
              'Email sudah terdaftar. Silakan gunakan email lain atau masuk.',
          code: 'email_exists',
        );
      }

      return response;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }
}
