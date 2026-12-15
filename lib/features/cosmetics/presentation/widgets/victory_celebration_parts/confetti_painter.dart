part of '../victory_celebration.dart';

/// Ink-outlined sticker dots scattered across the middle of the winning screen. Fixed positions, so it never repaints.
class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter();

  static const _fills = [AppTheme.yellow, AppTheme.pink, Colors.white, AppTheme.periwinkle];
  static const _count = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = AppTheme.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var i = 0; i < _count; i++) {
      final center = Offset(((i * 71) % 100) / 100 * size.width, (0.3 + ((i * 113) % 34) / 100) * size.height);
      final radius = 6.0 + (i % 3) * 3;
      canvas.drawCircle(center, radius, Paint()..color = _fills[i % _fills.length]);
      canvas.drawCircle(center, radius, outline);
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
