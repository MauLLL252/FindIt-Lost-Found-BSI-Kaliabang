import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../claims/presentation/claim_providers.dart';
import '../../leaderboard/presentation/leaderboard_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../reports/presentation/report_providers.dart';
import 'point_history_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showPointHistorySheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.neoBorder, width: 2.5),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.58,
        maxChildSize: 0.85,
        minChildSize: 0.35,
        builder: (_, scrollController) {
          return Consumer(
            builder: (context, ref, _) {
              final txAsync = ref.watch(myPointTransactionsProvider);
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppColors.neoBorder,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'RIWAYAT MUTASI POIN',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.push('/my-vouchers');
                          },
                          child: const Text(
                            'Kupon Saya →',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: txAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text('Gagal memuat riwayat: $e'),
                        ),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Belum ada mutasi poin. Laporkan barang temuan untuk mulai mengumpulkan Poin Kejujuran!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final tx = items[idx];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: AppColors.neoBox(
                                color: AppColors.surface,
                                radius: 12,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: AppColors.neoBox(
                                      color: tx.isPositive
                                          ? AppColors.successContainer
                                          : AppColors.errorContainer,
                                      radius: 8,
                                      borderWidth: 1.5,
                                      shadowOffset: const Offset(1, 1),
                                    ),
                                    child: Icon(
                                      tx.isPositive
                                          ? Icons.add_rounded
                                          : Icons.remove_rounded,
                                      size: 16,
                                      color: tx.isPositive
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.typeDisplay,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (tx.description != null)
                                          Text(
                                            tx.description!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormatter.formatFullDate(
                                            tx.createdAt,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.textTertiary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    tx.formattedPoints,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: tx.isPositive
                                          ? AppColors.success
                                          : AppColors.error,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  void _showOperationalHoursDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Jam Operasional Posko',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Loket BAAK & Pos Satpam UBSI Kampus Kaliabang (Gedung A Lantai 1):\n\n'
          '• Senin – Jumat: 08:00 – 18:00 WIB\n'
          '• Sabtu: 08:00 – 14:00 WIB\n\n'
          'Harap membawa KTM fisik asli saat serah terima barang atau pengambilan hadiah.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final pointsAsync = ref.watch(currentUserPointsProvider);
    final userReportsAsync = ref.watch(userReportsProvider);
    final myClaimsAsync = ref.watch(myClaimsProvider);
    final leaderboardAsync = ref.watch(leaderboardListProvider);
    final unreadNotifCount = ref.watch(unreadNotificationCountProvider);

    final profile = profileAsync.asData?.value;
    final points = pointsAsync.asData?.value;
    final userReports = userReportsAsync.asData?.value ?? [];
    final myClaims = myClaimsAsync.asData?.value ?? [];

    final reportedCount = userReports.length;
    final returnedCount =
        userReports.where((r) => r.status == 'completed').length;
    final inProgressCount = userReports
            .where((r) =>
                r.status == 'pending' ||
                r.status == 'active' ||
                r.status == 'matched')
            .length +
        myClaims.where((c) => c.isPending || c.isApproved).length;
    final activeReportsCount = userReports
        .where((r) =>
            r.status == 'pending' ||
            r.status == 'active' ||
            r.status == 'matched')
        .length;

    // Cari peringkat user saat ini di leaderboard
    int? myRank;
    final lbEntries = leaderboardAsync.asData?.value ?? [];
    if (profile != null) {
      for (final entry in lbEntries) {
        if (entry.userId == profile.id) {
          myRank = entry.rank;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const FindItLogo(size: 36, withHardShadow: false),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellow,
                          radius: 6,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(1, 1),
                        ),
                        child: const Text(
                          'KALIABANG',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Profil Saya',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifikasi',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.neoBorder,
                ),
                if (unreadNotifCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => context.push('/notifications'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () => context.push('/edit-profile'),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.neoBorder, width: 1.8),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.neoBorder,
                      offset: Offset(1.5, 1.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit_outlined,
                  size: 17,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(currentUserProfileProvider);
              ref.invalidate(currentUserPointsProvider);
              ref.invalidate(userReportsProvider);
              ref.invalidate(myClaimsProvider);
              ref.invalidate(leaderboardListProvider);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // 1. KTM DIGITAL CARD
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  child: profileAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (e, _) => Text('Gagal memuat profil: $e'),
                    data: (prof) {
                      final isAdmin = prof?.isAdmin ?? false;
                      final displayName = prof?.fullName ?? 'Mahasiswa BSI';
                      final initial = displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : 'M';

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // KTM Header Strip
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'KTM DIGITAL • KALIABANG',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: AppColors.neoBox(
                                  color: AppColors.accentYellow,
                                  radius: 6,
                                  borderWidth: 1.5,
                                  shadowOffset: const Offset(1.5, 1.5),
                                ),
                                child: Text(
                                  isAdmin ? 'ADMIN KAMPUS' : 'CIVITAS AKTIF',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.neoBorder,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Avatar + Details
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => context.push('/edit-profile'),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 72,
                                      height: 72,
                                      decoration: AppColors.neoBox(
                                        color: AppColors.primary,
                                        radius: 14,
                                        borderWidth: 2,
                                        shadowOffset: const Offset(2.5, 2.5),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: (prof?.avatarUrl != null &&
                                              prof!.avatarUrl!.isNotEmpty)
                                          ? Image.network(
                                              prof.avatarUrl!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) =>
                                                  _AvatarInitialFallback(
                                                initial: initial,
                                              ),
                                              loadingBuilder:
                                                  (_, child, progress) {
                                                if (progress == null) {
                                                  return child;
                                                }
                                                return const Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                );
                                              },
                                            )
                                          : _AvatarInitialFallback(
                                              initial: initial,
                                            ),
                                    ),
                                    Positioned(
                                      right: -6,
                                      bottom: -6,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: AppColors.neoBox(
                                          color: AppColors.accentYellow,
                                          radius: 8,
                                          borderWidth: 1.5,
                                          shadowOffset: const Offset(1, 1),
                                        ),
                                        child: const Icon(
                                          Icons.camera_alt_rounded,
                                          size: 13,
                                          color: AppColors.neoBorder,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      prof?.nim != null
                                          ? 'NIM ${prof!.nim}'
                                          : 'NIM Belum Diisi',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    if (prof?.jurusan != null &&
                                        prof!.jurusan!.isNotEmpty)
                                      Text(
                                        prof.jurusan!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      )
                                    else
                                      GestureDetector(
                                        onTap: () =>
                                            context.push('/edit-profile'),
                                        child: const Text(
                                          '+ Tambah Jurusan / Prodi',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Text(
                                      prof?.email ?? '-',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: AppColors.neoBox(
                                        color: AppColors.infoContainer,
                                        radius: 6,
                                        borderWidth: 1.5,
                                        shadowOffset: const Offset(1.5, 1.5),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.military_tech_rounded,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isAdmin
                                                ? 'Petugas Posko Kampus'
                                                : 'Pahlawan Kejujuran BSI',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primaryDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // 2. SALDO POIN KEJUJURAN CARD (Sky Blue Neo-Brutalist Card)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.secondaryContainer,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.stars_rounded,
                                size: 17,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'SALDO POIN KEJUJURAN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () => context.push('/leaderboard'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: AppColors.neoBox(
                                color: AppColors.surface,
                                radius: 6,
                                borderWidth: 1.5,
                                shadowOffset: const Offset(1.5, 1.5),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emoji_events_rounded,
                                    size: 12,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    myRank != null
                                        ? 'RANK #$myRank KAMPUS'
                                        : 'LIHAT RANK',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${points?.balance ?? 0}',
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'PTS',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(
                                Icons.trending_up_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '+${points?.lifetimeEarned ?? 0} total',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _CardActionPill(
                              label: 'Tukar Hadiah',
                              icon: Icons.card_giftcard_rounded,
                              bgColor: AppColors.primary,
                              fgColor: Colors.white,
                              onTap: () => context.push('/rewards'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _CardActionPill(
                              label: 'Riwayat Poin',
                              icon: Icons.history_rounded,
                              bgColor: AppColors.surface,
                              fgColor: AppColors.textPrimary,
                              onTap: () => _showPointHistorySheet(context, ref),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3. AKTIVITAS LAPORAN ANDA (3 Stat Boxes)
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'AKTIVITAS LAPORAN ANDA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'UBSI KALIABANG',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ActivityBox(
                        count: '$reportedCount',
                        label: 'DILAPORKAN',
                        bgColor: AppColors.surface,
                        countColor: AppColors.primary,
                        onTap: () => context.go('/my-reports'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActivityBox(
                        count: '$returnedCount',
                        label: 'KEMBALI',
                        bgColor: AppColors.accentYellowLight,
                        countColor: AppColors.neoBorder,
                        onTap: () => context.go('/my-reports'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActivityBox(
                        count: '$inProgressCount',
                        label: 'DIPROSES',
                        bgColor: AppColors.secondaryContainer,
                        countColor: AppColors.neoBorder,
                        onTap: () => context.go('/my-reports'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4. Posko Schedule Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 12,
                    borderWidth: 1.8,
                    shadowOffset: const Offset(2, 2),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Pengambilan barang dibuka di Posko BAAK Lt. 1',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _showOperationalHoursDialog(context),
                        child: const Text(
                          'Cek Jam',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // 5. MENU & PENGATURAN
                const Text(
                  'MENU & PENGATURAN',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),

                _NeoMenuCard(
                  icon: Icons.inventory_2_outlined,
                  iconBg: AppColors.infoContainer,
                  iconColor: AppColors.primary,
                  title: 'Laporan Saya & Klaim',
                  subtitle: 'Barang hilang, temuan & klaim kepemilikan',
                  badgeText: activeReportsCount > 0
                      ? '$activeReportsCount Aktif'
                      : null,
                  badgeColor: AppColors.primary,
                  badgeFg: Colors.white,
                  onTap: () => context.go('/my-reports'),
                ),
                const SizedBox(height: 10),

                _NeoMenuCard(
                  icon: Icons.confirmation_number_outlined,
                  iconBg: AppColors.accentYellowLight,
                  iconColor: AppColors.neoBorder,
                  title: 'Kupon Hadiah Saya',
                  subtitle: 'Lihat kode kupon & QR penukaran loket',
                  showDot: true,
                  onTap: () => context.push('/my-vouchers'),
                ),
                const SizedBox(height: 10),

                _NeoMenuCard(
                  icon: Icons.emoji_events_outlined,
                  iconBg: AppColors.warningContainer,
                  iconColor: AppColors.warning,
                  title: 'Peringkat Kejujuran Civitas',
                  subtitle: 'Leaderboard kontributor kampus Kaliabang',
                  onTap: () => context.push('/leaderboard'),
                ),
                const SizedBox(height: 10),

                _NeoMenuCard(
                  icon: Icons.history_edu_rounded,
                  iconBg: AppColors.secondaryContainer,
                  iconColor: AppColors.secondaryDark,
                  title: 'Riwayat Kasus Kampus',
                  subtitle: 'Barang berhasil ditemukan & belum ditemukan',
                  onTap: () => context.push('/case-history'),
                ),
                const SizedBox(height: 10),

                _NeoMenuCard(
                  icon: Icons.manage_accounts_outlined,
                  iconBg: AppColors.surfaceContainerLow,
                  iconColor: AppColors.textPrimary,
                  title: 'Edit Profil, Foto & Jurusan',
                  subtitle: 'Perbarui foto profil, nama, NIM & jurusan',
                  onTap: () => context.push('/edit-profile'),
                ),
                const SizedBox(height: 22),

                // 6. KELUAR DARI AKUN (Bold Red Neo-Brutalist Button)
                Container(
                  height: 52,
                  decoration: AppColors.neoBox(
                    color: const Color(0xFFB91C1C),
                    radius: 14,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text(
                              'Konfirmasi Keluar',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                            content: const Text(
                              'Apakah Anda yakin ingin keluar dari akun?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Batal'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Keluar'),
                              ),
                            ],
                          ),
                        );

                        if (confirm == true) {
                          await ref
                              .read(authControllerProvider.notifier)
                              .signOut();
                          if (context.mounted) {
                            context.go('/login');
                          }
                        }
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'KELUAR DARI AKUN',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 7. Footer Version
                const Column(
                  children: [
                    Text(
                      'FINDIT BSI KALIABANG • V2.4 NEO-BRUTAL',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Universitas Bina Sarana Informatika • Kampus Kaliabang',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _CardActionPill({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: AppColors.neoBox(
        color: bgColor,
        radius: 10,
        borderWidth: 1.8,
        shadowOffset: const Offset(2, 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fgColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityBox extends StatelessWidget {
  final String count;
  final String label;
  final Color bgColor;
  final Color countColor;
  final VoidCallback onTap;

  const _ActivityBox({
    required this.count,
    required this.label,
    required this.bgColor,
    required this.countColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: AppColors.neoBox(
          color: bgColor,
          radius: 14,
          borderWidth: 2,
          shadowOffset: const Offset(3, 3),
        ),
        child: Column(
          children: [
            Text(
              count,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: countColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeoMenuCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Color? badgeFg;
  final bool showDot;
  final VoidCallback onTap;

  const _NeoMenuCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgeColor,
    this.badgeFg,
    this.showDot = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 16,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: AppColors.neoBox(
                    color: iconBg,
                    radius: 10,
                    borderWidth: 1.5,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor ?? AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.neoBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: badgeFg ?? Colors.white,
                      ),
                    ),
                  ),
                ],
                if (showDot) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.accentYellow,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.neoBorder,
                        width: 1.4,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.neoBorder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarInitialFallback extends StatelessWidget {
  final String initial;

  const _AvatarInitialFallback({required this.initial});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
