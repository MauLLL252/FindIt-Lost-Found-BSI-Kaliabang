import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/push_notification_service.dart';
import '../../notifications/presentation/notification_providers.dart';
import 'auth_providers.dart';

class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {
    // Initial state is AsyncData(null)
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      await repo.signIn(email: email, password: password);
    });
    if (!state.hasError) {
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(currentUserPointsProvider);
    }
    return !state.hasError;
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    String? nim,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      await repo.signUp(
        email: email,
        password: password,
        fullName: fullName,
        nim: nim,
      );
    });
    return !state.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await PushNotificationService.removeTokenOnSignOut();
      final repo = ref.read(authRepositoryProvider);
      await repo.signOut();
    });
    ref.invalidate(currentUserProfileProvider);
    ref.invalidate(currentUserPointsProvider);
    ref.invalidate(rawUserNotificationsProvider);
    ref.invalidate(localReadNotificationIdsProvider);
  }

  Future<bool> resetPassword(String email) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      await repo.resetPassword(email);
    });
    return !state.hasError;
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
