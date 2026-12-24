part of '../character_view.dart';

enum _Glyph { x, o }

/// Body outline for a body box of side [b], centred on the origin.
typedef _BodyPath = Path Function(double b);

/// Extra drawing on top of the face, in the same body space (centred on the origin, tilting with the body): a hat, a
/// crown. [b] is the body box side and [s] the whole canvas side.
typedef _Decoration = void Function(Canvas canvas, double b, double s);

/// Per-character data. Adding a mascot = one entry in [_specs]: its own silhouette, where the shared face and
/// the side badge sit on it, and a glyph. Face rendering and the six states are shared.
class _CharacterSpec {
  const _CharacterSpec({
    required this.name,
    required this.body,
    required this.badgeAnchor,
    this.glyph,
    required this.tilt,
    required this.mouthScale,
    this.faceAnchor = Offset.zero,
    this.faceScale = 1,
    this.decoration,
  });

  final String Function(AppLocalizations l10n) name;
  final _BodyPath body;

  /// Face centre and size relative to the body box (fractions of its side).
  final Offset faceAnchor;
  final double faceScale;

  final _Decoration? decoration;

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

/// Closed polygon through [corners] (fractions of the side), each with its own rounding radius (also a fraction).
_BodyPath _roundedPolygon(List<(Offset, double)> corners) => (b) {
  final n = corners.length;
  final path = Path();
  for (var i = 0; i < n; i++) {
    final prev = corners[(i + n - 1) % n].$1 * b;
    final (point, radius) = corners[i];
    final cur = point * b;
    final next = corners[(i + 1) % n].$1 * b;
    final r = math.min(radius * b, math.min((prev - cur).distance, (next - cur).distance) / 2);
    final from = cur + (prev - cur) / (prev - cur).distance * r;
    final to = cur + (next - cur) / (next - cur).distance * r;
    i == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
    path.quadraticBezierTo(cur.dx, cur.dy, to.dx, to.dy);
  }
  return path..close();
};

/// A zig-zag edge all the way round: ten sharp teeth, a seal with a face.
final _zigOutline = _roundedPolygon([
  for (var i = 0; i < 20; i++)
    (
      Offset(math.cos(_tau * i / 20 - math.pi / 2), math.sin(_tau * i / 20 - math.pi / 2)) * (i.isEven ? 0.54 : 0.42),
      0.025,
    ),
]);

/// A cloud: four round lobes on a rounded base, merged into one outline.
_BodyPath _cloudBody() => (b) {
  Path lobe(double x, double y, double r) => Path()..addOval(Rect.fromCircle(center: Offset(x, y) * b, radius: r * b));
  var path = Path()
    ..addRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(-0.47 * b, -0.02 * b, 0.47 * b, 0.4 * b), Radius.circular(0.2 * b)),
    );
  for (final l in [lobe(-0.22, 0.0, 0.26), lobe(0.2, -0.02, 0.28), lobe(-0.02, -0.2, 0.27), lobe(-0.34, 0.2, 0.17)]) {
    path = Path.combine(PathOperation.union, path, l);
  }
  return path;
};

/// A body that reads as a shield: square shoulders and a rounded point.
final _crownOutline = _roundedPolygon(const [
  (Offset(-0.5, -0.45), 0.16),
  (Offset(0.5, -0.45), 0.16),
  (Offset(0.5, 0.12), 0.16),
  (Offset(0, 0.52), 0.16),
  (Offset(-0.5, 0.12), 0.16),
]);

