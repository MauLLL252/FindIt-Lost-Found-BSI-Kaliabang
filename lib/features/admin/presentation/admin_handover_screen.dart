import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../claims/presentation/claim_providers.dart';
import '../../reports/presentation/report_providers.dart';
import 'admin_providers.dart';

class AdminHandoverScreen extends ConsumerStatefulWidget {
  final String claimId;

  const AdminHandoverScreen({super.key, required this.claimId});

  @override
  ConsumerState<AdminHandoverScreen> createState() =>
      _AdminHandoverScreenState();
}

class _AdminHandoverScreenState extends ConsumerState<AdminHandoverScreen> {
  final _confirmationNoteController = TextEditingController(
    text:
        'Barang telah diserahterimakan langsung kepada pemilik sah di Ruang Loket BAAK Gedung A Lt. 1 setelah verifikasi fisik KTM.',
  );
  bool _isLoading = false;

  @override
  void dispose() {
    _confirmationNoteController.dispose();
    super.dispose();
  }

  Future<void> _submitHandover() async {
    final note = _confirmationNoteController.text.trim();
    if (note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Catatan berita acara serah terima wajib diisi!'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(adminRepositoryProvider);
      await repo.confirmHandover(
        claimId: widget.claimId,
        note: note,
      );

      // Invalidate relevant providers
      ref.invalidate(adminStatsProvider);
      ref.invalidate(pendingClaimsQueueProvider);
      ref.invalidate(adminClaimDetailProvider(widget.claimId));
      ref.invalidate(claimDetailProvider(widget.claimId));
      ref.invalidate(publicReportsProvider);

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            contentPadding: const EdgeInsets.all(24),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppColors.successContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.handshake_rounded,
                    color: AppColors.success,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Serah Terima Selesai!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Status barang kini resmi SELESAI. Mahasiswa penemu barang telah otomatis mendapatkan +20 Poin Kejujuran di akunnya!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Kembali ke Dashboard Admin',
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/admin');
                  },
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal konfirmasi serah terima: $e'),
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Serah Terima Fisik Barang'),
      ),
      body: claimAsync.when(
        loading: () => const LoadingView(message: 'Memuat data...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat: $e',
          onRetry: () =>
              ref.invalidate(adminClaimDetailProvider(widget.claimId)),
        ),
        data: (claim) {
          final report = claim.report;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.successContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: AppColors.success,
                          size: 24,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Klaim Telah Disetujui',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Langkah akhir: Konfirmasi penyerahan fisik barang di loket kemahasiswaan.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Item & Handover Parties Summary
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
                          'Ringkasan Objek & Pihak Terlibat',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SummaryItem(
                          label: 'Nama Barang',
                          value: report?.itemName ?? '-',
                          icon: Icons.inventory_2_outlined,
                        ),
                        const Divider(height: 16),
                        _SummaryItem(
                          label: 'Penemu (Penerima +20 Poin)',
                          value: report?.authorProfile?.fullName ?? 'Mahasiswa Penemu',
                          subtitle: 'NIM: ${report?.authorProfile?.nim ?? '-'}',
                          icon: Icons.front_hand_outlined,
                          iconColor: AppColors.success,
                        ),
                        const Divider(height: 16),
                        _SummaryItem(
                          label: 'Pemilik Sah (Penerima Barang)',
                          value: claim.claimant?.fullName ?? 'Mahasiswa Penuntut',
                          subtitle: 'NIM: ${claim.claimant?.nim ?? '-'}',
                          icon: Icons.person_outline_rounded,
                          iconColor: AppColors.primary,
                        ),
                        const Divider(height: 16),
                        _SummaryItem(
                          label: 'Lokasi Serah Terima',
                          value:
                              'Ruang Loket BAAK Gedung A Lt. 1, ${AppConstants.campusName}',
                          icon: Icons.location_city_outlined,
                        ),
                        const Divider(height: 16),
                        _SummaryItem(
                          label: 'Waktu Pelaksanaan',
                          value: DateFormatter.formatFullDate(DateTime.now()),
                          icon: Icons.calendar_today_outlined,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Confirmation Note Field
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
                          'Catatan Berita Acara Serah Terima *',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Berikan catatan resmi yang akan tersimpan dalam riwayat handover sistem.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _confirmationNoteController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Confirm button
                  AppButton(
                    label: 'Konfirmasi Serah Terima & Terbitkan Poin',
                    icon: const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    isLoading: _isLoading,
                    onPressed: _submitHandover,
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Batal',
                    variant: AppButtonVariant.text,
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;

  const _SummaryItem({
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: iconColor ?? AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
