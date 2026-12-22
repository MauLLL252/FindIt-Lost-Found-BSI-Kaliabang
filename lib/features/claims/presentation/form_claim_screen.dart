import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../reports/presentation/report_providers.dart';
import 'claim_providers.dart';

class FormClaimScreen extends ConsumerStatefulWidget {
  final String reportId;

  const FormClaimScreen({super.key, required this.reportId});

  @override
  ConsumerState<FormClaimScreen> createState() => _FormClaimScreenState();
}

class _FormClaimScreenState extends ConsumerState<FormClaimScreen> {
  final _formKey = GlobalKey<FormState>();
  final _proofController = TextEditingController();
  final _picker = ImagePicker();

  XFile? _selectedProofImage;
  bool _isLoading = false;

  @override
  void dispose() {
    _proofController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (image != null) {
        setState(() {
          _selectedProofImage = image;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih gambar: $e')),
        );
      }
    }
  }

  void _removeImage() {
    setState(() {
      _selectedProofImage = null;
    });
  }

  Future<void> _submitClaim() async {
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(currentAuthUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi telah berakhir. Silakan login kembali.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(claimRepositoryProvider);
      final newClaim = await repo.submitClaim(
        reportId: widget.reportId,
        userId: user.id,
        proofDescription: _proofController.text.trim(),
        proofImage: _selectedProofImage,
      );

      // Refresh providers
      ref.invalidate(myClaimsProvider);
      ref.invalidate(claimForReportProvider(widget.reportId));

      if (mounted) {
        _showSuccessDialog(newClaim.id);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog(String claimId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Klaim Berhasil Dikirim!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Admin Loket Kemahasiswaan Gedung A Lt. 1 akan memvalidasi bukti kecocokan rahasia Anda. Pantau status klaim secara berkala.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Lihat Status Klaim',
              onPressed: () {
                Navigator.of(ctx).pop();
                context.pushReplacement('/claim-detail/$claimId');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportDetailProvider(widget.reportId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ajukan Klaim Kepemilikan'),
      ),
      body: reportAsync.when(
        loading: () => const LoadingView(message: 'Memuat data barang...'),
        error: (e, _) => ErrorView(
          message: 'Gagal memuat barang: $e',
          onRetry: () => ref.invalidate(reportDetailProvider(widget.reportId)),
        ),
        data: (report) {
          final repo = ref.read(reportRepositoryProvider);
          final coverUrl = report.images.isNotEmpty
              ? repo.getPublicImageUrl(report.images.first.storagePath)
              : null;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item summary card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: coverUrl != null
                                ? Image.network(
                                    coverUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.image_not_supported_outlined,
                                      color: AppColors.textSecondary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.inventory_2_outlined,
                                    color: AppColors.primary,
                                    size: 28,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    report.reportCode,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  report.itemName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Ditemukan di ${report.location} • ${DateFormatter.formatDate(report.incidentAt)}',
                                  style: const TextStyle(
                                    fontSize: 11,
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

                    // Confidential Privacy Banner
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.infoContainer,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Bukti klaim ini tersimpan AMAN & RAHASIA. Hanya admin kampus yang dapat melihat data ini untuk memvalidasi kepemilikan Anda secara adil.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryDark,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 1: Secret proof description
                    const Text(
                      'Ciri-Ciri Khusus / Bukti Rahasia *',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tuliskan hal-hal detail yang tidak tertulis pada postingan temuan (misalnya: warna stiker belakang, foto wallpaper HP, isi dompet, goresan di sudut kiri, kode seri, dll).',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _proofController,
                      label: 'Deskripsi Bukti Kepemilikan',
                      hintText:
                          'Contoh: Di dalam dompet ada kartu timezone dan uang pecahan 20rb. Di sudut kanan ada bekas goresan kecil...',
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.trim().length < 10) {
                          return 'Deskripsi bukti minimal 10 karakter agar admin dapat memverifikasi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Section 2: Photo / Document Proof
                    const Text(
                      'Lampiran Bukti Tambahan (Opsional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Unggah foto penunjang seperti foto lama Anda memegang barang, dus/nota pembelian, atau screenshot bukti kepemilikan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_selectedProofImage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(_selectedProofImage!.path),
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedProofImage!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Foto siap diunggah ke ruang privat',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                              onPressed: _removeImage,
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.camera_alt_outlined, size: 18),
                              label: const Text('Kamera'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _pickImage(ImageSource.camera),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.photo_library_outlined, size: 18),
                              label: const Text('Galeri'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: () => _pickImage(ImageSource.gallery),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 24),

                    // Loket Notice
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.location_city_outlined,
                            color: AppColors.textSecondary,
                            size: 20,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Loket Serah Terima: BAAK & Kemahasiswaan Gedung A Lt. 1 UBSI Kampus Kaliabang.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Submit & Cancel Buttons
                    AppButton(
                      label: 'Kirim Pengajuan Klaim',
                      icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                      isLoading: _isLoading,
                      onPressed: _submitClaim,
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Batal & Kembali ke Detail',
                      variant: AppButtonVariant.text,
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
