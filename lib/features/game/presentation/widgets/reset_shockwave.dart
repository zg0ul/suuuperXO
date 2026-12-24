import 'dart:math' as math;

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/feedback/reset_effect.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';

/// Laid over a [MetaBoardWidget] of the same size while a Reset Rush wipe plays: a shockwave from the captured
/// board, and the wiped marks dissolving as it passes. Decoration only: never takes taps, adds no semantics, and
/// the board under it already shows (and accepts moves on) the state after the wipe.
class ResetShockwave extends ConsumerWidget {
  const ResetShockwave({super.key, required this.effect, required this.progress, required this.game});

  final ResetEffect effect;

  /// 0 to 1 over [ResetTiming.total].
  final Animation<double> progress;

  /// The state on the board now. A ghost over a cell that has a mark again is not drawn.
  final GameState game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marks = ref.watch(markColorsProvider);
    final theme = ref.watch(equippedBoardThemeProvider);
    final style = ref.watch(equippedSymbolStyleProvider);
    final wave = effect.capturer == Player.playerOne ? marks.x : marks.o;

    return IgnorePointer(
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.maxWidth.clamp(0.0, constraints.maxHeight);
            final pitch = boardTileRect(size, 1).left - boardTileRect(size, 0).left;
            final ghosts = [
              for (final ghost in effect.ghosts)
                if (game.boards[ghost.board].cells[ghost.cell].owner == null) ghost,
            ];
            return AnimatedBuilder(
              animation: progress,
              builder: (context, _) {
                final t = progress.value;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _WavePainter(
                          origin: boardTileRect(size, effect.captured),
                          pitch: pitch,
                          progress: t,
                          color: wave,
                          ink: theme.ink,
                        ),
                      ),
                    ),
                    for (final ghost in ghosts)
                      _ghost(ghost, size, t, ghost.owner == Player.playerOne ? marks.x : marks.o, style),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _ghost(GhostMark ghost, double size, double t, Color color, String style) {
    final rect = boardCellRect(size, ghost.board, ghost.cell);
    final tile = boardTileRect(size, ghost.board);
    // Where the cell sits inside its board, in board pitches, so the wave crosses a board rather than jumping it.
    final pitch = boardTileRect(size, 1).left - boardTileRect(size, 0).left;
    final dx = (rect.center.dx - tile.center.dx) / pitch;
    final dy = (rect.center.dy - tile.center.dy) / pitch;
    final hit = ResetTiming.hitAt(effect.captured, ghost.board, dx: dx, dy: dy);
    final gone = Curves.easeOut.transform(ResetTiming.phase(t, hit, ResetTiming.dissolve));
    if (gone >= 1) return const SizedBox.shrink();

    // Blown away from the captured board, a little spin each way.
    final origin = boardTileRect(size, effect.captured).center;
    final away = rect.center - origin;
    final push = away.distance == 0 ? Offset.zero : away / away.distance * rect.width * 0.6 * gone;
    final spin = (ghost.cell.isEven ? 1 : -1) * 0.6 * gone;

    return Positioned.fromRect(
      rect: rect.shift(push),
      child: Center(
        child: Transform.rotate(
          angle: spin,
          child: Transform.scale(
            scale: 1 - 0.7 * gone,
            child: SymbolView(
              player: ghost.owner,
              styleId: style,
              // Fading by colour, not an Opacity layer per mark.
              color: color.withValues(alpha: color.a * (1 - gone)),
              size: rect.width * 0.55,
              strokeWidth: rect.width * 0.12,
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.origin,
    required this.pitch,
    required this.progress,
    required this.color,
    required this.ink,
  });

  /// The captured board: the wave starts at its centre.
  final Rect origin;

  /// From one board's centre to the next one's, in pixels.
  final double pitch;
  final double progress;
  final Color color;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final p = ResetTiming.phase(progress, ResetTiming.waveStart, 1 - ResetTiming.waveStart);
    if (p <= 0 || p >= 1) return;
    final centre = origin.center;
    final radius = ResetTiming.waveRadius(progress) * pitch;
    final fade = 1 - Curves.easeIn.transform(p);
    final thickness = origin.width * (0.16 * (1 - p) + 0.03);

    // A flash on the captured board, gone within the first third.
    final flash = (1 - p * 3).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawRect(origin, Paint()..color = color.withValues(alpha: 0.35 * flash));
    }

    // Soft glow inside the front, then the front itself with a thin ink edge so it reads on any board colour.
    canvas
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0),
              color.withValues(alpha: 0.18 * fade),
            ],
            stops: const [0.6, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      )
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness + 3
          ..color = ink.withValues(alpha: 0.25 * fade),
      )
      ..drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..color = color.withValues(alpha: 0.85 * fade),
      );

    // Sparks thrown ahead of the front.
    final spark = Paint()..color = color.withValues(alpha: fade);
    for (var i = 0; i < 10; i++) {
      final angle = i * math.pi / 5 + 0.3;
      final distance = radius * (1.04 + 0.08 * (i % 3));
      canvas.drawCircle(
        centre + Offset(math.cos(angle), math.sin(angle)) * distance,
        origin.width * 0.045 * (1 - p),
        spark,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.origin != origin || old.pitch != pitch || old.color != color || old.ink != ink;
}
