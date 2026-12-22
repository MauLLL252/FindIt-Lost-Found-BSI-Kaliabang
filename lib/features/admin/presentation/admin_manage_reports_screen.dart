import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../claims/domain/claim_model.dart';
import '../../reports/domain/report_model.dart';
import '../../reports/presentation/widgets/report_network_image.dart';
import '../../reports/presentation/widgets/share_report_sheet.dart';
import 'admin_providers.dart';
import 'widgets/admin_pos_dialogs.dart';

class AdminManageReportsScreen extends ConsumerStatefulWidget {
  const AdminManageReportsScreen({super.key});

  @override
  ConsumerState<AdminManageReportsScreen> createState() =>
      _AdminManageReportsScreenState();
}

class _AdminManageReportsScreenState
    extends ConsumerState<AdminManageReportsScreen> {
  final _searchController = TextEditingController();
  String _statusTab = 'verify'; // 'verify' | 'ready' | 'done' | 'all'
  String _spotFilter = 'ALL'; // 'ALL' | 'GEDUNG A' | 'GEDUNG B' | 'KANTIN' | 'PARKIR' | 'LAB'
  final Set<String> _processingIds = {};

  static const List<({String id, String label})> _spotChips = [
    (id: 'ALL', label: 'SEMUA SPOT'),
    (id: 'GEDUNG A', label: 'GEDUNG A'),
    (id: 'GEDUNG B', label: 'GEDUNG B'),
    (id: 'KANTIN', label: 'KANTIN'),
    (id: 'PARKIR', label: 'PARKIRAN'),
    (id: 'LAB', label: 'LAB KOMPUTER'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _approveReport(ReportModel report) async {
    // Untuk laporan 'found', tampilkan dialog pilih loker sebelum approve
    String? lockerCode;
    if (report.isFound) {
      lockerCode = await showAdminLockerPickerDialog(
        context,
        ref,
        report: report,
      );
      if (lockerCode == null || !mounted) return; // user batal
    }

    setState(() => _processingIds.add(report.id));
    try {
      final repo = ref.read(adminRepositoryProvider);
      final note = lockerCode != null
          ? '[Loker: $lockerCode] • Diterima & diverifikasi melalui Pos BAAK Kaliabang.'
          : 'Diterima & diverifikasi melalui Pos BAAK Kaliabang.';
      await repo.approveReport(reportId: report.id, adminNote: note);

      // Simpan locker_code setelah approve (jika dipilih)
      if (lockerCode != null && lockerCode.isNotEmpty) {
        try {
          await repo.updateReportLockerCode(
            reportId: report.id,
            lockerCode: lockerCode,
          );
        } catch (_) {
          // non-fatal: tag loker sudah ikut tersimpan di adminNote
        }
      }

      invalidateAllAdminReportProviders(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              report.isFound
                  ? 'Titipan ${report.reportCode} diterima & tayang!${lockerCode != null ? ' Loker: $lockerCode' : ''} (+10 Poin untuk penemu)'
                  : 'Laporan ${report.reportCode} disetujui & aktif dicari!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memverifikasi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processingIds.remove(report.id));
    }
  }

  Future<void> _handleWalkinHandover(ReportModel report) async {
    setState(() => _processingIds.add(report.id));
    try {
      await showAdminWalkinHandoverDialog(context, ref, report: report);
    } finally {
      if (mounted) setState(() => _processingIds.remove(report.id));
    }
  }

  Future<void> _handleMatchReport(ReportModel lostReport) async {
    setState(() => _processingIds.add(lostReport.id));
    try {
      await showAdminMatchReportDialog(context, ref, lostReport: lostReport);
    } finally {
      if (mounted) setState(() => _processingIds.remove(lostReport.id));
    }
  }

  void _showReconciliationDialog(List<ReportModel> allReports) {
    final masukPos = allReports.length;
    final diserahkan = allReports.where((r) => r.status == 'completed').length;
    final diLoker = allReports
        .where((r) =>
            r.isFound && (r.status == 'active' || r.status == 'matched'))
        .length;
    final pendingCount = allReports.where((r) => r.status == 'pending').length;

    final buffer = StringBuffer()
      ..writeln('BUKU JAGA & BERITA ACARA REKONSILIASI POS BAAK')
      ..writeln('Kampus: ${AppConstants.campusName}')
      ..writeln('Dicetak: ${DateFormatter.formatFullDate(DateTime.now())} WIB')
      ..writeln('----------------------------------------')
      ..writeln('Total Laporan Masuk Pos : $masukPos')
      ..writeln('Menunggu Verifikasi     : $pendingCount')
      ..writeln('Diserahkan (Selesai)    : $diserahkan')
      ..writeln('Tersimpan di Loker BAAK : $diLoker')
      ..writeln('----------------------------------------')
      ..writeln('DAFTAR RINGKAS 10 ITEM TERAKHIR:');

    for (final r in allReports.take(10)) {
      final locker =
          extractLockerCode(r.adminNote, lockerCodeColumn: r.lockerCode);
      buffer.writeln(
        '• [${r.reportCode}] ${r.itemName} (${r.statusDisplay}) - ${r.location}'
        '${locker != null ? ' [$locker]' : ''}',
      );
    }

    final summaryText = buffer.toString();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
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
              const Text(
                'BERITA ACARA & REKONSILIASI POS',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.neoBorder, width: 1.5),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    summaryText,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      height: 1.45,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.bar_chart_rounded, size: 16),
                      label: const Text('Statistik'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push('/admin/analytics');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Salin Laporan'),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: summaryText),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Berita Acara Rekonsiliasi disalin ke clipboard!',
                              ),
                              backgroundColor: AppColors.success,
                            ),
                          );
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
    );
  }

  bool _matchesQueryAndSpot({
    required String title,
    required String code,
    required String location,
    String? authorName,
    String? authorNim,
  }) {
    final q = _searchController.text.trim().toLowerCase();
    final matchQuery = q.isEmpty ||
        title.toLowerCase().contains(q) ||
        code.toLowerCase().contains(q) ||
        location.toLowerCase().contains(q) ||
        (authorName?.toLowerCase().contains(q) ?? false) ||
        (authorNim?.toLowerCase().contains(q) ?? false);

    final matchSpot = _spotFilter == 'ALL' ||
        location.toUpperCase().contains(_spotFilter);

    return matchQuery && matchSpot;
  }

  @override
  Widget build(BuildContext context) {
    final allReportsAsync = ref.watch(adminAnalyticsReportsProvider);
    final pendingClaimsAsync = ref.watch(pendingClaimsQueueProvider);
    final profile = ref.watch(currentUserProfileProvider).asData?.value;

    final allReports = allReportsAsync.asData?.value ?? [];
    final pendingClaims = pendingClaimsAsync.asData?.value ?? [];

    final pendingReports =
        allReports.where((r) => r.status == 'pending').toList();
    final readyReports = allReports
        .where((r) => r.status == 'active' || r.status == 'matched')
        .toList();
    final doneReports = allReports
        .where((r) =>
            r.status == 'completed' ||
            r.status == 'closed' ||
            r.status == 'rejected')
        .toList();

    final filteredClaims = pendingClaims
        .where((c) => _matchesQueryAndSpot(
              title: c.report?.itemName ?? '',
              code: c.report?.reportCode ?? '',
              location: c.report?.location ?? '',
              authorName: c.claimant?.fullName,
              authorNim: c.claimant?.nim,
            ))
        .toList();

    final List<ReportModel> targetReports = switch (_statusTab) {
      'verify' => pendingReports,
      'ready' => readyReports,
      'done' => doneReports,
      _ => allReports,
    };

    final filteredReports = targetReports
        .where((r) => _matchesQueryAndSpot(
              title: r.itemName,
              code: r.reportCode,
              location: r.location,
              authorName: r.authorProfile?.fullName,
              authorNim: r.authorProfile?.nim,
            ))
        .toList();

    final showClaimsInTab = _statusTab == 'verify' || _statusTab == 'all';
    final totalShown =
        (showClaimsInTab ? filteredClaims.length : 0) + filteredReports.length;

    final verifyBadgeCount = pendingReports.length + pendingClaims.length;
    final completedCount =
        allReports.where((r) => r.status == 'completed').length;
    final inLockerCount = allReports
        .where((r) =>
            r.isFound && (r.status == 'active' || r.status == 'matched'))
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const FindItLogo(size: 32, withHardShadow: false),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellow,
                          radius: 6,
                          borderWidth: 1.4,
                          shadowOffset: const Offset(1, 1),
                        ),
                        child: const Text(
                          'SUPERADMIN',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Kelola Laporan',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Manajemen Loker Pos BAAK',
            icon: const Icon(Icons.lock_outline_rounded,
                color: AppColors.neoBorder),
            onPressed: () => showAdminLockerManagementSheet(context),
          ),
          IconButton(
            tooltip: 'Rekap Statistik',
            icon: const Icon(Icons.bar_chart_rounded, color: AppColors.neoBorder),
            onPressed: () => context.push('/admin/analytics'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => invalidateAllAdminReportProviders(ref),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.neoBorder, width: 1.8),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.neoBorder,
                      offset: Offset(1.5, 1.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.sync_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              invalidateAllAdminReportProviders(ref);
              await ref.read(adminAnalyticsReportsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                // 1. ADMIN KAMPUS STATUS CARD
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 16,
                    borderWidth: 2,
                    shadowOffset: const Offset(3.5, 3.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 9,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'ADMIN KAMPUS & BAAK KALIABANG',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSky,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 1.4,
                              ),
                            ),
                            child: const Text(
                              'ONLINE / SIAGA',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Petugas: ${profile?.fullName ?? 'Tim BAAK Kaliabang'}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Audit, verifikasi klaim, & rekonsiliasi barang hilang/temuan UBSI Kaliabang.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 2. SEARCH + QUICK QR/TIKET + RESET ROW
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: AppColors.neoBox(
                          color: AppColors.surface,
                          radius: 14,
                          borderWidth: 2,
                          shadowOffset: const Offset(3, 3),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Cari No. Laporan, NIM, atau Nama...',
                            hintStyle: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textTertiary,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: AppColors.neoBorder,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          showAdminQuickTicketVerifyDialog(context, ref),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: AppColors.neoBox(
                          color: AppColors.accentYellow,
                          radius: 14,
                          borderWidth: 2,
                          shadowOffset: const Offset(3, 3),
                        ),
                        child: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: AppColors.neoBorder,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _searchController.clear();
                          _spotFilter = 'ALL';
                          _statusTab = 'all';
                        });
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: AppColors.neoBox(
                          color: AppColors.surface,
                          radius: 14,
                          borderWidth: 2,
                          shadowOffset: const Offset(3, 3),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: AppColors.neoBorder,
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. STATUS TABS (PERLU VERIFIKASI | SIAP DIAMBIL | SELESAI | SEMUA)
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _StatusTabChip(
                        label: 'PERLU VERIFIKASI',
                        count: verifyBadgeCount,
                        isSelected: _statusTab == 'verify',
                        onTap: () => setState(() => _statusTab = 'verify'),
                      ),
                      const SizedBox(width: 8),
                      _StatusTabChip(
                        label: 'SIAP DIAMBIL',
                        count: readyReports.length,
                        isSelected: _statusTab == 'ready',
                        onTap: () => setState(() => _statusTab = 'ready'),
                      ),
                      const SizedBox(width: 8),
                      _StatusTabChip(
                        label: 'SELESAI',
                        count: doneReports.length,
                        isSelected: _statusTab == 'done',
                        onTap: () => setState(() => _statusTab = 'done'),
                      ),
                      const SizedBox(width: 8),
                      _StatusTabChip(
                        label: 'SEMUA',
                        count: allReports.length,
                        isSelected: _statusTab == 'all',
                        onTap: () => setState(() => _statusTab = 'all'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 4. LOCATION QUICK FILTER STRIP
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TITIK LOKASI KALIABANG:',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _spotFilter = 'ALL'),
                      child: const Text(
                        'RESET LOKASI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _spotChips.map((chip) {
                      final isSel = _spotFilter == chip.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => _spotFilter = chip.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: AppColors.neoBox(
                              color: isSel
                                  ? AppColors.infoContainer
                                  : AppColors.surface,
                              radius: 8,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: Text(
                              chip.label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: isSel
                                    ? AppColors.primaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                // 5. ANTREAN MASUK POS HEADER
                Row(
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 9,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'Antrean Masuk Pos',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.neoBorder,
                          width: 1.4,
                        ),
                      ),
                      child: Text(
                        'TOTAL: $totalShown',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: AppColors.neoBorder,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 6. LIST CONTENT (Loading / Error / Cards)
                if (allReportsAsync.isLoading && allReports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: LoadingView(message: 'Memuat antrean pos BAAK...'),
                  )
                else if (allReportsAsync.hasError && allReports.isEmpty)
                  ErrorView(
                    message: 'Gagal memuat data pos: ${allReportsAsync.error}',
                    onRetry: () => invalidateAllAdminReportProviders(ref),
                  )
                else if (totalShown == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: EmptyState(
                      icon: Icons.task_alt_rounded,
                      title: 'Tidak Ada Item di Tab Ini',
                      message:
                          'Antrean kosong atau tidak cocok dengan filter pencarian.',
                      actionLabel: 'Buat Laporan Pos',
                      onAction: () => context.push('/admin/create-report'),
                    ),
                  )
                else ...[
                  if (showClaimsInTab)
                    ...filteredClaims.map(
                      (claim) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _PosClaimQueueCard(
                          claim: claim,
                          onReject: () => showAdminRejectClaimDialog(
                            context,
                            ref,
                            claimId: claim.id,
                            itemName: claim.report?.itemName ?? 'Barang Temuan',
                          ),
                          onHandover: () =>
                              context.push('/admin/claims/${claim.id}'),
                        ),
                      ),
                    ),
                  ...filteredReports.map(
                    (report) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _PosReportQueueCard(
                        report: report,
                        isProcessing: _processingIds.contains(report.id),
                        onApprove: () => _approveReport(report),
                        onBarcode: () => showAdminBarcodeTicketDialog(
                          context,
                          report,
                          lockerCode: report.lockerCode,
                        ),
                        onBroadcast: () =>
                            showShareReportSheet(context, report),
                        onMatch: () => _handleMatchReport(report),
                        onWalkin: () => _handleWalkinHandover(report),
                        onDetail: () =>
                            context.push('/admin/reports/${report.id}'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // 7. BUKU JAGA & REKONSILIASI CARD
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.surface,
                    radius: 18,
                    borderWidth: 2,
                    shadowOffset: const Offset(3.5, 3.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: AppColors.neoBox(
                              color: AppColors.accentYellowLight,
                              radius: 10,
                              borderWidth: 1.6,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: const Icon(
                              Icons.menu_book_rounded,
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
                                  'Buku Jaga & Rekonsiliasi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Laporan Administrasi & Pos BAAK Kaliabang',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'LIVE DB',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _ReconcileStatBox(
                              count: '${allReports.length}',
                              label: 'MASUK POS',
                              bgColor: AppColors.infoContainer,
                              fgColor: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ReconcileStatBox(
                              count: '$completedCount',
                              label: 'DISERAHKAN',
                              bgColor: AppColors.successContainer,
                              fgColor: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ReconcileStatBox(
                              count: '$inLockerCount',
                              label: 'DI LOKER BAAK',
                              bgColor: AppColors.accentYellowLight,
                              fgColor: AppColors.neoBorder,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 17,
                          ),
                          label: const Text('KELOLA LOKER BAAK (BOX 01–08)'),
                          onPressed: () =>
                              showAdminLockerManagementSheet(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 17,
                          ),
                          label: const Text('BERITA ACARA SERAH TERIMA'),
                          onPressed: () =>
                              _showReconciliationDialog(allReports),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.sync_rounded, size: 17),
                          label: const Text('SINKRONISASI LOG BAAK KAMPUS'),
                          onPressed: () {
                            invalidateAllAdminReportProviders(ref);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Data Pos BAAK disinkronkan!'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusTabChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusTabChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: AppColors.neoBox(
          color: isSelected ? AppColors.primary : AppColors.surface,
          radius: 999,
          borderWidth: 1.8,
          shadowOffset: const Offset(2, 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.accentYellow
                    : AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neoBorder,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosClaimQueueCard extends StatelessWidget {
  final ClaimModel claim;
  final VoidCallback onReject;
  final VoidCallback onHandover;

  const _PosClaimQueueCard({
    required this.claim,
    required this.onReject,
    required this.onHandover,
  });

  @override
  Widget build(BuildContext context) {
    final report = claim.report;
    final imagePath = report?.primaryImagePath;
    final locker = extractLockerCode(
      report?.adminNote,
      lockerCodeColumn: report?.lockerCode,
    );
    final claimantName = claim.claimant?.fullName ?? 'Mahasiswa';
    final claimantSub = claim.claimant?.nim != null
        ? 'NIM ${claim.claimant!.nim}'
        : (claim.claimant?.jurusan ?? 'Civitas UBSI Kaliabang');

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 18,
        borderWidth: 2,
        shadowOffset: const Offset(4, 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${report?.reportCode ?? 'KLAIM'} • ${DateFormatter.timeAgo(claim.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.neoBorder, width: 1.3),
                ),
                child: const Text(
                  'KLAIM BUTUH VERIFIKASI',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            report?.itemName ?? 'Barang Temuan',
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: AppColors.neoBox(
                  color: AppColors.infoContainer,
                  radius: 12,
                  borderWidth: 1.8,
                  shadowOffset: const Offset(2, 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath != null && imagePath.isNotEmpty
                    ? ReportNetworkImage(storagePath: imagePath)
                    : Padding(
                        padding: const EdgeInsets.all(10),
                        child: Image.asset(AppConstants.iconTitipTemuan),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PEMOHON KLAIM:',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      claimantName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      claimantSub,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.success,
                          width: 1.2,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_outlined,
                            size: 13,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Siap Verifikasi Ciri',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.neoBorder, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'BUKTI KEPEMILIKAN PEMOHON:',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (locker != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentYellow,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: AppColors.neoBorder,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'LOKER: $locker',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '"${claim.proofDescription}"',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('TOLAK KLAIM'),
                  onPressed: onReject,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.verified_user_outlined, size: 16),
                  label: const Text('REVIEW & VERIFIKASI'),
                  onPressed: onHandover,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PosReportQueueCard extends StatelessWidget {
  final ReportModel report;
  final bool isProcessing;
  final VoidCallback onApprove;
  final VoidCallback onBarcode;
  final VoidCallback onBroadcast;
  final VoidCallback onMatch;
  final VoidCallback onWalkin;
  final VoidCallback onDetail;

  const _PosReportQueueCard({
    required this.report,
    required this.isProcessing,
    required this.onApprove,
    required this.onBarcode,
    required this.onBroadcast,
    required this.onMatch,
    required this.onWalkin,
    required this.onDetail,
  });

  ({String label, Color bg, Color fg}) _badge() {
    switch (report.status.toLowerCase()) {
      case 'pending':
        return (
          label: report.isFound ? 'TEMUAN BARU POS' : 'KEHILANGAN BARU',
          bg: AppColors.accentYellow,
          fg: AppColors.neoBorder,
        );
      case 'active':
        return report.isLost
            ? (
                label: 'SEDANG DICARI',
                bg: AppColors.secondaryContainer,
                fg: AppColors.primaryDark,
              )
            : (
                label: 'SIAP DIAMBIL',
                bg: AppColors.successContainer,
                fg: AppColors.success,
              );
      case 'matched':
        return (
          label: 'COCOK / PROSES',
          bg: AppColors.infoContainer,
          fg: AppColors.primaryDark,
        );
      case 'completed':
        return (
          label: 'SELESAI',
          bg: AppColors.successContainer,
          fg: AppColors.success,
        );
      default:
        return (
          label: report.statusDisplay.toUpperCase(),
          bg: AppColors.surfaceContainerLow,
          fg: AppColors.textPrimary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagePath = report.primaryImagePath;
    final badge = _badge();
    final locker = extractLockerCode(
      report.adminNote,
      lockerCodeColumn: report.lockerCode,
    );
    final authorName = report.authorProfile?.fullName ?? 'Civitas UBSI Kaliabang';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 18,
        borderWidth: 2,
        shadowOffset: const Offset(4, 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${report.reportCode} • ${DateFormatter.timeAgo(report.createdAt ?? report.incidentAt)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badge.bg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.neoBorder, width: 1.3),
                ),
                child: Text(
                  badge.label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: badge.fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onDetail,
            child: Text(
              report.itemName,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: AppColors.neoBox(
                  color: report.isLost
                      ? AppColors.accentYellowLight
                      : AppColors.infoContainer,
                  radius: 12,
                  borderWidth: 1.8,
                  shadowOffset: const Offset(2, 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath != null && imagePath.isNotEmpty
                    ? ReportNetworkImage(storagePath: imagePath)
                    : Padding(
                        padding: const EdgeInsets.all(10),
                        child: Image.asset(
                          report.isLost
                              ? AppConstants.iconLaporHilang
                              : AppConstants.iconTitipTemuan,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.isLost ? 'PELAPOR CIVITAS:' : 'PENEMU PERTAMA:',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      report.authorProfile?.jurusan ?? 'Kampus UBSI Kaliabang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (report.isFound && report.isPending)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentYellowLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.neoBorder,
                            width: 1.2,
                          ),
                        ),
                        child: const Text(
                          '★ +10 Poin Kejujuran Siap Dikreditkan',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.neoBorder,
                          ),
                        ),
                      )
                    else if (locker != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.neoBorder,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          'Disimpan di $locker',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.neoBorder, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${report.isLost ? 'PERKIRAAN LOKASI' : 'DITEMUKAN DI'}: ${report.location.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '"${report.description}"',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (report.isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                    label: const Text('CETAK BARCODE'),
                    onPressed: onBarcode,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: isProcessing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_box_outlined, size: 16),
                    label: Text(
                      isProcessing
                          ? 'MEMPROSES...'
                          : (report.isFound ? 'TERIMA TITIPAN' : 'SETUJUI'),
                    ),
                    onPressed: isProcessing ? null : onApprove,
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: Icon(
                          report.isLost
                              ? Icons.campaign_outlined
                              : Icons.qr_code_2_rounded,
                          size: 16,
                        ),
                        label: Text(report.isLost ? 'SIARAN INFO' : 'BARCODE'),
                        onPressed: report.isLost ? onBroadcast : onBarcode,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: Icon(
                          (report.isLost && report.isActive)
                              ? Icons.compare_arrows_rounded
                              : Icons.manage_search_rounded,
                          size: 16,
                        ),
                        label: Text(
                          (report.isLost && report.isActive)
                              ? 'COCOKKAN TEMUAN'
                              : 'DETAIL & PROGRES',
                        ),
                        onPressed: isProcessing
                            ? null
                            : ((report.isLost && report.isActive)
                                ? onMatch
                                : onDetail),
                      ),
                    ),
                  ],
                ),
                if (report.isFound && (report.isActive || report.isMatched)) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.accentYellowLight,
                        foregroundColor: AppColors.neoBorder,
                      ),
                      icon: const Icon(
                        Icons.transfer_within_a_station_rounded,
                        size: 16,
                      ),
                      label: const Text('SERAH TERIMA WALK-IN (TANPA KLAIM)'),
                      onPressed: isProcessing ? null : onWalkin,
                    ),
                  ),
                ] else if (report.isLost && report.isActive) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onDetail,
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: const Text(
                        'Buka Detail Laporan',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _ReconcileStatBox extends StatelessWidget {
  final String count;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _ReconcileStatBox({
    required this.count,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: AppColors.neoBox(
        color: bgColor,
        radius: 12,
        borderWidth: 1.8,
        shadowOffset: const Offset(2, 2),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: fgColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w900,
              color: AppColors.neoBorder,
            ),
          ),
        ],
      ),
    );
  }
}
