import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/domain/win_line.dart';

/// Nine cells, row-major; null is empty.
typedef MiniCells = List<Player?>;

MiniCells emptyMiniCells() => List<Player?>.filled(9, null);

MiniCells _cells(String marks) => [
  for (final c in marks.split(''))
    switch (c) {
      'X' => Player.playerOne,
      'O' => Player.playerTwo,
      _ => null,
    },
];

/// Presentation-only status for the Locker's practice board: a line wins, a full board ties.
BoardState miniBoardState(MiniCells cells) {
  final board = BoardState(cells: [for (final owner in cells) CellState(owner: owner)], status: BoardStatus.active);
  final line = smallBoardWinLine(board);
  if (line != null) {
    return board.copyWith(
      status: cells[line.first] == Player.playerOne ? BoardStatus.wonByPlayerOne : BoardStatus.wonByPlayerTwo,
    );
  }
  return cells.every((c) => c != null) ? board.copyWith(status: BoardStatus.tied) : board;
}

/// The small board shown in the stage: a few marks of both sides, nothing playable.
final stageBoard = miniBoardState(_cells('XO.X.O..X'));

BoardState _board(String marks, BoardStatus status) => miniBoardState(_cells(marks)).copyWith(status: status);

/// A fixed mid-game position for the "Full board" preview: two boards taken, one tied, the centre board live.
final fullBoardFixture = GameState(
  boards: [
    _board('XXXOO.O..', BoardStatus.wonByPlayerOne),
    _board('XO.OX...O', BoardStatus.active),
    _board('O.XXOX..O', BoardStatus.wonByPlayerTwo),
    _board('X.O.XO...', BoardStatus.active),
    _board('.X..O....', BoardStatus.active),
    _board('OO.XX....', BoardStatus.active),
    _board('XOXOXOOXO', BoardStatus.tied),
    _board('...X.....', BoardStatus.active),
    _board('O..XO....', BoardStatus.active),
  ],
  currentPlayer: Player.playerOne,
  nextBoardIndex: 4,
  status: GameStatus.playing,
  result: GameResult.inProgress,
  createdAt: DateTime(2026),
  lastMoveAt: DateTime(2026),
  mode: GameMode.classic,
);

/// The O placed last in [fullBoardFixture] (board 8, centre cell).
const fullBoardLastMove = (boardIdx: 8, cellIdx: 4);
