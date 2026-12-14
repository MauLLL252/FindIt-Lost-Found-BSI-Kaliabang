import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../claims/presentation/claim_providers.dart';
import '../../../reports/domain/report_model.dart';
import '../../../reports/presentation/report_providers.dart';
import '../admin_providers.dart';

/// Daftar standar kode loker Pos BAAK Kaliabang.
const List<String> kAdminLockerBoxes = [
  'BOX 01',
  'BOX 02',
  'BOX 03',
  'BOX 04',
  'BOX 05',
  'BOX 06',
  'BOX 07',
  'BOX 08',
];

/// Mengekstrak kode loker (misal BOX 03) dari lockerCode kolom maupun adminNote.
String? extractLockerCode(String? adminNote, {String? lockerCodeColumn}) {
  final direct = lockerCodeColumn?.trim();
  if (direct != null && direct.isNotEmpty) return direct.toUpperCase();
  if (adminNote == null || adminNote.isEmpty) return null;
  final match =
      RegExp(r'\[Loker:\s*(BOX\s*\d+)\]', caseSensitive: false)
          .firstMatch(adminNote);
  return match?.group(1)?.toUpperCase();
}

/// Dialog Stiker Label Barcode & Berita Acara Pos BAAK (Neo-Brutalism).
Future<void> showAdminBarcodeTicketDialog(
  BuildContext context,
  ReportModel report, {
  String? lockerCode,
}) {
  final effectiveLocker = lockerCode ?? extractLockerCode(report.adminNote);
  final beritaAcaraText =
      'BERITA ACARA POS BAAK UBSI KALIABANG\n'
      'Kode Tiket : ${report.reportCode}\n'
      'Jenis      : ${report.isFound ? 'Titipan Barang Temuan' : 'Laporan Kehilangan'}\n'
      'Barang     : ${report.itemName}\n'
      'Lokasi     : ${report.location}\n'
      '${effectiveLocker != null ? 'Loker Pos  : $effectiveLocker\n' : ''}'
      'Tanggal    : ${DateFormatter.formatFullDate(report.incidentAt)} WIB\n'
      'Status     : ${report.statusDisplay}';

  return showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: AppColors.neoBox(
          color: AppColors.surface,
          radius: 20,
          borderWidth: 2.5,
          shadowOffset: const Offset(5, 5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: AppColors.neoBox(
                    color: AppColors.accentYellow,
                    radius: 8,
                    borderWidth: 1.6,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: const Text(
                    'LABEL POS BAAK',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.neoBorder,
                    ),
                  ),
                ),
                const Spacer(),
                if (effectiveLocker != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: AppColors.neoBox(
                      color: AppColors.infoContainer,
                      radius: 8,
                      borderWidth: 1.6,
                      shadowOffset: const Offset(1.5, 1.5),
                    ),
                    child: Text(
                      effectiveLocker,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              report.itemName,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Lokasi: ${report.location}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),

            // Stylized Barcode Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: AppColors.neoBox(
                color: AppColors.surfaceContainerLow,
                radius: 14,
                borderWidth: 2,
                shadowOffset: const Offset(2.5, 2.5),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 42,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(28, (i) {
                        final w = (i % 4 == 0)
                            ? 4.0
                            : (i % 3 == 0 ? 2.5 : 1.5);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.6),
                          child: Container(
                            width: w,
                            height: i % 5 == 0 ? 42 : 36,
                            color: AppColors.neoBorder,
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    report.reportCode,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.0,
                      color: AppColors.neoBorder,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Salin Berita Acara'),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: beritaAcaraText),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Berita Acara ${report.reportCode} disalin ke clipboard!',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dialog Verifikasi Cepat Kode Laporan / Tiket / NIM untuk Quick Handover.
Future<void> showAdminQuickTicketVerifyDialog(
  BuildContext context,
  WidgetRef ref,
) {
  final queryController = TextEditingController();
  bool isSearching = false;
  String? errorMsg;

  return showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: AppColors.neoBox(
            color: AppColors.surface,
            radius: 20,
            borderWidth: 2.5,
            shadowOffset: const Offset(5, 5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: AppColors.neoBox(
                      color: AppColors.infoContainer,
                      radius: 10,
                      borderWidth: 1.8,
                      shadowOffset: const Offset(2, 2),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'VERIFIKASI TIKET / NIM',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Masukkan Kode Laporan atau NIM Mahasiswa',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: queryController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Contoh: FND-2026-4821 atau 12210892',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  errorMsg!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSearching ? null : () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: isSearching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline, size: 17),
                      label: Text(isSearching ? 'Mencari...' : 'Cari Tiket'),
                      onPressed: isSearching
                          ? null
                          : () async {
                              final q = queryController.text.trim();
                              if (q.isEmpty) {
                                setModalState(() {
                                  errorMsg = 'Masukkan kode laporan atau NIM.';
                                });
                                return;
                              }
                              setModalState(() {
                                isSearching = true;
                                errorMsg = null;
                              });
                              final repo = ref.read(adminRepositoryProvider);
                              final res = await repo.findTicketByQuery(q);
                              if (!ctx.mounted) return;
                              if (res.claim != null) {
                                Navigator.pop(ctx);
                                if (res.claim!.isApproved) {
                                  context.push(
                                    '/admin/handover/${res.claim!.id}',
                                  );
                                } else {
                                  context.push(
                                    '/admin/claims/${res.claim!.id}',
                                  );
                                }
                              } else if (res.report != null) {
                                Navigator.pop(ctx);
                                context.push('/admin/reports/${res.report!.id}');
                              } else {
                                setModalState(() {
                                  isSearching = false;
                                  errorMsg =
                                      'Data tidak ditemukan untuk "$q". Cek kode/NIM.';
                                });
                              }
                            },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Dialog konfirmasi Tolak Klaim dari Antrean Cepat.
Future<void> showAdminRejectClaimDialog(
  BuildContext context,
  WidgetRef ref, {
  required String claimId,
  required String itemName,
}) {
  final reasonController = TextEditingController();
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.neoBorder, width: 2),
      ),
      title: Text(
        'Tolak Klaim "$itemName"?',
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tuliskan alasan penolakan agar pemohon klaim mengetahui ketidaksesuaian:',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Contoh: Ciri rahasia tidak cocok dengan fisik barang...',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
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
                const SnackBar(content: Text('Alasan penolakan wajib diisi.')),
              );
              return;
            }
            Navigator.pop(ctx);
            try {
              await ref.read(adminRepositoryProvider).reviewClaim(
                    claimId: claimId,
                    approve: false,
                    adminNote: reason,
                  );
              ref.invalidate(pendingClaimsQueueProvider);
              ref.invalidate(adminStatsProvider);
              ref.invalidate(adminClaimDetailProvider(claimId));
              ref.invalidate(myClaimsProvider);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pengajuan klaim ditolak.'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal menolak klaim: $e')),
                );
              }
            }
          },
          child: const Text('Tolak Klaim'),
        ),
      ],
    ),
  );
}

