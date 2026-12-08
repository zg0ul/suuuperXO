part of '../character_view.dart';

/// Face parameters, all as fractions of the body side so they can be lerped
/// for the cross-fade between states.
class _Face {
  const _Face({
    required this.eyeW,
    required this.eyeH,
    required this.mouthWidth,
    this.arc = 0,
    this.eyeTilt = 0,
    this.lookX = 0,
    this.lookY = 0,
    this.curve = 0,
    this.open = 0,
    this.bubble = 0,
    this.blink = 0,
    this.grin = 0,
    this.stars = 0,
  });

  final double eyeW;
  final double eyeH;

  /// 0 = filled oval eyes, 1 = "^" arc eyes.
  final double arc;

  /// Radians; outer end of each eye drops (defeat).
  final double eyeTilt;
  final double lookX;
  final double lookY;
  final double mouthWidth;

  /// -1 frown .. 1 smile.
  final double curve;

  /// 0 = line mouth, 1 = filled "o".
  final double open;
  final double bubble;

  /// 1 if this face blinks periodically.
  final double blink;

  /// 0 = normal mouth, 1 = open grin with a teeth band.
  final double grin;

  /// 0..1 size of the sticker stars around the body (victory).
  final double stars;

  static _Face lerp(_Face a, _Face b, double t) => _Face(
    eyeW: ui.lerpDouble(a.eyeW, b.eyeW, t)!,
    eyeH: ui.lerpDouble(a.eyeH, b.eyeH, t)!,
    arc: ui.lerpDouble(a.arc, b.arc, t)!,
    eyeTilt: ui.lerpDouble(a.eyeTilt, b.eyeTilt, t)!,
    lookX: ui.lerpDouble(a.lookX, b.lookX, t)!,
    lookY: ui.lerpDouble(a.lookY, b.lookY, t)!,
    mouthWidth: ui.lerpDouble(a.mouthWidth, b.mouthWidth, t)!,
    curve: ui.lerpDouble(a.curve, b.curve, t)!,
    open: ui.lerpDouble(a.open, b.open, t)!,
    bubble: ui.lerpDouble(a.bubble, b.bubble, t)!,
    blink: ui.lerpDouble(a.blink, b.blink, t)!,
    grin: ui.lerpDouble(a.grin, b.grin, t)!,
    stars: ui.lerpDouble(a.stars, b.stars, t)!,
  );
}

_Face _faceFor(CharacterState state) => switch (state) {
  CharacterState.idle => const _Face(eyeW: 0.11, eyeH: 0.17, mouthWidth: 0.24, curve: 0.6, blink: 1),
  CharacterState.thinking => const _Face(
    eyeW: 0.11,
    eyeH: 0.17,
    mouthWidth: 0.16,
    lookX: 0.05,
    lookY: -0.06,
    bubble: 1,
    blink: 1,
  ),
  CharacterState.surprised => const _Face(eyeW: 0.18, eyeH: 0.2, mouthWidth: 0.13, open: 1),
  CharacterState.happy => const _Face(eyeW: 0.17, eyeH: 0.17, mouthWidth: 0.34, arc: 1, curve: 1),
  CharacterState.victory => const _Face(eyeW: 0.17, eyeH: 0.17, mouthWidth: 0.4, arc: 1, grin: 1, stars: 1),
  CharacterState.defeat => const _Face(eyeW: 0.17, eyeH: 0.05, mouthWidth: 0.18, eyeTilt: 0.35, curve: -0.6),
};

/// Whole-body transform, translations as fractions of the widget size.
class _Motion {
  const _Motion({this.dx = 0, this.dy = 0, this.rot = 0, this.sx = 1, this.sy = 1});

  final double dx;
  final double dy;
  final double rot;
  final double sx;
  final double sy;

  static _Motion lerp(_Motion a, _Motion b, double t) => _Motion(
    dx: ui.lerpDouble(a.dx, b.dx, t)!,
    dy: ui.lerpDouble(a.dy, b.dy, t)!,
    rot: ui.lerpDouble(a.rot, b.rot, t)!,
    sx: ui.lerpDouble(a.sx, b.sx, t)!,
    sy: ui.lerpDouble(a.sy, b.sy, t)!,
  );
}

const _tau = 2 * math.pi;

/// [t] is looping time in seconds, [sinceChange] seconds since the state was
/// entered. With [animated] false (reduced motion) only the static pose remains.
_Motion _motionFor(CharacterState state, double t, double sinceChange, {required bool animated}) {
  double wave(double period) => animated ? math.sin(_tau * t / period) : 0;
  switch (state) {
    case CharacterState.idle:
      final s = 1.015 + 0.015 * wave(2.4);
      return _Motion(sx: s, sy: s);
    case CharacterState.thinking:
      return _Motion(dx: 0.015 * wave(2), rot: 0.05 * wave(2));
    case CharacterState.surprised:
      final hop = animated ? math.sin(math.pi * (sinceChange / 0.4).clamp(0, 1)) : 0.0;
      return _Motion(dy: -0.08 * hop);
    case CharacterState.happy:
      return _Motion(dy: -0.03 * wave(0.9).abs());
    case CharacterState.victory:
      final p = animated ? t % 1.0 : 0.0;
      final sy = animated ? 1 - 0.09 * math.cos(_tau * p) : 1.0;
      return _Motion(dy: -0.1 * math.sin(math.pi * p), rot: 0.12 * wave(2), sx: 1 / sy, sy: sy);
    case CharacterState.defeat:
      return _Motion(dy: 0.02, rot: 0.03 * wave(3.2), sx: 1.02, sy: 0.94);
  }
}

/// 0..1 eyelid closure: a ~150 ms blink every 3.6 s.
double _blinkAmount(double t) {
  const period = 3.6;
  const length = 0.15;
  final phase = t % period - (period - length);
  return phase < 0 ? 0 : math.sin(math.pi * phase / length);
}
