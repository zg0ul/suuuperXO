/// Legal Classic games, replayed move by move in tests. Each is (board, cell) from X's first move.
library;

typedef ScriptedMove = ({int boardIdx, int cellIdx});

List<ScriptedMove> _moves(List<List<int>> raw) => [for (final m in raw) (boardIdx: m[0], cellIdx: m[1])];

/// O captures the center (move 30) and the top-right board (move 46) first; X then captures boards 0, 3 and 6 and
/// wins down the left column on move 55.
final comebackWin = _moves([
  [6, 4], [4, 8], [8, 0], [0, 3], [3, 4], [4, 3], [3, 2], [2, 5], [5, 4], [4, 6], [6, 8], [8, 1], [1, 8], [8, 7], //
  [7, 2], [2, 0], [0, 4], [4, 5], [5, 8], [8, 2], [2, 2], [2, 7], [7, 6], [6, 0], [0, 2], [2, 4], [4, 1], [1, 1], //
  [1, 4], [4, 0], [0, 5], [5, 6], [6, 3], [3, 1], [1, 7], [7, 1], [1, 3], [3, 3], [3, 8], [8, 5], [5, 7], [7, 4], //
  [7, 5], [5, 1], [1, 2], [2, 8], [8, 8], [8, 6], [6, 1], [1, 0], [0, 8], [8, 3], [3, 0], [1, 6], [6, 7],
]);

/// X captures boards 2, 4, 3 and 6 and wins on the 2-4-6 diagonal on move 53 without losing a board.
final flawlessCenterWin = _moves([
  [1, 6], [6, 4], [4, 8], [8, 4], [4, 1], [1, 4], [4, 5], [5, 2], [2, 0], [0, 7], [7, 0], [0, 5], [5, 5], [5, 7], //
  [7, 4], [4, 3], [3, 5], [5, 8], [8, 1], [1, 3], [3, 7], [7, 3], [3, 4], [4, 2], [2, 2], [2, 4], [4, 4], [4, 6], //
  [6, 6], [6, 1], [1, 7], [7, 8], [8, 8], [8, 2], [2, 8], [8, 7], [7, 7], [7, 2], [2, 1], [1, 2], [7, 5], [5, 4], //
  [4, 0], [0, 0], [0, 3], [3, 2], [3, 8], [8, 3], [3, 0], [0, 6], [6, 7], [7, 6], [6, 8],
]);
