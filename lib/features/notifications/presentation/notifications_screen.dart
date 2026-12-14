import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/app_notification_model.dart';
import 'notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  String _filter = 'all'; // 'all' | 'unread'
  bool _permissionGranted = true;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final granted = await LocalNotificationService.isPermissionGranted();
    if (mounted && granted != _permissionGranted) {
      setState(() => _permissionGranted = granted);
    }
  }

  Future<void> _requestPermission() async {
    final granted =
        await PushNotificationService.ensurePermissionRequested(force: true);
    if (!mounted) return;
    setState(() => _permissionGranted = granted);

    final user = ref.read(currentAuthUserProvider);
    if (granted && user != null) {
      PushNotificationService.syncTokenForUser(user.id);
    } else if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan aktifkan izin Notifikasi di Pengaturan HP → Aplikasi → FindIt - BSI Kaliabang.',
          ),
        ),
      );
    }
  }

  Future<void> _markAllRead(List<AppNotificationModel> items) async {
    final unread = items.where((n) => !n.isRead).toList();
    if (unread.isEmpty) return;

    ref
        .read(localReadNotificationIdsProvider.notifier)
        .markAllRead(unread.map((n) => n.id));

    final user = ref.read(currentAuthUserProvider);
    if (user != null) {
      try {
        await ref.read(notificationRepositoryProvider).markAllAsRead(user.id);
      } catch (_) {
        // State lokal sudah menandai dibaca agar UX tetap responsif
      }
    }
    ref.invalidate(rawUserNotificationsProvider);
  }

  Future<void> _onTapNotification(AppNotificationModel item) async {
    if (!item.isRead) {
      ref.read(localReadNotificationIdsProvider.notifier).markRead(item.id);
      if (!item.isLocalFallback) {
        try {
          await ref.read(notificationRepositoryProvider).markAsRead(item.id);
        } catch (_) {}
      }
    }

    if (!mounted) return;
    if (item.relatedReportId != null && item.relatedReportId!.isNotEmpty) {
      context.push('/report/${item.relatedReportId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifAsync = ref.watch(userNotificationsProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            fontSize: 18,
          ),
        ),
        actions: [
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                onPressed: () {
                  final items = notifAsync.asData?.value ?? const [];
                  _markAllRead(items);
                },
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text(
                  'Tandai Dibaca',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: Container(height: 2, color: AppColors.neoBorder),
        ),
      ),
      body: NeoGridBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(rawUserNotificationsProvider);
            await ref.read(rawUserNotificationsProvider.future);
          },
          child: notifAsync.when(
            loading: () => const LoadingView(),
            error: (err, _) => ErrorView(
              message: err.toString(),
              onRetry: () => ref.invalidate(rawUserNotificationsProvider),
            ),
            data: (allItems) {
              final visibleItems = _filter == 'unread'
                  ? allItems.where((n) => !n.isRead).toList()
                  : allItems;

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  // Cobalt Hero Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.neoBox(
                      color: AppColors.primary,
                      radius: 16,
                      borderWidth: 2,
                      shadowOffset: const Offset(4, 4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: AppColors.neoBox(
                                color: AppColors.accentYellow,
                                radius: 10,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: const Icon(
                                Icons.notifications_active_outlined,
                                size: 20,
                                color: AppColors.neoBorder,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Pusat Pemberitahuan',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: AppColors.neoBox(
                                color: unreadCount > 0
                                    ? AppColors.accentYellow
                                    : AppColors.accentMint,
                                radius: 999,
                                borderWidth: 1.5,
                                shadowOffset: const Offset(1.5, 1.5),
                              ),
                              child: Text(
                                unreadCount > 0
                                    ? '$unreadCount Baru'
                                    : 'Terbaca Semua',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.neoBorder,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Semua pembaruan status laporan kehilangan, temuan, dan serah terima barang dari Pos BAAK tampil di sini.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (!_permissionGranted) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppColors.neoBox(
                        color: AppColors.accentYellow,
                        radius: 14,
                        borderWidth: 2,
                        shadowOffset: const Offset(3, 3),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.notifications_off_outlined,
                            color: AppColors.neoBorder,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Izin Notifikasi HP Belum Aktif',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.neoBorder,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Aktifkan izin agar kabar progres laporan langsung muncul di HP Anda.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.neoBorder,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _requestPermission,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.neoBorder,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Aktifkan',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Filter Chips
                  Row(
                    children: [
                      _FilterChipButton(
                        label: 'Semua (${allItems.length})',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 10),
                      _FilterChipButton(
                        label: 'Belum Dibaca ($unreadCount)',
                        selected: _filter == 'unread',
                        onTap: () => setState(() => _filter = 'unread'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (visibleItems.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 28,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.surface,
                        radius: 16,
                        borderWidth: 2,
                        shadowOffset: const Offset(3.5, 3.5),
                      ),
                      child: EmptyState(
                        icon: Icons.notifications_off_outlined,
                        title: _filter == 'unread'
                            ? 'Tidak Ada Notifikasi Baru'
                            : 'Belum Ada Pemberitahuan',
                        message: _filter == 'unread'
                            ? 'Semua pemberitahuan laporan Anda sudah dibaca.'
                            : 'Saat laporan Anda diverifikasi, ditemukan, atau diserahterimakan, kabarnya akan muncul di sini.',
                      ),
                    )
                  else
                    for (final item in visibleItems) ...[
                      _NotificationCard(
                        item: item,
                        onTap: () => _onTapNotification(item),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: AppColors.neoBox(
            color: selected ? AppColors.accentYellow : AppColors.surface,
            radius: 10,
            borderWidth: 1.8,
            shadowOffset: Offset(selected ? 2.5 : 1.5, selected ? 2.5 : 1.5),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotificationModel item;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.item,
    required this.onTap,
  });

  ({IconData icon, Color bg, Color fg, String tag}) _styleForStatus(
    String normalizedStatus,
  ) {
    switch (normalizedStatus) {
      case 'matched':
        return (
          icon: Icons.check_circle_outline_rounded,
          bg: AppColors.accentYellow,
          fg: AppColors.neoBorder,
          tag: 'DITEMUKAN / COCOK',
        );
      case 'completed':
        return (
          icon: Icons.verified_outlined,
          bg: AppColors.accentMint,
          fg: AppColors.neoBorder,
          tag: 'SELESAI',
        );
      case 'active':
        return (
          icon: Icons.campaign_outlined,
          bg: AppColors.infoContainer,
          fg: AppColors.primary,
          tag: 'AKTIF TAYANG',
        );
      case 'rejected':
        return (
          icon: Icons.error_outline_rounded,
          bg: const Color(0xFFFEE2E2),
          fg: AppColors.error,
          tag: 'PERLU TINJAUAN',
        );
      case 'closed':
        return (
          icon: Icons.lock_clock_outlined,
          bg: AppColors.surfaceContainerLow,
          fg: AppColors.textSecondary,
          tag: 'DITUTUP',
        );
      default:
        return (
          icon: Icons.notifications_active_outlined,
          bg: AppColors.surfaceContainerLow,
          fg: AppColors.primary,
          tag: 'INFO FINDIT',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleForStatus(item.normalizedStatus);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppColors.neoBox(
            color: item.isRead ? AppColors.surface : const Color(0xFFF5F8FF),
            radius: 14,
            borderWidth: item.isRead ? 1.8 : 2.2,
            shadowOffset: Offset(item.isRead ? 2.5 : 3.5, item.isRead ? 2.5 : 3.5),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.neoBorder, width: 1.6),
                ),
                child: Icon(style.icon, size: 22, color: style.fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: style.bg,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.neoBorder,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            style.tag,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: style.fg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (!item.isRead)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentYellow,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'BARU',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          DateFormatter.timeAgo(item.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '${DateFormatter.formatFullDate(item.createdAt)} WIB',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        if (item.relatedReportId != null &&
                            item.relatedReportId!.isNotEmpty) ...[
                          const Spacer(),
                          const Text(
                            'Lihat Detail',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
