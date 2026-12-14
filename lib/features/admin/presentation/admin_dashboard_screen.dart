import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../claims/domain/claim_model.dart';
import '../../leaderboard/domain/leaderboard_entry_model.dart';
import '../../leaderboard/presentation/leaderboard_providers.dart';
import '../../reports/domain/report_model.dart';
import '../../reports/presentation/widgets/report_network_image.dart';
import '../../reports/presentation/widgets/share_report_sheet.dart';
import '../data/admin_repository.dart';
import '../domain/admin_stats_model.dart';
import 'admin_providers.dart';
import 'widgets/admin_pos_dialogs.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String _urgentFilter = 'all'; // 'all' | 'reports' | 'claims'
  final Set<String> _processingReportIds = {};

  Future<void> _quickApproveReport(ReportModel report) async {
    String? lockerCode;
    if (report.isFound) {
      lockerCode = await showAdminLockerPickerDialog(
        context,
        ref,
        report: report,
      );
      if (lockerCode == null || !mounted) return;
    }

    setState(() => _processingReportIds.add(report.id));
    try {
      final repo = ref.read(adminRepositoryProvider);
      final note = lockerCode != null
          ? '[Loker: $lockerCode] • Disetujui petugas Pos BAAK dari Beranda Admin.'
          : 'Disetujui petugas Pos BAAK dari Beranda Admin.';
      await repo.approveReport(
        reportId: report.id,
        adminNote: note,
      );
      if (lockerCode != null && lockerCode.isNotEmpty) {
        try {
          await repo.updateReportLockerCode(
            reportId: report.id,
            lockerCode: lockerCode,
          );
        } catch (_) {}
      }
      invalidateAllAdminReportProviders(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lockerCode != null
                  ? 'Titipan disetujui & disimpan di $lockerCode!'
                  : 'Laporan disetujui & aktif dipublikasikan!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyetujui: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processingReportIds.remove(report.id));
    }
  }

  void _showEditShiftNoteDialog(ShiftNoteData current) {
    final noteCtrl = TextEditingController(text: current.note);
    final labelCtrl = TextEditingController(text: current.shiftLabel);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.neoBorder, width: 2),
        ),
        title: const Text(
          'Ubah Catatan Serah Terima Shift',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Shift / Petugas',
                hintText: 'Contoh: ADMIN BAAK SHIFT PAGI',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Catatan Operasional Shift',
                hintText: 'Tulis info titipan atau pesan untuk petugas berikutnya...',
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
            onPressed: () async {
              final text = noteCtrl.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(ctx);
              await ref.read(adminRepositoryProvider).saveShiftNote(
                    existingId: current.id,
                    note: text,
                    shiftLabel: labelCtrl.text.trim().isEmpty
                        ? 'ADMIN BAAK SHIFT POS'
                        : labelCtrl.text.trim().toUpperCase(),
                  );
              ref.invalidate(adminShiftNoteProvider);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Catatan shift diperbarui.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text('Simpan Catatan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(adminStatsProvider);
    final pendingReportsAsync = ref.watch(pendingReportsQueueProvider);
    final pendingClaimsAsync = ref.watch(pendingClaimsQueueProvider);
    final analyticsAsync = ref.watch(adminAnalyticsReportsProvider);
    final leaderboardAsync = ref.watch(leaderboardListProvider);
    final handoversAsync = ref.watch(adminRecentHandoversProvider);
    final shiftNoteAsync = ref.watch(adminShiftNoteProvider);

    final stats = statsAsync.asData?.value ?? AdminStatsModel.empty();
    final pendingReports = pendingReportsAsync.asData?.value ?? [];
    final pendingClaims = pendingClaimsAsync.asData?.value ?? [];
    final allReports = analyticsAsync.asData?.value ?? [];
    final lbEntries = leaderboardAsync.asData?.value ?? [];
    final handovers = handoversAsync.asData?.value ?? [];
    final shiftNote = shiftNoteAsync.asData?.value ??
        const ShiftNoteData(
          note:
              'Pastikan setiap pengambil barang membawa KTM fisik asli atau membuka Aplikasi Mahasiswa BSI Aktif sebelum verifikasi handover.',
        );

    final completedCount =
        allReports.where((r) => r.status == 'completed' || r.status == 'matched').length;
    final efficiencyPct = allReports.isEmpty
        ? 100
        : ((completedCount / allReports.length) * 100).clamp(0, 100).round();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const FindItLogo(size: 34, withHardShadow: false),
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
                          borderWidth: 1.5,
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
                    'Beranda Posko BAAK',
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
            onPressed: () => showAdminLockerManagementSheet(context),
            icon: const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.neoBorder,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              tooltip: 'Segarkan Semua Data',
              onPressed: () => invalidateAllAdminReportProviders(ref),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.neoBorder,
                  ),
                  if (stats.pendingReportsCount + stats.pendingClaimsCount > 0)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                      ),
                    ),
                ],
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
              await ref.read(adminStatsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // 1. COBALT BLUE HERO COMMAND CENTER CARD
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppColors.neoBox(
                    color: AppColors.primary,
                    radius: 20,
                    borderWidth: 2,
                    shadowOffset: const Offset(4, 4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: AppColors.neoBox(
                              color: AppColors.accentYellow,
                              radius: 8,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: const Text(
                              'POSKO BAAK KALIABANG',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: AppColors.neoBox(
                              color: AppColors.surface,
                              radius: 10,
                              borderWidth: 1.6,
                              shadowOffset: const Offset(2, 2),
                            ),
                            child: const Icon(
                              Icons.verified_user_outlined,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Two Hero Stat Boxes
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  context.push('/admin/active-reports'),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: AppColors.neoBox(
                                  color: AppColors.surface,
                                  radius: 14,
                                  borderWidth: 2,
                                  shadowOffset: const Offset(2.5, 2.5),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Icon(
                                          Icons.inventory_2_outlined,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.infoContainer,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: const Text(
                                            'AKTIF',
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.primaryDark,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${stats.activeReportsCount}',
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const Text(
                                      'Barang di Pos BAAK',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => context.push('/admin/analytics'),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: AppColors.neoBox(
                                  color: AppColors.accentYellowLight,
                                  radius: 14,
                                  borderWidth: 2,
                                  shadowOffset: const Offset(2.5, 2.5),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Icon(
                                          Icons.analytics_outlined,
                                          size: 16,
                                          color: AppColors.neoBorder,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.accentYellow,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: const Text(
                                            'EFISIENSI',
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.neoBorder,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$efficiencyPct%',
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const Text(
                                      'Klaim Terverifikasi',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Pending Claims Alert Strip inside Hero
                      GestureDetector(
                        onTap: () => context.push('/admin/claims'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: AppColors.neoBox(
                            color: AppColors.primaryDark,
                            radius: 10,
                            borderWidth: 1.6,
                            shadowOffset: Offset.zero,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.circle,
                                size: 9,
                                color: AppColors.accentYellow,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${stats.pendingClaimsCount} Pengajuan Klaim Mahasiswa • ${stats.pendingReportsCount} Laporan Baru',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.error,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1,
                                  ),
                                ),
                                child: const Text(
                                  'PERLU AKSI',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. TWO QUICK ACTION CARDS (INPUT TEMUAN POS & VALIDASI KLAIM)
                Row(
                  children: [
                    Expanded(
                      child: _AdminQuickTile(
                        title: 'INPUT TEMUAN POS',
                        subtitle: 'Catat titipan barang baru',
                        bgColor: AppColors.accentYellowLight,
                        assetPath: AppConstants.iconTitipTemuan,
                        onTap: () =>
                            context.push('/admin/create-report?type=found'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AdminQuickTile(
                        title: 'VALIDASI KLAIM',
                        subtitle: 'Verifikasi identitas & KTM',
                        bgColor: AppColors.surface,
                        icon: Icons.verified_user_outlined,
                        iconBg: AppColors.infoContainer,
                        onTap: () => context.push('/admin/claims'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3. PAHLAWAN KEJUJURAN PODIUM CARD
                _AdminLeaderboardCard(
                  entries: lbEntries,
                  onManagePoints: () => context.push('/admin/rewards'),
                  onManageCatalog: () => context.push('/admin/rewards/manage'),
                ),
                const SizedBox(height: 18),

                // 4. ANTREAN VERIFIKASI POS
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
                        'Antrean Verifikasi Pos',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/admin/analytics'),
                      child: const Text(
                        'ARSIP LENGKAP →',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Filter chips row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _UrgentChip(
                        label:
                            'Semua Mendesak (${pendingClaims.length + pendingReports.length})',
                        isSelected: _urgentFilter == 'all',
                        onTap: () => setState(() => _urgentFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _UrgentChip(
                        label: 'Klaim Masuk (${pendingClaims.length})',
                        isSelected: _urgentFilter == 'claims',
                        onTap: () => setState(() => _urgentFilter = 'claims'),
                      ),
                      const SizedBox(width: 8),
                      _UrgentChip(
                        label: 'Laporan Masuk (${pendingReports.length})',
                        isSelected: _urgentFilter == 'reports',
                        onTap: () => setState(() => _urgentFilter = 'reports'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Urgent Queue Cards
                ..._buildUrgentQueueWidgets(
                  pendingClaims: pendingClaims,
                  pendingReports: pendingReports,
                ),
                const SizedBox(height: 16),

                // 5. QUICK QR / TIKET HANDOVER CARD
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
                              color: AppColors.infoContainer,
                              radius: 10,
                              borderWidth: 1.5,
                              shadowOffset: const Offset(1.5, 1.5),
                            ),
                            child: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quick QR / Tiket Handover',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Verifikasi cepat tiket laporan, klaim, atau NIM',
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
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentMint,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.neoBorder,
                                width: 1.3,
                              ),
                            ),
                            child: const Text(
                              'SIAP VERIF',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.neoBorder,
                            width: 1.6,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: AppColors.neoBox(
                                color: AppColors.accentYellowLight,
                                radius: 12,
                                borderWidth: 1.6,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: const Icon(
                                Icons.badge_outlined,
                                size: 24,
                                color: AppColors.neoBorder,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Verifikasi Tiket / NIM Mahasiswa',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Mendukung kode laporan (#FND-..., #LST-...) atau NIM mahasiswa untuk langsung membuka serah terima.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    icon: const Icon(
                                      Icons.qr_code_2_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Input Kode / NIM'),
                                    onPressed: () =>
                                        showAdminQuickTicketVerifyDialog(
                                      context,
                                      ref,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () =>
                                      context.push('/admin/claims'),
                                  child: const Text('Daftar Klaim'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 16,
                                ),
                                label: const Text('Kelola Loker Pos (BOX 01–08)'),
                                onPressed: () =>
                                    showAdminLockerManagementSheet(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 6. LOG SERAH TERIMA TERBARU
                Container(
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
                          const Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Log Serah Terima Terbaru',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/admin/analytics'),
                            child: const Text(
                              'Statistik →',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (handovers.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Belum ada catatan serah terima terbaru.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      else
                        ...handovers.take(4).map((item) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () => context
                                  .push('/admin/reports/${item.reportId}'),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.neoBorder,
                                    width: 1.4,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: AppColors.success,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item.itemName} (${item.reportCode})',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            'Penerima: ${item.recipientName}${item.recipientNim != null ? ' (${item.recipientNim})' : ''} • ${DateFormatter.formatTimeOnly(item.handoverAt)} WIB',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.successContainer,
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: AppColors.neoBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: const Text(
                                        'SELESAI',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 7. CATATAN SERAH TERIMA SHIFT (Yellow Neo-Brutalist Card)
                Container(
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
                      const Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 20,
                            color: AppColors.neoBorder,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Catatan Serah Terima Shift',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"${shiftNote.note}"',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '— ${shiftNote.shiftLabel}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _showEditShiftNoteDialog(shiftNote),
                            child: const Text(
                              'UBAH CATATAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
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

  List<Widget> _buildUrgentQueueWidgets({
    required List<ClaimModel> pendingClaims,
    required List<ReportModel> pendingReports,
  }) {
    final widgets = <Widget>[];

    if (_urgentFilter != 'reports') {
      for (final claim in pendingClaims.take(3)) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _UrgentClaimCard(
              claim: claim,
              onReject: () => showAdminRejectClaimDialog(
                context,
                ref,
                claimId: claim.id,
                itemName: claim.report?.itemName ?? 'Barang Temuan',
              ),
              onVerify: () => context.push('/admin/claims/${claim.id}'),
            ),
          ),
        );
      }
    }

    if (_urgentFilter != 'claims') {
      for (final report in pendingReports.take(4)) {
        final isProcessing = _processingReportIds.contains(report.id);
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _UrgentPendingReportCard(
              report: report,
              isProcessing: isProcessing,
              onApprove: () => _quickApproveReport(report),
              onBarcode: () => showAdminBarcodeTicketDialog(
                context,
                report,
                lockerCode: report.lockerCode,
              ),
              onDetail: () => context.push('/admin/reports/${report.id}'),
              onBroadcast: () => showShareReportSheet(context, report),
            ),
          ),
        );
      }
    }

    if (widgets.isEmpty) {
      widgets.add(
        Container(
          padding: const EdgeInsets.all(18),
          decoration: AppColors.neoBox(
            color: AppColors.surface,
            radius: 16,
            borderWidth: 2,
            shadowOffset: const Offset(3, 3),
          ),
          child: const Row(
            children: [
              Icon(Icons.task_alt_rounded, color: AppColors.success, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Antrean Pos Bersih!',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Tidak ada laporan atau klaim pending yang menunggu verifikasi saat ini.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return widgets;
  }
}

class _AdminQuickTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color bgColor;
  final String? assetPath;
  final IconData? icon;
  final Color? iconBg;
  final VoidCallback onTap;

  const _AdminQuickTile({
    required this.title,
    required this.subtitle,
    required this.bgColor,
    this.assetPath,
    this.icon,
    this.iconBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: bgColor,
        radius: 16,
        borderWidth: 2,
        shadowOffset: const Offset(3.5, 3.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (assetPath != null)
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: Image.asset(assetPath!, fit: BoxFit.contain),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: AppColors.neoBox(
                          color: iconBg ?? AppColors.infoContainer,
                          radius: 9,
                          borderWidth: 1.5,
                          shadowOffset: const Offset(1.5, 1.5),
                        ),
                        child: Icon(
                          icon ?? Icons.verified_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppColors.neoBorder,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.neoBorder,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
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

class _AdminLeaderboardCard extends StatelessWidget {
  final List<LeaderboardEntryModel> entries;
  final VoidCallback onManagePoints;
  final VoidCallback onManageCatalog;

  const _AdminLeaderboardCard({
    required this.entries,
    required this.onManagePoints,
    required this.onManageCatalog,
  });

  @override
  Widget build(BuildContext context) {
    final first = entries.isNotEmpty ? entries[0] : null;
    final second = entries.length > 1 ? entries[1] : null;
    final third = entries.length > 2 ? entries[2] : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 18,
        borderWidth: 2,
        shadowOffset: const Offset(3.5, 3.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: AppColors.neoBox(
                  color: AppColors.accentYellow,
                  radius: 10,
                  borderWidth: 1.6,
                  shadowOffset: const Offset(1.5, 1.5),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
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
                      'Pahlawan Kejujuran',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Civitas paling rajin menyerahkan temuan',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onManagePoints,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: AppColors.neoBox(
                    color: AppColors.infoContainer,
                    radius: 8,
                    borderWidth: 1.5,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: const Text(
                    'Kelola Poin >',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada kontributor poin kejujuran bulan ini.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: _PodiumColumn(
                    entry: second,
                    rank: 2,
                    height: 62,
                    bgColor: AppColors.surfaceContainerLow,
                    circleColor: AppColors.infoContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PodiumColumn(
                    entry: first,
                    rank: 1,
                    height: 82,
                    bgColor: AppColors.accentYellowLight,
                    circleColor: AppColors.accentYellow,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PodiumColumn(
                    entry: third,
                    rank: 3,
                    height: 52,
                    bgColor: const Color(0xFFFFEDD5),
                    circleColor: const Color(0xFFFED7AA),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.card_giftcard_rounded, size: 17),
              label: const Text('Kelola Katalog Hadiah / Voucher'),
              onPressed: onManageCatalog,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final LeaderboardEntryModel? entry;
  final int rank;
  final double height;
  final Color bgColor;
  final Color circleColor;

  const _PodiumColumn({
    required this.entry,
    required this.rank,
    required this.height,
    required this.bgColor,
    required this.circleColor,
  });

  @override
  Widget build(BuildContext context) {
    final name = entry?.displayName ?? '-';
    final initial =
        name.isNotEmpty && name != '-' ? name[0].toUpperCase() : '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: rank == 1 ? 40 : 34,
          height: rank == 1 ? 40 : 34,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.neoBorder, width: 1.8),
          ),
          child: Center(
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.neoBorder,
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          '${entry?.points ?? 0} Pts',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: height,
          width: double.infinity,
          decoration: AppColors.neoBox(
            color: bgColor,
            radius: 10,
            borderWidth: 2,
            shadowOffset: const Offset(2.5, 2.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '#$rank',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neoBorder,
                ),
              ),
              Text(
                '${entry?.returnedCount ?? 0} barang',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UrgentChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _UrgentChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: AppColors.neoBox(
          color: isSelected ? AppColors.primary : AppColors.surface,
          radius: 999,
          borderWidth: 1.8,
          shadowOffset: const Offset(2, 2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _UrgentClaimCard extends StatelessWidget {
  final ClaimModel claim;
  final VoidCallback onReject;
  final VoidCallback onVerify;

  const _UrgentClaimCard({
    required this.claim,
    required this.onReject,
    required this.onVerify,
  });

  @override
  Widget build(BuildContext context) {
    final report = claim.report;
    final imagePath = report?.primaryImagePath;
    final claimantName = claim.claimant?.fullName ?? 'Mahasiswa';
    final claimantNim = claim.claimant?.nim;

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: AppColors.neoBox(
                  color: AppColors.infoContainer,
                  radius: 10,
                  borderWidth: 1.8,
                  shadowOffset: const Offset(2, 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath != null && imagePath.isNotEmpty
                    ? ReportNetworkImage(storagePath: imagePath)
                    : Padding(
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(AppConstants.iconTitipTemuan),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            'KLAIM',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormatter.timeAgo(claim.createdAt),
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      report?.itemName ?? 'Barang Temuan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      report?.location ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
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
            child: Text(
              'Pemohon Klaim: $claimantName${claimantNim != null ? ' (NIM $claimantNim)' : ''}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  child: const Text('Tolak Klaim'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.verified_user_outlined, size: 16),
                  label: const Text('Verifikasi'),
                  onPressed: onVerify,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UrgentPendingReportCard extends StatelessWidget {
  final ReportModel report;
  final bool isProcessing;
  final VoidCallback onApprove;
  final VoidCallback onBarcode;
  final VoidCallback onDetail;
  final VoidCallback onBroadcast;

  const _UrgentPendingReportCard({
    required this.report,
    required this.isProcessing,
    required this.onApprove,
    required this.onBarcode,
    required this.onDetail,
    required this.onBroadcast,
  });

  @override
  Widget build(BuildContext context) {
    final imagePath = report.primaryImagePath;
    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: AppColors.neoBox(
                  color: report.isLost
                      ? AppColors.accentYellowLight
                      : AppColors.infoContainer,
                  radius: 10,
                  borderWidth: 1.8,
                  shadowOffset: const Offset(2, 2),
                ),
                clipBehavior: Clip.antiAlias,
                child: imagePath != null && imagePath.isNotEmpty
                    ? ReportNetworkImage(storagePath: imagePath)
                    : Padding(
                        padding: const EdgeInsets.all(8),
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
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: report.isLost
                                ? AppColors.errorContainer
                                : AppColors.accentYellow,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: AppColors.neoBorder,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            report.isLost ? 'HILANG BARU' : 'TEMUAN POS',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: report.isLost
                                  ? AppColors.error
                                  : AppColors.neoBorder,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${report.reportCode} • ${DateFormatter.timeAgo(report.createdAt ?? report.incidentAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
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
                      report.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                icon: Icon(
                  report.isLost ? Icons.campaign_outlined : Icons.qr_code_2,
                  size: 15,
                ),
                label: Text(report.isLost ? 'Siarkan' : 'Barcode'),
                onPressed: report.isLost ? onBroadcast : onBarcode,
              ),
              const SizedBox(width: 8),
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
                      : const Icon(Icons.check_rounded, size: 16),
                  label: Text(isProcessing ? 'Memproses...' : 'Setujui Cepat'),
                  onPressed: isProcessing ? null : onApprove,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Detail Penuh',
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: onDetail,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
