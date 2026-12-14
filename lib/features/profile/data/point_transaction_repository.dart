import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/point_transaction_model.dart';

class PointTransactionRepository {
  final SupabaseClient _client;

  PointTransactionRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Mengambil riwayat mutasi poin (perolehan & penukaran) milik mahasiswa
  Future<List<PointTransactionModel>> fetchMyPointTransactions(
      String userId) async {
    try {
      final response = await _client
          .from('point_transactions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((item) =>
              PointTransactionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat riwayat mutasi poin: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat riwayat poin: $e',
      );
    }
  }
}
