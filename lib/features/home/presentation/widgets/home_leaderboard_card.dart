import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../leaderboard/domain/leaderboard_entry_model.dart';
import '../../../leaderboard/presentation/leaderboard_providers.dart';

/// Kartu Top 5 Leaderboard pada Beranda Mahasiswa (Gaya Neo-Brutalism):
/// - Top 3 ditonjolkan dengan diagram batang vertikal (podium Emas, Perak, Perunggu).
/// - Peringkat 4 & 5 ditampilkan sebagai diagram batang horizontal ringkas.
/// - Menekan kartu langsung mengarahkan ke halaman Leaderboard penuh (/leaderboard).
class HomeLeaderboardCard extends ConsumerWidget {
  const HomeLeaderboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboardAsync = ref.watch(leaderboardListProvider);

    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 18,
        borderWidth: 2,
        shadowOffset: const Offset(4, 4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/leaderboard'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: AppColors.neoBox(
                        color: AppColors.accentYellow,
                        radius: 10,
                        borderWidth: 1.8,
                        shadowOffset: const Offset(2, 2),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: AppColors.neoBorder,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Top 5 Pahlawan Kejujuran',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Ketuk untuk lihat semua peringkat kampus',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.infoContainer,
                        radius: 8,
                        borderWidth: 1.5,
                        shadowOffset: const Offset(1.5, 1.5),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Semua',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Body
                leaderboardAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                  error: (_, _) => const _EmptyLeaderboardNotice(),
                  data: (entries) {
                    if (entries.isEmpty) {
                      return const _EmptyLeaderboardNotice();
                    }

                    final top5 = entries.take(5).toList();
                    final maxPoints = math.max(
                      top5.map((e) => e.points).reduce(math.max),
                      1,
                    );

                    final top3 = top5.take(3).toList();
                    final rank45 = top5.length > 3
                        ? top5.sublist(3)
                        : <LeaderboardEntryModel>[];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // TOP 3: Diagram Batang Vertikal (Podium Neo-Brutalism)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (top3.length > 1)
                              Expanded(
                                child: _VerticalBarColumn(
                                  entry: top3[1],
                                  maxPoints: maxPoints,
                                  barColor: const Color(0xFFCBD5E1),
                                  badgeColor: const Color(0xFF475569),
                                  rankLabel: '#2',
                                  maxBarHeight: 74,
                                ),
                              )
                            else
                              const Expanded(child: SizedBox.shrink()),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _VerticalBarColumn(
                                entry: top3[0],
                                maxPoints: maxPoints,
                                barColor: AppColors.accentYellow,
                                badgeColor: const Color(0xFFB45309),
                                rankLabel: '#1',
                                maxBarHeight: 96,
                                isChampion: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (top3.length > 2)
                              Expanded(
                                child: _VerticalBarColumn(
                                  entry: top3[2],
                                  maxPoints: maxPoints,
                                  barColor: const Color(0xFFFDBA74),
                                  badgeColor: const Color(0xFF9A3412),
                                  rankLabel: '#3',
                                  maxBarHeight: 58,
                                ),
                              )
                            else
                              const Expanded(child: SizedBox.shrink()),
                          ],
                        ),

                        // RANK 4 & 5: Diagram Batang Horizontal
                        if (rank45.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          ...rank45.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _HorizontalBarRow(
                                entry: entry,
                                maxPoints: maxPoints,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VerticalBarColumn extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final int maxPoints;
  final Color barColor;
  final Color badgeColor;
  final String rankLabel;
  final double maxBarHeight;
  final bool isChampion;

  const _VerticalBarColumn({
    required this.entry,
    required this.maxPoints,
    required this.barColor,
    required this.badgeColor,
    required this.rankLabel,
    required this.maxBarHeight,
    this.isChampion = false,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (entry.points / maxPoints).clamp(0.25, 1.0);
    final barHeight = isChampion
        ? maxBarHeight
        : math.max(38.0, maxBarHeight * ratio);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isChampion)
          const Icon(
            Icons.workspace_premium_rounded,
            color: Color(0xFFD97706),
            size: 18,
          ),
        Container(
          width: isChampion ? 40 : 34,
          height: isChampion ? 40 : 34,
          decoration: BoxDecoration(
            color: barColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.neoBorder, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.neoBorder,
                offset: Offset(1.5, 1.5),
                blurRadius: 0,
              ),
            ],
          ),
          child: Center(
            child: Text(
              entry.displayName[0].toUpperCase(),
              style: TextStyle(
                fontSize: isChampion ? 15 : 13,
                fontWeight: FontWeight.w900,
                color: AppColors.neoBorder,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isChampion ? 12 : 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          '${entry.points} pts',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: badgeColor,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: barHeight,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: Border.all(color: AppColors.neoBorder, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppColors.neoBorder,
                offset: Offset(2.5, 2.5),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                rankLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neoBorder,
                ),
              ),
              if (entry.returnedCount > 0)
                Text(
                  '${entry.returnedCount} brg',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.neoBorder,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HorizontalBarRow extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final int maxPoints;

  const _HorizontalBarRow({
    required this.entry,
    required this.maxPoints,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = (entry.points / maxPoints).clamp(0.14, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              alignment: Alignment.centerLeft,
              child: Text(
                '#${entry.rank}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                entry.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${entry.points} pts',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          height: 11,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.neoBorder, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: ratio,
            child: Container(
              color: AppColors.accentSky,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyLeaderboardNotice extends StatelessWidget {
  const _EmptyLeaderboardNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: AppColors.neoBox(
        color: AppColors.accentYellowLight,
        radius: 12,
        borderWidth: 1.8,
        shadowOffset: const Offset(2, 2),
      ),
      child: const Row(
        children: [
          Icon(Icons.stars_rounded, color: AppColors.neoBorder, size: 24),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Laporkan barang temuan dan jadilah peringkat #1 Pahlawan Kejujuran UBSI Kaliabang!',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.neoBorder,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
