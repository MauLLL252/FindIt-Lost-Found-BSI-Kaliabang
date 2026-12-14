import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../claims/presentation/claim_providers.dart';
import '../domain/report_model.dart';
import 'report_providers.dart';
import 'widgets/found_lost_item_sheet.dart';
import 'widgets/report_network_image.dart';
import 'widgets/report_progress_stepper.dart';
import 'widgets/share_report_sheet.dart';

class ReportDetailScreen extends ConsumerStatefulWidget {
  final String reportId;

  const ReportDetailScreen({
    super.key,
    required this.reportId,
  });

  @override
  ConsumerState<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullImageDialog(BuildContext context, String storagePath) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          decoration: AppColors.neoBox(
            color: AppColors.surface,
            radius: 18,
            borderWidth: 2.5,
            shadowOffset: const Offset(4, 4),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 360,
                width: double.infinity,
                child: InteractiveViewer(
                  child: ReportNetworkImage(
                    storagePath: storagePath,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(color: AppColors.neoBorder, width: 2),
                  ),
                ),
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'TUTUP PRATINJAU',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _maskNim(String? nim) {
    if (nim == null || nim.trim().isEmpty) return 'Terdaftar BSI';
    final clean = nim.trim();
    if (clean.length <= 4) return 'NIM $clean';
    return 'NIM ${clean.substring(0, 4)}****';
  }

  @override
  Widget build(BuildContext context) {
    final reportAsync = ref.watch(reportDetailProvider(widget.reportId));
    final currentUser = ref.watch(currentAuthUserProvider);
    final existingClaim =
        ref.watch(claimForReportProvider(widget.reportId)).asData?.value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 8,
        title: const Row(
          children: [
            FindItLogo(size: 30, withHardShadow: false),
            SizedBox(width: 10),
            Text('Detail Barang'),
          ],
        ),
      ),
      body: NeoGridBackground(
        child: reportAsync.when(
          loading: () => const LoadingView(message: 'Memuat detail barang...'),
          error: (e, _) => ErrorView(
            message: 'Gagal memuat detail laporan: $e',
            onRetry: () => ref.invalidate(reportDetailProvider(widget.reportId)),
          ),
          data: (report) {
            final isOwner = currentUser?.id == report.userId;
            final canClaim = report.isFound &&
                (report.status == 'active' || report.status == 'matched') &&
                !isOwner;

            final isVerified = report.status == 'active' ||
                report.status == 'matched' ||
                report.status == 'completed';

            final heroStatusBadge = _heroBadgeText(report);
            final heroStatusColor = _heroBadgeColor(report);
            final heroStatusFg =
                report.isLost && report.status == 'active'
                    ? Colors.white
                    : AppColors.neoBorder;

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Top Verified Pill + Timeline & Share Icon Boxes
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: AppColors.neoBox(
                                color: isVerified
                                    ? AppColors.accentYellowLight
                                    : AppColors.surfaceContainerLow,
                                radius: 999,
                                borderWidth: 1.8,
                                shadowOffset: const Offset(2, 2),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isVerified
                                        ? Icons.verified_user_outlined
                                        : Icons.hourglass_top_rounded,
                                    size: 14,
                                    color: AppColors.neoBorder,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isVerified
                                        ? 'TERVERIFIKASI KAMPUS'
                                        : report.statusDisplay.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.neoBorder,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            _SquareActionIcon(
                              tooltip: 'Timeline Status',
                              icon: Icons.timeline_rounded,
                              onTap: () =>
                                  context.push('/tracking/${report.id}'),
                            ),
                            const SizedBox(width: 8),
                            _SquareActionIcon(
                              tooltip: 'Bagikan ke WA / IG / Link',
                              icon: Icons.share_outlined,
                              onTap: () => showShareReportSheet(context, report),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // 2. Hero Image Card with Overlays & Location Footer
                        Container(
                          decoration: AppColors.neoBox(
                            color: report.isLost
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFFCE077),
                            radius: 18,
                            borderWidth: 2,
                            shadowOffset: const Offset(4, 4),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  SizedBox(
                                    height: 215,
                                    width: double.infinity,
                                    child: report.images.isNotEmpty
                                        ? PageView.builder(
                                            controller: _pageController,
                                            itemCount: report.images.length,
                                            onPageChanged: (idx) {
                                              setState(() =>
                                                  _currentImageIndex = idx);
                                            },
                                            itemBuilder: (ctx, idx) {
                                              final img = report.images[idx];
                                              return GestureDetector(
                                                onTap: () =>
                                                    _openFullImageDialog(
                                                  context,
                                                  img.storagePath,
                                                ),
                                                child: Container(
                                                  color: report.isLost
                                                      ? AppColors
                                                          .accentYellowLight
                                                      : AppColors.infoContainer,
                                                  child: ReportNetworkImage(
                                                    storagePath:
                                                        img.storagePath,
                                                    fit: BoxFit.cover,
                                                    fallbackBuilder: (_) =>
                                                        _HeroNoPhotoFallback(
                                                      report: report,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          )
                                        : _HeroNoPhotoFallback(report: report),
                                  ),

                                  // Top-left status overlay pill
                                  Positioned(
                                    left: 10,
                                    top: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: AppColors.neoBox(
                                        color: heroStatusColor,
                                        radius: 8,
                                        borderWidth: 1.8,
                                        shadowOffset: const Offset(2, 2),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: heroStatusFg,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            heroStatusBadge,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                              color: heroStatusFg,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Top-right report code pill
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: AppColors.neoBox(
                                        color: AppColors.surface,
                                        radius: 8,
                                        borderWidth: 1.8,
                                        shadowOffset: const Offset(2, 2),
                                      ),
                                      child: Text(
                                        '#${report.reportCode}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.neoBorder,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Multi-image indicator
                                  if (report.images.length > 1)
                                    Positioned(
                                      bottom: 10,
                                      left: 0,
                                      right: 0,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: AppColors.neoBox(
                                            color: AppColors.surface,
                                            radius: 999,
                                            borderWidth: 1.5,
                                            shadowOffset: const Offset(1, 1),
                                          ),
                                          child: Text(
                                            'Foto ${_currentImageIndex + 1} / ${report.images.length} • Geser / Tap',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.neoBorder,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),

                              // Bottom Location Strip inside Hero Card
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.surface,
                                  border: Border(
                                    top: BorderSide(
                                      color: AppColors.neoBorder,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        report.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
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
                                        color: AppColors.infoContainer,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: AppColors.neoBorder,
                                          width: 1.4,
                                        ),
                                      ),
                                      child: const Text(
                                        'Kaliabang',
                                        style: TextStyle(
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
                        ),
                        const SizedBox(height: 12),

                        // 3. Three Quick Metric Boxes
                        Row(
                          children: [
                            Expanded(
                              child: _MetricMiniBox(
                                value: DateFormatter.formatTimeOnly(
                                  report.incidentAt,
                                ),
                                label: report.isLost
                                    ? 'WAKTU HILANG'
                                    : 'WAKTU TEMU',
                                valueColor: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricMiniBox(
                                value: DateFormatter.formatDateOnly(
                                  report.incidentAt,
                                ),
                                label: 'TANGGAL',
                                valueColor: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetricMiniBox(
                                value: report.isFound
                                    ? (report.isCompleted ? 'Selesai' : '14 Hari')
                                    : report.statusDisplay.split(' ').first,
                                label: report.isFound
                                    ? 'BATAS AMBIL'
                                    : 'STATUS',
                                valueColor: report.isCompleted
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 4. Item Title + Category + Reporter Card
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          report.itemName,
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary,
                                            height: 1.2,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Kategori: ${report.categoryName ?? 'Umum Kampus'}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: AppColors.neoBox(
                                      color: AppColors.infoContainer,
                                      radius: 10,
                                      borderWidth: 1.5,
                                      shadowOffset: const Offset(1.5, 1.5),
                                    ),
                                    child: Icon(
                                      report.isLost
                                          ? Icons.search_rounded
                                          : Icons.badge_outlined,
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 22),
                              _ReporterRow(
                                profile: report.authorProfile,
                                isLost: report.isLost,
                                maskedNim: _maskNim(report.authorProfile?.nim),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 5. Progress Bar Tracking (tetap dipertahankan dengan style Neo-Brutalism!)
                        ReportProgressBar(report: report),
                        const SizedBox(height: 12),

                        // 6. Deskripsi Temuan / Kehilangan Card
                        Container(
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
                                  const Icon(
                                    Icons.notes_rounded,
                                    size: 18,
                                    color: AppColors.neoBorder,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    report.isLost
                                        ? 'Deskripsi Kehilangan'
                                        : 'Deskripsi Temuan',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                report.description,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.neoBorder,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: AppColors.neoBox(
                                        color: AppColors.infoContainer,
                                        radius: 8,
                                        borderWidth: 1.4,
                                        shadowOffset: const Offset(1, 1),
                                      ),
                                      child: const Icon(
                                        Icons.storefront_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        report.isFound
                                            ? 'Saat ini fisik barang diamankan di Ruang BAAK / Pos Satpam Utama Kaliabang.'
                                            : 'Jika menemukan barang ini, serahkan ke Ruang BAAK / Pos Satpam Kaliabang atau gunakan tombol di bawah.',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 7. Uji Validasi Kepemilikan (Yellow Neo-Brutalist Card)
                        Container(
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
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: AppColors.neoBox(
                                      color: AppColors.surface,
                                      radius: 8,
                                      borderWidth: 1.6,
                                      shadowOffset: const Offset(1.5, 1.5),
                                    ),
                                    child: const Icon(
                                      Icons.lock_outline_rounded,
                                      size: 16,
                                      color: AppColors.neoBorder,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      report.isFound
                                          ? 'Uji Validasi Kepemilikan'
                                          : 'Panduan Pengembalian Barang',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                report.isFound
                                    ? 'Untuk mengonfirmasi kepemilikan Anda saat klaim, siapkan bukti pendukung:'
                                    : 'Jika Anda menemukan barang dengan ciri di atas, bantu pemilik dengan informasi berikut:',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: AppColors.neoBox(
                                  color: AppColors.surface,
                                  radius: 10,
                                  borderWidth: 1.6,
                                  shadowOffset: const Offset(1.5, 1.5),
                                ),
                                child: Text(
                                  report.isFound
                                      ? '"Sebutkan ciri rahasia barang, isi di dalamnya, atau lampirkan foto/bukti kepemilikan serta bawa KTM fisik ke Loket BAAK."'
                                      : '"Klik tombol Saya Menemukan Barang Ini, unggah foto kondisi terkini, dan titipkan barang ke Pos Satpam / Loket BAAK Gedung A Lt. 1."',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 8. Riwayat Status & Share Quick Bar
                        Row(
                          children: [
                            Expanded(
                              child: _QuickBottomCard(
                                icon: Icons.timeline_rounded,
                                title: 'Riwayat Status',
                                subtitle: 'Lihat log moderasi',
                                onTap: () =>
                                    context.push('/tracking/${report.id}'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _QuickBottomCard(
                                icon: Icons.share_rounded,
                                title: 'Bagikan Link',
                                subtitle: 'WhatsApp / IG / Salin',
                                onTap: () =>
                                    showShareReportSheet(context, report),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // 9. Footer Retention Notice
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: AppColors.neoBox(
                            color: AppColors.surface,
                            radius: 12,
                            borderWidth: 1.6,
                            shadowOffset: const Offset(2, 2),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 17,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Barang yang tidak diklaim dalam 14 hari kerja akan dialihkan ke arsip Kemahasiswaan UBSI Kaliabang.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 10. Sticky Bottom Action Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(color: AppColors.neoBorder, width: 2),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: isOwner
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: AppColors.neoBox(
                              color: report.isLost && report.status == 'matched'
                                  ? AppColors.successContainer
                                  : AppColors.infoContainer,
                              radius: 12,
                              borderWidth: 1.8,
                              shadowOffset: const Offset(2, 2),
                            ),
                            child: Text(
                              report.isLost && report.status == 'matched'
                                  ? 'Kabar baik! Barang hilang Anda terindikasi ditemukan. Silakan ke Loket BAAK Gedung A Lt. 1 dengan membawa KTM.'
                                  : 'Ini adalah laporan yang Anda buat (Status: ${report.statusDisplay}).',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color:
                                    report.isLost && report.status == 'matched'
                                        ? AppColors.success
                                        : AppColors.primaryDark,
                              ),
                            ),
                          )
                        : existingClaim != null
                            ? AppButton(
                                label:
                                    'LIHAT STATUS KLAIM (${existingClaim.statusDisplay.toUpperCase()})',
                                variant: AppButtonVariant.secondary,
                                icon: const Icon(
                                  Icons.assignment_turned_in_outlined,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                onPressed: () => context.push(
                                  '/claim-detail/${existingClaim.id}',
                                ),
                              )
                            : canClaim
                                ? AppButton(
                                    label: 'Ajukan Klaim',
                                    icon: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                    onPressed: () => context.push(
                                      '/claim/${report.id}',
                                    ),
                                  )
                                : (report.isLost &&
                                        report.status == 'active' &&
                                        !isOwner)
                                    ? AppButton(
                                        label: 'Saya Menemukan Ini',
                                        icon: const Icon(
                                          Icons.front_hand_rounded,
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                        onPressed: () => showFoundLostItemSheet(
                                            context, report),
                                      )
                                    : Center(
                                        child: Text(
                                          report.isLost &&
                                                  report.status == 'matched'
                                              ? 'Barang ini sudah ditemukan & sedang dalam pencocokan di Loket BAAK.'
                                              : report.status == 'closed'
                                                  ? 'Kasus laporan ini telah ditutup.'
                                                  : 'Barang ini sedang dalam proses serah terima atau sudah selesai.',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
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

  String _heroBadgeText(ReportModel report) {
    switch (report.status.toLowerCase()) {
      case 'pending':
        return 'MENUNGGU VERIFIKASI';
      case 'active':
        return report.isLost ? 'SEDANG DICARI' : 'MENUNGGU PEMILIK';
      case 'matched':
        return 'ADA KECOCOKAN';
      case 'completed':
        return 'SUDAH KEMBALI';
      case 'closed':
        return 'KASUS DITUTUP';
      case 'rejected':
        return 'DITOLAK';
      default:
        return report.statusDisplay.toUpperCase();
    }
  }

  Color _heroBadgeColor(ReportModel report) {
    switch (report.status.toLowerCase()) {
      case 'active':
        return report.isLost ? AppColors.error : AppColors.accentSky;
      case 'matched':
        return AppColors.accentYellow;
      case 'completed':
        return AppColors.accentMint;
      default:
        return AppColors.surface;
    }
  }
}

class _SquareActionIcon extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _SquareActionIcon({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: AppColors.neoBox(
            color: AppColors.surface,
            radius: 10,
            borderWidth: 1.8,
            shadowOffset: const Offset(2, 2),
          ),
          child: Icon(icon, size: 18, color: AppColors.neoBorder),
        ),
      ),
    );
  }
}

class _HeroNoPhotoFallback extends StatelessWidget {
  final ReportModel report;

  const _HeroNoPhotoFallback({required this.report});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: report.isLost
          ? const Color(0xFFFEF08A)
          : const Color(0xFFFDE047),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              padding: const EdgeInsets.all(8),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 20,
                borderWidth: 2,
                shadowOffset: const Offset(3, 3),
              ),
              child: Image.asset(
                report.isLost
                    ? AppConstants.iconLaporHilang
                    : AppConstants.iconTitipTemuan,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: AppColors.neoBox(
                color: AppColors.surface,
                radius: 8,
                borderWidth: 1.5,
                shadowOffset: const Offset(1.5, 1.5),
              ),
              child: const Text(
                'Belum ada foto barang terlampir',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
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

class _MetricMiniBox extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;

  const _MetricMiniBox({
    required this.value,
    required this.label,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 12,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReporterRow extends StatelessWidget {
  final UserProfile? profile;
  final bool isLost;
  final String maskedNim;

  const _ReporterRow({
    required this.profile,
    required this.isLost,
    required this.maskedNim,
  });

  @override
  Widget build(BuildContext context) {
    final name = profile?.fullName ?? 'Civitas UBSI Kaliabang';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    final jurusan = profile?.jurusan;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: AppColors.neoBox(
            color: AppColors.infoContainer,
            radius: 10,
            borderWidth: 1.8,
            shadowOffset: const Offset(1.5, 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: (profile?.avatarUrl != null && profile!.avatarUrl!.isNotEmpty)
              ? Image.network(
                  profile!.avatarUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                )
              : Center(
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.verified_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
              Text(
                jurusan != null && jurusan.isNotEmpty
                    ? '$maskedNim • $jurusan'
                    : '$maskedNim (Terverifikasi BSI)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: AppColors.neoBox(
            color: AppColors.surfaceContainerLow,
            radius: 8,
            borderWidth: 1.4,
            shadowOffset: const Offset(1, 1),
          ),
          child: Text(
            isLost ? 'PELAPOR' : 'PENEMU',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: AppColors.neoBorder,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickBottomCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickBottomCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 14,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: AppColors.neoBox(
                    color: AppColors.infoContainer,
                    radius: 8,
                    borderWidth: 1.5,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.primary),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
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
