import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../claims/presentation/claim_providers.dart';
import '../../reports/presentation/report_providers.dart';
import 'admin_providers.dart';

class AdminClaimDetailScreen extends ConsumerStatefulWidget {
  final String claimId;

  const AdminClaimDetailScreen({super.key, required this.claimId});

  @override
  ConsumerState<AdminClaimDetailScreen> createState() =>
      _AdminClaimDetailScreenState();
}

class _AdminClaimDetailScreenState
    extends ConsumerState<AdminClaimDetailScreen> {
  final _adminNoteController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _adminNoteController.dispose();
    super.dispose();
  }

  Future<void> _processClaim(bool approve) async {
    final note = _adminNoteController.text.trim();
    if (!approve && note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alasan penolakan wajib diisi pada catatan admin!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      await repo.reviewClaim(
        claimId: widget.claimId,
        approve: approve,
        adminNote: note.isNotEmpty
            ? note
            : (approve
                ? 'Bukti klaim cocok dengan catatan barang. Silakan lakukan pengambilan di loket.'
                : 'Bukti klaim tidak cocok.'),
      );

      ref.invalidate(pendingClaimsQueueProvider);
      ref.invalidate(adminStatsProvider);
      ref.invalidate(adminClaimDetailProvider(widget.claimId));
      ref.invalidate(claimDetailProvider(widget.claimId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approve
                  ? 'Klaim berhasil disetujui! Status laporan menjadi "Ada Kecocokan".'
                  : 'Klaim ditolak.',
            ),
            backgroundColor:
                approve ? AppColors.success : AppColors.error,
          ),
        );
        if (approve) {
          // Navigasi ke opsi serah terima fisik
          context.pushReplacement('/admin/handover/${widget.claimId}');
        } else {
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memproses klaim: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final claimAsync = ref.watch(adminClaimDetailProvider(widget.claimId));
    final reportRepo = ref.watch(reportRepositoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Validasi Bukti Klaim'),
      ),
      body: claimAsync.when(
        loading: () => const LoadingView(message: 'Memuat data klaim...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat klaim: $e',
          onRetry: () =>
              ref.invalidate(adminClaimDetailProvider(widget.claimId)),
        ),
        data: (claim) {
          final report = claim.report;
          final isPending = claim.status == 'pending';
          final isApproved = claim.status == 'approved';

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status Pill Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isPending
                              ? AppColors.warningContainer
                              : isApproved
                                  ? AppColors.successContainer
                                  : AppColors.errorContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          claim.statusDisplay.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isPending
                                ? AppColors.warning
                                : isApproved
                                    ? AppColors.success
                                    : AppColors.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Item summary card
                      if (report != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Barang Temuan yang Diklaim',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                report.itemName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Kode: ${report.reportCode} • Lokasi: ${report.location}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Ditemukan: ${DateFormatter.formatFullDate(report.incidentAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (report.images.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    reportRepo.getPublicImageUrl(
                                      report.images.first.storagePath,
                                    ),
                                    height: 120,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Claimant identity
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Data Mahasiswa Penuntut (Claimant)',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Color(0xFFF3E8FF),
                                  child: Icon(
                                    Icons.person,
                                    color: Color(0xFF6B46C1),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        claim.claimant?.fullName ?? 'Mahasiswa',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'NIM: ${claim.claimant?.nim ?? '-'} • ${claim.claimant?.email ?? '-'}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Secret Proof Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.shield_outlined,
                                  color: AppColors.warning,
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Bukti Ciri-Ciri Rahasia dari Penuntut',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                claim.proofDescription,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textPrimary,
                                  height: 1.5,
                                ),
                              ),
                            ),
                            if (claim.proofStoragePath != null) ...[
                              const SizedBox(height: 12),
                              const Text(
                                'Foto Dokumen / Bukti Privat:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Consumer(
                                builder: (ctx, ref, _) {
                                  final signedUrlAsync = ref.watch(
                                    claimProofSignedUrlProvider(
                                      claim.proofStoragePath!,
                                    ),
                                  );
                                  return signedUrlAsync.when(
                                    loading: () => const SizedBox(
                                      height: 100,
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    ),
                                    error: (_, _) => const Text(
                                      'Gagal memuat foto bukti.',
                                      style: TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12,
                                      ),
                                    ),
                                    data: (url) {
                                      if (url == null) {
                                        return const Text(
                                          'Foto bukti tidak dapat diakses.',
                                        );
                                      }
                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          url,
                                          height: 180,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Admin Note Input
                      if (isPending) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Catatan Pemeriksaan Admin',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Catatan ini akan dikirim kepada mahasiswa pemilik klaim.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _adminNoteController,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  hintText:
                                      'Contoh: Bukti cocok 100% dengan catatan posko. Silakan bawa KTM...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Actions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: SafeArea(
                  child: isPending
                      ? Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.error),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _isLoading
                                    ? null
                                    : () => _processClaim(false),
                                child: const Text(
                                  'Tolak Klaim',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: AppButton(
                                label: 'Setujui Klaim',
                                icon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                isLoading: _isLoading,
                                onPressed: () => _processClaim(true),
                              ),
                            ),
                          ],
                        )
                      : isApproved
                          ? AppButton(
                              label: 'Lanjut ke Konfirmasi Serah Terima Fisik',
                              icon: const Icon(
                                Icons.handshake_outlined,
                                size: 18,
                                color: Colors.white,
                              ),
                              onPressed: () => context.push(
                                '/admin/handover/${widget.claimId}',
                              ),
                            )
                          : Center(
                              child: Text(
                                'Klaim ini telah berstatus: ${claim.statusDisplay}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
