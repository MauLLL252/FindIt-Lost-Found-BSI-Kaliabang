import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../shared/providers/common_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../leaderboard/presentation/leaderboard_providers.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../reports/domain/report_model.dart';
import '../../reports/presentation/report_providers.dart';
import '../../reports/presentation/widgets/found_lost_item_sheet.dart';
import 'widgets/home_feed_card.dart';
import 'widgets/home_leaderboard_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _selectedCategoryId; // null = Semua
  bool _showBroadcastBanner = true;

  @override
  Widget build(BuildContext context) {
    final recentReportsAsync = ref.watch(publicReportsProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final userProfile = ref.watch(currentUserProfileProvider).asData?.value;
    final caseHistoryAsync = ref.watch(caseHistoryReportsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);

    final allPublicReports = recentReportsAsync.asData?.value ?? [];
    final allHistory = caseHistoryAsync.asData?.value ?? allPublicReports;
    final returnedCount = allHistory
        .where((r) => r.status == 'completed' || r.status == 'matched')
        .length;
    final claimRate = allHistory.isEmpty
        ? '100%'
        : '${((returnedCount / allHistory.length) * 100).clamp(0, 100).round()}%';

    final currentUserId = ref.watch(currentAuthUserProvider)?.id;

    // Di Beranda User hanya tampilkan laporan yang sedang aktif (sedang dicari / temuan tersedia).
    // Laporan yang sudah selesai / matched cukup tampil di halaman Temuan & Riwayat Kasus.
    final activePublicReports =
        allPublicReports.where((r) => r.status == 'active').toList();

    final latestLost = activePublicReports.cast<ReportModel?>().firstWhere(
          (r) => r != null && r.isLost,
          orElse: () => null,
        );

    final categories = categoriesAsync.asData?.value ?? defaultCampusCategories;

    final filteredFeed = _selectedCategoryId == null
        ? activePublicReports
        : activePublicReports
            .where((r) => r.categoryId == _selectedCategoryId)
            .toList();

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
                    'Beranda',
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
            onPressed: () => context.push('/notifications'),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.neoBorder,
                  size: 24,
                ),
                if (unreadCount > 0)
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
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () => context.go('/profile'),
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
                clipBehavior: Clip.antiAlias,
                child: (userProfile?.avatarUrl != null &&
                        userProfile!.avatarUrl!.isNotEmpty)
                    ? Image.network(
                        userProfile.avatarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.person_outline_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.person_outline_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentUserProfileProvider);
            ref.invalidate(currentUserPointsProvider);
            ref.invalidate(publicReportsProvider);
            ref.invalidate(caseHistoryReportsProvider);
            ref.invalidate(leaderboardListProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // 1. Yellow Broadcast Banner (Siaran Kampus)
              if (_showBroadcastBanner) ...[
                GestureDetector(
                  onTap: latestLost != null
                      ? () => context.push('/report/${latestLost.id}')
                      : () => context.push('/case-history'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: AppColors.neoBox(
                      color: AppColors.accentYellowLight,
                      radius: 14,
                      borderWidth: 2,
                      shadowOffset: const Offset(3, 3),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: AppColors.neoBox(
                            color: AppColors.surface,
                            radius: 8,
                            borderWidth: 1.5,
                            shadowOffset: const Offset(1, 1),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            size: 16,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'PERHATIAN',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Siaran Kampus',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                latestLost != null
                                    ? 'Dicari: ${latestLost.itemName} (${latestLost.location})'
                                    : 'Cek riwayat & status barang temuan terbaru di posko BAAK Kaliabang.',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.neoBorder,
                          ),
                          onPressed: () =>
                              setState(() => _showBroadcastBanner = false),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 2. Hero Card (Cobalt Blue Neo-Brutalist Card)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppColors.neoBox(
                  color: AppColors.primary,
                  radius: 20,
                  borderWidth: 2,
                  shadowOffset: const Offset(4, 4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white54,
                              width: 1.2,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 7,
                                color: AppColors.error,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'KALIABANG CENTRAL LOST & FOUND',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.auto_awesome_outlined,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Kehilangan atau\nMenemukan Barang?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.18,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Sistem terpadu civitas akademika UBSI Kaliabang. Cepat terdata, aman diverifikasi petugas kampus.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2 Mini Stat Boxes inside Hero
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => context.push('/case-history'),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: AppColors.neoBox(
                                color: AppColors.secondaryContainer,
                                radius: 12,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$returnedCount',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const Text(
                                          'Barang Kembali',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => context.push('/rewards'),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: AppColors.neoBox(
                                color: AppColors.accentYellowLight,
                                radius: 12,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.verified_outlined,
                                    size: 18,
                                    color: AppColors.warning,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          claimRate,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const Text(
                                          'Tingkat Klaim',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Quick Action Cards (LAPOR HILANG & TITIP TEMUAN)
              Row(
                children: [
                  Expanded(
                    child: _QuickActionBox(
                      title: 'LAPOR HILANG',
                      subtitle: 'Barang tertinggal?',
                      bgColor: AppColors.accentYellow,
                      assetPath: AppConstants.iconLaporHilang,
                      onTap: () => context.push('/create-report?type=lost'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionBox(
                      title: 'TITIP TEMUAN',
                      subtitle: 'Serahkan ke posko',
                      bgColor: AppColors.surface,
                      assetPath: AppConstants.iconTitipTemuan,
                      onTap: () => context.push('/create-report?type=found'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Posko Info Strip
              GestureDetector(
                onTap: () => context.push('/case-history'),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 12,
                    borderWidth: 1.8,
                    shadowOffset: const Offset(2, 2),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.accentSky,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Posko BAAK & Satpam Kaliabang: Aktif Melayani',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.neoBorder,
                            width: 1.2,
                          ),
                        ),
                        child: const Text(
                          'Lantai 1',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 5. Top 5 Leaderboard Widget (Diagram Batang Top 3 & Horizontal 4-5)
              const HomeLeaderboardCard(),
              const SizedBox(height: 20),

              // 6. Kategori Temuan / Laporan (Filter Interaktif)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Kategori Laporan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'GESER →',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8, bottom: 4),
                      child: _CategoryFilterChip(
                        label: 'Semua (${activePublicReports.length})',
                        icon: Icons.grid_view_rounded,
                        isSelected: _selectedCategoryId == null,
                        onTap: () => setState(() => _selectedCategoryId = null),
                      ),
                    ),
                    ...categories.map((cat) {
                      final isSel = _selectedCategoryId == cat.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8, bottom: 4),
                        child: _CategoryFilterChip(
                          label: cat.name,
                          icon: _categoryIcon(cat.iconName),
                          isSelected: isSel,
                          onTap: () => setState(
                            () => _selectedCategoryId = isSel ? null : cat.id,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 7. Terbaru & Mendesak Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 9,
                        color: AppColors.error,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Terbaru & Mendesak',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => context.push('/case-history'),
                    child: const Text(
                      'Lihat Arsip',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 8. Feed Cards (Gambar Besar + Overlay + Action Button + Share)
              recentReportsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.errorContainer,
                    radius: 16,
                  ),
                  child: Text('Gagal memuat laporan: $e'),
                ),
                data: (_) {
                  if (filteredFeed.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppColors.neoBox(
                        color: AppColors.surface,
                        radius: 16,
                        shadowOffset: const Offset(3, 3),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 36,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _selectedCategoryId == null
                                ? 'Belum Ada Laporan Aktif'
                                : 'Belum Ada Laporan di Kategori Ini',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Gunakan tombol + di tengah navbar untuk membuat laporan baru.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final displayList = filteredFeed.take(5).toList();
                  return Column(
                    children: displayList.map((report) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: HomeFeedCard(
                          report: report,
                          onCardTap: () => context.push('/report/${report.id}'),
                          onPrimaryAction: () {
                            final isOwner = currentUserId != null &&
                                currentUserId == report.userId;
                            if (report.isLost &&
                                report.status == 'active' &&
                                !isOwner) {
                              showFoundLostItemSheet(context, report);
                            } else {
                              context.push('/report/${report.id}');
                            }
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 6),

              // 9. Prosedur Klaim Kampus Footer Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppColors.neoBox(
                  color: AppColors.surface,
                  radius: 16,
                  borderWidth: 2,
                  shadowOffset: const Offset(3, 3),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: AppColors.neoBox(
                            color: AppColors.infoContainer,
                            radius: 8,
                            borderWidth: 1.5,
                            shadowOffset: const Offset(1.5, 1.5),
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Prosedur Klaim Kampus',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Tunjukkan KTM Fisik atau Aplikasi BSI Mahasiswa Aktif ke Petugas Loket BAAK / Satpam Gedung A Lt. 1 saat verifikasi pengambilan fisik barang.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Jam Layanan: 08:00 - 18:00 WIB',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => context.push('/case-history'),
                          child: const Text(
                            'Riwayat Kasus',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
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

  IconData _categoryIcon(String? iconName) {
    switch (iconName) {
      case 'devices':
        return Icons.laptop_mac_rounded;
      case 'badge':
        return Icons.badge_outlined;
      case 'watch':
        return Icons.watch_outlined;
      case 'checkroom':
        return Icons.checkroom_outlined;
      case 'backpack':
        return Icons.backpack_outlined;
      case 'edit':
        return Icons.edit_outlined;
      case 'key':
        return Icons.vpn_key_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

class _QuickActionBox extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color bgColor;
  final String assetPath;
  final VoidCallback onTap;

  const _QuickActionBox({
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.assetPath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: bgColor,
        radius: 14,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.neoBorder,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryFilterChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: AppColors.neoBox(
          color: isSelected ? AppColors.primary : AppColors.surface,
          radius: 999,
          borderWidth: 1.8,
          shadowOffset: const Offset(2, 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? Colors.white : AppColors.neoBorder,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
