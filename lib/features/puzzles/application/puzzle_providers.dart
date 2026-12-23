import 'dart:isolate';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/data/puzzle_progress_store.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_progress.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_streak.dart';

/// The phone's clock; tests fix it. Read it when building, so "today" is never held over past midnight.
final puzzleClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The search behind every puzzle runs off the UI thread. Tests swap in direct calls.
typedef PuzzleEngine = ({
  Future<DailyPuzzle> Function(DateTime day) generate,
  Future<PuzzleJudgement> Function(Position position, int move, int movesLeft) judge,
  Future<int?> Function(Position position, int movesLeft) solution,
});

final puzzleEngineProvider = Provider<PuzzleEngine>(
  (ref) => (
    generate: (day) => Isolate.run(() => generateDailyPuzzle(day)),
    judge: (position, move, movesLeft) => Isolate.run(() => judgeMove(position, move, movesLeft)),
    solution: (position, movesLeft) => Isolate.run(() => solutionMove(position, movesLeft)),
  ),
);

/// One day's puzzle, made on the phone from the date. Kept once made, so reopening a day is instant.
final dailyPuzzleProvider = FutureProvider.family<DailyPuzzle, DateTime>(
  (ref, day) => ref.watch(puzzleEngineProvider).generate(day),
  retry: (_, _) => null,
);

final puzzleProgressStoreProvider = Provider<PuzzleProgressStore>(
  (ref) => PuzzleProgressStore(ref.watch(sharedPreferencesProvider)),
);

final puzzleProgressProvider = NotifierProvider<PuzzleProgressNotifier, PuzzleProgress>(PuzzleProgressNotifier.new);

class PuzzleProgressNotifier extends Notifier<PuzzleProgress> {
  @override
  PuzzleProgress build() {
    final store = ref.watch(puzzleProgressStoreProvider);
    return (solved: store.solvedDays(), late: store.lateDays(), hinted: store.hintedDays());
  }

  /// Ignored for a day with a hint, even one taken on an earlier visit. Whether it was solved on its own day is
  /// decided by the phone's clock now, when the winning move is made.
  Future<void> markSolved(DateTime day) async {
    final d = calendarDay(day);
    if (state.solved.contains(d) || state.hinted.contains(d)) return;
    // Not just earlier: a clock moved back must not bank days that have not come yet.
    final late = d != calendarDay(ref.read(puzzleClockProvider)());
    state = (solved: {...state.solved, d}, late: late ? {...state.late, d} : state.late, hinted: state.hinted);
    await ref.read(puzzleProgressStoreProvider).markSolved(d, late: late);
  }

  /// Kept on the phone, so leaving the day and coming back does not forget the hint.
  Future<void> markHinted(DateTime day) {
    state = (solved: state.solved, late: state.late, hinted: {...state.hinted, calendarDay(day)});
    return ref.read(puzzleProgressStoreProvider).markHinted(day);
  }

  bool wasHinted(DateTime day) => state.hinted.contains(calendarDay(day));
}

final puzzleControllerProvider = NotifierProvider.autoDispose.family<PuzzleController, PuzzleView, DateTime>(
  PuzzleController.new,
);
