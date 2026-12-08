part of '../bottom_nav_widget.dart';

/// Brand mark: a 3x3 grid of rounded cells with a solid centre cell.
class _PlayMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.width / 8;
    final cell = (size.width - gap * 2) / 3;
    final radius = Radius.circular(cell / 3);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        final center = row == 1 && col == 1;
        final rect = Rect.fromLTWH(col * (cell + gap), row * (cell + gap), cell, cell);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, radius),
          Paint()..color = AppTheme.bg.withValues(alpha: center ? 1 : 0.4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PlayMarkPainter oldDelegate) => false;
}
