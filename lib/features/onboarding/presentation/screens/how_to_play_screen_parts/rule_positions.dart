part of '../how_to_play_screen.dart';

const _x = Player.playerOne;
const _o = Player.playerTwo;

/// The still positions the rules are drawn with. X is always the player.
enum _RulePosition {
  /// Three X in a row across the centre board: that board is won.
  smallWin,

  /// X played the top right cell of the centre board, so O must play in the top right board.
  sent,

  /// The same move, but O already won the top right board, so O may play in any open board.
  free,

  /// X has won three small boards on a diagonal.
  bigWin;

  /// The X move the arrow starts from.
  CoachMove? get arrow => switch (this) {
    sent || free => (boardIdx: 4, cellIdx: 2),
    smallWin || bigWin => null,
  };

  /// Three in a row to strike through: cells of one small [board], or small boards when [board] is null.
  ({int? board, List<int> line})? get winLine => switch (this) {
    smallWin => (board: 4, line: const [2, 4, 6]),
    bigWin => (board: null, line: const [0, 4, 8]),
    sent || free => null,
  };

  GameState get game => switch (this) {
    smallWin => _position(
      cells: {
        4: {2: _x, 4: _x, 6: _x, 0: _o, 1: _o},
      },
    ),
    sent => _position(
      cells: {
        4: {2: _x},
      },
      toMove: _o,
      next: 2,
    ),
    free => _position(
      cells: {
        2: {2: _o, 4: _o, 6: _o, 0: _x, 3: _x},
        4: {2: _x},
      },
      won: {2: BoardStatus.wonByPlayerTwo},
      toMove: _o,
      next: 2,
    ),
    bigWin => _position(
      cells: {
        0: {0: _x, 4: _x, 8: _x},
        4: {2: _x, 4: _x, 6: _x},
        8: {0: _x, 1: _x, 2: _x},
        2: {0: _o, 1: _o, 2: _o},
      },
      won: {
        0: BoardStatus.wonByPlayerOne,
        4: BoardStatus.wonByPlayerOne,
        8: BoardStatus.wonByPlayerOne,
        2: BoardStatus.wonByPlayerTwo,
      },
    ),
  };
}

/// A position to look at. With no [toMove] nobody is to play, so no board is lit.
GameState _position({
  required Map<int, Map<int, Player>> cells,
  Map<int, BoardStatus> won = const {},
  Player? toMove,
  int? next,
}) {
  return GameState.initial().copyWith(
    boards: [
      for (var b = 0; b < 9; b++)
        BoardState(
          cells: [for (var c = 0; c < 9; c++) CellState(owner: cells[b]?[c])],
          status: won[b] ?? BoardStatus.active,
        ),
    ],
    currentPlayer: toMove ?? _x,
    nextBoardIndex: next,
    status: toMove == null ? GameStatus.waiting : GameStatus.playing,
  );
}
