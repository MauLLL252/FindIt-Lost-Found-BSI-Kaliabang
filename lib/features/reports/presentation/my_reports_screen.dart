import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../claims/domain/claim_model.dart';
import '../../claims/presentation/claim_providers.dart';
import 'report_providers.dart';
import 'widgets/neo_report_list_card.dart';
import 'widgets/report_network_image.dart';

class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _activeTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _activeTabIndex && mounted) {
        setState(() => _activeTabIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(userReportsProvider);
    final claimsAsync = ref.watch(myClaimsProvider);
    final selectedType = ref.watch(myReportsFilterTypeProvider);

    final reportsList = reportsAsync.asData?.value ?? [];
    final claimsList = claimsAsync.asData?.value ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: Container(
        decoration: AppColors.neoBox(
          color: AppColors.primary,
          radius: 16,
          borderWidth: 2,
          shadowOffset: const Offset(3.5, 3.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/create-report'),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Buat Laporan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: Column(
            children: [
              // 1. Neo-Brutalist Header + Summary Strip + Custom Tab Switcher
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AKTIVITAS & KLAIM',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Pantau laporan & status klaim barang Anda',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => context.push('/case-history'),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: AppColors.neoBox(
                              color: AppColors.surface,
                              radius: 12,
                              borderWidth: 2,
                              shadowOffset: const Offset(2.5, 2.5),
                            ),
                            child: const Icon(
                              Icons.history_edu_rounded,
                              color: AppColors.primary,
                              size: 21,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Yellow Activity Broadcast Strip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.accentYellowLight,
                        radius: 12,
                        borderWidth: 1.8,
                        shadowOffset: const Offset(2.5, 2.5),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.assignment_turned_in_rounded,
                            size: 17,
                            color: AppColors.neoBorder,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'RINGKASAN ANDA: ${reportsList.length} laporan • ${claimsList.length} klaim diajukan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.neoBorder,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.neoBorder,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              'LIVE',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.accentYellow,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Neo-Brutalist 2-Tab Switcher
                    Row(
                      children: [
                        Expanded(
                          child: _NeoMainTabButton(
                            label: 'Laporan Saya (${reportsList.length})',
                            icon: Icons.inventory_2_outlined,
                            isSelected: _activeTabIndex == 0,
                            onTap: () => _tabController.animateTo(0),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _NeoMainTabButton(
                            label: 'Klaim Saya (${claimsList.length})',
                            icon: Icons.verified_user_outlined,
                            isSelected: _activeTabIndex == 1,
                            onTap: () => _tabController.animateTo(1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // TAB 1: LAPORAN SAYA
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                          child: Row(
                            children: [
                              _FilterPill(
                                label: 'Semua',
                                dotColor: null,
                                isSelected: selectedType == 'all',
                                onTap: () => ref
                                    .read(myReportsFilterTypeProvider.notifier)
                                    .setType('all'),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'Hilang',
                                dotColor: AppColors.error,
                                isSelected: selectedType == 'lost',
                                onTap: () => ref
                                    .read(myReportsFilterTypeProvider.notifier)
                                    .setType('lost'),
                              ),
                              const SizedBox(width: 8),
                              _FilterPill(
                                label: 'Temuan',
                                dotColor: AppColors.success,
                                isSelected: selectedType == 'found',
                                onTap: () => ref
                                    .read(myReportsFilterTypeProvider.notifier)
                                    .setType('found'),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () async {
                              ref.invalidate(userReportsProvider);
                            },
                            child: reportsAsync.when(
                              loading: () => const LoadingView(
                                message: 'Memuat laporan Anda...',
                              ),
                              error: (e, _) => ErrorView(
                                message: 'Gagal memuat riwayat laporan: $e',
                                onRetry: () =>
                                    ref.invalidate(userReportsProvider),
                              ),
                              data: (reports) {
                                if (reports.isEmpty) {
                                  return ListView(
                                    children: [
                                      const SizedBox(height: 50),
                                      EmptyState(
                                        icon: Icons.assignment_outlined,
                                        title: 'Belum Ada Laporan',
                                        message: selectedType == 'all'
                                            ? 'Anda belum pernah membuat laporan kehilangan atau penemuan barang.'
                                            : 'Tidak ada laporan untuk filter kategori ini.',
                                        actionLabel: 'Laporkan Barang Sekarang',
                                        onAction: () =>
                                            context.push('/create-report'),
                                      ),
                                    ],
                                  );
                                }

                                return ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 2, 16, 92),
                                  itemCount: reports.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (ctx, idx) {
                                    final report = reports[idx];
                                    return NeoReportListCard(
                                      report: report,
                                      actionLabelOverride: 'Lihat Progres',
                                      onTap: () =>
                                          context.push('/report/${report.id}'),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),

                    // TAB 2: KLAIM SAYA
                    RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(myClaimsProvider);
                      },
                      child: claimsAsync.when(
                        loading: () => const LoadingView(
                          message: 'Memuat riwayat klaim...',
                        ),
                        error: (e, _) => ErrorView(
                          message: 'Gagal memuat klaim Anda: $e',
                          onRetry: () => ref.invalidate(myClaimsProvider),
                        ),
                        data: (claims) {
                          if (claims.isEmpty) {
                            return ListView(
                              children: [
                                const SizedBox(height: 50),
                                EmptyState(
                                  icon: Icons.verified_user_outlined,
                                  title: 'Belum Ada Pengajuan Klaim',
                                  message:
                                      'Jika Anda melihat barang Anda di tab Temuan, ajukan klaim kepemilikan untuk mengambilnya.',
                                  actionLabel: 'Jelajahi Barang Temuan',
                                  onAction: () => context.go('/explore'),
                                ),
                              ],
                            );
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                            itemCount: claims.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (ctx, idx) {
                              final claim = claims[idx];
                              return _NeoClaimCard(
                                claim: claim,
                                onTap: () =>
                                    context.push('/claim-detail/${claim.id}'),
                              );
                            },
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
    );
  }
}

class _NeoMainTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _NeoMainTabButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: AppColors.neoBox(
          color: isSelected ? AppColors.primary : AppColors.surface,
          radius: 14,
          borderWidth: 2,
          shadowOffset: const Offset(3, 3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : AppColors.neoBorder,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.dotColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: AppColors.neoBox(
            color: isSelected ? AppColors.accentYellow : AppColors.surface,
            radius: 10,
            borderWidth: 1.8,
            shadowOffset: const Offset(2, 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.neoBorder, width: 1),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  color: AppColors.neoBorder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NeoClaimCard extends StatelessWidget {
  final ClaimModel claim;
  final VoidCallback onTap;

  const _NeoClaimCard({
    required this.claim,
    required this.onTap,
  });

  ({Color bg, Color dot, Color fg}) _statusColors() {
    switch (claim.status) {
      case 'approved':
        return (
          bg: const Color(0xFFDCFCE7),
          dot: AppColors.success,
          fg: const Color(0xFF166534),
        );
      case 'rejected':
        return (
          bg: const Color(0xFFFEE2E2),
          dot: AppColors.error,
          fg: const Color(0xFF991B1B),
        );
      case 'completed':
        return (
          bg: AppColors.infoContainer,
          dot: AppColors.primary,
          fg: AppColors.primaryDark,
        );
      case 'pending':
      default:
        return (
          bg: AppColors.warningContainer,
          dot: AppColors.warning,
          fg: const Color(0xFF92400E),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = claim.report;
    final imagePath = report?.primaryImagePath;
    final colors = _statusColors();

    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail 78x78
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
                          ? ReportNetworkImage(
                              storagePath: imagePath,
                              fit: BoxFit.cover,
                              fallbackBuilder: (_) => Padding(
                                padding: const EdgeInsets.all(10),
                                child: Image.asset(
                                  AppConstants.iconTitipTemuan,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(10),
                              child: Image.asset(
                                AppConstants.iconTitipTemuan,
                                fit: BoxFit.contain,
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
                              Expanded(
                                child: Text(
                                  report?.reportCode ?? 'KLAIM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primary,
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
                                  color: colors.bg,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.neoBorder,
                                    width: 1.3,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: colors.dot,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      claim.statusDisplay,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: colors.fg,
                                      ),
                                    ),
                                  ],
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
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13.5,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  report?.location ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Diajukan ${DateFormatter.formatDate(claim.createdAt)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Bukti: "${claim.proofDescription}"',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.accentYellow,
                        radius: 10,
                        borderWidth: 1.8,
                        shadowOffset: const Offset(2, 2),
                      ),
                      child: const Text(
                        'Lihat Status',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.neoBorder,
                        ),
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
}
