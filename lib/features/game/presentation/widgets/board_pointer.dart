import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';

/// Laid over a [MetaBoardWidget] of the same size: an arrow from the cell [from] to the board it sends the next
/// player to, and a pulsing ring round a suggested cell [hint]. Never takes taps.
class BoardPointer extends StatelessWidget {
  const BoardPointer({super.key, this.from, this.hint, required this.color, required this.halo});

  /// The move whose cell picks the next board. No arrow when null.
  final CoachMove? from;

  /// A cell to suggest. No ring when null.
  final CoachMove? hint;

  /// The arrow and ring colour.
  final Color color;

  /// Drawn under the arrow so it reads on any board.
  final Color halo;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.maxWidth.clamp(0.0, constraints.maxHeight);
          final move = from;
          final suggestion = hint;
          return Stack(
            children: [
              if (move != null)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(move),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, _) => CustomPaint(
                      painter: _ArrowPainter(
                        cell: boardCellRect(size, move.boardIdx, move.cellIdx),
                        board: boardTileRect(size, move.cellIdx),
                        progress: progress,
                        width: size * 0.016,
                        color: color,
                        halo: halo,
                      ),
                    ),
                  ),
                ),
              if (suggestion != null)
                Positioned.fromRect(
                  key: ValueKey(('hint', suggestion)),
                  rect: boardCellRect(size, suggestion.boardIdx, suggestion.cellIdx),
                  child:
                      DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: color, width: size * 0.012),
                            ),
                          )
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          // Pulses inside its cell, so it never spills over a board's edge.
                          .scaleXY(begin: 0.7, end: 0.95, duration: 600.ms, curve: Curves.easeInOut),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({
    required this.cell,
    required this.board,
    required this.progress,
    required this.width,
    required this.color,
    required this.halo,
  });

  /// The played cell. The arrow leaves from its edge, so the new mark stays in view.
  final Rect cell;

  /// The board the move sends the other side to. The arrow stops just inside its edge: pointing at its middle
  /// read as "play in the centre cell".
  final Rect board;
  final double progress;
  final double width;
  final Color color;
  final Color halo;

  @override
  void paint(Canvas canvas, Size size) {
    final ends = arrowEnds(cell, board);
    if (ends == null || progress <= 0) return;
    final (:from, :to) = ends;
    final span = to - from;

    // A gentle bend reads as "goes over there" better than a ruler line.
    final normal = Offset(-span.dy, span.dx) / span.distance;
    final control = from + span / 2 + normal * span.distance * 0.18;
    final full = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
    final metric = full.computeMetrics().first;
    final length = metric.length * progress;
    final path = metric.extractPath(0, length);
    final tip = metric.getTangentForOffset(length)!;

    final head = width * 2.6;
    final angle = math.atan2(tip.vector.dy, tip.vector.dx);
    Offset back(double turn) => tip.position - Offset(math.cos(angle + turn), math.sin(angle + turn)) * head;
    final arrowHead = Path()
      ..moveTo(back(0.55).dx, back(0.55).dy)
      ..lineTo(tip.position.dx, tip.position.dy)
      ..lineTo(back(-0.55).dx, back(-0.55).dy);

    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final paint in [stroke(halo, width * 2.2), stroke(color, width)]) {
      canvas
        ..drawPath(path, paint)
        ..drawPath(arrowHead, paint);
    }
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.cell != cell ||
      old.board != board ||
      old.progress != progress ||
      old.width != width ||
      old.color != color ||
      old.halo != halo;
}

/// Where an arrow from the played [cell] to the [board] it sends to starts and ends: from the cell's edge to just
/// inside the board's edge, so it points at the board rather than at its middle cell. Null when the cell is inside
/// that board (the top left cell of the top left board), where the lit board says it all.
@visibleForTesting
({Offset from, Offset to})? arrowEnds(Rect cell, Rect board) {
  if (board.contains(cell.center)) return null;
  final heading = board.center - cell.center;
  final dir = heading / heading.distance;
  final from = cell.center + dir * cell.width * 0.5;
  final to = _entry(cell.center, board) + dir * board.width * 0.12;
  return (to - from).distance <= 0 ? null : (from: from, to: to);
}

/// Where the straight line from [from] (outside [rect]) towards the middle of [rect] crosses its edge.
Offset _entry(Offset from, Rect rect) {
  final d = rect.center - from;
  double near(double start, double delta, double low, double high) {
    if (delta == 0) return 0;
    final edge = delta > 0 ? low : high;
    return ((edge - start) / delta).clamp(0.0, 1.0);
  }

  final t = math.max(near(from.dx, d.dx, rect.left, rect.right), near(from.dy, d.dy, rect.top, rect.bottom));
  return from + d * t;
}
