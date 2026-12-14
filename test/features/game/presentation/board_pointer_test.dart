import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/presentation/widgets/board_pointer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/meta_board.dart';

void main() {
  const size = 360.0;

  test('the arrow stops just inside the board it sends to, well short of its middle cell', () {
    // Every cell of every board that sends somewhere else.
    for (var b = 0; b < 9; b++) {
      for (var c = 0; c < 9; c++) {
        if (b == c) continue;
        final board = boardTileRect(size, c);
        final ends = arrowEnds(boardCellRect(size, b, c), board)!;
        final middle = boardCellRect(size, c, 4);
        expect(board.inflate(1).contains(ends.to), isTrue, reason: 'board $b cell $c ends inside board $c');
        expect(middle.contains(ends.to), isFalse, reason: 'board $b cell $c must not point at the middle cell');
      }
    }
  });

  test('a cell inside the board it sends to draws no arrow', () {
    for (var b = 0; b < 9; b++) {
      expect(arrowEnds(boardCellRect(size, b, b), boardTileRect(size, b)), isNull);
    }
  });
}
