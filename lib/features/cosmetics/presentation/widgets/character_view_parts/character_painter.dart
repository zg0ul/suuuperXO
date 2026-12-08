part of '../character_view.dart';

const _ink = Color(0xFF0D0F1A);
const _bubbleFill = Color(0xFFFFFFFF);

class _CharacterPainter extends CustomPainter {
  _CharacterPainter({
    required this.spec,
    required this.color,
    required this.state,
    required this.from,
    required this.changedAt,
    required this.animated,
    required this.clock,
  }) : super(repaint: clock);

  final _CharacterSpec spec;
  final Color color;
  final CharacterState state;
  final CharacterState from;
  final Duration changedAt;
  final bool animated;
  final ValueListenable<Duration> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final t = animated ? clock.value.inMicroseconds / Duration.microsecondsPerSecond : 0.0;
    final sinceChange = animated ? (clock.value - changedAt).inMicroseconds / Duration.microsecondsPerSecond : 1.0;
    final blend = animated ? Curves.easeInOut.transform((sinceChange / 0.18).clamp(0, 1)) : 1.0;

    final face = _Face.lerp(_faceFor(from), _faceFor(state), blend);
    final motion = _Motion.lerp(
      _motionFor(from, t, sinceChange, animated: animated),
      _motionFor(state, t, sinceChange, animated: animated),
      blend,
    );

    final b = s * 0.72;
    final outline = s * 0.04;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: b, height: b),
      Radius.circular(b * spec.cornerRadius),
    );

    canvas
      ..save()
      ..translate(s * (0.5 + motion.dx), s * (0.54 + motion.dy))
      ..rotate(spec.tilt + motion.rot)
      ..scale(motion.sx, motion.sy)
      // Solid offset shadow (no blur), sized to include the outline.
      ..drawRRect(rrect.inflate(outline / 2).shift(Offset(0, s * 0.06)), Paint()..color = _ink)
      ..drawRRect(rrect, Paint()..color = color)
      ..drawRRect(
        rrect,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = outline,
      );
    _paintFace(canvas, face, b, s, animated ? _blinkAmount(t) : 0);
    _paintGlyph(canvas, b, s);
    canvas.restore();

    if (face.bubble > 0.01) _paintBubble(canvas, s, t, face.bubble);
  }

  Paint _line(double s, double alpha) => Paint()
    ..color = _ink.withValues(alpha: alpha)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = s * 0.045;

  void _paintFace(Canvas canvas, _Face f, double b, double s, double blink) {
    final oval = Paint()..color = _ink.withValues(alpha: 1 - f.arc);
    for (final side in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(side * 0.2 * b + f.lookX * b, -0.14 * b + f.lookY * b)
        ..rotate(f.eyeTilt * side);
      if (f.arc < 1) {
        final h = f.eyeH * b * (1 - blink * f.blink * 0.9);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: f.eyeW * b, height: h), oval);
      }
      if (f.arc > 0) {
        final w = f.eyeW * b;
        final lift = 0.07 * b;
        canvas.drawPath(
          Path()
            ..moveTo(-w / 2, lift / 2)
            ..quadraticBezierTo(0, -lift * 1.5, w / 2, lift / 2),
          _line(s, f.arc),
        );
      }
      canvas.restore();
    }

    final mw = f.mouthWidth * b * spec.mouthScale;
    final my = 0.06 * b;
    if (f.open < 1) {
      canvas.drawPath(
        Path()
          ..moveTo(-mw / 2, my)
          ..quadraticBezierTo(0, my + f.curve * mw * 0.6, mw / 2, my),
        _line(s, 1 - f.open),
      );
    }
    if (f.open > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, my + mw * 0.3), width: mw * 0.8, height: mw),
        Paint()..color = _ink.withValues(alpha: f.open),
      );
    }
  }

  void _paintGlyph(Canvas canvas, double b, double s) {
    final paint = _line(s, 1)..strokeWidth = s * 0.04;
    final center = Offset(0, 0.34 * b);
    final r = 0.06 * b;
    switch (spec.glyph) {
      case _Glyph.x:
        canvas
          ..drawLine(center + Offset(-r, -r), center + Offset(r, r), paint)
          ..drawLine(center + Offset(r, -r), center + Offset(-r, r), paint);
      case _Glyph.o:
        canvas.drawCircle(center, r, paint);
    }
  }

  /// Thought bubble in canvas space (not tilted with the body).
  void _paintBubble(Canvas canvas, double s, double t, double alpha) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(s * 0.78, s * 0.11), width: s * 0.26, height: s * 0.14),
      Radius.circular(s * 0.07),
    );
    canvas
      ..drawRRect(rect, Paint()..color = _bubbleFill.withValues(alpha: alpha))
      ..drawRRect(rect, _line(s, alpha)..strokeWidth = s * 0.02);
    for (var i = 0; i < 3; i++) {
      final pulse = animated ? 0.75 + 0.25 * math.sin(_tau * (t / 1.2 - i / 3)) : 1.0;
      canvas.drawCircle(
        Offset(s * (0.71 + 0.07 * i), s * 0.11),
        s * 0.02 * pulse,
        Paint()..color = _ink.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_CharacterPainter old) =>
      old.spec != spec ||
      old.color != color ||
      old.state != state ||
      old.from != from ||
      old.changedAt != changedAt ||
      old.animated != animated;
}
