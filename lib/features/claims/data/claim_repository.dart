import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/claim_model.dart';

class ClaimRepository {
  final SupabaseClient _client;

  ClaimRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Mengirim pengajuan klaim kepemilikan barang temuan
  Future<ClaimModel> submitClaim({
    required String reportId,
    required String userId,
    required String proofDescription,
    XFile? proofImage,
  }) async {
    try {
      String? proofPath;

      // 1. Upload foto bukti ke private bucket claim-proofs jika ada
      if (proofImage != null) {
        final bytes = await proofImage.readAsBytes();
        if (bytes.length > AppConstants.maxImageSizeBytes) {
          throw const AppException(
            message: 'Ukuran file bukti melebihi batas maksimal 5MB.',
          );
        }

        final fileExt = proofImage.name.split('.').last.toLowerCase();
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_claim.$fileExt';
        // Simpan dalam folder userId sesuai RLS policy: (storage.foldername(name))[1] = auth.uid()
        proofPath = '$userId/$fileName';

        await _client.storage.from(AppConstants.bucketClaimProofs).uploadBinary(
              proofPath,
              bytes,
              fileOptions: FileOptions(
                contentType: 'image/$fileExt',
                upsert: false,
              ),
            );
      }

      // 2. Insert klaim baru ke database
      final response = await _client
          .from('claims')
          .insert({
            'report_id': reportId,
            'claimant_id': userId,
            'proof_description': proofDescription,
            'proof_storage_path': proofPath,
            'status': 'pending',
          })
          .select('*, reports(*, categories(*), report_images(*))')
          .single();

      return ClaimModel.fromJson(response);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const AppException(
          message: 'Anda sudah pernah mengajukan klaim untuk barang ini.',
          code: 'DUPLICATE_CLAIM',
        );
      }
      throw AppException(
        message: 'Gagal mengajukan klaim: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memproses klaim: $e',
      );
    }
  }

  /// Mengambil riwayat pengajuan klaim milik mahasiswa tertentu
  Future<List<ClaimModel>> fetchMyClaims(String userId) async {
    try {
      final response = await _client
          .from('claims')
          .select('*, reports(*, categories(*), report_images(*))')
          .eq('claimant_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((item) => ClaimModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat klaim Anda: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat klaim: $e',
      );
    }
  }

  /// Mengambil data detail klaim berdasarkan ID
  Future<ClaimModel> fetchClaimById(String claimId) async {
    try {
      final response = await _client
          .from('claims')
          .select(
            '*, reports(*, categories(*), report_images(*)), claimant:profiles!claimant_id(*)',
          )
          .eq('id', claimId)
          .single();

      return ClaimModel.fromJson(response);
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Klaim tidak ditemukan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat data klaim: $e',
      );
    }
  }

  /// Mengecek apakah user saat ini sudah pernah mengajukan klaim untuk laporan tertentu
  Future<ClaimModel?> fetchClaimForReport(String reportId, String userId) async {
    try {
      final response = await _client
          .from('claims')
          .select('*, reports(*, categories(*), report_images(*))')
          .eq('report_id', reportId)
          .eq('claimant_id', userId)
          .maybeSingle();

      if (response == null) return null;
      return ClaimModel.fromJson(response);
    } catch (_) {
      return null;
    }
  }

  /// Mendapatkan signed URL aman untuk melihat foto bukti privat di claim-proofs
  Future<String?> getClaimProofSignedUrl(String storagePath) async {
    try {
      final signedUrl = await _client.storage
          .from(AppConstants.bucketClaimProofs)
          .createSignedUrl(storagePath, 3600); // 1 jam masa berlaku
      return signedUrl;
    } catch (_) {
      return null;
    }
  }
}
