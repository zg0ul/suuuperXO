import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

const _lines = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], // rows
  [0, 3, 6], [1, 4, 7], [2, 5, 8], // columns
  [0, 4, 8], [2, 4, 6], // diagonals
];

/// Presentation-only mirror of the repository's patterns: finds *which* line won,
/// it never decides who won.
List<int>? _firstLine<T>(List<T> items, bool Function(T) isMark) {
  for (final line in _lines) {
    final first = items[line[0]];
    if (isMark(first) && line.every((i) => items[i] == first)) return line;
  }
  return null;
}

/// The three cell indices that win a small board, or null.
List<int>? smallBoardWinLine(BoardState board) =>
    _firstLine<Player?>([for (final cell in board.cells) cell.owner], (owner) => owner != null);

/// The three board indices that win the macro board, or null.
List<int>? macroWinLine(GameState game) => _firstLine<BoardStatus>(
  [for (final board in game.boards) board.status],
  (status) => status == BoardStatus.wonByPlayerOne || status == BoardStatus.wonByPlayerTwo,
);
