part of '../placement_effect.dart';

/// A ripple, a flash of colour where the drop lands, and teardrops thrown out of it, all in the colour of the mark.
/// [t] runs 0..1; at 1 nothing is left. Positions are fixed numbers, so a repaint never jitters.
class _SplashPainter extends CustomPainter {
  const _SplashPainter(this.t, this.color);

  final double t;
  final Color color;

  static const _count = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    // The drops stay hidden for the first frames, so nothing spiky shows while they are still on top of each other.
    final fade = (1 - Curves.easeIn.transform(((t - 0.4) / 0.6).clamp(0, 1))) * (t / 0.1).clamp(0.0, 1.0);

    canvas
      ..drawCircle(c, s * 0.3 * (1 - t), Paint()..color = color.withValues(alpha: 0.35 * (1 - t)))
      ..drawCircle(
        c,
        s * (0.26 + 0.3 * out),
        Paint()
          ..color = color.withValues(alpha: 0.75 * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.035 * (1 - t) + 1,
      );
    for (var i = 0; i < _count; i++) {
      final angle = i * 2 * math.pi / _count + (i.isEven ? 0.1 : -0.1);
      final direction = Offset(math.cos(angle), math.sin(angle));
      // Big drops fly far, small ones stay close, and gravity pulls them all down as they go.
      final big = i % 3 == 0;
      final reach = s * (big ? 0.62 : 0.4 + 0.08 * (i % 2));
      final head = c + direction * (reach * out) + Offset(0, s * 0.18 * t * t);
      final radius = s * (big ? 0.07 : 0.045) * (1 - 0.6 * t);
      // A teardrop: the round head plus a tail pointing back at the splash.
      final tip = head - direction * (radius * (3.2 - 1.6 * t));
      final side = Offset(-direction.dy, direction.dx) * radius;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(head.dx + side.dx, head.dy + side.dy)
          ..lineTo(head.dx - side.dx, head.dy - side.dy)
          ..close(),
        Paint()..color = color.withValues(alpha: fade),
      );
      canvas.drawCircle(head, radius, Paint()..color = color.withValues(alpha: fade));
    }
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.t != t || old.color != color;
}

/// Little four-point stars flung out and twinkling, gold and white with a few in the mark's colour.
class _SparklePainter extends CustomPainter {
  const _SparklePainter(this.t, this.color);

  final double t;
  final Color color;

  static const _count = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final fills = [AppTheme.yellow, Colors.white, color];
    for (var i = 0; i < _count; i++) {
      final angle = i * 2 * math.pi / _count + 0.2;
      // Stars are staggered, so the burst keeps arriving instead of going off at once.
      final local = ((t - (i % 4) * 0.06) / 0.7).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final reach = s * (i.isEven ? 0.68 : 0.5) * Curves.easeOutCubic.transform(local);
      final at = c + Offset(math.cos(angle), math.sin(angle)) * reach;
      final grow = math.sin(math.pi * local);
      _star(
        canvas,
        at,
        s * (i.isEven ? 0.15 : 0.1) * grow,
        local * math.pi / 2,
        Paint()..color = fills[i % fills.length],
      );
    }
  }

  void _star(Canvas canvas, Offset at, double radius, double turn, Paint paint) {
    final path = Path();
    for (var k = 0; k < 8; k++) {
      final r = k.isEven ? radius : radius * 0.28;
      final a = turn + k * math.pi / 4;
      final p = at + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), paint);
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t || old.color != color;
}
