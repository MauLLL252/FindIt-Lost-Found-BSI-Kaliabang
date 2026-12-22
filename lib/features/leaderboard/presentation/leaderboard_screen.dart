import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../domain/leaderboard_entry_model.dart';
import 'leaderboard_providers.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboardAsync = ref.watch(leaderboardListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Peringkat Kejujuran Civitas'),
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(leaderboardListProvider),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(leaderboardListProvider);
            },
            child: leaderboardAsync.when(
              loading: () =>
                  const LoadingView(message: 'Memuat peringkat kejujuran...'),
              error: (e, _) => ErrorView(
                message: 'Gagal memuat papan peringkat: $e',
                onRetry: () => ref.invalidate(leaderboardListProvider),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return ListView(
                    children: const [
                      SizedBox(height: 60),
                      EmptyState(
                        icon: Icons.emoji_events_outlined,
                        title: 'Belum Ada Kontributor',
                        message:
                            'Jadilah mahasiswa pertama yang mengembalikan barang temuan di kampus UBSI Kaliabang!',
                      ),
                    ],
                  );
                }

                final sortedEntries = [...entries]
                  ..sort((a, b) {
                    final cmpReturned = b.returnedCount.compareTo(a.returnedCount);
                    if (cmpReturned != 0) return cmpReturned;
                    return b.points.compareTo(a.points);
                  });
                final top10 = [
                  for (int i = 0; i < sortedEntries.length && i < 10; i++)
                    LeaderboardEntryModel(
                      rank: i + 1,
                      userId: sortedEntries[i].userId,
                      fullName: sortedEntries[i].fullName,
                      nim: sortedEntries[i].nim,
                      avatarUrl: sortedEntries[i].avatarUrl,
                      returnedCount: sortedEntries[i].returnedCount,
                      points: sortedEntries[i].points,
                    ),
                ];

                final top3 = top10.take(3).toList();
                final others = top10.skip(3).toList();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Header Card Neo-Brutalism
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppColors.neoBox(
                        color: AppColors.primary,
                        radius: 18,
                        borderWidth: 2,
                        shadowOffset: const Offset(4, 4),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PAPAN INTEGRITAS KAMPUS',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pahlawan Kejujuran UBSI',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Apresiasi bagi civitas akademika ${AppConstants.campusName} yang mengembalikan barang temuan kepada pemilik sah.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Top 3 Podium Card Neo-Brutalism
                    if (top3.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 18, 12, 0),
                        decoration: AppColors.neoBox(
                          color: AppColors.surface,
                          radius: 18,
                          borderWidth: 2,
                          shadowOffset: const Offset(4, 4),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Rank 2
                            if (top3.length > 1)
                              Expanded(
                                child: _PodiumCol(
                                  entry: top3[1],
                                  avatarBg: AppColors.surfaceContainer,
                                  badgeBg: AppColors.surfaceContainerLow,
                                  podiumBg: AppColors.surfaceContainer,
                                  podiumHeight: 86,
                                  rankLabel: '2',
                                ),
                              ),
                            const SizedBox(width: 8),
                            // Rank 1
                            Expanded(
                              child: _PodiumCol(
                                entry: top3[0],
                                avatarBg: AppColors.accentYellowLight,
                                badgeBg: AppColors.accentYellow,
                                podiumBg: const Color(0xFFEAB308),
                                podiumHeight: 118,
                                rankLabel: '1',
                                isFirst: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Rank 3
                            if (top3.length > 2)
                              Expanded(
                                child: _PodiumCol(
                                  entry: top3[2],
                                  avatarBg: AppColors.accentYellowLight,
                                  badgeBg: AppColors.accentYellow,
                                  podiumBg: AppColors.accentYellowLight,
                                  podiumHeight: 68,
                                  rankLabel: '3',
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    // Ranks #4 and onwards
                    if (others.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Peringkat Civitas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: AppColors.neoBox(
                              color: AppColors.accentYellowLight,
                              radius: 999,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: Text(
                              '4 - ${top10.length}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...others.map((entry) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: AppColors.neoBox(
                              color: AppColors.surface,
                              radius: 16,
                              borderWidth: 2,
                              shadowOffset: const Offset(3, 3),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.neoBorder,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${entry.rank}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.neoBorder,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _UserAvatarCircle(
                                  avatarUrl: entry.avatarUrl,
                                  fullName: entry.fullName,
                                  size: 36,
                                  backgroundColor: entry.rank % 2 == 0
                                      ? AppColors.infoContainer
                                      : AppColors.secondaryContainer,
                                  fontSize: 14,
                                  borderWidth: 1.6,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${entry.returnedCount} barang dikembalikan',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${entry.points}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const Text(
                                      'Poin',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )),
                      const SizedBox(height: 12),
                    ],

                    // Privacy Protection Notice
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppColors.neoBox(
                        color: AppColors.surfaceContainerLow,
                        radius: 14,
                        borderWidth: 1.8,
                        shadowOffset: const Offset(2.5, 2.5),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Perlindungan Privasi: Papan peringkat hanya menampilkan nama civitas untuk kenyamanan bersama. Data sensitif seperti NIM, nomor telepon, dan email tetap terjaga kerahasiaannya.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PodiumCol extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final Color avatarBg;
  final Color badgeBg;
  final Color podiumBg;
  final double podiumHeight;
  final String rankLabel;
  final bool isFirst;

  const _PodiumCol({
    required this.entry,
    required this.avatarBg,
    required this.badgeBg,
    required this.podiumBg,
    required this.podiumHeight,
    required this.rankLabel,
    this.isFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFirst) ...[
          const Icon(
            Icons.military_tech_rounded,
            color: Color(0xFFEAB308),
            size: 26,
          ),
          const SizedBox(height: 4),
        ],
        Stack(
          clipBehavior: Clip.none,
          children: [
            _UserAvatarCircle(
              avatarUrl: entry.avatarUrl,
              fullName: entry.fullName,
              size: isFirst ? 60 : 48,
              backgroundColor: avatarBg,
              fontSize: isFirst ? 22 : 17,
              borderWidth: 2,
            ),
            Positioned(
              bottom: -2,
              right: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.neoBorder, width: 1.6),
                ),
                child: Center(
                  child: Text(
                    rankLabel,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.neoBorder,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          entry.displayName,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          '${entry.points} Poin',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        Text(
          '${entry.returnedCount} barang',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          height: podiumHeight,
          decoration: BoxDecoration(
            color: podiumBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: const Border(
              top: BorderSide(color: AppColors.neoBorder, width: 2),
              left: BorderSide(color: AppColors.neoBorder, width: 2),
              right: BorderSide(color: AppColors.neoBorder, width: 2),
            ),
          ),
          child: Center(
            child: Text(
              '#$rankLabel',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.neoBorder,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UserAvatarCircle extends StatelessWidget {
  final String? avatarUrl;
  final String fullName;
  final double size;
  final Color backgroundColor;
  final double fontSize;
  final double borderWidth;

  const _UserAvatarCircle({
    required this.avatarUrl,
    required this.fullName,
    required this.size,
    required this.backgroundColor,
    required this.fontSize,
    this.borderWidth = 1.8,
  });

  @override
  Widget build(BuildContext context) {
    final initial =
        fullName.isNotEmpty ? fullName[0].toUpperCase() : 'M';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.neoBorder, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: (avatarUrl != null && avatarUrl!.isNotEmpty)
          ? Image.network(
              avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neoBorder,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neoBorder,
                ),
              ),
            ),
    );
  }
}
