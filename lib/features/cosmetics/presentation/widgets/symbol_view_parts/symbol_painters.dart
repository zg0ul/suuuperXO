part of '../symbol_view.dart';

class _SymbolPainter extends CustomPainter {
  final bool isX;
  final String style;
  final Color color;

  /// Sticker outline of the chunky style: the board colour, so a symbol uses only the theme's colours.
  final Color outline;
  final double strokeWidth;

  const _SymbolPainter({
    required this.isX,
    required this.style,
    required this.color,
    required this.outline,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case CosmeticIds.symbolChunky:
        _chunky(canvas, size);
      case CosmeticIds.symbolDoodle:
        _doodle(canvas, size);
      case CosmeticIds.symbolPixel:
        _pixel(canvas, size);
      case CosmeticIds.symbolBrush:
        _paintBrush(canvas, size, isX: isX, color: color, outline: outline, strokeWidth: strokeWidth);
      case CosmeticIds.symbolGilded:
        _paintGilded(
          canvas,
          size,
          _neonPath(size, inset: isX ? 0.2 : 0.19),
          color: color,
          outline: outline,
          strokeWidth: strokeWidth * 1.1,
        );
      default: // symbol.neon and unknown ids
        _stroke(canvas, _neonPath(size), color, strokeWidth);
    }
  }

  Path _neonPath(Size s, {double inset = 0.18}) {
    final p = s.width * inset;
    final path = Path();
    if (isX) {
      path
        ..moveTo(p, p)
        ..lineTo(s.width - p, s.height - p)
        ..moveTo(s.width - p, p)
        ..lineTo(p, s.height - p);
    } else {
      path.addOval(Rect.fromCircle(center: s.center(Offset.zero), radius: s.width * 0.34));
    }
    return path;
  }

  void _stroke(Canvas canvas, Path path, Color c, double w) => canvas.drawPath(
    path,
    Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke,
  );

  // Sticker: thick rounded stroke with a dark outline underneath.
  void _chunky(Canvas canvas, Size size) {
    final w = strokeWidth * 1.15;
    final path = _neonPath(size, inset: isX ? 0.22 : 0.18);
    _stroke(canvas, path, outline, w + size.width * 0.12);
    _stroke(canvas, path, color, w);
  }

  // Blocky pixel art: squares on a 5x5 grid.
  void _pixel(Canvas canvas, Size size) {
    const x = ['#...#', '.#.#.', '..#..', '.#.#.', '#...#'];
    const o = ['.###.', '#...#', '#...#', '#...#', '.###.'];
    // 80% of the box, like the stroked styles (their mark plus stroke spans ~80-100%).
    final cell = size.width * 0.8 / 5;
    final origin = size.width * 0.1;
    final paint = Paint()..color = color;
    final rows = isX ? x : o;
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 5; c++) {
        if (rows[r][c] == '#') {
          canvas.drawRect(Rect.fromLTWH(origin + c * cell, origin + r * cell, cell, cell), paint);
        }
      }
    }
  }

  // Hand-drawn: deterministic wobble so repaints never jitter.
  void _doodle(Canvas canvas, Size size) {
    final w = strokeWidth * 0.7;
    final path = Path();
    if (isX) {
      final p = size.width * 0.2;
      _wobbleLine(path, Offset(p, p), Offset(size.width - p * 0.9, size.height - p), 1, size.width);
      _wobbleLine(path, Offset(size.width - p, p * 1.1), Offset(p * 1.1, size.height - p * 0.9), -1, size.width);
    } else {
      final c = size.center(Offset.zero);
      final r = size.width * 0.33;
      const steps = 40;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final a = -math.pi / 2 + t * math.pi * 2.15;
        final rr = r * (1 + 0.07 * math.sin(t * math.pi * 6) + 0.06 * t);
        final pt = c + Offset(math.cos(a), math.sin(a)) * rr;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
    }
    _stroke(canvas, path, color, w);
  }

  void _wobbleLine(Path path, Offset a, Offset b, int sign, double scale) {
    final mid = Offset.lerp(a, b, 0.5)! + Offset(sign * scale * 0.05, scale * 0.04);
    path
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.isX != isX ||
      old.style != style ||
      old.color != color ||
      old.outline != outline ||
      old.strokeWidth != strokeWidth;
}
