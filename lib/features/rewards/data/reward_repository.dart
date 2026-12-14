import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/reward_model.dart';
import '../domain/reward_redemption_model.dart';

class RewardRepository {
  final SupabaseClient _client;

  RewardRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Mengambil katalog hadiah yang sedang aktif
  Future<List<RewardModel>> fetchActiveRewards() async {
    try {
      final response = await _client
          .from('rewards')
          .select()
          .eq('is_active', true)
          .order('points_cost', ascending: true);

      final list = (response as List)
          .map((item) => RewardModel.fromJson(item as Map<String, dynamic>))
          .toList();

      // Jika database kosong, masukkan default 4 item awal kampus secara otomatis
      if (list.isEmpty) {
        await _seedDefaultRewards();
        return fetchActiveRewards();
      }

      return list;
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat katalog hadiah: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memuat katalog hadiah: $e',
      );
    }
  }

  /// Mengambil seluruh hadiah untuk kebutuhan manajemen admin
  Future<List<RewardModel>> fetchAllRewards() async {
    try {
      final response = await _client
          .from('rewards')
          .select()
          .order('points_cost', ascending: true);

      return (response as List)
          .map((item) => RewardModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException(
        message: 'Gagal memuat daftar hadiah admin: $e',
      );
    }
  }

  /// Menukar hadiah dengan poin mahasiswa (Atomic RPC dengan fallback)
  Future<RewardRedemptionModel> redeemReward({
    required String rewardId,
    required String userId,
  }) async {
    try {
      // 1. Coba panggil RPC aman di PostgreSQL
      try {
        final rpcResult = await _client.rpc(
          'redeem_reward',
          params: {'p_reward_id': rewardId},
        );

        if (rpcResult != null && rpcResult['redemption_id'] != null) {
          final redemptionId = rpcResult['redemption_id'] as String;
          final response = await _client
              .from('reward_redemptions')
              .select('*, rewards(*)')
              .eq('id', redemptionId)
              .single();
          return RewardRedemptionModel.fromJson(response);
        }
      } catch (rpcError) {
        // Jika RPC menolak karena saldo/stok, rethrow langsung pesan spesifiknya
        final errText = rpcError.toString().toLowerCase();
        if (errText.contains('saldo poin tidak mencukupi') ||
            errText.contains('stok') ||
            errText.contains('tidak aktif')) {
          throw AppException(
            message: rpcError.toString().replaceAll('Exception: ', ''),
          );
        }
        // Jika RPC belum ada di database, gunakan fallback PostgREST
      }

      // 2. Fallback PostgREST aman jika RPC belum ter-install di Supabase
      final rewardData = await _client
          .from('rewards')
          .select()
          .eq('id', rewardId)
          .single();

      final cost = (rewardData['points_cost'] as num).toInt();
      final currentStock = (rewardData['stock'] as num).toInt();
      final isActive = rewardData['is_active'] as bool? ?? true;

      if (!isActive) {
        throw const AppException(message: 'Hadiah ini sedang tidak aktif.');
      }
      if (currentStock <= 0) {
        throw const AppException(message: 'Maaf, stok hadiah ini telah habis.');
      }

      // Periksa saldo user
      final userPointsData = await _client
          .from('user_points')
          .select('balance')
          .eq('user_id', userId)
          .maybeSingle();

      final balance = (userPointsData?['balance'] as num?)?.toInt() ?? 0;
      if (balance < cost) {
        throw const AppException(
          message: 'Saldo poin kejujuran Anda belum mencukupi untuk menukar hadiah ini.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final randomCode =
          'RWD-KLA-${Random().nextInt(900000) + 100000}';

      // Potong stok
      await _client.from('rewards').update({
        'stock': currentStock - 1,
        'updated_at': now,
      }).eq('id', rewardId);

      // Potong saldo
      await _client.from('user_points').update({
        'balance': balance - cost,
        'updated_at': now,
      }).eq('user_id', userId);

      // Buat voucher redemption
      final redemptionInsert = await _client
          .from('reward_redemptions')
          .insert({
            'redemption_code': randomCode,
            'user_id': userId,
            'reward_id': rewardId,
            'points_spent': cost,
            'status': 'pending',
          })
          .select('*, rewards(*)')
          .single();

      // Catat mutasi poin keluar
      try {
        await _client.from('point_transactions').insert({
          'user_id': userId,
          'redemption_id': redemptionInsert['id'],
          'transaction_type': 'redeem',
          'points': -cost,
          'description':
              'Penukaran hadiah: ${rewardData['name']} (Kode: $randomCode)',
          'created_by': userId,
        });
      } catch (_) {}

      return RewardRedemptionModel.fromJson(redemptionInsert);
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal melakukan penukaran hadiah: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memproses penukaran: $e',
      );
    }
  }

  /// Mengambil daftar riwayat kupon penukaran milik mahasiswa
  Future<List<RewardRedemptionModel>> fetchMyRedemptions(String userId) async {
    try {
      final response = await _client
          .from('reward_redemptions')
          .select('*, rewards(*)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((item) =>
              RewardRedemptionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat kupon Anda: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat kupon: $e',
      );
    }
  }

  /// Mengambil antrean voucher pending untuk diproses admin di loket kampus
  Future<List<RewardRedemptionModel>> fetchPendingRedemptions() async {
    try {
      final response = await _client
          .from('reward_redemptions')
          .select('*, rewards(*), profiles!reward_redemptions_user_id_fkey(*)')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 12));

      return (response as List)
          .map((item) =>
              RewardRedemptionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat antrean penukaran admin: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat antrean hadiah: $e',
      );
    }
  }

  /// Admin menyerahkan hadiah fisik & menyelesaikan voucher (Fulfillment)
  Future<void> fulfillRedemption({required String redemptionId}) async {
    try {
      try {
        await _client.rpc(
          'admin_fulfill_redemption',
          params: {'p_redemption_id': redemptionId},
        );
        return;
      } catch (_) {}

      final adminUser = _client.auth.currentUser;
      final now = DateTime.now().toUtc().toIso8601String();

      await _client.from('reward_redemptions').update({
        'status': 'fulfilled',
        'processed_by': adminUser?.id,
        'processed_at': now,
        'updated_at': now,
      }).eq('id', redemptionId);
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memvalidasi voucher: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat validasi voucher: $e',
      );
    }
  }

  /// Mengambil URL publik gambar hadiah dari bucket `reward-images`
  String getPublicRewardImageUrl(String storagePath) {
    final trimmed = storagePath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return _client.storage
        .from(AppConstants.bucketRewardImages)
        .getPublicUrl(trimmed);
  }

  /// Upload foto hadiah ke bucket `reward-images` dan kembalikan storage path-nya
  Future<String> uploadRewardImage(XFile imageFile) async {
    final bytes = await imageFile.readAsBytes();
    if (bytes.isEmpty) {
      throw const AppException(message: 'File gambar hadiah kosong.');
    }
    if (bytes.length > AppConstants.maxImageSizeBytes) {
      throw const AppException(message: 'Ukuran gambar hadiah maksimal 5MB.');
    }

    final rawName = imageFile.name.isNotEmpty ? imageFile.name : imageFile.path;
    final rawExt =
        rawName.contains('.') ? rawName.split('.').last.toLowerCase() : 'jpg';
    final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'jpeg')
        ? rawExt
        : 'jpg';
    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

    final fileName =
        'reward_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}.$ext';

    await _client.storage.from(AppConstants.bucketRewardImages).uploadBinary(
          fileName,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    return fileName;
  }

  /// Admin menambah hadiah baru ke katalog kampus
  Future<RewardModel> createReward({
    required String name,
    String? description,
    required int pointsCost,
    required int stock,
    bool isActive = true,
    XFile? imageFile,
  }) async {
    try {
      String? imagePath;
      if (imageFile != null) {
        imagePath = await uploadRewardImage(imageFile);
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final row = await _client
          .from(AppConstants.tableRewards)
          .insert({
            'name': name.trim(),
            'description': (description != null && description.trim().isNotEmpty)
                ? description.trim()
                : null,
            'image_path': ?imagePath,
            'points_cost': pointsCost,
            'stock': stock,
            'is_active': isActive,
            'created_at': now,
            'updated_at': now,
          })
          .select()
          .single();

      return RewardModel.fromJson(row);
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal menambah hadiah: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(message: 'Gagal menambah hadiah: $e');
    }
  }

  /// Admin memperbarui detail hadiah (nama, deskripsi, poin, stok, status, gambar)
  Future<RewardModel> updateReward({
    required String rewardId,
    required String name,
    String? description,
    required int pointsCost,
    required int stock,
    required bool isActive,
    XFile? newImageFile,
    bool removeImage = false,
  }) async {
    try {
      String? newImagePath;
      if (newImageFile != null) {
        newImagePath = await uploadRewardImage(newImageFile);
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final payload = <String, dynamic>{
        'name': name.trim(),
        'description': (description != null && description.trim().isNotEmpty)
            ? description.trim()
            : null,
        'points_cost': pointsCost,
        'stock': stock,
        'is_active': isActive,
        'updated_at': now,
      };
      if (newImagePath != null) {
        payload['image_path'] = newImagePath;
      } else if (removeImage) {
        payload['image_path'] = null;
      }

      final row = await _client
          .from(AppConstants.tableRewards)
          .update(payload)
          .eq('id', rewardId)
          .select()
          .single();

      return RewardModel.fromJson(row);
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memperbarui hadiah: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(message: 'Gagal memperbarui hadiah: $e');
    }
  }

  /// Admin memperbarui stok hadiah di katalog
  Future<void> updateRewardStock({
    required String rewardId,
    required int newStock,
    bool? isActive,
  }) async {
    try {
      await _client.from('rewards').update({
        'stock': newStock,
        'is_active': ?isActive,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', rewardId);
    } catch (e) {
      throw AppException(
        message: 'Gagal memperbarui stok hadiah: $e',
      );
    }
  }

  /// Menanam data awal katalog hadiah kampus UBSI Kaliabang jika kosong
  Future<void> _seedDefaultRewards() async {
    try {
      await _client.from('rewards').upsert([
        {
          'name': 'Gantungan Kunci & Stiker FindIt UBSI',
          'description':
              'Merchandise resmi FindIt BSI Kaliabang untuk tas dan helm Anda.',
          'points_cost': 50,
          'stock': 30,
          'is_active': true,
        },
        {
          'name': 'Paket Alat Tulis UBSI (Pulpen & Note)',
          'description':
              'Set alat tulis perkuliahan lengkap untuk kegiatan belajar di kampus.',
          'points_cost': 100,
          'stock': 20,
          'is_active': true,
        },
        {
          'name': 'Totebag Canvas Eksklusif UBSI Kaliabang',
          'description':
              'Tas jinjing kanvas tebal dan ramah lingkungan berlogo UBSI Kaliabang.',
          'points_cost': 200,
          'stock': 15,
          'is_active': true,
        },
        {
          'name': 'Tumbler Stainless Steel FindIt 500ml',
          'description':
              'Botol minum tahan panas dan dingin edisi khusus penjaga integritas kampus.',
          'points_cost': 250,
          'stock': 10,
          'is_active': true,
        },
      ]);
    } catch (_) {
      // Abaikan jika sudah ada constraint
    }
  }
}
