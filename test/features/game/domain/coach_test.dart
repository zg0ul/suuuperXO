import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/coach.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// Plays [moves] (board, cell) from the start and describes the result.
CoachNote _after(List<(int, int)> moves) {
  final repo = GameRepository();
  var game = GameState.initial();
  final history = <CoachMove>[];
  for (final (b, c) in moves) {
    expect(repo.isValidMove(game, b, c), isTrue, reason: 'move ($b, $c) after $history');
    game = repo.makeMove(game, b, c);
    history.add((boardIdx: b, cellIdx: c));
  }
  return coachNote(
    game,
    last: history.isEmpty ? null : history.last,
    previous: history.length < 2 ? null : history[history.length - 2],
  );
}

/// O takes the centre board's top row with (4, 2), sending X to board 2.
const _oWinsCentre = [(4, 3), (3, 4), (4, 4), (4, 0), (0, 4), (4, 1), (1, 4), (4, 2)];

void main() {
  test('before the first move there is nothing to explain and no limit', () {
    final note = _after([]);
    expect(note.opening, isTrue);
    expect(note.lastMover, isNull);
    expect(note.sentTo, isNull);
    expect(note.freeFrom, isNull);
  });

  test('the cell you play is the board your opponent must play in', () {
    final note = _after([(0, 7)]);
    expect(note.opening, isFalse);
    expect(note.lastMover, Player.playerOne);
    expect(note.last, (boardIdx: 0, cellIdx: 7));
    expect(note.sentTo, 7);
    expect(note.freeFrom, isNull);
    expect(note.closed, isNull);
    expect(note.lastFreeFrom, isNull, reason: 'the opening move is not a free move');
  });

  test('a move that wins its small board says so', () {
    final note = _after(_oWinsCentre);
    expect(note.lastMover, Player.playerTwo);
    expect(note.closed, BoardStatus.wonByPlayerTwo);
    expect(note.sentTo, 2);
  });

  test('being sent to a finished board is a free move, and the note names that board', () {
    final note = _after([..._oWinsCentre, (2, 4)]);
    expect(note.lastMover, Player.playerOne);
    expect(note.sentTo, isNull);
    expect(note.freeFrom, 4);
  });

  test('after a free move, the note says which finished board allowed it', () {
    final note = _after([..._oWinsCentre, (2, 4), (0, 0)]);
    expect(note.lastMover, Player.playerTwo);
    expect(note.lastFreeFrom, 4);
    expect(note.sentTo, 0);
    expect(note.freeFrom, isNull);
  });

  test('a finished game has no next move to explain', () {
    final game = GameState.initial().copyWith(result: GameResult.wonByPlayerOne, nextBoardIndex: 3);
    final note = coachNote(game, last: (boardIdx: 1, cellIdx: 3), previous: (boardIdx: 0, cellIdx: 1));
    expect(note.sentTo, isNull);
    expect(note.freeFrom, isNull);
  });

  group('practice lessons', () {
    test('the first move teaches sending; it was not played under a limit', () {
      expect(coachLessons(_after([(0, 7)])), {CoachLesson.send});
    });

    test('the answer in the board you were sent to teaches playing where you are sent', () {
      expect(coachLessons(_after([(0, 7), (7, 0)])), {CoachLesson.send, CoachLesson.forced});
    });

    test('finishing a small board teaches that boards finish', () {
      expect(coachLessons(_after(_oWinsCentre)), contains(CoachLesson.boardDone));
    });

    test('a move made anywhere after being sent to a finished board teaches the free move', () {
      final lessons = coachLessons(_after([..._oWinsCentre, (2, 4), (0, 0)]));
      expect(lessons, contains(CoachLesson.freeMove));
      expect(lessons, isNot(contains(CoachLesson.forced)));
    });

    test('playing the board you were sent to is never also a free move', () {
      for (final moves in [
        [(0, 7), (7, 0)],
        [..._oWinsCentre, (2, 4)],
      ]) {
        final lessons = coachLessons(_after(moves));
        expect(lessons.contains(CoachLesson.forced) && lessons.contains(CoachLesson.freeMove), isFalse);
      }
    });
  });
}
