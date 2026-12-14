import 'package:flutter_animate/flutter_animate.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:suuuperxo/features/cosmetics/application/cosmetics_providers.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/win_line.dart';
import 'package:suuuperxo/features/game/presentation/widgets/cell.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/l10n/l10n.dart';

part 'small_board_parts/winner_overlay.dart';

class SmallBoardWidget extends ConsumerStatefulWidget {
  final BoardState board;
  final int boardIndex;
  final bool isActive;
  final bool roundedStyle;
  final ({int boardIdx, int cellIdx})? lastMove;
  final void Function(int boardIndex, int cellIndex)? onMove;
  final double boardSize;

  /// Colour of the player to move. A legal board is tinted with it, so the board itself says whose turn it is.
  /// Null leaves a legal board untinted (a lone practice board has no legal-move rule to signal).
  final Color? tint;

  const SmallBoardWidget({
    super.key,
    required this.board,
    required this.boardIndex,
    required this.isActive,
    required this.boardSize,
    this.roundedStyle = true,
    this.lastMove,
    this.onMove,
    this.tint,
  });

  @override
  ConsumerState<SmallBoardWidget> createState() => _SmallBoardWidgetState();
}

/// The solid tile that covers a won board: the side's colour at 28% over the board [surface], fully opaque.
/// Marks drawn on it must keep 3:1 contrast (checked per theme in the cosmetics tests).
Color wonTileFill(Color surface, Color mark) => Color.alphaBlend(mark.withValues(alpha: 0.28), surface);

/// A board the mover may play in: their colour at the theme's [strength] over the board [surface]. Marks keep 3:1
/// on it for either mover (checked per theme in the cosmetics tests).
Color activeTileFill(Color surface, Color mover, double strength) =>
    Color.alphaBlend(mover.withValues(alpha: strength), surface);

const _winnerLineDuration = Duration(milliseconds: 250);

class _SmallBoardWidgetState extends ConsumerState<SmallBoardWidget> {
  // True only after this board was seen going active -> closed, so restored boards stay static.
  bool _captured = false;

  @override
  void didUpdateWidget(SmallBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.board.status == BoardStatus.active && widget.board.status != BoardStatus.active) _captured = true;
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final boardIndex = widget.boardIndex;
    final boardSize = widget.boardSize;
    final isActive = widget.isActive;
    final lastMove = widget.lastMove;
    final theme = ref.watch(equippedBoardThemeProvider);
    final (x: xColor, o: oColor) = ref.watch(markColorsProvider);
    final cellSize = boardSize / 3;
    final radius = widget.roundedStyle ? 6.0 : 2.0;
    final winner = board.status;
    final submitMove = isActive ? widget.onMove : null;
    // Only a board captured while watched draws its line; restored boards stay static.
    final line = _captured ? smallBoardWinLine(board) : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          // The board owns its surface, tinted in the mover's colour while it is legal.
          Positioned.fill(
            child: ColoredBox(
              color: isActive && widget.tint != null
                  ? activeTileFill(theme.preview, widget.tint!, theme.legalTint)
                  : theme.preview,
            ),
          ),

          // Inner grid lines
          CustomPaint(size: Size(boardSize, boardSize), painter: _InnerGridPainter(theme.ink)),

          // Cells as 3x3 grid
          for (int row = 0; row < 3; row++)
            for (int col = 0; col < 3; col++)
              Positioned(
                left: col * cellSize,
                top: row * cellSize,
                width: cellSize,
                height: cellSize,
                child: CellWidget(
                  key: ValueKey('b${boardIndex}c${row * 3 + col}'),
                  cellState: board.cells[row * 3 + col],
                  boardIndex: boardIndex,
                  cellIndex: row * 3 + col,
                  onTap: submitMove == null ? null : () => submitMove(boardIndex, row * 3 + col),
                  cellSize: cellSize,
                  isLast: lastMove?.boardIdx == boardIndex && lastMove?.cellIdx == row * 3 + col,
                ),
              ),

          if (line != null)
            Positioned.fill(
              child: WinLine(
                line: line,
                color: winner == BoardStatus.wonByPlayerOne ? xColor : oColor,
                strokeWidth: boardSize * 0.06,
                duration: _winnerLineDuration,
                animate: true,
              ),
            ),

          // Board winner overlay
          if (winner != BoardStatus.active)
            Positioned.fill(
              child: _WinnerOverlay(
                status: winner,
                boardIndex: boardIndex,
                animate: _captured,
                delay: line == null ? Duration.zero : _winnerLineDuration,
                xColor: xColor,
                oColor: oColor,
                ink: theme.ink,
                surface: theme.preview,
                boardSize: boardSize,
                radius: radius,
              ),
            ),
        ],
      ),
    );
  }
}

class _InnerGridPainter extends CustomPainter {
  final Color ink;

  const _InnerGridPainter(this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ink.withValues(alpha: 0.12)
      ..strokeWidth = 1.0;

    final third = size.width / 3;
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(Offset(third * i, 0), Offset(third * i, size.height), paint);
      canvas.drawLine(Offset(0, third * i), Offset(size.width, third * i), paint);
    }
  }

  @override
  bool shouldRepaint(_InnerGridPainter old) => old.ink != ink;
}
