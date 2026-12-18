import 'dart:isolate';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/data/puzzle_progress_store.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';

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

/// Days solved without a hint.
final puzzleProgressProvider = NotifierProvider<PuzzleProgressNotifier, Set<DateTime>>(PuzzleProgressNotifier.new);

class PuzzleProgressNotifier extends Notifier<Set<DateTime>> {
  @override
  Set<DateTime> build() => ref.watch(puzzleProgressStoreProvider).solvedDays();

  /// Ignored for a day with a hint, even one taken on an earlier visit.
  Future<void> markSolved(DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    final store = ref.read(puzzleProgressStoreProvider);
    if (state.contains(d) || store.hintedDays().contains(d)) return;
    state = {...state, d};
    await store.markSolved(d);
  }

  /// Kept on the phone, so leaving the day and coming back does not forget the hint.
  Future<void> markHinted(DateTime day) => ref.read(puzzleProgressStoreProvider).markHinted(day);

  bool wasHinted(DateTime day) =>
      ref.read(puzzleProgressStoreProvider).hintedDays().contains(DateTime(day.year, day.month, day.day));
}

final puzzleControllerProvider = NotifierProvider.autoDispose.family<PuzzleController, PuzzleView, DateTime>(
  PuzzleController.new,
);
