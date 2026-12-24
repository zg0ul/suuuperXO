import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/domain/win_line.dart';

/// Nine cells, row-major; null is empty.
typedef MiniCells = List<Player?>;

MiniCells emptyMiniCells() => List<Player?>.filled(9, null);

/// 1 = X, 2 = O, 0 = empty.
MiniCells _cells(List<int> marks) => [
  for (final m in marks)
    switch (m) {
      1 => Player.playerOne,
      2 => Player.playerTwo,
      _ => null,
    },
];

/// Presentation-only status for the Locker's practice board: a line wins, a full board ties.
BoardState miniBoardState(MiniCells cells) {
  final board = BoardState(
    cells: [for (final owner in cells) CellState(owner: owner)],
    status: BoardStatus.active,
  );
  final line = smallBoardWinLine(board);
  if (line != null) {
    return board.copyWith(
      status: cells[line.first] == Player.playerOne ? BoardStatus.wonByPlayerOne : BoardStatus.wonByPlayerTwo,
    );
  }
  return cells.every((c) => c != null) ? board.copyWith(status: BoardStatus.tied) : board;
}

/// The small board shown in the stage: a few marks of both sides, nothing playable.
final stageBoard = miniBoardState(_cells([1, 2, 0, 1, 0, 2, 0, 0, 1]));

/// [stageBoard] before its last X, so a placement effect has a mark to land.
final stageBoardBeforeLastMove = miniBoardState(_cells([1, 2, 0, 1, 0, 2, 0, 0, 0]));
const stageBoardLastMove = (boardIdx: 0, cellIdx: 8);

BoardState _board(List<int> marks, BoardStatus status) => miniBoardState(_cells(marks)).copyWith(status: status);

/// A fixed mid-game position for the "Full board" preview: two boards taken, one tied, the centre board live.
final fullBoardFixture = GameState(
  boards: [
    _board([1, 1, 1, 2, 2, 0, 2, 0, 0], BoardStatus.wonByPlayerOne),
    _board([1, 2, 0, 2, 1, 0, 0, 0, 2], BoardStatus.active),
    _board([2, 0, 1, 1, 2, 1, 0, 0, 2], BoardStatus.wonByPlayerTwo),
    _board([1, 0, 2, 0, 1, 2, 0, 0, 0], BoardStatus.active),
    _board([0, 1, 0, 0, 2, 0, 0, 0, 0], BoardStatus.active),
    _board([2, 2, 0, 1, 1, 0, 0, 0, 0], BoardStatus.active),
    _board([1, 2, 1, 2, 1, 2, 2, 1, 2], BoardStatus.tied),
    _board([0, 0, 0, 1, 0, 0, 0, 0, 0], BoardStatus.active),
    _board([2, 0, 0, 1, 2, 0, 0, 0, 0], BoardStatus.active),
  ],
  currentPlayer: Player.playerOne,
  nextBoardIndex: 4,
  status: GameStatus.playing,
  result: GameResult.inProgress,
  createdAt: DateTime(2026),
  lastMoveAt: DateTime(2026),
);

/// The O placed last in [fullBoardFixture] (board 8, centre cell).
const fullBoardLastMove = (boardIdx: 8, cellIdx: 4);
