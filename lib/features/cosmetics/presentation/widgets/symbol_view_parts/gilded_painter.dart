part of '../symbol_view.dart';

/// Gold-leaf foil: a dark bevelled rim, a leaf body, and a diagonal sheen where the light hits. "Gold" is the player's
/// own colour, never a fixed yellow: colour says whose mark it is. The rim and body are blends of the mark and the
/// board, and the sheen is the lighter of the two ends, so a dark board gets a bright sheen on a deeper leaf and a
/// light board the other way round.
void _paintGilded(
  Canvas canvas,
  Size size,
  Path path, {
  required Color color,
  required Color outline,
  required double strokeWidth,
}) {
  final side = size.width;
  final lighter = outline.computeLuminance() > color.computeLuminance();
  Color tone(double towardBoard) => Color.lerp(color, outline, towardBoard)!;
  final rim = lighter ? tone(0) : tone(0.62);
  final leaf = lighter ? tone(0.3) : tone(0.34);
  final sheen = lighter ? tone(0.62) : tone(0);

  Paint line(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;

  final bounds = Offset.zero & size;
  canvas
    ..saveLayer(bounds.inflate(side * 0.1), Paint())
    // Rim: the same mark a little fatter, in the deepest tone.
    ..drawPath(path, line(rim, strokeWidth * 1.14))
    ..drawPath(path, line(leaf, strokeWidth * 0.86));

  // Everything below only lands on pixels already painted (srcATop), so the sheen can never leave the mark.
  final onlyOnMark = Paint()..blendMode = BlendMode.srcATop;
  // Stripes of light across the mark, perpendicular to the light coming from the top left: the line x + y = [from..to].
  Path stripe(double from, double to) => Path()
    ..moveTo((from + 0.2) * side, -0.2 * side)
    ..lineTo((to + 0.2) * side, -0.2 * side)
    ..lineTo(-0.2 * side, (to + 0.2) * side)
    ..lineTo(-0.2 * side, (from + 0.2) * side)
    ..close();
  final band = stripe(0.6, 0.82);
  final thin = stripe(0.92, 1.0);
  canvas
    ..drawPath(band, onlyOnMark..color = sheen)
    ..drawPath(thin, onlyOnMark..color = sheen)
    // A thin inner line along the lit edge keeps the bevel readable at small sizes.
    ..drawPath(
      path.shift(Offset(-side * 0.012, -side * 0.012)),
      line(sheen, strokeWidth * 0.2)..blendMode = BlendMode.srcATop,
    )
    ..restore();
}
