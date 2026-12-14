import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/supabase_config.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/notification_repository.dart';
import '../domain/app_notification_model.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (!SupabaseConfig.isConfigured) {
    return NotificationRepository();
  }
  final client = ref.watch(supabaseClientProvider);
  return NotificationRepository(client);
});

class LocalReadNotificationIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void markRead(String id) {
    if (state.contains(id)) return;
    state = {...state, id};
  }

  void markAllRead(Iterable<String> ids) {
    state = {...state, ...ids};
  }
}

final localReadNotificationIdsProvider =
    NotifierProvider<LocalReadNotificationIdsNotifier, Set<String>>(
  LocalReadNotificationIdsNotifier.new,
);

final rawUserNotificationsProvider =
    FutureProvider<List<AppNotificationModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return const [];
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.fetchMyNotifications(user.id);
});

final userNotificationsProvider =
    Provider<AsyncValue<List<AppNotificationModel>>>((ref) {
  final rawAsync = ref.watch(rawUserNotificationsProvider);
  final readIds = ref.watch(localReadNotificationIdsProvider);
  return rawAsync.whenData(
    (items) => items
        .map((n) => readIds.contains(n.id) ? n.copyWith(isRead: true) : n)
        .toList(),
  );
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifAsync = ref.watch(userNotificationsProvider);
  return notifAsync.asData?.value.where((n) => !n.isRead).length ?? 0;
});
