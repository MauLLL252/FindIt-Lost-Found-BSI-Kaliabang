import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class AppStatusChip extends StatelessWidget {
  final String status;
  final String? reportType; // 'lost' | 'found'

  const AppStatusChip({
    super.key,
    required this.status,
    this.reportType,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String displayLabel;

    switch (status.toLowerCase()) {
      case 'pending':
        backgroundColor = AppColors.accentYellowLight;
        textColor = AppColors.neoBorder;
        displayLabel = 'Menunggu Verifikasi';
        break;
      case 'active':
        if (reportType == 'lost') {
          backgroundColor = AppColors.errorContainer;
          textColor = AppColors.error;
          displayLabel = 'Sedang Dicari';
        } else {
          backgroundColor = AppColors.successContainer;
          textColor = AppColors.success;
          displayLabel = 'Tersedia';
        }
        break;
      case 'matched':
        backgroundColor = AppColors.infoContainer;
        textColor = AppColors.primary;
        displayLabel = 'Proses Klaim';
        break;
      case 'completed':
      case 'approved':
      case 'fulfilled':
        backgroundColor = AppColors.successContainer;
        textColor = AppColors.success;
        displayLabel = status.toLowerCase() == 'completed'
            ? 'Selesai'
            : (status.toLowerCase() == 'approved' ? 'Disetujui' : 'Diambil');
        break;
      case 'rejected':
      case 'cancelled':
        backgroundColor = AppColors.errorContainer;
        textColor = AppColors.error;
        displayLabel = status.toLowerCase() == 'rejected' ? 'Ditolak' : 'Dibatalkan';
        break;
      case 'closed':
      default:
        backgroundColor = AppColors.surfaceContainerLow;
        textColor = AppColors.textSecondary;
        displayLabel = status.toLowerCase() == 'closed' ? 'Ditutup' : status;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: AppColors.neoBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.neoBorder,
            offset: Offset(1.5, 1.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            displayLabel,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
