import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';

import '../../support/recording_analytics.dart';

final PuzzleEngine _directEngine = (
  generate: (day) async => generateDailyPuzzle(day),
  judge: (position, move, movesLeft) async => judgeMove(position, move, movesLeft),
  solution: (position, movesLeft) async => solutionMove(position, movesLeft),
);

void main() {
  final tuesday = DateTime(2026, 12, 15);
  final monday = DateTime(2026, 12, 14);
  late ProviderContainer container;
  late RecordingAnalytics analytics;
  late ProviderSubscription<PuzzleView> screen;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    analytics = RecordingAnalytics();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        appAnalyticsProvider.overrideWithValue(analytics),
        puzzleEngineProvider.overrideWithValue(_directEngine),
        puzzleReplyPauseProvider.overrideWithValue(Duration.zero),
        puzzleClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 9)),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> open(DateTime day) async {
    screen = container.listen(puzzleControllerProvider(day), (_, _) {});
    await container.read(dailyPuzzleProvider(day).future);
    container.read(puzzleControllerProvider(day));
  }

  Future<void> leave() async {
    screen.close();
    await container.pump();
  }

  Future<void> solve(DateTime day) async {
    final controller = container.read(puzzleControllerProvider(day).notifier);
    PuzzleView view() => container.read(puzzleControllerProvider(day));
    var position = view().puzzle!.start;
    for (var left = view().movesLeft; left > 0 && view().phase == PuzzlePhase.yourMove; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await controller.move(m ~/ 9, m % 9);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
    }
    expect(view().phase, PuzzlePhase.solved);
  }

  int winIn(DateTime day) => container.read(dailyPuzzleProvider(day)).value!.winIn;

  test('opening a puzzle logs puzzle_start once; trying again does not', () async {
    await open(tuesday);
    container.read(puzzleControllerProvider(tuesday).notifier).retry();
    expect(analytics.events, ['puzzle_start ${winIn(tuesday)} true']);
  });

  test("today's first solve logs puzzle_solved and pays 25 XP + 8 coins; a revisit logs and pays nothing", () async {
    await open(tuesday);
    await solve(tuesday);
    final n = winIn(tuesday);
    expect(analytics.events, ['puzzle_start $n true', 'puzzle_solved $n true false']);
    expect((container.read(progressionProvider).xp, container.read(coinBalanceProvider)), (25, 8));
    final eventId = container.read(puzzleControllerProvider(tuesday).notifier).rewardEventId;
    expect(container.read(rewardReportProvider(eventId))!.xp, 25);

    await leave();
    analytics.events.clear();
    await open(tuesday);
    await solve(tuesday);
    expect(analytics.events, ['puzzle_start $n true'], reason: 'an already-solved day is not solved again');
    expect(container.read(progressionProvider).xp, 25);
  });

  test('a solve after a hint is logged as hinted and pays 10 XP, no coins; revisiting pays nothing', () async {
    await open(tuesday);
    await container.read(puzzleControllerProvider(tuesday).notifier).showHint();
    await solve(tuesday);
    expect(analytics.events.last, 'puzzle_solved ${winIn(tuesday)} true true');
    expect((container.read(progressionProvider).xp, container.read(coinBalanceProvider)), (10, 0));

    await leave();
    analytics.events.clear();
    await open(tuesday);
    await solve(tuesday);
    expect(analytics.events.where((e) => e.startsWith('puzzle_solved')), isEmpty);
    expect(container.read(progressionProvider).xp, 10);
  });

  test("an earlier day's puzzle pays 5 XP", () async {
    await open(monday);
    await solve(monday);
    expect(analytics.events.last, 'puzzle_solved ${winIn(monday)} false false');
    expect((container.read(progressionProvider).xp, container.read(coinBalanceProvider)), (5, 0));
  });
}