/// Dialog untuk memilih loker (BOX 01..BOX 08) untuk menyimpan/memindah barang temuan.
Future<String?> showAdminLockerPickerDialog(
  BuildContext context,
  WidgetRef ref, {
  required ReportModel report,
  String? currentLocker,
  String title = 'Pilih Loker Penyimpanan',
  String confirmLabel = 'SIMPAN DI LOKER INI',
}) async {
  // Pastikan data okupansi loker fresh
  Set<String> occupiedSet;
  try {
    occupiedSet = await ref.read(adminOccupiedLockersProvider.future);
  } catch (_) {
    occupiedSet = <String>{};
  }
  if (!context.mounted) return null;

  final normalizedCurrent = currentLocker?.trim().toUpperCase();
  String? picked = kAdminLockerBoxes.firstWhere(
    (b) => !occupiedSet.contains(b) || b == normalizedCurrent,
    orElse: () => kAdminLockerBoxes.first,
  );

  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        content: SizedBox(
          width: 290,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih BOX loker BAAK untuk barang ${report.reportCode} (${report.itemName}):',
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kAdminLockerBoxes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (_, idx) {
                  final box = kAdminLockerBoxes[idx];
                  final isOccupiedByOther =
                      occupiedSet.contains(box) && box != normalizedCurrent;
                  final isSelected = picked == box;
                  return GestureDetector(
                    onTap: isOccupiedByOther
                        ? null
                        : () => setDlg(() => picked = box),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isOccupiedByOther
                            ? AppColors.borderSubtle
                            : isSelected
                                ? AppColors.accentYellow
                                : AppColors.surface,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.neoBorder
                              : AppColors.neoBorder.withValues(alpha: 0.4),
                          width: isSelected ? 2 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            box.replaceFirst('BOX ', ''),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isOccupiedByOther
                                  ? AppColors.textTertiary
                                  : AppColors.neoBorder,
                            ),
                          ),
                          Text(
                            isOccupiedByOther
                                ? 'TERISI'
                                : (box == normalizedCurrent
                                    ? 'SAAT INI'
                                    : 'KOSONG'),
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                              color: isOccupiedByOther
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('BATAL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, picked),
            child: Text(confirmLabel),
          ),
        ],
      ),
    ),
  );
}

