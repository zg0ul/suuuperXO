import 'package:flutter_test/flutter_test.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_random.dart';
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

  test('puzzle numbers count calendar days, also across daylight-saving changes', () {
    // A 23-hour spring day made 2027-03-14 and 03-15 share #91 in New York (run with TZ=America/New_York).
    expect(puzzleNumberOf(DateTime(2027, 3, 14)), 91);
    expect(puzzleNumberOf(DateTime(2027, 3, 15)), 92);
    expect(puzzleNumberOf(DateTime(2027, 3, 28)), 105);
    expect(puzzleNumberOf(DateTime(2027, 3, 29)), 106);
    expect(puzzleNumberOf(DateTime(2027, 11, 7)), 329);
    expect(puzzleNumberOf(DateTime(2027, 11, 8)), 330);
    expect(puzzleNumberOf(DateTime(2027, 3, 15, 23, 59)), 92, reason: 'the time of day does not matter');
    // Every day for two years, in whatever zone the tests run in.
    for (var i = 0; i < 730; i++) {
      final day = DateTime(firstPuzzleDay.year, firstPuzzleDay.month, firstPuzzleDay.day + i);
      expect(puzzleNumberOf(day), i + 1, reason: '$day');
    }
  });

  test('the generator\'s random numbers are its own, so an SDK update cannot change them', () {
    // SplitMix64's published first outputs for seed 0.
    final zero = PuzzleRandom(0);
    expect([zero.next(), zero.next(), zero.next()], [0xE220A8397B1DCDAF, 0x6E789E6AA1B965F4, 0x06C45D188009454F]);
    final one = PuzzleRandom(1);
    expect([for (var i = 0; i < 5; i++) one.nextInt(81)], [45, 60, 78, 35, 35]);
    expect(one.nextDouble(), closeTo(0.762894391911761, 1e-15));
  });

  test('every puzzle has one winning move, no faster win, and can be won in time', () {
    for (var d = 0; d < 21; d++) {
      final puzzle = generateDailyPuzzle(DateTime(monday.year, monday.month, monday.day + d));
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

// Generator version 2.
const _pinnedMonday = [
  59,
  48,
  27,
  2,
  26,
  72,
  1,
  16,
  68,
  47,
  19,
  13,
  36,
  7,
  69,
  60,
  62,
  79,
  71,
  73,
  14,
  45,
  5,
  51,
  56,
  18,
  6,
  10,
  65,
  25,
  77,
  76,
  44,
  20,
  23,
  33,
  40,
  35,
  31,
  34,
  4,
  0,
  3,
];
const _pinnedFriday = [
  31,
  36,
  1,
  12,
  32,
  49,
  39,
  29,
  21,
  33,
  58,
  42,
  61,
  66,
  27,
  8,
  73,
  9,
  3,
  34,
  67,
  40,
  37,
  15,
  55,
  24,
  30,
  44,
  77,
  52,
  63,
  7,
  71,
  78,
  50,
  46,
  25,
  6,
  75,
];
