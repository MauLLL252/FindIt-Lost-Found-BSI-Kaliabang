import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/leaderboard_entry_model.dart';

class LeaderboardRepository {
  final SupabaseClient _client;

  LeaderboardRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Mengambil daftar Top 10 peringkat kejujuran mahasiswa berdasarkan barang temuan terbanyak & poin
  Future<List<LeaderboardEntryModel>> fetchLeaderboard() async {
    try {
      // 1. Coba panggil RPC aman SECURITY DEFINER jika tersedia (menembus batasan RLS user_points)
      try {
        final rpcRes = await _client
            .rpc('get_honesty_leaderboard')
            .timeout(const Duration(seconds: 8));
        if (rpcRes is List && rpcRes.isNotEmpty) {
          final parsed = rpcRes
              .map((item) =>
                  LeaderboardEntryModel.fromJson(item as Map<String, dynamic>, 0))
              .toList()
            ..sort((a, b) {
              final cmpReturned = b.returnedCount.compareTo(a.returnedCount);
              if (cmpReturned != 0) return cmpReturned;
              return b.points.compareTo(a.points);
            });

          final top10 = parsed.take(10).toList();
          return [
            for (int i = 0; i < top10.length; i++)
              LeaderboardEntryModel(
                rank: i + 1,
                userId: top10[i].userId,
                fullName: top10[i].fullName,
                nim: top10[i].nim,
                avatarUrl: top10[i].avatarUrl,
                returnedCount: top10[i].returnedCount,
                points: top10[i].points,
              ),
          ];
        }
      } catch (_) {
        // Lanjut ke agregasi PostgREST jika RPC belum dipasang
      }

      // 2. Fallback: Gabungkan data user_points & laporan barang temuan publik
      final results = await Future.wait([
        _client
            .from('user_points')
            .select(
              'user_id, balance, lifetime_earned, profiles(id, full_name, nim, avatar_url)',
            )
            .order('lifetime_earned', ascending: false)
            .limit(20)
            .timeout(const Duration(seconds: 8))
            .catchError((_) => <Map<String, dynamic>>[]),
        _client
            .from('reports')
            .select(
              'user_id, status, profiles!reports_user_id_fkey(id, full_name, avatar_url)',
            )
            .eq('report_type', 'found')
            .inFilter('status', ['active', 'matched', 'completed'])
            .timeout(const Duration(seconds: 8))
            .catchError((_) => <Map<String, dynamic>>[]),
      ]);

      final pointsRows = results[0] as List;
      final foundReports = results[1] as List;

      // Hitung kontribusi per user dari laporan temuan publik
      final Map<String, _AggregatedUser> agg = {};

      for (final row in foundReports) {
        final userId = row['user_id'] as String?;
        if (userId == null) continue;
        final status = row['status'] as String? ?? 'active';
        final profile = row['profiles'] as Map<String, dynamic>?;

        final current = agg.putIfAbsent(
          userId,
          () => _AggregatedUser(
            userId: userId,
            fullName: profile?['full_name'] as String? ?? 'Mahasiswa BSI',
            avatarUrl: profile?['avatar_url'] as String?,
          ),
        );

        if (status == 'completed') {
          current.returnedCount += 1;
          current.estimatedPoints += 30;
        } else {
          current.estimatedPoints += 10;
        }
      }

      for (final row in pointsRows) {
        final userId = row['user_id'] as String?;
        if (userId == null) continue;
        final profile = row['profiles'] as Map<String, dynamic>?;
        final pts = (row['lifetime_earned'] as num?)?.toInt() ??
            (row['balance'] as num?)?.toInt() ??
            0;

        final current = agg.putIfAbsent(
          userId,
          () => _AggregatedUser(
            userId: userId,
            fullName: profile?['full_name'] as String? ?? 'Mahasiswa BSI',
            nim: profile?['nim'] as String?,
            avatarUrl: profile?['avatar_url'] as String?,
          ),
        );

        if (pts > current.estimatedPoints) {
          current.estimatedPoints = pts;
        }
      }

      final sorted = agg.values.toList()
        ..sort((a, b) {
          final cmpReturned = b.returnedCount.compareTo(a.returnedCount);
          if (cmpReturned != 0) return cmpReturned;
          return b.estimatedPoints.compareTo(a.estimatedPoints);
        });

      final List<LeaderboardEntryModel> entries = [];
      for (int i = 0; i < sorted.length && i < 10; i++) {
        final u = sorted[i];
        entries.add(
          LeaderboardEntryModel(
            rank: i + 1,
            userId: u.userId,
            fullName: u.fullName,
            nim: u.nim,
            avatarUrl: u.avatarUrl,
            returnedCount: u.returnedCount,
            points: u.estimatedPoints,
          ),
        );
      }

      return entries;
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat papan peringkat: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat leaderboard: $e',
      );
    }
  }
}

class _AggregatedUser {
  final String userId;
  final String fullName;
  final String? nim;
  final String? avatarUrl;
  int returnedCount = 0;
  int estimatedPoints = 0;

  _AggregatedUser({
    required this.userId,
    required this.fullName,
    this.nim,
    this.avatarUrl,
  });
}
