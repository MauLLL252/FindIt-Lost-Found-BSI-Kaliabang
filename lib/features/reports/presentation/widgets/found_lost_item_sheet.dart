import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../admin/presentation/admin_providers.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../domain/report_model.dart';
import '../report_providers.dart';

/// Membuka BottomSheet "Konfirmasi Menemukan Barang" langsung pada laporan kehilangan (`lost`).
/// Tidak membuat siaran/laporan publik baru; langsung mengirimkan informasi temuan
/// ke pembuat laporan kehilangan dan Pos BAAK.
Future<void> showFoundLostItemSheet(
  BuildContext context,
  ReportModel report,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: AppColors.neoBorder, width: 2.5),
    ),
    builder: (_) => _FoundLostItemSheet(report: report),
  );
}

class _FoundLostItemSheet extends ConsumerStatefulWidget {
  final ReportModel report;

  const _FoundLostItemSheet({required this.report});

  @override
  ConsumerState<_FoundLostItemSheet> createState() =>
      _FoundLostItemSheetState();
}

class _FoundLostItemSheetState extends ConsumerState<_FoundLostItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _locationCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  XFile? _proofFile;
  Uint8List? _proofBytes;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _locationCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > AppConstants.maxImageSizeBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto maksimal 5MB.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() {
        _proofFile = picked;
        _proofBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentAuthUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(reportRepositoryProvider).reportFoundForLostItem(
            lostReportId: widget.report.id,
            userId: user.id,
            foundLocation: _locationCtrl.text.trim(),
            note: _noteCtrl.text.trim(),
            proofImage: _proofFile,
          );

      ref.invalidate(reportDetailProvider(widget.report.id));
      ref.invalidate(reportUpdatesProvider(widget.report.id));
      ref.invalidate(publicReportsProvider);
      ref.invalidate(userReportsProvider);
      ref.invalidate(caseHistoryReportsProvider);
      ref.invalidate(adminStatsProvider);
      ref.invalidate(adminAnalyticsReportsProvider);
      ref.invalidate(adminActiveReportsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Terima kasih! Informasi temuan langsung dikirim ke pemilik laporan & Pos BAAK.',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim konfirmasi temuan: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 22 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.neoBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'KONFIRMASI MENEMUKAN BARANG',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Temuan akan langsung dikirim ke pembuat laporan kehilangan dan Pos BAAK (tidak membuat siaran publik baru).',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),

              // Ringkasan barang & kategori yang sudah terkunci sesuai laporan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: AppColors.neoBox(
                  color: AppColors.accentYellowLight,
                  radius: 12,
                  borderWidth: 1.6,
                  shadowOffset: const Offset(2, 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.report.reportCode} • ${widget.report.categoryName ?? 'Umum'}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.report.itemName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(
                  labelText: 'Lokasi Ditemukan / Posisi Barang Saat Ini *',
                  hintText: 'Contoh: Ditemukan di Lab 3, dititipkan di Pos BAAK',
                  prefixIcon: Icon(Icons.place_outlined, size: 18),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: _noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan / Kondisi Barang untuk Pemilik *',
                  hintText:
                      'Contoh: Sudah saya amankan, silakan ambil di Pos BAAK Lt. 1',
                ),
                validator: (v) => (v == null || v.trim().length < 5)
                    ? 'Minimal 5 karakter'
                    : null,
              ),
              const SizedBox(height: 12),

              if (_proofBytes != null)
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: AppColors.neoBox(
                        color: AppColors.surfaceContainerLow,
                        radius: 10,
                        borderWidth: 1.6,
                        shadowOffset: const Offset(1.5, 1.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.memory(_proofBytes!, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Foto kondisi barang siap dilampirkan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                                _proofFile = null;
                                _proofBytes = null;
                              }),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Foto Kamera'),
                        onPressed: _isSubmitting
                            ? null
                            : () => _pickImage(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon:
                            const Icon(Icons.photo_library_outlined, size: 16),
                        label: const Text('Foto Galeri'),
                        onPressed: _isSubmitting
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _isSubmitting ? null : () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 16),
                      label: Text(_isSubmitting
                          ? 'Mengirim...'
                          : 'Kirim ke Pembuat Laporan'),
                      onPressed: _isSubmitting ? null : _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
