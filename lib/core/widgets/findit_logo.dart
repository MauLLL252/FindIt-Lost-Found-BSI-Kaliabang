import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Logo resmi FindIt terbaru (aset PNG Neo-Brutalist kaca pembesar).
class FindItLogo extends StatelessWidget {
  final double size;
  final bool showVersionBadge;
  final bool withHardShadow;

  const FindItLogo({
    super.key,
    this.size = 84,
    this.showVersionBadge = false,
    this.withHardShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final logoBox = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: withHardShadow
            ? const [
                BoxShadow(
                  color: AppColors.neoBorder,
                  offset: Offset(4, 4),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/findit_logo.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.24),
            border: Border.all(color: AppColors.neoBorder, width: 2.5),
          ),
          child: Icon(
            Icons.search_rounded,
            color: AppColors.accentYellow,
            size: size * 0.52,
          ),
        ),
      ),
    );

    if (!showVersionBadge) return logoBox;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        logoBox,
        Positioned(
          right: -12,
          bottom: -8,
          child: Transform.rotate(
            angle: 0.08,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accentYellow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.neoBorder, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.neoBorder,
                    offset: Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Text(
                'V2.4',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.neoBorder,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
