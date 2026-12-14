import 'dart:math' as math;

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';

/// A small looping mini board that shows what a variant plays like, for a mode card. Classic: marks go down and a
/// board is captured. Reset Rush: the same, then the capture's shockwave wipes the open boards while a captured
/// board stays.
///
/// Fills its constraints as a square. Decorative: excluded from semantics, since the card it sits on names the
/// variant. One controller painted directly (no rebuilds per frame); it pauses with [TickerMode] and shows a still,
/// representative frame when animations are turned off.
class VariantPreview extends ConsumerStatefulWidget {
  const VariantPreview({super.key, required this.variant});

  final GameVariant variant;

  /// How long one loop takes.
  static const period = Duration(milliseconds: 4600);

  @override
  ConsumerState<VariantPreview> createState() => _VariantPreviewState();
}

class _VariantPreviewState extends ConsumerState<VariantPreview> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this, duration: VariantPreview.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(equippedBoardThemeProvider);
    final marks = ref.watch(markColorsProvider);
    final still = MediaQuery.disableAnimationsOf(context);
    final rush = widget.variant == GameVariant.resetRush;
    return ExcludeSemantics(
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _PreviewPainter(
                loop: still ? AlwaysStoppedAnimation(rush ? _Script.stillRush : _Script.stillClassic) : _loop,
                rush: rush,
                x: marks.x,
                o: marks.o,
                surface: theme.preview,
                ink: theme.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The scripted game both previews play, as fractions of one loop.
abstract final class _Script {
  /// Moves as (board, cell, X?). The last one captures the centre board with the 2-4-6 diagonal.
  static const moves = [
    (4, 4, true),
    (4, 0, false),
    (0, 2, true),
    (2, 4, false),
    (4, 2, true),
    (2, 1, false),
    (1, 3, true),
    (3, 6, false),
    (6, 4, true),
    (4, 7, false),
    (7, 0, true),
    (0, 4, false),
    (4, 6, true),
  ];

  static const captured = 4;
  static const line = (2, 6);

  /// Reset Rush starts with a board O already holds, to show that captured boards survive a wipe.
  static const held = 8;

  static const firstMove = 0.03;
  static const moveGap = 0.033;
  static const pop = 0.03;
  static const lineStart = 0.47;
  static const lineLength = 0.05;
  static const capture = 0.52;
  static const captureLength = 0.07;
  static const waveStart = 0.57;
  static const waveLength = 0.22;
  static const dissolve = 0.05;
  static const fadeOut = 0.9;

  /// Frames shown when animations are off: the capture with its line, and the wipe half done.
  static const stillClassic = 0.8;
  static const stillRush = 0.645;

  static double phase(double t, double start, double length) => ((t - start) / length).clamp(0.0, 1.0);

  static double easeOutBack(double t) {
    const c1 = 1.70158;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
  }
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter({
    required this.loop,
    required this.rush,
    required this.x,
    required this.o,
    required this.surface,
    required this.ink,
  }) : super(repaint: loop);

  final Animation<double> loop;
  final bool rush;
  final Color x;
  final Color o;
  final Color surface;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final t = loop.value;
    final side = math.min(size.width, size.height);
    final gap = side * 0.035;
    final tile = (side - 4 * gap) / 3;
    final cell = tile / 3;
    Rect tileRect(int board) =>
        Rect.fromLTWH(gap + (board % 3) * (tile + gap), gap + (board ~/ 3) * (tile + gap), tile, tile);
    Offset cellCentre(int board, int index) =>
        tileRect(board).topLeft + Offset((index % 3 + 0.5) * cell, (index ~/ 3 + 0.5) * cell);

    // Everything played in the loop fades out at its end, so it starts again from an empty board.
    final shown = 1 - _Script.phase(t, _Script.fadeOut, 1 - _Script.fadeOut);
    final radius = Radius.circular(tile * 0.08);

    final outline = RRect.fromRectAndRadius(Offset.zero & Size.square(side), Radius.circular(tile * 0.12));
    canvas
      // The wave stays on the board.
      ..clipRRect(outline)
      ..drawRRect(outline, Paint()..color = Color.alphaBlend(ink.withValues(alpha: 0.10), surface));
    final grid = Paint()
      ..color = ink.withValues(alpha: 0.14)
      ..strokeWidth = math.max(1, side * 0.004);
    for (var b = 0; b < 9; b++) {
      final r = tileRect(b);
      canvas.drawRRect(RRect.fromRectAndRadius(r, radius), Paint()..color = surface);
      for (var i = 1; i < 3; i++) {
        canvas
          ..drawLine(Offset(r.left + cell * i, r.top), Offset(r.left + cell * i, r.bottom), grid)
          ..drawLine(Offset(r.left, r.top + cell * i), Offset(r.right, r.top + cell * i), grid);
      }
    }

    // The wipe: a ring from the captured board, and marks elsewhere dissolving as it passes.
    final origin = tileRect(_Script.captured).center;
    final wave = rush ? _Script.phase(t, _Script.waveStart, _Script.waveLength) : 0.0;
    final reach = side * 0.95;
    final front = tile * 0.45 + reach * (1 - math.pow(1 - wave, 2));
    double wiped(Offset at) {
      if (!rush || wave <= 0) return 0;
      final distance = (at - origin).distance;
      final hitAt =
          _Script.waveStart +
          _Script.waveLength * (1 - math.pow(1 - ((distance - tile * 0.45) / reach).clamp(0.0, 1.0), 1 / 2));
      return _Script.phase(t, hitAt, _Script.dissolve);
    }

    if (rush) _drawCaptured(canvas, tileRect(_Script.held), false, 1, radius);

    for (var i = 0; i < _Script.moves.length; i++) {
      final (board, index, isX) = _Script.moves[i];
      final appear = _Script.phase(t, _Script.firstMove + i * _Script.moveGap, _Script.pop);
      if (appear <= 0) continue;
      final centre = cellCentre(board, index);
      final gone = board == _Script.captured ? 0.0 : wiped(centre);
      final scale = _Script.easeOutBack(appear) * (1 - 0.7 * gone);
      final alpha = shown * (1 - gone);
      if (alpha <= 0) continue;
      _drawMark(canvas, centre, cell * 0.55 * scale, cell * 0.13, (isX ? x : o).withValues(alpha: alpha), isX);
    }

    // The capture: the line through the small board, then the big mark lands on top.
    final line = _Script.phase(t, _Script.lineStart, _Script.lineLength);
    if (line > 0 && shown > 0) {
      final from = cellCentre(_Script.captured, _Script.line.$1);
      final to = cellCentre(_Script.captured, _Script.line.$2);
      canvas.drawLine(
        from,
        Offset.lerp(from, to, line)!,
        Paint()
          ..color = x.withValues(alpha: shown)
          ..strokeWidth = tile * 0.07
          ..strokeCap = StrokeCap.round,
      );
    }
    final landed = _Script.phase(t, _Script.capture, _Script.captureLength);
    if (landed > 0 && shown > 0) {
      canvas
        ..save()
        ..translate(origin.dx, origin.dy)
        ..scale(0.5 + 0.5 * _Script.easeOutBack(landed))
        ..translate(-origin.dx, -origin.dy);
      _drawCaptured(canvas, tileRect(_Script.captured), true, shown * math.min(1, landed * 2), radius);
      canvas.restore();
    }

    if (wave > 0 && wave < 1) {
      final fade = 1 - wave;
      canvas
        ..drawCircle(
          origin,
          front,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = tile * (0.18 * fade + 0.03) + 2
            ..color = ink.withValues(alpha: 0.25 * fade),
        )
        ..drawCircle(
          origin,
          front,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = tile * (0.18 * fade + 0.03)
            ..color = x.withValues(alpha: 0.85 * fade),
        );
    }
  }

  void _drawCaptured(Canvas canvas, Rect rect, bool isX, double alpha, Radius radius) {
    final colour = isX ? x : o;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = wonTileFill(surface, colour).withValues(alpha: alpha),
    );
    _drawMark(canvas, rect.center, rect.width * 0.55, rect.width * 0.11, colour.withValues(alpha: alpha), isX);
  }

  void _drawMark(Canvas canvas, Offset centre, double size, double stroke, Color colour, bool isX) {
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final half = size / 2;
    if (isX) {
      final arm = half * 0.85;
      canvas
        ..drawLine(centre + Offset(-arm, -arm), centre + Offset(arm, arm), paint)
        ..drawLine(centre + Offset(arm, -arm), centre + Offset(-arm, arm), paint);
    } else {
      canvas.drawCircle(centre, half * 0.85, paint);
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.loop != loop || old.rush != rush || old.x != x || old.o != o || old.surface != surface || old.ink != ink;
}
