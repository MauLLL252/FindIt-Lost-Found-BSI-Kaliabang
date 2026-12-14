import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../../shared/models/category_model.dart';
import '../../../shared/providers/common_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import 'report_providers.dart';
import 'widgets/found_lost_item_sheet.dart';
import 'widgets/neo_report_list_card.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showCategoryFilterSheet(List<CategoryModel> categories) {
    final selectedCatId = ref.read(exploreCategoryFilterProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.neoBorder, width: 2.5),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'PILIH KATEGORI BARANG',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (selectedCatId != null)
                    TextButton(
                      onPressed: () {
                        ref
                            .read(exploreCategoryFilterProvider.notifier)
                            .setCategory(null);
                        Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Reset',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Semua Kategori'),
                    selected: selectedCatId == null,
                    selectedColor: AppColors.accentYellow,
                    labelStyle: TextStyle(
                      color: AppColors.neoBorder,
                      fontWeight: selectedCatId == null
                          ? FontWeight.w900
                          : FontWeight.w600,
                    ),
                    onSelected: (_) {
                      ref
                          .read(exploreCategoryFilterProvider.notifier)
                          .setCategory(null);
                      Navigator.pop(ctx);
                    },
                  ),
                  ...categories.map((cat) {
                    final isSel = selectedCatId == cat.id;
                    return ChoiceChip(
                      label: Text(cat.name),
                      selected: isSel,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSel ? Colors.white : AppColors.textPrimary,
                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      ),
                      onSelected: (_) {
                        ref
                            .read(exploreCategoryFilterProvider.notifier)
                            .setCategory(cat.id);
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(publicReportsProvider);
    final selectedType = ref.watch(exploreFilterTypeProvider);
    final selectedCategoryId = ref.watch(exploreCategoryFilterProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.asData?.value ?? defaultCampusCategories;
    final reportsList = reportsAsync.asData?.value ?? [];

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
              // 1. Neo-Brutalist Header + Broadcast + Search + Filters
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title Row
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'JELAJAHI LAPORAN',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Pantau barang hilang & temuan civitas UBSI',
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
                              Icons.travel_explore_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Yellow Posko Broadcast Banner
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
                            Icons.campaign_rounded,
                            size: 18,
                            color: AppColors.neoBorder,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'POS SATPAM KALIABANG: ${reportsList.length} barang aktif terdata di kampus',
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
                              'AKTIF',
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

                    // Search Bar + Filter Button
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
                              onChanged: (val) {
                                setState(() {});
                                ref
                                    .read(exploreSearchQueryProvider.notifier)
                                    .setQuery(val);
                              },
                              decoration: InputDecoration(
                                hintText: 'Cari nama barang (misal: Kunci, KTM)...',
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textTertiary,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: AppColors.neoBorder,
                                ),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.clear_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                          ref
                                              .read(
                                                exploreSearchQueryProvider
                                                    .notifier,
                                              )
                                              .setQuery('');
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => _showCategoryFilterSheet(categories),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: AppColors.neoBox(
                                  color: selectedCategoryId != null
                                      ? AppColors.accentYellow
                                      : AppColors.surface,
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
                              if (selectedCategoryId != null)
                                Positioned(
                                  right: -3,
                                  top: -3,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.neoBorder,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Type Filter Pills: Semua | ● Hilang | ● Temuan
                    Row(
                      children: [
                        _TypePill(
                          label: 'Semua',
                          dotColor: null,
                          icon: Icons.grid_view_rounded,
                          isSelected: selectedType == 'all',
                          onTap: () => ref
                              .read(exploreFilterTypeProvider.notifier)
                              .setType('all'),
                        ),
                        const SizedBox(width: 8),
                        _TypePill(
                          label: 'Hilang',
                          dotColor: AppColors.error,
                          isSelected: selectedType == 'lost',
                          onTap: () => ref
                              .read(exploreFilterTypeProvider.notifier)
                              .setType('lost'),
                        ),
                        const SizedBox(width: 8),
                        _TypePill(
                          label: 'Temuan',
                          dotColor: AppColors.success,
                          isSelected: selectedType == 'found',
                          onTap: () => ref
                              .read(exploreFilterTypeProvider.notifier)
                              .setType('found'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Horizontal Category Chips
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CategoryPill(
                            label: 'SEMUA KATEGORI',
                            isSelected: selectedCategoryId == null,
                            activeColor: AppColors.accentYellow,
                            onTap: () => ref
                                .read(exploreCategoryFilterProvider.notifier)
                                .setCategory(null),
                          ),
                          ...categories.map((cat) {
                            final isSel = selectedCategoryId == cat.id;
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _CategoryPill(
                                label: cat.name.toUpperCase(),
                                isSelected: isSel,
                                activeColor: AppColors.accentSky,
                                onTap: () => ref
                                    .read(
                                      exploreCategoryFilterProvider.notifier,
                                    )
                                    .setCategory(isSel ? null : cat.id),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Section Header Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.diamond_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LAPORAN TERKINI',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neoBorder,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${reportsList.length} Item',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Gedung BSI Kaliabang',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Reports List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(publicReportsProvider);
                  },
                  child: reportsAsync.when(
                    loading: () =>
                        const LoadingView(message: 'Memuat laporan barang...'),
                    error: (e, _) => ErrorView(
                      message: 'Gagal memuat laporan: $e',
                      onRetry: () => ref.invalidate(publicReportsProvider),
                    ),
                    data: (reports) {
                      if (reports.isEmpty) {
                        return ListView(
                          children: [
                            const SizedBox(height: 50),
                            EmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'Tidak Ada Laporan Ditemukan',
                              message: selectedType == 'all'
                                  ? 'Belum ada laporan aktif saat ini. Anda dapat melaporkan barang kehilangan atau penemuan sekarang.'
                                  : 'Tidak ada laporan dengan filter yang dipilih.',
                              actionLabel: 'Buat Laporan Baru',
                              onAction: () => context.push('/create-report'),
                            ),
                          ],
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                        itemCount: reports.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (ctx, idx) {
                          final report = reports[idx];
                          final currentUid =
                              ref.watch(currentAuthUserProvider)?.id;
                          final isOwner =
                              currentUid != null && currentUid == report.userId;
                          final isLostActive =
                              report.isLost && report.status == 'active';
                          final isFoundClaimable = report.isFound &&
                              (report.status == 'active' ||
                                  report.status == 'matched');

                          return NeoReportListCard(
                            report: report,
                            onTap: () => context.push('/report/${report.id}'),
                            actionLabelOverride: isOwner
                                ? 'Lihat Detail'
                                : (isLostActive ? 'Saya Menemukan' : null),
                            onActionTap: () {
                              if (isOwner) {
                                context.push('/report/${report.id}');
                              } else if (isLostActive) {
                                showFoundLostItemSheet(context, report);
                              } else if (isFoundClaimable) {
                                context.push('/claim/${report.id}');
                              } else {
                                context.push('/report/${report.id}');
                              }
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.dotColor,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: AppColors.neoBox(
            color: isSelected ? AppColors.primary : AppColors.surface,
            radius: 12,
            borderWidth: 2,
            shadowOffset: const Offset(2.5, 2.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null)
                Icon(
                  icon,
                  size: 14,
                  color: isSelected ? Colors.white : AppColors.neoBorder,
                )
              else if (dotColor != null)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.neoBorder, width: 1),
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: AppColors.neoBox(
          color: isSelected ? activeColor : AppColors.surface,
          radius: 10,
          borderWidth: 1.8,
          shadowOffset: const Offset(2, 2),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
              color: AppColors.neoBorder,
            ),
          ),
        ),
      ),
    );
  }
}
