import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/user_points.dart';
import '../data/auth_repository.dart';
import '../domain/user_profile.dart';

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return SupabaseConfig.client;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthRepository(client);
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return ProfileRepository(client);
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  if (!SupabaseConfig.isConfigured) {
    return const Stream.empty();
  }
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final currentAuthUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.asData?.value.session?.user ??
      (SupabaseConfig.isConfigured
          ? ref.watch(authRepositoryProvider).currentAuthUser
          : null);
});

final currentUserProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return null;

  final profileRepo = ref.watch(profileRepositoryProvider);
  return profileRepo.ensureProfile(user);
});

final currentUserPointsProvider = FutureProvider<UserPoints>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) {
    return const UserPoints(userId: '', balance: 0, lifetimeEarned: 0);
  }

  final profileRepo = ref.watch(profileRepositoryProvider);
  return profileRepo.getUserPoints(user.id);
});
