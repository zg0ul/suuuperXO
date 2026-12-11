import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/domain/cosmetic_definition.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/domain/win_line.dart';
import 'package:suuuperxo/features/game/presentation/feedback/move_feedback.dart';
import 'package:suuuperxo/features/game/presentation/widgets/small_board.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';

class MetaBoardWidget extends ConsumerStatefulWidget {
  final GameState game;
  final ({int boardIdx, int cellIdx})? lastMove;
  final void Function(int boardIndex, int cellIndex)? onMove;

  const MetaBoardWidget({super.key, required this.game, this.lastMove, this.onMove});

  @override
  ConsumerState<MetaBoardWidget> createState() => _MetaBoardWidgetState();
}

class _MetaBoardWidgetState extends ConsumerState<MetaBoardWidget> {
  GameState get game => widget.game;
  BoardMove? get lastMove => widget.lastMove;

  // Set only when the result flips to a win while this widget is alive, so a finished
  // game that is first shown (restored room, rebuilt screen) stays static.
  List<int>? _winLine;

  @override
  void didUpdateWidget(MetaBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasPlaying = oldWidget.game.result == GameResult.inProgress;
    if (game.result == GameResult.inProgress) {
      _winLine = null;
    } else if (wasPlaying) {
      _winLine = macroWinLine(game);
    }
    // Driven by the rendered state (not tap handlers) so online moves feel the same.
    final haptics = ref.read(hapticsProvider);
    switch (moveFeedback(
      previous: oldWidget.game,
      next: widget.game,
      previousMove: oldWidget.lastMove,
      nextMove: widget.lastMove,
    )) {
      case MoveFeedback.place:
        haptics.place();
      case MoveFeedback.capture:
        haptics.capture();
      case MoveFeedback.none:
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final theme = ref.watch(equippedBoardThemeProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth.clamp(0.0, constraints.maxHeight);
        final boardSize = size / 3;

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              // The theme owns the whole board surface, not just the marks.
              ColoredBox(
                color: theme.preview,
                child: SizedBox.expand(child: CustomPaint(painter: _OuterGridPainter(theme.ink))),
              ),

              // 9 small boards
              for (int i = 0; i < 9; i++) _buildSmallBoard(i, size, boardSize, settings, theme),

              if (_winLine case final line?)
                Positioned.fill(
                  child: WinLine(
                    line: line,
                    color: game.result == GameResult.wonByPlayerOne
                        ? ref.watch(markColorsProvider).x
                        : ref.watch(markColorsProvider).o,
                    strokeWidth: size * 0.035,
                    duration: const Duration(milliseconds: 400),
                    animate: true,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSmallBoard(int bIdx, double size, double boardSize, AppSettings settings, BoardThemeDefinition theme) {
    final bRow = bIdx ~/ 3;
    final bCol = bIdx % 3;
    final isActive =
        game.status == GameStatus.playing &&
        game.result == GameResult.inProgress &&
        (game.activeBoard == null || game.activeBoard == bIdx) &&
        game.boards[bIdx].status == BoardStatus.active;

    return Positioned(
      left: bCol * boardSize + 1,
      top: bRow * boardSize + 1,
      width: boardSize - 2,
      height: boardSize - 2,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(settings.roundedBoards ? 6 : 2),
          border: isActive
              ? Border.all(color: theme.activeBorder, width: 2)
              : Border.all(color: Colors.transparent, width: 1),
        ),
        child: SmallBoardWidget(
          board: game.boards[bIdx],
          boardIndex: bIdx,
          isActive: isActive,
          boardSize: boardSize - 2,
          roundedStyle: settings.roundedBoards,
          lastMove: lastMove,
          onMove: widget.onMove,
        ),
      ),
    );
  }
}

class _OuterGridPainter extends CustomPainter {
  final Color ink;

  const _OuterGridPainter(this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final third = size.width / 3;
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(Offset(third * i, 0), Offset(third * i, size.height), paint);
      canvas.drawLine(Offset(0, third * i), Offset(size.width, third * i), paint);
    }
  }

  @override
  bool shouldRepaint(_OuterGridPainter old) => old.ink != ink;
}

extension on GameState {
  int? get activeBoard {
    final index = nextBoardIndex;
    if (index == null || index < 0 || index >= boards.length) return index;
    return boards[index].status == BoardStatus.active ? index : null;
  }
}
