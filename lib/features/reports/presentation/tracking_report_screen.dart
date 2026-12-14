import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_chip.dart';
import '../domain/report_model.dart';
import 'report_providers.dart';

class TrackingReportScreen extends ConsumerWidget {
  final String reportId;

  const TrackingReportScreen({
    super.key,
    required this.reportId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(reportDetailProvider(reportId));
    final updatesAsync = ref.watch(reportUpdatesProvider(reportId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tracking Laporan'),
      ),
      body: reportAsync.when(
        loading: () => const LoadingView(message: 'Memuat riwayat tracking...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat status laporan: $e',
          onRetry: () {
            ref.invalidate(reportDetailProvider(reportId));
            ref.invalidate(reportUpdatesProvider(reportId));
          },
        ),
        data: (report) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          report.reportCode,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        AppStatusChip(
                          status: report.status,
                          reportType: report.reportType,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.itemName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tipe: ${report.isLost ? 'Barang Hilang' : 'Barang Temuan'} • Lokasi: ${report.location}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (report.isLost && report.searchStartedAt != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.hourglass_bottom_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Pencarian aktif sejak ${DateFormatter.timeAgo(report.searchStartedAt!)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Stepper Flow Card
              Container(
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
                      'Tahapan Penanganan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildStepper(report),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Updates Log Card
              Container(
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
                      'Catatan Riwayat Moderasi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    updatesAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      error: (e, _) => Text(
                        'Belum ada log moderasi tercatat: $e',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      data: (updates) {
                        if (updates.isEmpty) {
                          return const Text(
                            'Belum ada catatan riwayat dari admin.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          );
                        }
                        return Column(
                          children: updates.map((up) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    margin: const EdgeInsets.only(top: 5),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Status: ${up.newStatus.toUpperCase()}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            if (up.createdAt != null)
                                              Text(
                                                DateFormatter.formatDateOnly(up.createdAt!),
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                        if (up.note != null && up.note!.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            up.note!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStepper(ReportModel report) {
    if (report.status == 'rejected') {
      return Column(
        children: [
          _StepNode(
            title: 'Laporan Dibuat',
            subtitle: DateFormatter.formatFullDate(report.createdAt ?? DateTime.now()),
            isCompleted: true,
            isCurrent: false,
          ),
          _StepNode(
            title: 'Verifikasi Admin: Ditolak',
            subtitle: report.adminNote ?? 'Laporan tidak memenuhi kriteria verifikasi.',
            isCompleted: false,
            isCurrent: true,
            isRejected: true,
            isLast: true,
          ),
        ],
      );
    }

    if (report.status == 'closed') {
      return Column(
        children: [
          _StepNode(
            title: 'Laporan Dibuat',
            subtitle: DateFormatter.formatFullDate(report.createdAt ?? DateTime.now()),
            isCompleted: true,
            isCurrent: false,
          ),
          const _StepNode(
            title: 'Pencarian Aktif di Kampus',
            subtitle: 'Laporan telah dipublikasikan ke civitas UBSI Kaliabang',
            isCompleted: true,
            isCurrent: false,
          ),
          _StepNode(
            title: 'Kasus Ditutup (Belum Ditemukan)',
            subtitle: report.adminNote ??
                'Pencarian diarsipkan oleh petugas kampus karena belum ditemukan.',
            isCompleted: false,
            isCurrent: true,
            isRejected: true,
            isLast: true,
          ),
        ],
      );
    }

    final steps = [
      _StepInfo(
        title: 'Laporan Dibuat',
        subtitle: 'Pengguna mengirimkan informasi barang',
        state: _StepState.completed,
      ),
      _StepInfo(
        title: 'Verifikasi Admin',
        subtitle: report.isPending
            ? 'Menunggu pemeriksaan petugas'
            : 'Laporan disetujui petugas',
        state: report.isPending ? _StepState.current : _StepState.completed,
      ),
      _StepInfo(
        title: report.isLost ? 'Pencarian Aktif' : 'Publikasi Barang Temuan',
        subtitle: report.isLost
            ? 'Pencarian berlangsung di kampus'
            : 'Barang siap dicocokkan pemilik',
        state: report.isPending
            ? _StepState.upcoming
            : (report.status == 'active' ? _StepState.current : _StepState.completed),
      ),
      _StepInfo(
        title: 'Proses Klaim & Verifikasi Pemilik',
        subtitle: 'Mencocokkan bukti kepemilikan rahasia',
        state: report.status == 'matched'
            ? _StepState.current
            : (report.isCompleted ? _StepState.completed : _StepState.upcoming),
      ),
      _StepInfo(
        title: 'Serah Terima Fisik Selesai',
        subtitle: 'Barang berhasil dikembalikan ke pemilik sah',
        state: report.isCompleted ? _StepState.completed : _StepState.upcoming,
        isLast: true,
      ),
    ];

    return Column(
      children: steps.map((s) {
        return _StepNode(
          title: s.title,
          subtitle: s.subtitle,
          isCompleted: s.state == _StepState.completed,
          isCurrent: s.state == _StepState.current,
          isLast: s.isLast,
        );
      }).toList(),
    );
  }
}

enum _StepState { completed, current, upcoming }

class _StepInfo {
  final String title;
  final String subtitle;
  final _StepState state;
  final bool isLast;

  _StepInfo({
    required this.title,
    required this.subtitle,
    required this.state,
    this.isLast = false,
  });
}

class _StepNode extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isCompleted;
  final bool isCurrent;
  final bool isRejected;
  final bool isLast;

  const _StepNode({
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
    this.isCurrent = false,
    this.isRejected = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    Color iconColor;
    Color nodeColor;
    IconData icon;

    if (isRejected) {
      nodeColor = AppColors.errorContainer;
      iconColor = AppColors.error;
      icon = Icons.cancel_rounded;
    } else if (isCompleted) {
      nodeColor = AppColors.successContainer;
      iconColor = AppColors.success;
      icon = Icons.check_circle_rounded;
    } else if (isCurrent) {
      nodeColor = AppColors.infoContainer;
      iconColor = AppColors.primary;
      icon = Icons.radio_button_checked_rounded;
    } else {
      nodeColor = AppColors.surfaceContainer;
      iconColor = AppColors.textSecondary;
      icon = Icons.radio_button_unchecked_rounded;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step Node icon & connector line
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: nodeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: isCompleted ? AppColors.success : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isCurrent || isCompleted
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isRejected
                          ? AppColors.error
                          : (isCurrent
                              ? AppColors.primary
                              : (isCompleted
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
