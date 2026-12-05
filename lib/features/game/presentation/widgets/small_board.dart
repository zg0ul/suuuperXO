import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/theme/app_theme.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';

import 'package:suuuperxo/features/game/presentation/widgets/cell.dart';

part 'small_board_parts/winner_overlay.dart';

class SmallBoardWidget extends ConsumerWidget {
  final BoardState board;
  final int boardIndex;
  final bool isActive;
  final bool roundedStyle;
  final ({int boardIdx, int cellIdx})? lastMove;
  final void Function(int boardIndex, int cellIndex)? onMove;
  final double boardSize;

  const SmallBoardWidget({
    super.key,
    required this.board,
    required this.boardIndex,
    required this.isActive,
    required this.boardSize,
    this.roundedStyle = true,
    this.lastMove,
    this.onMove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final xColor = settings.xColor;
    final oColor = settings.oColor;
    final cellSize = boardSize / 3;
    final radius = roundedStyle ? 6.0 : 2.0;
    final winner = board.status;
    final submitMove = isActive ? onMove : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          // Background
          Container(color: isActive ? AppTheme.amberDim : Colors.transparent),

          // Inner grid lines
          CustomPaint(size: Size(boardSize, boardSize), painter: _InnerGridPainter()),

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
                  onTap: submitMove == null ? null : () => submitMove(boardIndex, row * 3 + col),
                  cellSize: cellSize,
                  isLast: lastMove?.boardIdx == boardIndex && lastMove?.cellIdx == row * 3 + col,
                ),
              ),

          // Board winner overlay
          if (winner != BoardStatus.active)
            Positioned.fill(
              child: _WinnerOverlay(
                status: winner,
                xColor: xColor,
                oColor: oColor,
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
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.0;

    final third = size.width / 3;
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(Offset(third * i, 0), Offset(third * i, size.height), paint);
      canvas.drawLine(Offset(0, third * i), Offset(size.width, third * i), paint);
    }
  }

  @override
  bool shouldRepaint(_InnerGridPainter old) => false;
}