/// Small gold crown sitting on the top edge of the shield, with a jewel in its band.
void _paintCrown(Canvas canvas, double b, double s) {
  const gold = Color(0xFFFFE27A);
  const shade = Color(0xFFF2B21E);
  const gem = Color(0xFFFF6B9D);
  Offset p(double x, double y) => Offset(x * b, y * b);
  final crown = Path()
    ..moveTo(p(-0.3, -0.42).dx, p(-0.3, -0.42).dy)
    ..lineTo(p(-0.35, -0.68).dx, p(-0.35, -0.68).dy)
    ..lineTo(p(-0.16, -0.55).dx, p(-0.16, -0.55).dy)
    ..lineTo(p(0, -0.7).dx, p(0, -0.7).dy)
    ..lineTo(p(0.16, -0.55).dx, p(0.16, -0.55).dy)
    ..lineTo(p(0.35, -0.68).dx, p(0.35, -0.68).dy)
    ..lineTo(p(0.3, -0.42).dx, p(0.3, -0.42).dy)
    ..close();
  final outline = Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.04
    ..strokeJoin = StrokeJoin.round;
  canvas
    ..drawPath(crown, Paint()..color = gold)
    // The band, a darker strip along the bottom, so the crown reads as a solid object.
    ..drawRect(Rect.fromLTRB(p(-0.31, -0.5).dx, p(0, -0.53).dy, p(0.31, 0).dx, p(0, -0.42).dy), Paint()..color = shade)
    ..drawPath(crown, outline);
  for (final tip in [p(-0.35, -0.69), p(0, -0.72), p(0.35, -0.69)]) {
    canvas
      ..drawCircle(tip, s * 0.032, Paint()..color = gold)
      ..drawCircle(tip, s * 0.032, outline..strokeWidth = s * 0.025);
  }
  canvas
    ..drawCircle(p(0, -0.475), s * 0.032, Paint()..color = gem)
    ..drawCircle(p(0, -0.475), s * 0.032, outline);
}

const _fallbackId = CosmeticIds.characterExo;

final _specs = <String, _CharacterSpec>{
  _fallbackId: _CharacterSpec(
    name: (l10n) => l10n.characterExo,
    body: _roundedBody(0.28),
    badgeAnchor: _cornerBadge(0.28),
    glyph: _Glyph.x,
    tilt: -8 * math.pi / 180,
    mouthScale: 1,
  ),
  CosmeticIds.characterOla: _CharacterSpec(
    name: (l10n) => l10n.characterOla,
    body: _roundedBody(0.5),
    badgeAnchor: _cornerBadge(0.5),
    glyph: _Glyph.o,
    tilt: 6 * math.pi / 180,
    mouthScale: 0.8,
  ),
  // Soft cloud-like blob with a taller lump at the top right.
  CosmeticIds.characterBloo: _CharacterSpec(
    name: (l10n) => l10n.characterBloo,
    body: _blobBody(_blooOutline),
    faceAnchor: const Offset(-0.02, 0.02),
    faceScale: 0.95,
    badgeAnchor: const Offset(0.32, 0.3),
    tilt: 3 * math.pi / 180,
    mouthScale: 0.9,
  ),
  // A seal with a zig-zag edge, turned a little so it looks pleased with itself.
  CosmeticIds.characterZig: _CharacterSpec(
    name: (l10n) => l10n.cosmeticZig,
    body: _zigOutline,
    faceScale: 0.95,
    badgeAnchor: const Offset(0.35, 0.33),
    tilt: 9 * math.pi / 180,
    mouthScale: 1,
  ),
  // Scalloped cloud, nothing like Bloo's smooth blob.
  CosmeticIds.characterPuff: _CharacterSpec(
    name: (l10n) => l10n.cosmeticPuff,
    body: _cloudBody(),
    faceAnchor: const Offset(0, 0.07),
    faceScale: 0.9,
    badgeAnchor: const Offset(0.36, 0.3),
    tilt: 2 * math.pi / 180,
    mouthScale: 0.85,
  ),
  CosmeticIds.characterCrown: _CharacterSpec(
    name: (l10n) => l10n.cosmeticCrown,
    body: _crownOutline,
    faceAnchor: const Offset(0, 0.02),
    faceScale: 0.9,
    badgeAnchor: const Offset(0.34, 0.26),
    tilt: -4 * math.pi / 180,
    mouthScale: 0.9,
    decoration: _paintCrown,
  ),
};

_CharacterSpec _specFor(String id) => _specs[id] ?? _specs[_fallbackId]!;
