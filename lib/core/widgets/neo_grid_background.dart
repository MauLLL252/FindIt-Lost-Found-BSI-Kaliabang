import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Latar belakang kertas berpetak (grid) khas Neo-Brutalism seperti referensi desain.
class NeoGridBackground extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final Color gridColor;
  final double cellSize;

  const NeoGridBackground({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.background,
    this.gridColor = AppColors.gridLine,
    this.cellSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomPaint(
          painter: _GridPainter(
            backgroundColor: backgroundColor,
            gridColor: gridColor,
            cellSize: cellSize,
          ),
          child: SizedBox(
            width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
            height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
            child: child,
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color backgroundColor;
  final Color gridColor;
  final double cellSize;

  _GridPainter({
    required this.backgroundColor,
    required this.gridColor,
    required this.cellSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final linePaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (double x = 0; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y <= size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) {
    return oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.cellSize != cellSize;
  }
}
