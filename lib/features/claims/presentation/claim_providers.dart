import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/claim_repository.dart';
import '../domain/claim_model.dart';

final claimRepositoryProvider = Provider<ClaimRepository>((ref) {
  return ClaimRepository();
});

/// Mengambil daftar klaim yang diajukan oleh user yang sedang login
final myClaimsProvider = FutureProvider.autoDispose<List<ClaimModel>>((ref) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return [];
  final repo = ref.watch(claimRepositoryProvider);
  return repo.fetchMyClaims(user.id);
});

/// Mengambil detail klaim spesifik berdasarkan claimId
final claimDetailProvider =
    FutureProvider.autoDispose.family<ClaimModel, String>((ref, claimId) async {
  final repo = ref.watch(claimRepositoryProvider);
  return repo.fetchClaimById(claimId);
});

/// Mengecek apakah user yang sedang login sudah mengajukan klaim untuk laporan tertentu
final claimForReportProvider =
    FutureProvider.autoDispose.family<ClaimModel?, String>((ref, reportId) async {
  final user = ref.watch(currentAuthUserProvider);
  if (user == null) return null;
  final repo = ref.watch(claimRepositoryProvider);
  return repo.fetchClaimForReport(reportId, user.id);
});

/// Mengambil signed URL sementara untuk melihat foto bukti privat di Supabase Storage
final claimProofSignedUrlProvider =
    FutureProvider.autoDispose.family<String?, String>((ref, storagePath) async {
  final repo = ref.watch(claimRepositoryProvider);
  return repo.getClaimProofSignedUrl(storagePath);
});
