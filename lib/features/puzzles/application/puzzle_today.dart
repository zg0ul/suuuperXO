import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/progression_engine.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_progress.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_streak.dart';

/// Today by the phone's clock. The tabs stay built for as long as the app runs, so this moves on by itself at midnight
/// and when the app comes back to the front.
final puzzleTodayProvider = NotifierProvider<PuzzleToday, DateTime>(PuzzleToday.new);

class PuzzleToday extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = ref.watch(puzzleClockProvider)();
    final midnight = Timer(DateTime(now.year, now.month, now.day + 1).difference(now), ref.invalidateSelf);
    final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(() {
      midnight.cancel();
      lifecycle.dispose();
    });
    return calendarDay(now);
  }
}

/// True once today's puzzle is finished, with or without a hint. A hinted win is never "solved" in the progress, but
/// it is rewarded, and there is nothing left to do that day.
final todayPuzzleDoneProvider = Provider<bool>((ref) {
  final today = ref.watch(puzzleTodayProvider);
  return ref.watch(puzzleProgressProvider).solved.contains(today) ||
      ref.watch(progressionProvider).puzzleDays.contains(ProgressionEngine.dayKey(today));
});

final puzzleStreakProvider = Provider<int>(
  (ref) => ref.watch(puzzleProgressProvider).streak(ref.watch(puzzleTodayProvider)),
);
