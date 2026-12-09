part of '../character_view.dart';

enum _Glyph { x, o }

/// Body outline for a body box of side [b], centred on the origin.
typedef _BodyPath = Path Function(double b);

/// Per-character data. Adding a mascot = one entry in [_specs]: its own silhouette, where the shared face and
/// the side badge sit on it, and a glyph. Face rendering and the six states are shared.
class _CharacterSpec {
  const _CharacterSpec({
    required this.name,
    required this.color,
    required this.body,
    required this.badgeAnchor,
    this.glyph,
    required this.tilt,
    required this.mouthScale,
    this.faceAnchor = Offset.zero,
    this.faceScale = 1,
  });

  final String Function(AppLocalizations l10n) name;
  final Color color;
  final _BodyPath body;

  /// Face centre and size relative to the body box (fractions of its side).
  final Offset faceAnchor;
  final double faceScale;

  /// Badge centre as fractions of the body box side.
  final Offset badgeAnchor;

  /// Brand glyph shown when no side is given; null = no badge.
  final _Glyph? glyph;

  /// Idle tilt in radians.
  final double tilt;
  final double mouthScale;
}

/// Rounded square; [radius] is a fraction of the side, 0.5 is a circle.
_BodyPath _roundedBody(double radius) =>
    (b) => Path()
      ..addRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b, height: b), Radius.circular(b * radius)),
      );

/// Badge tucked into the lower-right corner of a [_roundedBody].
Offset _cornerBadge(double radius) {
  final c = 0.5 - radius + radius / math.sqrt2 - 0.04 / 0.72;
  return Offset(c, c);
}

/// Smooth closed curve through [points] (fractions of the side), as cubic segments (Catmull-Rom).
_BodyPath _blobBody(List<Offset> points) => (b) {
  final n = points.length;
  Offset p(int i) => points[i % n] * b;
  final path = Path()..moveTo(p(0).dx, p(0).dy);
  for (var i = 0; i < n; i++) {
    final c1 = p(i) + (p(i + 1) - p(i - 1)) / 6;
    final c2 = p(i + 1) - (p(i + 2) - p(i)) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p(i + 1).dx, p(i + 1).dy);
  }
  return path..close();
};

/// Irregular rounded blob: a gentle wobble plus a taller lump toward the top right (-45 degrees, y down).
final _blooOutline = [
  for (var i = 0; i < 24; i++)
    () {
      final a = _tau * i / 24;
      final lump = 0.1 * math.exp(-math.pow(math.atan2(math.sin(a + math.pi / 4), math.cos(a + math.pi / 4)), 2) / 0.3);
      final r = 0.45 + 0.04 * math.sin(3 * a + 0.6) + 0.02 * math.sin(5 * a) + lump;
      return Offset(r * math.cos(a), r * math.sin(a));
    }(),
];

const _fallbackId = CosmeticIds.characterExo;

final _specs = <String, _CharacterSpec>{
  _fallbackId: _CharacterSpec(
    name: (l10n) => l10n.characterExo,
    color: const Color(0xFF00D4AA),
    body: _roundedBody(0.28),
    badgeAnchor: _cornerBadge(0.28),
    glyph: _Glyph.x,
    tilt: -8 * math.pi / 180,
    mouthScale: 1,
  ),
  CosmeticIds.characterOla: _CharacterSpec(
    name: (l10n) => l10n.characterOla,
    color: const Color(0xFFFF6B9D),
    body: _roundedBody(0.5),
    badgeAnchor: _cornerBadge(0.5),
    glyph: _Glyph.o,
    tilt: 6 * math.pi / 180,
    mouthScale: 0.8,
  ),
  // Soft cloud-like blob with a taller lump at the top right.
  CosmeticIds.characterBloo: _CharacterSpec(
    name: (l10n) => l10n.characterBloo,
    color: const Color(0xFF7C8CFF),
    body: _blobBody(_blooOutline),
    faceAnchor: const Offset(-0.02, 0.02),
    faceScale: 0.95,
    badgeAnchor: const Offset(0.32, 0.3),
    tilt: 3 * math.pi / 180,
    mouthScale: 0.9,
  ),
};

_CharacterSpec _specFor(String id) => _specs[id] ?? _specs[_fallbackId]!;
