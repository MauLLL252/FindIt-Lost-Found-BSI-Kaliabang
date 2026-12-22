import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import 'claim_providers.dart';

class ClaimDetailScreen extends ConsumerWidget {
  final String claimId;

  const ClaimDetailScreen({super.key, required this.claimId});

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/my-reports');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimAsync = ref.watch(claimDetailProvider(claimId));

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.go('/my-reports');
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Kembali',
            onPressed: () => _goBack(context),
          ),
          title: const Text('Detail Status Klaim'),
        ),
        body: claimAsync.when(
        loading: () => const LoadingView(message: 'Memuat data klaim...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat status klaim: $e',
          onRetry: () => ref.invalidate(claimDetailProvider(claimId)),
        ),
        data: (claim) {
          final report = claim.report;
          Color statusBg;
          Color statusTextColor;
          String statusTitle;
          String statusDesc;
          IconData statusIcon;

          switch (claim.status) {
            case 'approved':
              statusBg = AppColors.successContainer;
              statusTextColor = AppColors.success;
              statusTitle = 'Klaim Kepemilikan Disetujui';
              statusDesc =
                  'Petugas loket telah memvalidasi bukti kecocokan Anda. Barang siap diambil di Ruang BAAK Gedung A Lt. 1.';
              statusIcon = Icons.check_circle_outline_rounded;
              break;
            case 'rejected':
              statusBg = AppColors.errorContainer;
              statusTextColor = AppColors.error;
              statusTitle = 'Pengajuan Klaim Ditolak';
              statusDesc =
                  'Bukti ciri khusus yang dilampirkan belum cocok dengan catatan fisik barang.';
              statusIcon = Icons.cancel_outlined;
              break;
            case 'completed':
              statusBg = AppColors.infoContainer;
              statusTextColor = AppColors.primary;
              statusTitle = 'Serah Terima Selesai';
              statusDesc =
                  'Barang telah berhasil diserahterimakan di kampus. Terima kasih telah menggunakan FindIt.';
              statusIcon = Icons.verified_rounded;
              break;
            case 'pending':
            default:
              statusBg = AppColors.warningContainer;
              statusTextColor = AppColors.warning;
              statusTitle = 'Menunggu Pemeriksaan';
              statusDesc =
                  'Admin loket BAAK sedang meninjau deskripsi bukti rahasia yang Anda ajukan.';
              statusIcon = Icons.hourglass_top_rounded;
              break;
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusIcon, size: 16, color: statusTextColor),
                              const SizedBox(width: 6),
                              Text(
                                claim.statusDisplay,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: statusTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          statusTitle,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          statusDesc,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Diajukan pada: ${DateFormatter.formatFullDate(claim.createdAt)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Admin Moderation Note
                  if (claim.adminNote != null && claim.adminNote!.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: claim.isApproved
                            ? AppColors.successContainer.withValues(alpha: 0.3)
                            : AppColors.errorContainer.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: claim.isApproved
                              ? AppColors.success.withValues(alpha: 0.3)
                              : AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 18,
                                color: claim.isApproved
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Catatan Petugas Admin Kampus',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '“${claim.adminNote!}”',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
                          ),
                          if (claim.reviewedAt != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Diverifikasi: ${DateFormatter.formatFullDate(claim.reviewedAt!)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // If Approved: Physical Handover Pick-up Notice
                  if (claim.isApproved) ...[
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
                          const Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Petunjuk Pengambilan Fisik Barang',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const _InfoBullet(
                            title: 'Lokasi Pengambilan',
                            content:
                                'Ruang BAAK / Kemahasiswaan Gedung A Lt. 1, ${AppConstants.campusName}.',
                          ),
                          const SizedBox(height: 8),
                          const _InfoBullet(
                            title: 'Jam Layanan',
                            content:
                                'Senin – Jumat (08.30 – 16.00 WIB). Menemui petugas Lost & Found kampus.',
                          ),
                          const SizedBox(height: 8),
                          const _InfoBullet(
                            title: 'Syarat Pengambilan',
                            content:
                                'Tunjukkan Kartu Tanda Mahasiswa (KTM) aktif dan buka layar status klaim disetujui ini di hadapan admin.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Item Reference Card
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
                            'Barang yang Diklaim',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.inventory_2_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      report.itemName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Kode: ${report.reportCode} • Lokasi: ${report.location}',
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
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Buka Detail Laporan Penemuan'),
                            onPressed: () => context.push('/report/${report.id}'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Secret Proof Card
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
                        const Row(
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Bukti Rahasia yang Anda Ajukan',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          claim.proofDescription,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.5,
                          ),
                        ),
                        if (claim.proofStoragePath != null) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Foto Bukti Privat:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Consumer(
                            builder: (ctx, ref, _) {
                              final signedUrlAsync = ref.watch(
                                claimProofSignedUrlProvider(
                                  claim.proofStoragePath!,
                                ),
                              );
                              return signedUrlAsync.when(
                                loading: () => const SizedBox(
                                  height: 120,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                                error: (_, _) => const Text(
                                  'Gagal memuat preview bukti privat.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.error,
                                  ),
                                ),
                                data: (url) {
                                  if (url == null) {
                                    return const Text(
                                      'Bukti tidak dapat diakses.',
                                    );
                                  }
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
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
                  const SizedBox(height: 24),

                  // Back button
                  AppButton(
                    label: 'Kembali',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => _goBack(context),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  final String title;
  final String content;

  const _InfoBullet({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          content,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
