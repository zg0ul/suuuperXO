import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/sounds_provider.dart';
import 'package:suuuperxo/core/feedback/haptics.dart';
import 'package:suuuperxo/core/feedback/sound_effects.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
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
    // Driven by the rendered state (not tap handlers) so online moves feel and sound the same.
    final haptics = ref.read(hapticsProvider);
    final sounds = ref.read(soundsProvider);
    switch (moveFeedback(
      previous: oldWidget.game,
      next: widget.game,
      previousMove: oldWidget.lastMove,
      nextMove: widget.lastMove,
    )) {
      case MoveFeedback.place:
        haptics.place();
        sounds.play(SoundEffect.place);
      case MoveFeedback.capture:
        haptics.capture();
        sounds.play(SoundEffect.capture);
      case MoveFeedback.none:
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final theme = ref.watch(equippedBoardThemeProvider);
    final marks = ref.watch(markColorsProvider);
    final playing = game.status == GameStatus.playing && game.result == GameResult.inProgress;
    // The board says whose turn it is: legal boards and the frame wear the mover's colour.
    final mover = !playing ? null : (game.currentPlayer == Player.playerOne ? marks.x : marks.o);
    // Seams between the nine boards: the theme's ink, faint, so dark and light boards both get a groove.
    final groove = Color.alphaBlend(theme.ink.withValues(alpha: 0.10), theme.preview);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth.clamp(0.0, constraints.maxHeight);
        final (:gap, :tile) = _tiles(size);

        return AnimatedContainer(
          key: const ValueKey('board-frame'),
          duration: const Duration(milliseconds: 200),
          // The board rounds its own corners: a clip drawn by the screen around it cut into the turn frame.
          clipBehavior: Clip.antiAlias,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: groove,
            border: Border.all(color: mover ?? groove, width: _frame),
            borderRadius: BorderRadius.circular(settings.roundedBoards ? 10 : 4),
          ),
          child: Stack(
            children: [
              for (int i = 0; i < 9; i++) _buildSmallBoard(i, gap, tile, settings, mover),

              if (_winLine case final line?)
                Positioned.fill(
                  child: WinLine(
                    line: line,
                    color: game.result == GameResult.wonByPlayerOne ? marks.x : marks.o,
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

  Widget _buildSmallBoard(int bIdx, double gap, double tile, AppSettings settings, Color? mover) {
    final isActive =
        mover != null &&
        (game.activeBoard == null || game.activeBoard == bIdx) &&
        game.boards[bIdx].status == BoardStatus.active;
    final radius = BorderRadius.circular(settings.roundedBoards ? 6 : 2);

    return Positioned(
      left: gap + (bIdx % 3) * (tile + gap),
      top: gap + (bIdx ~/ 3) * (tile + gap),
      width: tile,
      height: tile,
      child: AnimatedContainer(
        key: ValueKey('tile$bIdx'),
        duration: const Duration(milliseconds: 200),
        // On top of the board so the outline never shrinks the cells.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: (isActive ? mover : null) ?? Colors.transparent, width: 2.5),
        ),
        child: SmallBoardWidget(
          board: game.boards[bIdx],
          boardIndex: bIdx,
          isActive: isActive,
          boardSize: tile,
          roundedStyle: settings.roundedBoards,
          lastMove: lastMove,
          onMove: widget.onMove,
          tint: mover,
        ),
      ),
    );
  }
}

/// Width of the turn frame round the whole board.
const _frame = 3.0;

/// Boards are tiles with an even gap and nothing drawn across the joins.
({double gap, double tile}) _tiles(double size) {
  final inner = size - 2 * _frame;
  final gap = (inner * 0.016).clamp(3.0, 8.0);
  return (gap: gap, tile: (inner - 4 * gap) / 3);
}

/// Where small board [board] sits in a [MetaBoardWidget] drawn [size] wide, for overlays that point at it.
Rect boardTileRect(double size, int board) {
  final (:gap, :tile) = _tiles(size);
  final offset = _frame + gap;
  return Rect.fromLTWH(offset + (board % 3) * (tile + gap), offset + (board ~/ 3) * (tile + gap), tile, tile);
}

/// Where cell [cell] of small board [board] sits in a [MetaBoardWidget] drawn [size] wide.
Rect boardCellRect(double size, int board, int cell) {
  final tile = boardTileRect(size, board);
  final third = tile.width / 3;
  return Rect.fromLTWH(tile.left + (cell % 3) * third, tile.top + (cell ~/ 3) * third, third, third);
}

extension on GameState {
  int? get activeBoard {
    final index = nextBoardIndex;
    if (index == null || index < 0 || index >= boards.length) return index;
    return boards[index].status == BoardStatus.active ? index : null;
  }
}
