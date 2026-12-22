import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../core/widgets/status_chip.dart';
import '../../claims/domain/claim_model.dart';
import '../../reports/domain/report_model.dart';
import '../../reports/presentation/report_providers.dart';
import '../../reports/presentation/widgets/report_network_image.dart';
import '../../reports/presentation/widgets/report_progress_stepper.dart';
import 'admin_providers.dart';
import 'widgets/admin_pos_dialogs.dart';

class AdminReportDetailScreen extends ConsumerStatefulWidget {
  final String reportId;

  const AdminReportDetailScreen({super.key, required this.reportId});

  @override
  ConsumerState<AdminReportDetailScreen> createState() =>
      _AdminReportDetailScreenState();
}

class _AdminReportDetailScreenState
    extends ConsumerState<AdminReportDetailScreen> {
  final _adminNoteController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _adminNoteController.dispose();
    super.dispose();
  }

  Future<void> _approveReport(ReportModel report) async {
    String? lockerCode;
    if (report.isFound) {
      lockerCode = await showAdminLockerPickerDialog(
        context,
        ref,
        report: report,
      );
      if (lockerCode == null || !mounted) return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      final rawNote = _adminNoteController.text.trim();
      final baseNote = rawNote.isNotEmpty
          ? rawNote
          : 'Laporan disetujui admin dan aktif dipublikasikan.';
      final combinedNote =
          lockerCode != null ? '[Loker: $lockerCode] • $baseNote' : baseNote;

      await repo.approveReport(
        reportId: widget.reportId,
        adminNote: combinedNote,
      );

      if (lockerCode != null && lockerCode.isNotEmpty) {
        try {
          await repo.updateReportLockerCode(
            reportId: widget.reportId,
            lockerCode: lockerCode,
          );
        } catch (_) {}
      }

      invalidateAllAdminReportProviders(ref);
      ref.invalidate(reportDetailProvider(widget.reportId));
      ref.invalidate(reportUpdatesProvider(widget.reportId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lockerCode != null
                  ? 'Titipan disetujui & disimpan di $lockerCode!'
                  : 'Laporan berhasil disetujui!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyetujui: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeLocker(ReportModel report, String? currentLocker) async {
    final newLocker = await showAdminLockerPickerDialog(
      context,
      ref,
      report: report,
      currentLocker: currentLocker,
      title: currentLocker == null ? 'Pilih Loker Penyimpanan' : 'Pindah Loker',
      confirmLabel: 'SIMPAN LOKER',
    );
    if (newLocker == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(adminRepositoryProvider).updateReportLockerCode(
            reportId: report.id,
            lockerCode: newLocker,
          );
      invalidateAllAdminReportProviders(ref);
      ref.invalidate(reportDetailProvider(widget.reportId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Barang ditempatkan di $newLocker.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengubah loker: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _releaseLocker(ReportModel report) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(adminRepositoryProvider).releaseLocker(reportId: report.id);
      invalidateAllAdminReportProviders(ref);
      ref.invalidate(reportDetailProvider(widget.reportId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loker berhasil dikosongkan / dilepas.'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal melepas loker: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProgress({
    required String oldStatus,
    required String newStatus,
    required String successMessage,
  }) async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      await repo.updateReportProgress(
        reportId: widget.reportId,
        oldStatus: oldStatus,
        newStatus: newStatus,
        note: _adminNoteController.text.trim(),
      );

      // Jika diselesaikan atau ditutup, pastikan loker ikut dilepas otomatis
      if (newStatus == 'completed' || newStatus == 'closed') {
        try {
          await repo.releaseLocker(reportId: widget.reportId);
        } catch (_) {}
      }

      invalidateAllAdminReportProviders(ref);
      ref.invalidate(reportDetailProvider(widget.reportId));
      ref.invalidate(reportUpdatesProvider(widget.reportId));

      if (mounted) {
        _adminNoteController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            backgroundColor: newStatus == 'closed'
                ? AppColors.textSecondary
                : AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memperbarui status: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showRejectDialog() {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tolak Laporan Ini?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan alasan penolakan yang akan dikirimkan kepada pelapor:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Contoh: Foto tidak jelas / lokasi bukan di kampus UBSI...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Alasan penolakan wajib diisi!')),
                );
                return;
              }
              Navigator.of(ctx).pop();
              setState(() => _isLoading = true);
              try {
                final repo = ref.read(adminRepositoryProvider);
                await repo.rejectReport(
                  reportId: widget.reportId,
                  rejectionNote: reason,
                );

                ref.invalidate(pendingReportsQueueProvider);
                ref.invalidate(adminStatsProvider);
                ref.invalidate(adminActiveReportsProvider);
                ref.invalidate(publicReportsProvider);
                ref.invalidate(reportDetailProvider(widget.reportId));

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Laporan telah ditolak.'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  context.pop();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menolak: $e')),
                  );
                }
              } finally {
                if (mounted) setState(() => _isLoading = false);
              }
            },
            child: const Text('Tolak Laporan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportDetailProvider(widget.reportId));
    final pendingClaims =
        ref.watch(pendingClaimsQueueProvider).asData?.value ?? [];
    final claimsForReport = pendingClaims
        .where((c) => c.reportId == widget.reportId)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Verifikasi Laporan'),
      ),
      body: NeoGridBackground(
        child: reportAsync.when(
        loading: () => const LoadingView(message: 'Memuat data laporan...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat: $e',
          onRetry: () => ref.invalidate(reportDetailProvider(widget.reportId)),
        ),
        data: (report) {
          final isPending = report.status == 'pending';
          final canManageProgress =
              report.status == 'active' || report.status == 'matched';

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Photo gallery
                      if (report.images.isNotEmpty) ...[
                        SizedBox(
                          height: 200,
                          child: PageView.builder(
                            itemCount: report.images.length,
                            itemBuilder: (ctx, idx) {
                              final img = report.images[idx];
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ReportNetworkImage(
                                  storagePath: img.storagePath,
                                  fit: BoxFit.cover,
                                  fallbackBuilder: (_) => Container(
                                    color: AppColors.surfaceContainerLow,
                                    child: const Center(
                                      child: Icon(Icons.broken_image_outlined, size: 40),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Info Header Card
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
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  report.reportCode,
                                  style: const TextStyle(
                                    fontSize: 12,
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
                            const SizedBox(height: 10),
                            Text(
                              report.itemName,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kategori: ${report.categoryName ?? 'Umum Kampus'}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const Divider(height: 20),
                            _InfoRow(
                              icon: Icons.location_on_outlined,
                              label: report.isLost
                                  ? 'Lokasi Hilang'
                                  : 'Lokasi Ditemukan',
                              value: report.location.trim().isNotEmpty
                                  ? report.location
                                  : '-',
                            ),
                            const SizedBox(height: 10),
                            _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Waktu Kejadian',
                              value:
                                  '${DateFormatter.formatFullDate(report.incidentAt)} WIB',
                            ),
                            const SizedBox(height: 10),
                            _InfoRow(
                              icon: Icons.access_time_rounded,
                              label: 'Waktu Dilaporkan',
                              value: report.createdAt != null
                                  ? '${DateFormatter.formatFullDate(report.createdAt!)} WIB'
                                  : '-',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pelapor Info Card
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
                              'Data Pelapor',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.infoContainer,
                                  child: Text(
                                    (report.authorProfile?.fullName.isNotEmpty ?? false)
                                        ? report.authorProfile!.fullName[0].toUpperCase()
                                        : 'M',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        report.authorProfile?.fullName ?? 'Mahasiswa',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'NIM: ${report.authorProfile?.nim ?? '-'} • ${report.authorProfile?.email ?? '-'}',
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

                      // Deskripsi Barang Card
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
                              'Deskripsi & Rincian Barang',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              report.description,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReportProgressBar(report: report),
                      const SizedBox(height: 16),

                      // Panel Loker & Catatan Rahasia Admin-Only
                      if (report.isFound ||
                          (report.secretNote != null &&
                              report.secretNote!.trim().isNotEmpty)) ...[
                        _buildAdminPosInfoCard(report),
                        const SizedBox(height: 16),
                      ],

                      // Daftar Pengajuan Klaim Pending pada Laporan Ini
                      if (claimsForReport.isNotEmpty) ...[
                        _buildPendingClaimsReviewSection(
                            context, claimsForReport),
                        const SizedBox(height: 16),
                      ],

                      // Admin Note Input (for approval or progress update)
                      if (isPending || canManageProgress) ...[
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
                              Text(
                                isPending
                                    ? 'Catatan Moderasi Admin (Opsional)'
                                    : 'Catatan Update Progres Kasus (Opsional)',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Catatan ini akan tampil pada progress & riwayat tracking untuk pelapor maupun penemu.',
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
                                  hintText: isPending
                                      ? 'Contoh: Barang telah diamankan di lemari loket kemahasiswaan Gedung A...'
                                      : 'Contoh: Barang ditemukan oleh penemu & sedang dicocokkan di Loket BAAK...',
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

              // Bottom Actions for Admin
              if (isPending)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.close_rounded, color: AppColors.error),
                            label: const Text(
                              'Tolak',
                              style: TextStyle(color: AppColors.error),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.error),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _isLoading ? null : _showRejectDialog,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: AppButton(
                            label: report.isFound
                                ? 'Terima & Pilih Loker'
                                : 'Setujui Laporan',
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            isLoading: _isLoading,
                            onPressed: () => _approveReport(report),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (canManageProgress)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (report.isFound) ...[
                          AppButton(
                            label: 'Serah Terima Langsung (Walk-In)',
                            icon: const Icon(
                              Icons.transfer_within_a_station_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            isLoading: _isLoading,
                            onPressed: () async {
                              setState(() => _isLoading = true);
                              try {
                                await showAdminWalkinHandoverDialog(
                                  context,
                                  ref,
                                  report: report,
                                );
                              } finally {
                                if (mounted) setState(() => _isLoading = false);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                        ] else if (report.isLost && report.isActive) ...[
                          AppButton(
                            label: 'Cocokkan dengan Temuan Pos',
                            icon: const Icon(
                              Icons.compare_arrows_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            isLoading: _isLoading,
                            onPressed: () async {
                              setState(() => _isLoading = true);
                              try {
                                await showAdminMatchReportDialog(
                                  context,
                                  ref,
                                  lostReport: report,
                                );
                              } finally {
                                if (mounted) setState(() => _isLoading = false);
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (report.status == 'active') ...[
                          AppButton(
                            label: 'Tandai Ditemukan / Ada Kecocokan',
                            icon: const Icon(
                              Icons.handshake_outlined,
                              size: 18,
                              color: Colors.white,
                            ),
                            isLoading: _isLoading,
                            onPressed: () => _updateProgress(
                              oldStatus: report.status,
                              newStatus: 'matched',
                              successMessage:
                                  'Status diperbarui ke "Ada Kecocokan"!',
                            ),
                          ),
                          const SizedBox(height: 8),
                        ] else ...[
                          AppButton(
                            label: 'Konfirmasi Sudah Kembali (Selesai)',
                            icon: const Icon(
                              Icons.task_alt_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            isLoading: _isLoading,
                            onPressed: () => _updateProgress(
                              oldStatus: report.status,
                              newStatus: 'completed',
                              successMessage:
                                  'Kasus ditandai SELESAI (Barang telah kembali)!',
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            if (report.status == 'active')
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () => _updateProgress(
                                            oldStatus: report.status,
                                            newStatus: 'completed',
                                            successMessage:
                                                'Kasus langsung ditandai SELESAI!',
                                          ),
                                  child: const Text(
                                    'Langsung Selesai',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                            else
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () => _updateProgress(
                                            oldStatus: report.status,
                                            newStatus: 'active',
                                            successMessage:
                                                'Dikembalikan ke Pencarian Aktif.',
                                          ),
                                  child: const Text(
                                    'Kembali Aktif',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(color: AppColors.error),
                                ),
                                onPressed: _isLoading
                                    ? null
                                    : () => _updateProgress(
                                          oldStatus: report.status,
                                          newStatus: 'closed',
                                          successMessage:
                                              'Kasus ditutup (belum ditemukan).',
                                        ),
                                child: const Text(
                                  'Tutup (Blm Ketemu)',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SafeArea(
                    child: Center(
                      child: Text(
                        'Laporan ini sudah diproses (Status: ${report.statusDisplay}).',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
      ),
    );
  }

  Widget _buildPendingClaimsReviewSection(
    BuildContext context,
    List<ClaimModel> claims,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppColors.neoBox(
        color: AppColors.accentYellowLight,
        radius: 16,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.neoBorder,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pengajuan Klaim Masuk (${claims.length})',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neoBorder,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Tinjau bukti rahasia yang diajukan mahasiswa sebelum menyetujui atau menolak kepemilikan barang.',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < claims.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 12,
                borderWidth: 1.8,
                shadowOffset: const Offset(2, 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          claims[i].claimant?.fullName ?? 'Mahasiswa',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        DateFormatter.timeAgo(claims[i].createdAt),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (claims[i].claimant?.nim != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'NIM: ${claims[i].claimant!.nim}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '"${claims[i].proofDescription}"',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Tinjau & Verifikasi Klaim'),
                      onPressed: () =>
                          context.push('/admin/claims/${claims[i].id}'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAdminPosInfoCard(ReportModel report) {
    final currentLocker = extractLockerCode(
      report.adminNote,
      lockerCodeColumn: report.lockerCode,
    );
    final canEditLocker = report.isFound &&
        (report.isPending || report.isActive || report.isMatched);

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
              const Icon(Icons.admin_panel_settings_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Data Internal Pos BAAK (Admin Only)',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (currentLocker != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: AppColors.neoBox(
                    color: AppColors.accentYellow,
                    radius: 6,
                    borderWidth: 1.4,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: Text(
                    currentLocker,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.neoBorder,
                    ),
                  ),
                ),
            ],
          ),
          if (report.isFound) ...[
            const SizedBox(height: 10),
            Text(
              currentLocker != null
                  ? 'Barang tersimpan di Loker $currentLocker.'
                  : 'Barang belum dialokasikan ke kotak loker fisik.',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (canEditLocker) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                      label: Text(
                          currentLocker == null ? 'Pilih Loker' : 'Pindah Loker'),
                      onPressed: _isLoading
                          ? null
                          : () => _changeLocker(report, currentLocker),
                    ),
                  ),
                  if (currentLocker != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                        ),
                        icon: const Icon(Icons.lock_open_rounded, size: 16),
                        label: const Text('Lepas Loker'),
                        onPressed:
                            _isLoading ? null : () => _releaseLocker(report),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
          if (report.secretNote != null &&
              report.secretNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warningContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.neoBorder, width: 1.3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CATATAN CIRI RAHASIA (KUNCI VERIFIKASI):',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.neoBorder,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    report.secretNote!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 17, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
