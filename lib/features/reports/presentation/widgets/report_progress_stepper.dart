import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/report_model.dart';

/// Progress bar visual agar pelapor kehilangan dan penemu sama-sama
/// dapat memantau tahap penanganan laporan secara jelas.
class ReportProgressBar extends StatelessWidget {
  final ReportModel report;

  const ReportProgressBar({
    super.key,
    required this.report,
  });

  int _currentStepIndex(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 0;
      case 'active':
        return 1;
      case 'matched':
        return 2;
      case 'completed':
        return 3;
      default:
        return 1;
    }
  }

  String _statusGuideText(ReportModel report) {
    final s = report.status.toLowerCase();
    if (s == 'rejected') {
      return report.adminNote ??
          'Laporan ditolak oleh admin saat moderasi awal.';
    }
    if (s == 'closed') {
      return report.adminNote ??
          'Kasus ditutup: barang belum berhasil ditemukan hingga batas waktu pencarian.';
    }
    if (report.isLost) {
      switch (s) {
        case 'pending':
          return 'Menunggu admin memeriksa laporan kehilangan sebelum dipublikasikan.';
        case 'active':
          return 'Pengumuman aktif dicari di kampus. Menunggu laporan penemuan dari civitas/posko.';
        case 'matched':
          return 'Kabar baik! Barang terindikasi ditemukan. Proses pencocokan di Loket BAAK Gedung A Lt. 1.';
        case 'completed':
          return 'Barang hilang telah berhasil ditemukan dan kembali ke tangan pemilik.';
      }
    } else {
      switch (s) {
        case 'pending':
          return 'Menunggu admin memeriksa laporan temuan dan mengamankan barang di posko.';
        case 'active':
          return 'Barang temuan sudah tayang. Menunggu pemilik asli mengajukan klaim ciri-ciri rahasia.';
        case 'matched':
          return 'Bukti klaim cocok! Menunggu pemilik mengambil barang secara fisik di Loket BAAK.';
        case 'completed':
          return 'Serah terima fisik selesai. Penemu mendapat apresiasi Poin Kejujuran.';
      }
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final status = report.status.toLowerCase();
    final isRejected = status == 'rejected';
    final isClosed = status == 'closed';

    final stepLabels = report.isLost
        ? const ['Diajukan', 'Dicari', 'Ditemukan', 'Selesai']
        : const ['Diajukan', 'Tayang', 'Diklaim', 'Diserahkan'];

    final currentStep = _currentStepIndex(status);

    return Container(
      width: double.infinity,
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
              Icon(
                isRejected
                    ? Icons.cancel_outlined
                    : (isClosed
                        ? Icons.inventory_2_outlined
                        : Icons.sync_alt_rounded),
                size: 18,
                color: isRejected
                    ? AppColors.error
                    : (isClosed ? AppColors.textSecondary : AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRejected
                      ? 'Progres: Laporan Ditolak'
                      : (isClosed
                          ? 'Progres: Kasus Ditutup (Tidak Ditemukan)'
                          : 'Progres Penanganan (${report.statusDisplay})'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (!isRejected && !isClosed) ...[
            const SizedBox(height: 16),
            Row(
              children: List.generate(stepLabels.length * 2 - 1, (idx) {
                if (idx.isOdd) {
                  final stepBefore = idx ~/ 2;
                  final isLineDone = currentStep > stepBefore;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isLineDone
                            ? AppColors.success
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }

                final stepIndex = idx ~/ 2;
                final isDone = currentStep > stepIndex ||
                    (currentStep == 3 && stepIndex == 3);
                final isActive = !isDone && currentStep == stepIndex;

                return Column(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isDone
                            ? AppColors.success
                            : (isActive
                                ? AppColors.primary
                                : AppColors.surfaceContainerLow),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDone
                              ? AppColors.success
                              : (isActive
                                  ? AppColors.primary
                                  : AppColors.border),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: isDone
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            : Text(
                                '${stepIndex + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      stepLabels[stepIndex],
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: (isActive || isDone)
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isDone
                            ? AppColors.success
                            : (isActive
                                ? AppColors.primary
                                : AppColors.textSecondary),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isRejected
                  ? AppColors.errorContainer
                  : (isClosed
                      ? AppColors.surfaceContainerLow
                      : AppColors.infoContainer.withValues(alpha: 0.6)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _statusGuideText(report),
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: isRejected ? AppColors.error : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