/// Dialog Serah Terima Walk-In (tanpa klaim aplikasi, langsung serah terima di Pos BAAK).
Future<bool> showAdminWalkinHandoverDialog(
  BuildContext context,
  WidgetRef ref, {
  required ReportModel report,
}) async {
  final nameCtrl = TextEditingController();
  final nimCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  try {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: AppColors.neoBox(
              color: AppColors.surface,
              radius: 20,
              borderWidth: 2.5,
              shadowOffset: const Offset(5, 5),
            ),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: AppColors.neoBox(
                          color: AppColors.infoContainer,
                          radius: 10,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(2, 2),
                        ),
                        child: const Icon(
                          Icons.transfer_within_a_station_rounded,
                          size: 18,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'SERAH TERIMA WALK-IN',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              report.reportCode,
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentYellowLight.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.neoBorder.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            report.itemName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (report.secretNote != null &&
                      report.secretNote!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warningContainer,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.neoBorder, width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'KUNCI VERIFIKASI RAHASIA (ADMIN):',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.neoBorder,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            report.secretNote!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Penerima *',
                      hintText: 'Nama lengkap pemilik barang',
                      prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nimCtrl,
                    decoration: const InputDecoration(
                      labelText: 'NIM / ID Penerima (opsional)',
                      hintText: 'Contoh: 12210892',
                      prefixIcon: Icon(Icons.badge_outlined, size: 18),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Misal: Diambil dengan membawa KTM...',
                      prefixIcon: Icon(Icons.note_outlined, size: 18),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('BATAL'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.check_circle_outline_rounded,
                              size: 16),
                          label: const Text('SERAHKAN'),
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              Navigator.pop(ctx, true);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return false;

    await ref.read(adminRepositoryProvider).walkinHandover(
          reportId: report.id,
          recipientName: nameCtrl.text.trim(),
          recipientNim:
              nimCtrl.text.trim().isEmpty ? null : nimCtrl.text.trim(),
          note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
        );
    invalidateAllAdminReportProviders(ref);
    ref.invalidate(reportDetailProvider(report.id));
    ref.invalidate(reportUpdatesProvider(report.id));

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${report.reportCode} diserahkan ke ${nameCtrl.text.trim()}. Loker dilepas otomatis.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal serah terima: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return false;
  } finally {
    nameCtrl.dispose();
    nimCtrl.dispose();
    noteCtrl.dispose();
  }
}

/// Dialog Cocokkan Temuan — menghubungkan laporan kehilangan (lost) dengan laporan temuan (found).
Future<bool> showAdminMatchReportDialog(
  BuildContext context,
  WidgetRef ref, {
  required ReportModel lostReport,
}) async {
  final searchCtrl = TextEditingController();
  ReportModel? selectedFound;

  List<ReportModel> activeList;
  try {
    activeList = await ref.read(adminActiveReportsProvider.future);
  } catch (_) {
    activeList = ref.read(adminActiveReportsProvider).asData?.value ?? [];
  }
  if (!context.mounted) {
    searchCtrl.dispose();
    return false;
  }

  final foundReports = activeList
      .where((r) => r.isFound && (r.isActive || r.isMatched))
      .toList();

  try {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final query = searchCtrl.text.toLowerCase();
          final filtered = foundReports
              .where((r) =>
                  query.isEmpty ||
                  r.itemName.toLowerCase().contains(query) ||
                  r.reportCode.toLowerCase().contains(query) ||
                  r.location.toLowerCase().contains(query))
              .toList();

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 20,
                borderWidth: 2.5,
                shadowOffset: const Offset(5, 5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellowLight,
                          radius: 10,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(2, 2),
                        ),
                        child: const Icon(
                          Icons.compare_arrows_rounded,
                          size: 18,
                          color: AppColors.neoBorder,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'COCOKKAN DENGAN TEMUAN',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Laporan Hilang: ${lostReport.reportCode}',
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorContainer.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_off_rounded,
                            size: 16, color: AppColors.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${lostReport.itemName} • ${lostReport.location}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Cari laporan temuan (nama/kode/lokasi)...',
                      prefixIcon: Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onChanged: (_) => setDlg(() {}),
                  ),
                  const SizedBox(height: 10),
                  if (foundReports.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Tidak ada laporan temuan aktif saat ini.',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final r = filtered[idx];
                          final isSelected = selectedFound?.id == r.id;
                          return GestureDetector(
                            onTap: () => setDlg(() => selectedFound = r),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.accentYellow
                                        .withValues(alpha: 0.3)
                                    : AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.neoBorder
                                      : AppColors.borderSubtle,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.successContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.inventory_2_outlined,
                                      size: 14,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.itemName,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${r.reportCode} • ${r.location}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(Icons.check_circle_rounded,
                                        size: 18, color: AppColors.success),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('BATAL'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.link_rounded, size: 16),
                          label: const Text('COCOKKAN'),
                          onPressed: selectedFound == null
                              ? null
                              : () => Navigator.pop(ctx, true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedFound != null
                                ? AppColors.accentYellow
                                : null,
                            foregroundColor: selectedFound != null
                                ? AppColors.neoBorder
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (confirmed != true || selectedFound == null || !context.mounted) {
      return false;
    }

    await ref.read(adminRepositoryProvider).linkReports(
          foundReportId: selectedFound!.id,
          lostReportId: lostReport.id,
        );
    invalidateAllAdminReportProviders(ref);
    ref.invalidate(reportDetailProvider(lostReport.id));
    ref.invalidate(reportUpdatesProvider(lostReport.id));
    ref.invalidate(reportDetailProvider(selectedFound!.id));
    ref.invalidate(reportUpdatesProvider(selectedFound!.id));

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${lostReport.reportCode} ↔ ${selectedFound!.reportCode} berhasil dicocokkan! Status → ADA KECOCOKAN.',
          ),
          backgroundColor: AppColors.primary,
        ),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mencocokkan: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
    return false;
  } finally {
    searchCtrl.dispose();
  }
}

/// BottomSheet Panel Manajemen Loker Pos BAAK (BOX 01 .. BOX 08).
/// Menampilkan status tiap loker, barang yang tersimpan, serta aksi pindah/lepas loker & walk-in.
Future<void> showAdminLockerManagementSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: AppColors.neoBorder, width: 2.5),
    ),
    builder: (ctx) => const _AdminLockerManagementSheetBody(),
  );
}

