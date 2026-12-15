part of '../victory_celebration.dart';

/// One burst: where it opens (fractions of the area), how far it spreads (fraction of the width), when in the loop
/// (seconds) and its colours.
typedef _Burst = ({double x, double y, double reach, double start, List<Color> colors});

class _FireworksPainter extends CustomPainter {
  _FireworksPainter(this.clock) : super(repaint: clock);

  final AnimationController clock;

  static const loop = Duration(milliseconds: 4200);

  /// Loop position (0..1) of the frozen frame: most bursts are open at once.
  static const stillFrame = 0.42;

  static const _life = 1.5;
  static const _rays = 20;
  static const _rise = 0.45;

  // Kept to the sides and the middle band: the headline and its subline sit across the top of a result screen.
  static const _bursts = <_Burst>[
    (x: 0.2, y: 0.4, reach: 0.2, start: 0.5, colors: [AppTheme.yellow, Colors.white]),
    (x: 0.82, y: 0.3, reach: 0.17, start: 0.95, colors: [AppTheme.pink, Colors.white]),
    (x: 0.52, y: 0.46, reach: 0.22, start: 1.3, colors: [AppTheme.teal, AppTheme.yellow]),
    (x: 0.1, y: 0.18, reach: 0.11, start: 1.9, colors: [AppTheme.periwinkle, Colors.white]),
    (x: 0.88, y: 0.52, reach: 0.17, start: 2.35, colors: [AppTheme.yellow, AppTheme.pink]),
    (x: 0.5, y: 0.34, reach: 0.15, start: 2.8, colors: [Colors.white, AppTheme.periwinkle]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final now = clock.value * loop.inMilliseconds / 1000;
    for (final burst in _bursts) {
      final age = now - burst.start;
      if (age < -_rise || age > _life) continue;
      final at = Offset(burst.x * size.width, burst.y * size.height);
      age < 0 ? _rocket(canvas, size, at, 1 + age / _rise) : _burst(canvas, size, burst, at, age / _life);
    }
  }

  /// The rocket climbing to where the burst opens: a short bright streak, [t] 0..1 of the climb.
  void _rocket(Canvas canvas, Size size, Offset target, double t) {
    final eased = Curves.easeOut.transform(t);
    final head = Offset(target.dx, target.dy + size.height * 0.32 * (1 - eased));
    final tail = head + Offset(0, size.height * 0.07 * eased);
    canvas.drawLine(
      tail,
      head,
      Paint()
        ..color = AppTheme.yellow.withValues(alpha: 0.9)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  void _burst(Canvas canvas, Size size, _Burst burst, Offset centre, double u) {
    final reach = burst.reach * size.width;
    final out = Curves.easeOutCubic.transform(u);
    final fade = 1 - Curves.easeIn.transform(((u - 0.35) / 0.65).clamp(0, 1));
    // A quick white flash at the moment it opens.
    if (u < 0.14) {
      canvas.drawCircle(centre, reach * 0.22 * (1 - u / 0.14), Paint()..color = Colors.white.withValues(alpha: 0.9));
    }
    for (var i = 0; i < _rays; i++) {
      final angle = i * 2 * math.pi / _rays + burst.start;
      final direction = Offset(math.cos(angle), math.sin(angle));
      // Alternate long and short rays, and let everything sag a little as it burns out.
      final length = reach * (i.isEven ? 1.0 : 0.72);
      final head = centre + direction * (length * out) + Offset(0, reach * 0.4 * u * u);
      final tail = head - direction * (length * 0.3 * (1 - 0.7 * u));
      final colour = burst.colors[i % burst.colors.length].withValues(alpha: fade);
      canvas
        ..drawLine(
          tail,
          head,
          Paint()
            ..color = colour
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(head, 2.6, Paint()..color = colour);
    }
    // A smaller second shell opens a moment later, in the other colour.
    final inner = Curves.easeOutCubic.transform(((u - 0.12) / 0.88).clamp(0, 1));
    final spark = burst.colors.last.withValues(alpha: fade);
    for (var i = 0; i < 12; i++) {
      final angle = (i + 0.5) * 2 * math.pi / 12 + burst.start;
      final at =
          centre + Offset(math.cos(angle), math.sin(angle)) * (reach * 0.52 * inner) + Offset(0, reach * 0.3 * u * u);
      canvas.drawCircle(at, 2.2 * (1 - 0.5 * u), Paint()..color = spark);
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter old) => old.clock != clock;
}
