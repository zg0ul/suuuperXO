part of '../how_to_play_screen.dart';

/// A still board for one rule, drawn with the player's own board theme and marks. Never takes taps, and screen
/// readers hear the rule's text instead of 81 cells.
class _RuleDiagram extends ConsumerWidget {
  const _RuleDiagram({required this.position});

  final _RulePosition position;

  static const _maxSize = 220.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(equippedBoardThemeProvider);
    final marks = ref.watch(markColorsProvider);
    final game = position.game;
    final arrow = position.arrow;

    return ExcludeSemantics(
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxSize),
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned.fill(
                    child: MetaBoardWidget(game: game, lastMove: arrow),
                  ),
                  if (arrow != null)
                    Positioned.fill(
                      child: BoardPointer(from: arrow, color: marks.x, halo: theme.preview),
                    ),
                  if (position.winLine case (:final board, :final line))
                    Positioned.fromRect(
                      rect: board == null
                          ? Offset.zero & constraints.biggest
                          : boardTileRect(constraints.maxWidth, board),
                      child: WinLine(
                        line: line,
                        color: marks.x,
                        strokeWidth: constraints.maxWidth * (board == null ? 0.035 : 0.02),
                        duration: Duration.zero,
                        animate: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
