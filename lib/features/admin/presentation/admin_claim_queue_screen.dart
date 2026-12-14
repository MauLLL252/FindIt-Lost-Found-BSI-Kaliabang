import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/neo_grid_background.dart';
import 'admin_providers.dart';

class AdminClaimQueueScreen extends ConsumerWidget {
  const AdminClaimQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimsAsync = ref.watch(pendingClaimsQueueProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Antrean Klaim Kepemilikan'),
        actions: [
          IconButton(
            tooltip: 'Segarkan',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(pendingClaimsQueueProvider),
          ),
        ],
      ),
      body: NeoGridBackground(
        child: SafeArea(
          child: claimsAsync.when(
          loading: () => const LoadingView(message: 'Memuat antrean klaim...'),
          error: (e, _) => ErrorView(
            message: 'Gagal memuat antrean klaim: $e',
            onRetry: () => ref.invalidate(pendingClaimsQueueProvider),
          ),
          data: (claims) {
            if (claims.isEmpty) {
              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(pendingClaimsQueueProvider);
                  await ref.read(pendingClaimsQueueProvider.future);
                },
                child: ListView(
                  children: const [
                    SizedBox(height: 60),
                    EmptyState(
                      title: 'Tidak Ada Antrean Klaim',
                      description:
                          'Belum ada mahasiswa yang mengajukan klaim baru untuk barang temuan.',
                      icon: Icons.verified_user_outlined,
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(pendingClaimsQueueProvider);
                await ref.read(pendingClaimsQueueProvider.future);
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: claims.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final claim = claims[index];
                  final report = claim.report;

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppColors.neoBox(
                      color: AppColors.surface,
                      radius: 16,
                      borderWidth: 2,
                      shadowOffset: const Offset(3.5, 3.5),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'KLAIM MASUK',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF6B46C1),
                                ),
                              ),
                            ),
                            Text(
                              DateFormatter.formatTimeAgo(claim.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Item name & code
                        Text(
                          report?.itemName ?? 'Barang Temuan',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Kode: ${report?.reportCode ?? '-'} • Lokasi: ${report?.location ?? '-'}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Claimant info badge
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person_pin_circle_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Penuntut: ${claim.claimant?.fullName ?? 'Mahasiswa'} (${claim.claimant?.nim ?? '-'})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Secret Proof Snippet
                        Text(
                          'Bukti Ciri: "${claim.proofDescription}"',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        if (claim.proofStoragePath != null) ...[
                          const SizedBox(height: 6),
                          const Row(
                            children: [
                              Icon(
                                Icons.image_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Ada lampiran foto bukti privat',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const Divider(height: 20),

                        // Action button
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            icon: const Icon(
                              Icons.verified_outlined,
                              size: 16,
                            ),
                            label: const Text(
                              'Periksa Bukti & Validasi',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                context.push('/admin/claims/${claim.id}'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
      ),
    );
  }
}
