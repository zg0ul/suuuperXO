import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_random.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_solver.dart';

/// One day's puzzle: the moves that lead to the position, and how many of your moves the win takes.
///
/// The side to move after [line] is always the player. [winIn] is exact: there is no faster win, and only one
/// first move wins this fast.
class DailyPuzzle {
  const DailyPuzzle({required this.day, required this.line, required this.winIn});

  /// Local calendar day, at midnight.
  final DateTime day;

  /// Moves from the empty board, each `board * 9 + cell`.
  final List<int> line;
  final int winIn;

  /// 1 for [firstPuzzleDay], counting up a day at a time.
  int get number => puzzleNumberOf(day);

  /// The position to solve, turned so that the player is always player one (X): the rules do not care who began,
  /// and "you" then wear your own colour, as in every other local game.
  Position get start {
    final p = Position.empty();
    for (final m in line) {
      p.play(m);
    }
    if (p.toMove == 1) return p;
    int swap(int v) => v == 1 ? 2 : (v == 2 ? 1 : v);
    for (var i = 0; i < p.cells.length; i++) {
      p.cells[i] = swap(p.cells[i]);
    }
    for (var i = 0; i < p.boards.length; i++) {
      p.boards[i] = swap(p.boards[i]);
    }
    p
      ..toMove = 1
      ..result = swap(p.result);
    return p;
  }

  /// The opponent's move that led to [start], to mark on the board.
  int get lastMove => line.last;
}

/// Puzzle number 1. Earlier days have no puzzle.
final firstPuzzleDay = DateTime(2026, 12, 14);

/// [day]'s puzzle number: 1 for [firstPuzzleDay]. Reads only the calendar date, and counts in UTC, where every day
/// is 24 hours: between local midnights a daylight-saving day is 23 or 25, and `inDays` would repeat or skip one.
int puzzleNumberOf(DateTime day) =>
    DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(firstPuzzleDay.year, firstPuzzleDay.month, firstPuzzleDay.day)).inDays +
    1;

/// Bumped only when the generator must change. Changing it, or anything the generator does, changes every
/// day's puzzle, so phones on different versions would disagree; `daily_puzzle_test.dart` pins a few days.
/// 2: [PuzzleRandom] instead of `dart:math`'s `Random`, which may change between SDKs.
const puzzleGeneratorVersion = 2;

/// Shorter wins early in the week, longer ones at the weekend.
int winInFor(DateTime day) => day.weekday >= DateTime.friday ? 3 : 2;

/// Builds [day]'s puzzle from the date alone: every phone gets the same one, with no server or network.
///
/// It plays seeded, roughly sensible games and stops at the first position, after the opening, where the side to
/// move has exactly one move that forces a win in [winInFor] moves and no faster win exists. Pure and
/// deterministic; run it on an isolate, since a weekend puzzle can take a second on a phone.
DailyPuzzle generateDailyPuzzle(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  final winIn = winInFor(date);
  final rng = PuzzleRandom(puzzleGeneratorVersion * 100000000 + date.year * 10000 + date.month * 100 + date.day);
  for (var game = 0; game < _maxGames; game++) {
    final p = Position.empty();
    final line = <int>[];
    while (p.result == 0) {
      if (line.length >= _openingMoves && _isPuzzle(p, winIn)) {
        return DailyPuzzle(day: date, line: List.unmodifiable(line), winIn: winIn);
      }
      final m = _sensibleMove(p, rng);
      line.add(m);
      p.play(m);
    }
  }
  throw StateError('No puzzle for $date'); // not seen in a sweep of a year of days
}

const _openingMoves = 16;
const _maxGames = 400;

bool _isPuzzle(Position p, int winIn) {
  final solver = PuzzleSolver();
  try {
    if (winIn > 1 && solver.winsWithin(p, winIn - 1)) return false;
    return solver.winningMoves(p, winIn, stopAfter: 2).length == 1;
  } on SearchLimitReached {
    return false;
  }
}

/// Wins the game when it can, usually takes a small board when it can, otherwise plays anywhere.
int _sensibleMove(Position p, PuzzleRandom rng) {
  final moves = p.moves();
  final me = p.toMove;
  final captures = <int>[];
  for (final m in moves) {
    final q = p.copy()..play(m);
    if (q.result == me) return m;
    if (q.boards[m ~/ 9] == me) captures.add(m);
  }
  if (captures.isNotEmpty && rng.nextDouble() < 0.8) return captures[rng.nextInt(captures.length)];
  return moves[rng.nextInt(moves.length)];
}
