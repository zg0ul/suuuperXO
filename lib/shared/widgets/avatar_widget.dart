import 'dart:math';
import 'package:material_ui/material_ui.dart';

class AvatarWidget extends StatelessWidget {
  final int seed;
  final double size;
  final bool showRing;
  final Color? ringColor;

  const AvatarWidget({
    super.key,
    required this.seed,
    this.size = 40,
    this.showRing = false,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final idx = seed % 6;
    return Container(
      width: size,
      height: size,
      decoration: showRing
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor ?? Colors.white, width: 2),
              boxShadow: [
                BoxShadow(color: (ringColor ?? Colors.white).withValues(alpha: 0.2), blurRadius: 8),
              ],
            )
          : null,
      child: CustomPaint(
        size: Size(size, size),
        painter: _AvatarPainter(index: idx, seed: seed),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  final int index;
  final int seed;

  static const _bgColors = [
    [Color(0xFF1a2a4a), Color(0xFF2a1a4a), Color(0xFF1a3a2a), Color(0xFF3a1a1a)],
    [Color(0xFF1a3a3a), Color(0xFF3a2a1a), Color(0xFF2a1a3a), Color(0xFF1a2a2a)],
    [Color(0xFF2a1a1a), Color(0xFF1a2a3a), Color(0xFF2a3a1a), Color(0xFF3a1a2a)],
    [Color(0xFF1a1a3a), Color(0xFF3a2a2a), Color(0xFF1a3a1a), Color(0xFF2a2a1a)],
    [Color(0xFF1a2a1a), Color(0xFF1a2a1a), Color(0xFF1a2a1a), Color(0xFF1a2a1a)],
    [Color(0xFF2a1a2a), Color(0xFF2a1a2a), Color(0xFF2a1a2a), Color(0xFF2a1a2a)],
  ];

  static const _accentColors = [
    [Color(0xFF4A9EFF), Color(0xFFA78BFA), Color(0xFF34D399), Color(0xFFFF9F43)],
    [Color(0xFFFFB347), Color(0xFFFF5C5C), Color(0xFF00D4AA), Color(0xFF4A9EFF)],
    [Color(0xFFFF5C5C), Color(0xFF34D399), Color(0xFF4A9EFF), Color(0xFFFFB347)],
    [Color(0xFFA78BFA), Color(0xFFFF9F43), Color(0xFFFF5C5C), Color(0xFF34D399)],
    [Color(0xFF34D399), Color(0xFF34D399), Color(0xFF34D399), Color(0xFF34D399)],
    [Color(0xFFA78BFA), Color(0xFFA78BFA), Color(0xFFA78BFA), Color(0xFFA78BFA)],
  ];

  const _AvatarPainter({required this.index, required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final colorIdx = seed % 4;
    final bg = _bgColors[index][colorIdx];
    final accent = _accentColors[index][colorIdx];

    // Background circle
    canvas.drawCircle(center, r, Paint()..color = bg);

    final strokePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.05
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;

    switch (index) {
      case 0: // Circle with inner ring + center dot
        canvas.drawCircle(center, r * 0.55, strokePaint);
        canvas.drawCircle(center, r * 0.22, fillPaint..color = accent.withValues(alpha: 0.8));
        break;
      case 1: // Triangle + dot
        final path = Path();
        path.moveTo(center.dx, center.dy - r * 0.55);
        path.lineTo(center.dx + r * 0.48, center.dy + r * 0.35);
        path.lineTo(center.dx - r * 0.48, center.dy + r * 0.35);
        path.close();
        canvas.drawPath(path, strokePaint);
        canvas.drawCircle(Offset(center.dx, center.dy + r * 0.1), r * 0.16, fillPaint);
        break;
      case 2: // Square + inner square
        final sq = r * 0.45;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: center, width: sq * 2, height: sq * 2), const Radius.circular(3)),
          strokePaint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: center, width: sq * 0.75, height: sq * 0.75),
          fillPaint..color = accent.withValues(alpha: 0.9),
        );
        break;
      case 3: // Pentagon + dot
        final path2 = Path();
        for (int i = 0; i < 5; i++) {
          final angle = -pi / 2 + (2 * pi * i / 5);
          final p = Offset(center.dx + r * 0.5 * cos(angle), center.dy + r * 0.5 * sin(angle));
          i == 0 ? path2.moveTo(p.dx, p.dy) : path2.lineTo(p.dx, p.dy);
        }
        path2.close();
        canvas.drawPath(path2, strokePaint);
        canvas.drawCircle(center, r * 0.16, fillPaint);
        break;
      case 4: // X shape
        final lp = r * 0.32;
        final linePaint = Paint()
          ..color = accent
          ..strokeWidth = size.width * 0.065
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            Offset(center.dx - lp, center.dy - lp), Offset(center.dx + lp, center.dy + lp), linePaint);
        canvas.drawLine(
            Offset(center.dx + lp, center.dy - lp), Offset(center.dx - lp, center.dy + lp), linePaint);
        break;
      case 5: // Concentric circles
        canvas.drawCircle(center, r * 0.45, strokePaint);
        canvas.drawCircle(center, r * 0.18, fillPaint);
        break;
    }
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => old.index != index || old.seed != seed;
}
