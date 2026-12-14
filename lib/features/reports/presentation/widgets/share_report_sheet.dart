import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/report_model.dart';

/// Membuat URL tautan langsung ke detail laporan.
String buildReportShareLink(String reportId) {
  if (kIsWeb) {
    final origin = Uri.base.origin;
    if (origin.isNotEmpty && origin != 'null') {
      return '$origin/#/report/$reportId';
    }
  }
  return 'https://findit-bsi.app/report/$reportId';
}

/// Membuat teks pesan ringkas beserta tautan laporan untuk dibagikan.
String buildReportShareMessage(ReportModel report) {
  final link = buildReportShareLink(report.id);
  final statusHeader = report.isLost
      ? '[DICARI BARANG HILANG]'
      : '[INFO BARANG TEMUAN]';
  return '$statusHeader FindIt UBSI Kaliabang\n'
      'Barang: ${report.itemName} (${report.reportCode})\n'
      'Lokasi: ${report.location}\n'
      'Cek detail & progress di sini:\n$link';
}

/// Menampilkan Neo-Brutalist Bottom Sheet untuk membagikan tautan laporan
/// ke WhatsApp, Instagram, atau menyalin link ke clipboard.
Future<void> showShareReportSheet(BuildContext context, ReportModel report) {
  final link = buildReportShareLink(report.id);
  final message = buildReportShareMessage(report);

  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: AppColors.neoBorder, width: 2.5),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: AppColors.neoBox(
                    color: AppColors.accentYellow,
                    radius: 10,
                    borderWidth: 1.8,
                    shadowOffset: const Offset(2, 2),
                  ),
                  child: const Icon(
                    Icons.share_rounded,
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
                        'BAGIKAN LAPORAN',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        '${report.itemName} • ${report.reportCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Link preview + quick copy
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: AppColors.neoBox(
                color: AppColors.surfaceContainerLow,
                radius: 12,
                borderWidth: 1.8,
                shadowOffset: const Offset(2, 2),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.link_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      link,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: link));
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Link laporan berhasil disalin!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: AppColors.neoBox(
                        color: AppColors.accentYellow,
                        radius: 8,
                        borderWidth: 1.5,
                        shadowOffset: const Offset(1.5, 1.5),
                      ),
                      child: const Text(
                        'Salin Link',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: AppColors.neoBorder,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Bagikan ke WhatsApp
            _ShareChannelTile(
              title: 'Bagikan ke WhatsApp',
              subtitle: 'Kirim link & detail barang ke chat / grup kampus',
              bgColor: const Color(0xFFDCFCE7),
              iconBg: const Color(0xFF16A34A),
              icon: Icons.chat_rounded,
              onTap: () async {
                Navigator.pop(ctx);
                final waUri = Uri.parse(
                  'https://wa.me/?text=${Uri.encodeComponent(message)}',
                );
                final launched = await launchUrl(
                  waUri,
                  mode: LaunchMode.externalApplication,
                );
                if (!launched) {
                  await Clipboard.setData(ClipboardData(text: message));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'WhatsApp tidak tersedia. Pesan & link disalin ke clipboard.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 10),

            // Bagikan ke Instagram
            _ShareChannelTile(
              title: 'Bagikan ke Instagram',
              subtitle: 'Salin teks + link & buka Instagram (Story / DM)',
              bgColor: const Color(0xFFFCE7F3),
              iconBg: const Color(0xFFDB2777),
              icon: Icons.camera_alt_outlined,
              onTap: () async {
                Navigator.pop(ctx);
                await Clipboard.setData(ClipboardData(text: message));
                final igUri = Uri.parse('https://www.instagram.com/');
                await launchUrl(igUri, mode: LaunchMode.externalApplication);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Info & link disalin! Tempelkan di Instagram Story atau DM.',
                      ),
                      backgroundColor: AppColors.primary,
                      duration: Duration(seconds: 4),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 10),

            // Salin Pesan Lengkap
            _ShareChannelTile(
              title: 'Salin Pesan & Link Lengkap',
              subtitle: 'Untuk dibagikan ke Telegram, LINE, atau aplikasi lain',
              bgColor: AppColors.infoContainer,
              iconBg: AppColors.primary,
              icon: Icons.copy_all_rounded,
              onTap: () async {
                Navigator.pop(ctx);
                await Clipboard.setData(ClipboardData(text: message));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Info & link laporan berhasil disalin!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShareChannelTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color iconBg;
  final IconData icon;
  final VoidCallback onTap;

  const _ShareChannelTile({
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.iconBg,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppColors.neoBox(
        color: bgColor,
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: AppColors.neoBox(
                    color: iconBg,
                    radius: 10,
                    borderWidth: 1.6,
                    shadowOffset: const Offset(1.5, 1.5),
                  ),
                  child: Icon(icon, size: 18, color: Colors.white),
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
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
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
                  Icons.open_in_new_rounded,
                  size: 18,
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
