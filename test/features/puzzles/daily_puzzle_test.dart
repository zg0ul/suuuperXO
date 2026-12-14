import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_solver.dart';

/// Plays [puzzle] to the end the way a player who always finds a winning move would.
int _solve(DailyPuzzle puzzle) {
  final p = puzzle.start;
  for (var left = puzzle.winIn; left > 0; left--) {
    final move = solutionMove(p, left)!;
    final judged = judgeMove(p, move, left);
    p.play(move);
    if (judged.verdict == PuzzleVerdict.solved) return puzzle.winIn - left + 1;
    expect(judged.verdict, PuzzleVerdict.onTrack);
    p.play(judged.reply!);
  }
  fail('not solved within ${puzzle.winIn}');
}

void main() {
  final monday = DateTime(2026, 12, 14);
  final friday = DateTime(2026, 12, 18);

  test('a day always gives the same puzzle, whatever the time of day', () {
    final morning = generateDailyPuzzle(DateTime(2026, 12, 14, 7, 30));
    final night = generateDailyPuzzle(DateTime(2026, 12, 14, 23, 59));
    expect(night.line, morning.line);
    expect(night.day, monday);
    expect(generateDailyPuzzle(DateTime(2026, 12, 15)).line, isNot(morning.line));
  });

  test('the generator is pinned: changing it changes every phone\'s puzzle', () {
    // If this fails after an intended change, bump puzzleGeneratorVersion and update these lines.
    expect(generateDailyPuzzle(monday).line, _pinnedMonday);
    expect(generateDailyPuzzle(friday).line, _pinnedFriday);
  });

  test('weekdays are a win in 2, the weekend a win in 3; numbering starts on launch day', () {
    expect([for (var d = 14; d <= 20; d++) winInFor(DateTime(2026, 12, d))], [2, 2, 2, 2, 3, 3, 3]);
    expect(generateDailyPuzzle(monday).number, 1);
    expect(generateDailyPuzzle(DateTime(2027, 1, 13)).number, 31);
  });

  test('every puzzle has one winning move, no faster win, and can be won in time', () {
    for (var d = 0; d < 21; d++) {
      final puzzle = generateDailyPuzzle(monday.add(Duration(days: d)));
      final start = puzzle.start;
      final why = '${puzzle.day}';
      expect(start.result, 0, reason: why);
      expect(start.toMove, 1, reason: 'the player is always X: $why');
      final solver = PuzzleSolver();
      expect(solver.winningMoves(start, puzzle.winIn), hasLength(1), reason: why);
      expect(solver.winsWithin(start, puzzle.winIn - 1), isFalse, reason: why);
      expect(_solve(puzzle), puzzle.winIn, reason: why);
    }
  });

  test('any other first move lets the opponent escape, and the escape is shown', () {
    final puzzle = generateDailyPuzzle(monday);
    final start = puzzle.start;
    final winning = solutionMove(start, puzzle.winIn);
    final wrong = start.moves().firstWhere((m) => m != winning);
    final judged = judgeMove(start, wrong, puzzle.winIn);
    expect(judged.verdict, PuzzleVerdict.missed);
    expect((start.copy()..play(wrong)).moves(), contains(judged.reply));
  });

  test('a position survives the trip to a GameState and back', () {
    final p = generateDailyPuzzle(friday).start;
    final back = Position.fromState(p.toState());
    expect(back.cells, p.cells);
    expect(back.boards, p.boards);
    expect((back.next, back.toMove, back.result), (p.next, p.toMove, p.result));
  });
}

const _pinnedMonday = [
  39,
  33,
  55,
  17,
  72,
  6,
  54,
  4,
  41,
  49,
  40,
  2,
  25,
  64,
  11,
  19,
  16,
  65,
  23,
  46,
  12,
  29,
  26,
  76,
  58,
  52,
  63,
  31,
];
const _pinnedFriday = [
  15,
  61,
  66,
  27,
  1,
  14,
  49,
  44,
  76,
  41,
  48,
  29,
  22,
  38,
  23,
  45,
  4,
  28,
  10,
  9,
  7,
  68,
  50,
  25,
  63,
  69,
  54,
  56,
  21,
  12,
];