class _AdminLockerManagementSheetBody extends ConsumerStatefulWidget {
  const _AdminLockerManagementSheetBody();

  @override
  ConsumerState<_AdminLockerManagementSheetBody> createState() =>
      _AdminLockerManagementSheetBodyState();
}

class _AdminLockerManagementSheetBodyState
    extends ConsumerState<_AdminLockerManagementSheetBody> {
  bool _isBusy = false;

  Future<void> _onTapOccupiedLocker(String box, ReportModel report) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: AppColors.neoBorder, width: 2),
      ),
      builder: (actionCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: AppColors.neoBox(
                      color: AppColors.accentYellow,
                      radius: 8,
                      borderWidth: 1.5,
                      shadowOffset: const Offset(1.5, 1.5),
                    ),
                    child: Text(
                      box,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppColors.neoBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.itemName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${report.reportCode} • ${report.statusDisplay}',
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
              const SizedBox(height: 14),
              ListTile(
                dense: true,
                leading: const Icon(Icons.visibility_outlined,
                    color: AppColors.primary),
                title: const Text('Buka Detail Laporan',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(actionCtx);
                  Navigator.pop(context);
                  context.push('/admin/reports/${report.id}');
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.swap_horiz_rounded,
                    color: AppColors.primaryDark),
                title: const Text('Pindahkan ke Loker Lain',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(actionCtx);
                  final newBox = await showAdminLockerPickerDialog(
                    context,
                    ref,
                    report: report,
                    currentLocker: box,
                    title: 'Pindah Loker ($box)',
                    confirmLabel: 'PINDAH LOKER',
                  );
                  if (newBox == null || newBox == box || !mounted) return;
                  setState(() => _isBusy = true);
                  try {
                    await ref
                        .read(adminRepositoryProvider)
                        .updateReportLockerCode(
                          reportId: report.id,
                          lockerCode: newBox,
                        );
                    invalidateAllAdminReportProviders(ref);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              '${report.reportCode} dipindahkan ke $newBox.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isBusy = false);
                  }
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.transfer_within_a_station_rounded,
                    color: AppColors.success),
                title: const Text('Serah Terima Walk-In & Kosongkan Loker',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(actionCtx);
                  await showAdminWalkinHandoverDialog(
                    context,
                    ref,
                    report: report,
                  );
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.lock_open_rounded,
                    color: AppColors.error),
                title: const Text('Kosongkan / Lepas Loker Saja',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.error)),
                subtitle: const Text(
                    'Status barang tetap aktif, hanya melepas penanda box loker'),
                onTap: () async {
                  Navigator.pop(actionCtx);
                  setState(() => _isBusy = true);
                  try {
                    await ref
                        .read(adminRepositoryProvider)
                        .releaseLocker(reportId: report.id);
                    invalidateAllAdminReportProviders(ref);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              '$box dikosongkan dari ${report.reportCode}.'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isBusy = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(adminLockerInventoryProvider);
    final inventory = inventoryAsync.asData?.value ?? <String, ReportModel>{};
    final occupiedCount = inventory.length;
    final emptyCount = kAdminLockerBoxes.length - occupiedCount;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: AppColors.neoBox(
                    color: AppColors.accentYellowLight,
                    radius: 10,
                    borderWidth: 1.6,
                    shadowOffset: const Offset(2, 2),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: AppColors.neoBorder,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MANAJEMEN LOKER POS BAAK',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Tap box terisi untuk pindah, serah terima, atau kosongkan',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Segarkan',
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.neoBorder),
                  onPressed: () {
                    ref.invalidate(adminLockerInventoryProvider);
                    ref.invalidate(adminOccupiedLockersProvider);
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.neoBorder, width: 1.2),
                  ),
                  child: Text(
                    '$occupiedCount TERISI',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.error,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.neoBorder, width: 1.2),
                  ),
                  child: Text(
                    '$emptyCount KOSONG',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.success,
                    ),
                  ),
                ),
                if (_isBusy) ...[
                  const Spacer(),
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            if (inventoryAsync.isLoading && inventory.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: kAdminLockerBoxes.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.0,
                ),
                itemBuilder: (_, idx) {
                  final box = kAdminLockerBoxes[idx];
                  final occupant = inventory[box];
                  final isOccupied = occupant != null;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: isOccupied
                        ? () => _onTapOccupiedLocker(box, occupant)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: AppColors.neoBox(
                        color: isOccupied
                            ? AppColors.accentYellowLight
                            : AppColors.surfaceContainerLow,
                        radius: 14,
                        borderWidth: 1.8,
                        shadowOffset: Offset(isOccupied ? 2.5 : 1, isOccupied ? 2.5 : 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                box,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.neoBorder,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isOccupied
                                      ? AppColors.error
                                      : AppColors.successContainer,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                      color: AppColors.neoBorder, width: 1),
                                ),
                                child: Text(
                                  isOccupied ? 'TERISI' : 'KOSONG',
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w900,
                                    color: isOccupied
                                        ? Colors.white
                                        : AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isOccupied
                                ? '${occupant.reportCode} • ${occupant.itemName}'
                                : 'Siap digunakan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  isOccupied ? FontWeight.w800 : FontWeight.w500,
                              color: isOccupied
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Invalidasi seluruh provider terkait laporan & stats admin setelah mutasi.
void invalidateAllAdminReportProviders(WidgetRef ref) {
  ref.invalidate(adminStatsProvider);
  ref.invalidate(pendingReportsQueueProvider);
  ref.invalidate(adminActiveReportsProvider);
  ref.invalidate(adminAnalyticsReportsProvider);
  ref.invalidate(pendingClaimsQueueProvider);
  ref.invalidate(adminOccupiedLockersProvider);
  ref.invalidate(adminLockerInventoryProvider);
  ref.invalidate(adminRecentHandoversProvider);
  ref.invalidate(publicReportsProvider);
  ref.invalidate(caseHistoryReportsProvider);
  ref.invalidate(userReportsProvider);
  ref.invalidate(myClaimsProvider);
}
