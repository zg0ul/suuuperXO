import 'package:suuuperxo/features/puzzles/domain/puzzle_streak.dart';

/// Calendar days the player [solved] without help, which of those were solved [late] (after their own day), and the
/// days a hint was shown.
typedef PuzzleProgress = ({Set<DateTime> solved, Set<DateTime> late, Set<DateTime> hinted});

/// How a day went, for the calendar.
enum PuzzleDayResult { solved, hinted, open }

extension PuzzleProgressReads on PuzzleProgress {
  /// Only puzzles solved on their own day count, so an old puzzle never repairs a broken streak.
  int streak(DateTime today) => puzzleStreak(solved.difference(late), today);

  PuzzleDayResult resultOf(DateTime day) {
    final d = calendarDay(day);
    if (solved.contains(d)) return PuzzleDayResult.solved;
    return hinted.contains(d) ? PuzzleDayResult.hinted : PuzzleDayResult.open;
  }
}
