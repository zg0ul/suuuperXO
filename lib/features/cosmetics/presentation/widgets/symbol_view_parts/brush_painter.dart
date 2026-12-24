part of '../symbol_view.dart';

/// Painterly marks: each X stroke and the O ring is one brush pass, heavy where the brush lands and thinning to a flick,
/// with a few dry-bristle streaks cut into it. Every colour is a blend of the mark and the board, so the style keeps
/// the readability contract of the theme (the symbol test checks the pixels).
void _paintBrush(
  Canvas canvas,
  Size size, {
  required bool isX,
  required Color color,
  required Color outline,
  required double strokeWidth,
}) {
  final side = size.width;
  final bristle = Color.lerp(color, outline, 0.42)!;
  final base = strokeWidth * 1.1;

  // Pressure 0..1 along a pass: lands quickly, holds, then thins into the flick.
  double pressure(double t) {
    final land = Curves.easeOut.transform((t / 0.07).clamp(0, 1));
    final lift = 1 - 0.88 * Curves.easeIn.transform(((t - 0.5) / 0.5).clamp(0, 1));
    return (0.78 + 0.22 * land) * lift;
  }

  void pass(List<Offset> centre, double weight, int seed) {
    final n = centre.length;
    final left = <Offset>[];
    final right = <Offset>[];
    final widths = <double>[];
    for (var i = 0; i < n; i++) {
      final t = i / (n - 1);
      final prev = centre[math.max(i - 1, 0)];
      final next = centre[math.min(i + 1, n - 1)];
      final tangent = (next - prev) / (next - prev).distance;
      final normal = Offset(-tangent.dy, tangent.dx);
      // A slow wobble roughens the edge so it reads as bristles, never as a vector curve.
      final w = base * weight * pressure(t) * (1 + 0.07 * math.sin(t * 23 + seed));
      widths.add(w);
      left.add(centre[i] + normal * (w / 2));
      right.add(centre[i] - normal * (w / 2));
    }
    final body = Path()..moveTo(left.first.dx, left.first.dy);
    for (final p in left.skip(1)) {
      body.lineTo(p.dx, p.dy);
    }
    for (final p in right.reversed) {
      body.lineTo(p.dx, p.dy);
    }
    body.close();
    canvas.drawPath(body, Paint()..color = color);
    // A round blob where the brush first touches down.
    canvas.drawCircle(centre.first, widths[2] * 0.52, Paint()..color = color);

    final streak = Paint()
      ..color = bristle
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(side * 0.011, 1);
    for (final (lane, from, to) in const [(-0.3, 0.3, 0.8), (0.28, 0.45, 0.95)]) {
      final path = Path();
      for (var i = (from * (n - 1)).round(); i <= (to * (n - 1)).round(); i++) {
        final prev = centre[math.max(i - 1, 0)];
        final next = centre[math.min(i + 1, n - 1)];
        final tangent = (next - prev) / (next - prev).distance;
        final at = centre[i] + Offset(-tangent.dy, tangent.dx) * (widths[i] * lane);
        i == (from * (n - 1)).round() ? path.moveTo(at.dx, at.dy) : path.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(path, streak);
    }
  }

  List<Offset> curve(Offset a, Offset c, Offset b, {int n = 28}) => [
    for (var i = 0; i < n; i++)
      () {
        final t = i / (n - 1);
        return a * ((1 - t) * (1 - t)) + c * (2 * (1 - t) * t) + b * (t * t);
      }(),
  ];

  Offset at(double x, double y) => Offset(x * side, y * side);
  if (isX) {
    pass(curve(at(0.17, 0.19), at(0.47, 0.44), at(0.84, 0.84)), 0.92, 1);
    pass(curve(at(0.83, 0.17), at(0.55, 0.5), at(0.2, 0.83)), 0.78, 5);
  } else {
    // A slightly outward spiral that overlaps its own start, like a quick enso.
    final centre = size.center(Offset.zero);
    pass(
      [
        for (var i = 0; i < 48; i++)
          () {
            final t = i / 47;
            final angle = -math.pi * 0.55 + t * math.pi * 2.12;
            final radius = side * (0.3 + 0.05 * t);
            return centre + Offset(math.cos(angle), math.sin(angle)) * radius;
          }(),
      ],
      0.95,
      3,
    );
  }
}
