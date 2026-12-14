import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/findit_logo.dart';
import '../../../core/widgets/neo_grid_background.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/admin_stats_model.dart';
import 'admin_providers.dart';

class AdminProfileScreen extends ConsumerWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);
    final stats =
        ref.watch(adminStatsProvider).asData?.value ?? AdminStatsModel.empty();
    final prof = profileAsync.asData?.value;

    final displayName = prof?.fullName ?? 'Petugas BAAK Kaliabang';
    final initial =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A';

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
                    'Profil Petugas Admin',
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
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GestureDetector(
              onTap: () => context.push('/edit-profile'),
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
                  Icons.edit_outlined,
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // 1. KARTU IDENTITAS PETUGAS POSKO
              Container(
                padding: const EdgeInsets.all(16),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'ID PETUGAS • POS BAAK KALIABANG',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: AppColors.neoBox(
                            color: AppColors.accentYellow,
                            radius: 6,
                            borderWidth: 1.4,
                            shadowOffset: const Offset(1.5, 1.5),
                          ),
                          child: const Text(
                            'ADMIN AKTIF',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.neoBorder,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/edit-profile'),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: AppColors.neoBox(
                                  color: AppColors.primary,
                                  radius: 14,
                                  borderWidth: 2,
                                  shadowOffset: const Offset(2.5, 2.5),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: (prof?.avatarUrl != null &&
                                        prof!.avatarUrl!.isNotEmpty)
                                    ? Image.network(
                                        prof.avatarUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => Center(
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              fontSize: 30,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(
                                          initial,
                                          style: const TextStyle(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                              ),
                              Positioned(
                                right: -6,
                                bottom: -6,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: AppColors.neoBox(
                                    color: AppColors.accentYellow,
                                    radius: 8,
                                    borderWidth: 1.5,
                                    shadowOffset: const Offset(1, 1),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 13,
                                    color: AppColors.neoBorder,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                prof?.nim != null
                                    ? 'NIP / ID ${prof!.nim}'
                                    : 'Petugas Posko Terdaftar',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              if (prof?.jurusan != null &&
                                  prof!.jurusan!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  prof.jurusan!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                prof?.email ?? '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: AppColors.neoBox(
                                  color: AppColors.infoContainer,
                                  radius: 6,
                                  borderWidth: 1.4,
                                  shadowOffset: const Offset(1.5, 1.5),
                                ),
                                child: const Text(
                                  'Petugas Posko & BAAK Kampus',
                                  style: TextStyle(
                                    fontSize: 10.5,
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
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. RINGKASAN BEBAN POSKO
              Row(
                children: [
                  Expanded(
                    child: _AdminStatPill(
                      value: '${stats.pendingReportsCount}',
                      label: 'LAP. PENDING',
                      bgColor: AppColors.warningContainer,
                      onTap: () => context.push('/admin/reports'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatPill(
                      value: '${stats.activeReportsCount}',
                      label: 'BARANG AKTIF',
                      bgColor: AppColors.infoContainer,
                      onTap: () => context.push('/admin/active-reports'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _AdminStatPill(
                      value: '${stats.pendingClaimsCount}',
                      label: 'KLAIM MASUK',
                      bgColor: AppColors.accentYellowLight,
                      onTap: () => context.push('/admin/claims'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. MENU ADMINISTRASI
              const Text(
                'MENU ADMINISTRASI POS BAAK',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),

              _AdminProfileMenuTile(
                icon: Icons.add_box_outlined,
                iconBg: AppColors.accentYellowLight,
                title: 'Input Cepat Inventaris Pos (+)',
                subtitle: 'Catat titipan temuan / laporan kehilangan walk-in',
                onTap: () => context.push('/admin/create-report'),
              ),
              const SizedBox(height: 10),

              _AdminProfileMenuTile(
                icon: Icons.fact_check_outlined,
                iconBg: AppColors.warningContainer,
                title: 'Antrean Verifikasi Laporan Masuk',
                subtitle: 'Moderasi laporan pending dari mahasiswa',
                onTap: () => context.push('/admin/reports'),
              ),
              const SizedBox(height: 10),

              _AdminProfileMenuTile(
                icon: Icons.verified_user_outlined,
                iconBg: AppColors.infoContainer,
                title: 'Validasi Klaim & Serah Terima',
                subtitle: 'Cocokkan ciri rahasia & cetak handover',
                onTap: () => context.push('/admin/claims'),
              ),
              const SizedBox(height: 10),

              _AdminProfileMenuTile(
                icon: Icons.bar_chart_rounded,
                iconBg: AppColors.successContainer,
                title: 'Rekap & Statistik Kasus Kampus',
                subtitle: 'Data kehilangan & temuan per bulan dan tahun',
                onTap: () => context.push('/admin/analytics'),
              ),
              const SizedBox(height: 10),

              _AdminProfileMenuTile(
                icon: Icons.manage_accounts_outlined,
                iconBg: AppColors.surfaceContainerLow,
                title: 'Edit Profil, Foto & Unit',
                subtitle: 'Perbarui foto profil, nama & ID petugas',
                onTap: () => context.push('/edit-profile'),
              ),
              const SizedBox(height: 22),

              // 4. LOGOUT BUTTON
              Container(
                height: 52,
                decoration: AppColors.neoBox(
                  color: const Color(0xFFB91C1C),
                  radius: 14,
                  borderWidth: 2,
                  shadowOffset: const Offset(4, 4),
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text(
                            'Keluar Sesi Admin?',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                          content: const Text(
                            'Apakah Anda yakin ingin keluar dari akun petugas admin?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Batal'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Keluar'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await ref
                            .read(authControllerProvider.notifier)
                            .signOut();
                        if (context.mounted) context.go('/login');
                      }
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'KELUAR DARI AKUN ADMIN',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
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

class _AdminStatPill extends StatelessWidget {
  final String value;
  final String label;
  final Color bgColor;
  final VoidCallback onTap;

  const _AdminStatPill({
    required this.value,
    required this.label,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: AppColors.neoBox(
          color: bgColor,
          radius: 14,
          borderWidth: 2,
          shadowOffset: const Offset(3, 3),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.neoBorder,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminProfileMenuTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminProfileMenuTile({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: AppColors.surface,
        radius: 15,
        borderWidth: 2,
        shadowOffset: const Offset(3, 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: AppColors.neoBox(
                    color: iconBg,
                    radius: 10,
                    borderWidth: 1.5,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: Icon(icon, size: 19, color: AppColors.neoBorder),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.neoBorder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
