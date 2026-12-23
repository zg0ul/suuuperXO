import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_controller.dart';
import 'package:suuuperxo/features/puzzles/application/puzzle_providers.dart';
import 'package:suuuperxo/features/puzzles/data/puzzle_progress_store.dart';
import 'package:suuuperxo/features/puzzles/domain/daily_puzzle.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_play.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_progress.dart';
import 'package:suuuperxo/features/puzzles/domain/puzzle_streak.dart';

/// The real search, called directly instead of on an isolate.
final PuzzleEngine directEngine = (
  generate: (day) async => generateDailyPuzzle(day),
  judge: (position, move, movesLeft) async => judgeMove(position, move, movesLeft),
  solution: (position, movesLeft) async => solutionMove(position, movesLeft),
);

void main() {
  final tuesday = DateTime(2026, 12, 15);
  late ProviderContainer container;
  late SharedPreferences prefs;
  late ProviderSubscription<PuzzleView> screen;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        puzzleEngineProvider.overrideWithValue(directEngine),
        puzzleReplyPauseProvider.overrideWithValue(Duration.zero),
        puzzleClockProvider.overrideWithValue(() => DateTime(2026, 12, 15, 9)),
      ],
    );
    addTearDown(container.dispose);
    screen = container.listen(puzzleControllerProvider(tuesday), (_, _) {});
    await container.read(dailyPuzzleProvider(tuesday).future);
  });

  PuzzleController controller() => container.read(puzzleControllerProvider(tuesday).notifier);
  PuzzleView view() => container.read(puzzleControllerProvider(tuesday));

  test('opens on the puzzle\'s position, with the opponent\'s last move marked', () {
    final puzzle = view().puzzle!;
    expect(view().phase, PuzzlePhase.yourMove);
    expect(view().movesLeft, puzzle.winIn);
    expect(view().lastMove, (boardIdx: puzzle.lastMove ~/ 9, cellIdx: puzzle.lastMove % 9));
    expect(view().game!.currentPlayer, Player.playerOne);
  });

  test('the winning line solves it, and the day counts toward the streak', () async {
    final puzzle = view().puzzle!;
    var position = puzzle.start;
    for (var left = puzzle.winIn; left > 0 && view().phase == PuzzlePhase.yourMove; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await controller().move(m ~/ 9, m % 9);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
      if (view().phase == PuzzlePhase.yourMove) expect(view().movesLeft, left - 1);
    }
    expect(view().phase, PuzzlePhase.solved);
    expect(container.read(puzzleProgressProvider).solved, {tuesday});
    expect(PuzzleProgressStore(prefs).solvedDays(), {tuesday}, reason: 'kept on the phone');
    expect(container.read(puzzleProgressProvider).streak(tuesday), 1);
  });

  test('a wrong first move is a miss that shows the escape, and Try again starts over', () async {
    final start = view().puzzle!.start;
    final winning = solutionMove(start, view().movesLeft);
    final wrong = start.moves().firstWhere((m) => m != winning);
    await controller().move(wrong ~/ 9, wrong % 9);
    expect(view().phase, PuzzlePhase.missed);
    expect(view().lastMove, isNot((boardIdx: wrong ~/ 9, cellIdx: wrong % 9)), reason: 'the escape is shown');
    expect(container.read(puzzleProgressProvider).solved, isEmpty);

    controller().retry();
    expect(view().phase, PuzzlePhase.yourMove);
    expect(view().movesLeft, view().puzzle!.winIn);
    expect(view().game!.boards[wrong ~/ 9].cells[wrong % 9].owner, isNull);
  });

  test('a hint rings the winning cell, and a win after it does not count', () async {
    final puzzle = view().puzzle!;
    final winning = solutionMove(puzzle.start, puzzle.winIn)!;
    await controller().showHint();
    expect(view().hint, (boardIdx: winning ~/ 9, cellIdx: winning % 9));
    expect(view().hintUsed, isTrue);

    var position = puzzle.start;
    for (var left = puzzle.winIn; left > 0 && view().phase == PuzzlePhase.yourMove; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await controller().move(m ~/ 9, m % 9);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
    }
    expect(view().phase, PuzzlePhase.solved);
    expect(container.read(puzzleProgressProvider).solved, isEmpty);
  });

  Future<void> playWinningLine() async {
    var position = view().puzzle!.start;
    for (var left = view().puzzle!.winIn; left > 0 && view().phase == PuzzlePhase.yourMove; left--) {
      final m = solutionMove(position, left)!;
      final judged = judgeMove(position, m, left);
      await controller().move(m ~/ 9, m % 9);
      position = position.copy()..play(m);
      if (judged.reply != null) position.play(judged.reply!);
    }
  }

  test('a hint stays taken after leaving the day and coming back', () async {
    await controller().showHint();
    expect(view().hintUsed, isTrue);

    // Stepping to another day, or going Home, drops the controller.
    screen.close();
    await container.pump();
    screen = container.listen(puzzleControllerProvider(tuesday), (_, _) {});
    expect(view().hint, isNull, reason: 'a fresh controller');
    expect(view().hintUsed, isTrue, reason: 'the hint was remembered');

    await playWinningLine();
    expect(view().phase, PuzzlePhase.solved);
    expect(container.read(puzzleProgressProvider).solved, isEmpty);
    expect(PuzzleProgressStore(prefs).solvedDays(), isEmpty);
  });

  test('the store never marks a hinted day solved, and a day solved before a hint stays solved', () async {
    final store = PuzzleProgressStore(prefs);
    await store.markHinted(DateTime(2026, 12, 14, 18));
    await store.markSolved(DateTime(2026, 12, 14));
    expect(store.hintedDays(), {DateTime(2026, 12, 14)});
    expect(store.solvedDays(), isEmpty);

    await store.markSolved(tuesday);
    await store.markHinted(tuesday);
    expect(store.solvedDays(), {tuesday});
  });

  test('a puzzle solved after its day turns green but never repairs the streak', () async {
    final notifier = container.read(puzzleProgressProvider.notifier);
    await notifier.markSolved(tuesday);
    await notifier.markSolved(DateTime(2026, 12, 14, 20));

    final monday = DateTime(2026, 12, 14);
    for (final (progress, from) in [
      (container.read(puzzleProgressProvider), 'this session'),
      ((container..invalidate(puzzleProgressProvider)).read(puzzleProgressProvider), 'the phone, after a restart'),
    ]) {
      expect(progress.resultOf(monday), PuzzleDayResult.solved, reason: from);
      expect(progress.streak(tuesday), 1, reason: from);
    }
  });

  test('a puzzle finished before its day, after the clock moved back, does not count either', () async {
    final wednesday = DateTime(2026, 12, 16);
    await container.read(puzzleProgressProvider.notifier).markSolved(wednesday);
    final progress = container.read(puzzleProgressProvider);
    expect(progress.resultOf(wednesday), PuzzleDayResult.solved);
    expect(progress.streak(wednesday), 0);
  });

  test('days solved before late solves were recorded still count', () async {
    await prefs.setStringList(PuzzleProgressStore.solvedKey, ['2026-12-14', '2026-12-15']);
    container.invalidate(puzzleProgressProvider);
    expect(container.read(puzzleProgressProvider).streak(tuesday), 2);
  });

  test('a day reads as solved, hinted or open', () async {
    await container.read(puzzleProgressProvider.notifier).markHinted(DateTime(2026, 12, 14, 9));
    final progress = container.read(puzzleProgressProvider);
    expect(progress.resultOf(DateTime(2026, 12, 14)), PuzzleDayResult.hinted);
    expect(progress.resultOf(tuesday), PuzzleDayResult.open);
  });

  test('an illegal tap does nothing', () async {
    final start = view().puzzle!.start;
    final before = view().lastMove;
    final illegal = List<int>.generate(81, (i) => i).firstWhere((m) => !start.moves().contains(m));
    await controller().move(illegal ~/ 9, illegal % 9);
    expect(view().phase, PuzzlePhase.yourMove);
    expect(view().lastMove, before);
    expect(view().movesLeft, view().puzzle!.winIn);
  });

  test('streaks count days in a row, and survive until the end of the next day', () {
    DateTime d(int day) => DateTime(2026, 12, day);
    expect(puzzleStreak({d(13), d(14), d(15)}, d(15)), 3);
    expect(puzzleStreak({d(13), d(14)}, d(15)), 2, reason: 'today is still open');
    expect(puzzleStreak({d(13)}, d(15)), 0);
    expect(puzzleStreak({DateTime(2027, 3, 27), DateTime(2027, 3, 28)}, DateTime(2027, 3, 28, 23)), 2);
  });

  test('a stored list that is not a list of dates reads as nothing solved', () async {
    await prefs.setString(PuzzleProgressStore.solvedKey, 'oops');
    expect(PuzzleProgressStore(prefs).solvedDays(), isEmpty);
    await prefs.setStringList(PuzzleProgressStore.solvedKey, ['2026-12-14', 'nope']);
    expect(PuzzleProgressStore(prefs).solvedDays(), {DateTime(2026, 12, 14)});
  });
}
