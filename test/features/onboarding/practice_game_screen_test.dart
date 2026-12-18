import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/app/how_to_play_route.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/cosmetics/presentation/widgets/symbol_view.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/game/presentation/widgets/board_pointer.dart';
import 'package:suuuperxo/features/game/presentation/widgets/win_line.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/coached_game_screen.dart';
import 'package:suuuperxo/features/onboarding/presentation/screens/practice_game_screen.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';
import 'package:suuuperxo/l10n/generated/app_localizations_en.dart';
import 'package:suuuperxo/l10n/l10n.dart';

import '../../support/recording_analytics.dart';

/// O takes the centre board with (4, 2); X is sent back to it with (2, 4) and plays anywhere; O, sent to the
/// finished centre, plays a free move with (0, 0). Every practice lesson happens on the way.
const _everyLesson = [(4, 3), (3, 4), (4, 4), (4, 0), (0, 4), (4, 1), (1, 4), (4, 2), (2, 4), (0, 0)];

/// A legal game X wins in 27 moves.
const _xWins = [
  (2, 0), (0, 0), (0, 2), (2, 3), (3, 2), (2, 1), (1, 3), (3, 3), (3, 4), (4, 1), (1, 6), (6, 5), (5, 6), (6, 6), //
  (6, 8), (8, 2), (2, 4), (4, 2), (2, 8), (8, 1), (1, 0), (0, 7), (7, 1), (7, 0), (0, 6), (6, 0), (0, 4),
];

class _StatsStore extends MatchHistoryStore {
  final recorded = <MatchSummary>[];

  @override
  Future<void> record(MatchSummary summary) async => recorded.add(summary);

  @override
  Future<void> remove(String matchId) async {}

  @override
  Future<List<MatchSummary>> load() async => recorded;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  /// The practice game opened over a stand-in rules screen, as How to play opens it.
  Future<(SharedPreferences, ProviderContainer)> pumpPractice(
    WidgetTester tester, {
    MatchHistoryStore? stats,
    AppAnalytics? analytics,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        if (analytics != null) appAnalyticsProvider.overrideWithValue(analytics),
        if (stats != null) matchHistoryStoreProvider.overrideWithValue(stats),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: HowToPlayRoute.path,
      routes: [
        GoRoute(
          path: HowToPlayRoute.path,
          builder: (_, _) => const Scaffold(body: Text('RULES')),
        ),
        GoRoute(path: HowToPlayRoute.practice, builder: (_, _) => const PracticeGameScreen()),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pump();
    unawaited(router.push(HowToPlayRoute.practice));
    // The board's turn tint keeps animating, so step time instead of settling.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return (sp, container);
  }

  testWidgets('practice starts a fresh coached game, and Skip goes back without touching onboarding', (tester) async {
    final l10n = AppLocalizationsEn();
    final (sp, container) = await pumpPractice(tester);
    expect(find.text(l10n.coachOpeningTitle), findsOneWidget);
    expect(find.text(l10n.coachGoal), findsOneWidget);
    expect(container.read(gameControllerProvider).boards.every((b) => b.cells.every((c) => c.owner == null)), isTrue);

    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
    expect(find.text('RULES'), findsOneWidget);
    expect(sp.getBool(onboardingDoneKey), isNot(true));
  });

  testWidgets('your move says which board it sends the rival to, with an arrow, and locks the board', (tester) async {
    final l10n = AppLocalizationsEn();
    await pumpPractice(tester);
    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(l10n.coachTheyMustPlayIn('Ola', 'bottom')), findsOneWidget);
    expect(find.text(l10n.coachWhyYouSent('bottom', 'Ola')), findsOneWidget);
    expect(tester.widget<BoardPointer>(find.byType(BoardPointer)).from, (boardIdx: 0, cellIdx: 7));

    // Ola's turn: a tap on her board does nothing.
    await tester.tap(find.byKey(const ValueKey('b7c0')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.descendant(of: find.byKey(const ValueKey('b7c0')), matching: find.byType(SymbolView)), findsNothing);

    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('Ola waits for Next however long the tip takes to read', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(seconds: 30));
    expect(container.read(gameControllerProvider).currentPlayer, Player.playerTwo, reason: 'still waiting after 30 s');
    expect(find.text(l10n.coachTheyMustPlayIn('Ola', 'bottom')), findsOneWidget, reason: 'the tip is still up');
    expect(find.text(l10n.coachRivalWaiting), findsOneWidget, reason: 'Ola is waiting, not thinking');

    await tester.tap(find.text(l10n.coachNext));
    await tester.pump();
    expect(find.text(l10n.turnThinking), findsOneWidget);
    await tester.pump(CoachedGameScreen.botPause);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    expect(container.read(gameControllerProvider).currentPlayer, Player.playerOne);
    expect(find.text(l10n.coachHint), findsOneWidget, reason: 'your turn: the middle button is Hint again');
    expect(find.text(l10n.turnThinking), findsNothing, reason: 'Ola has answered, so she is not thinking');
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('while Ola waits, Undo takes back the move she is waiting to answer', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text(l10n.undoCountdown(5)));
    await tester.pump(const Duration(milliseconds: 50));
    final game = container.read(gameControllerProvider);
    expect(game.currentPlayer, Player.playerOne);
    expect(game.boards.every((b) => b.cells.every((c) => c.owner == null)), isTrue);
    expect(find.text(l10n.coachOpeningTitle), findsOneWidget);
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('Undo is for a mis-tap: it counts down after your move and then locks', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(l10n.undoCountdown(5)), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text(l10n.undo), findsOneWidget);
    await tester.tap(find.text(l10n.undo));
    await tester.pump(const Duration(milliseconds: 50));
    expect(container.read(gameControllerProvider).boards[0].cells[7].owner, Player.playerOne, reason: 'Undo locked');
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('once every rule has come up, practice offers a real game or more practice', (tester) async {
    final l10n = AppLocalizationsEn();
    final analytics = RecordingAnalytics();
    final (_, container) = await pumpPractice(tester, analytics: analytics);
    final controller = container.read(gameControllerProvider.notifier);
    // Ola waits for Next, so both sides can be played here; each position is shown, as in a real practice.
    for (final (i, (b, c)) in _everyLesson.indexed) {
      expect(find.text(l10n.coachDoneTitle), findsNothing, reason: 'not done before move ${i + 1}');
      controller.makeMove(b, c);
      await tester.pump();
      await tester.pump();
    }
    expect(find.text(l10n.coachDoneTitle), findsOneWidget);
    expect(find.text(l10n.coachDoneBody('Ola')), findsOneWidget);
    expect(find.text(l10n.coachHint), findsNothing, reason: 'the panel takes the place of the buttons');
    await tester.pump();
    expect(analytics.events.where((e) => e == 'practice_complete'), hasLength(1));
    expect(analytics.events.first, 'match_start classic untimed bot practice easy');

    // Keep practicing: the coach goes quiet and Ola answers by herself.
    await tester.tap(find.text(l10n.coachKeepPracticing));
    await tester.pump();
    expect(find.text(l10n.coachDoneTitle), findsNothing);
    expect(find.text(l10n.coachNext), findsNothing);
    final game = container.read(gameControllerProvider);
    final move = [for (var cell = 0; cell < 9; cell++) (game.nextBoardIndex!, cell)]
        .firstWhere((m) => game.boards[m.$1].cells[m.$2].owner == null);
    await tester.tap(find.byKey(ValueKey('b${move.$1}c${move.$2}')));
    await tester.pump(CoachedGameScreen.botPause);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    expect(container.read(gameControllerProvider).currentPlayer, Player.playerOne, reason: 'Ola did not wait');
    expect(tester.widget<BoardPointer>(find.byType(BoardPointer)).from, isNull, reason: 'no coach arrow');
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('if no board has finished, practice still offers to end after eight of your moves', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    final controller = container.read(gameControllerProvider.notifier);
    final repo = GameRepository();
    // Both sides spread out: each plays a move that leaves every small board open, sending the other side to the
    // emptiest board it can.
    int marks(GameState game, int board) => game.boards[board].cells.where((c) => c.owner != null).length;
    for (var move = 1; move <= 2 * CoachedGameScreen.practiceMoves; move++) {
      expect(find.text(l10n.coachDoneTitle), findsNothing, reason: 'not done before move $move');
      final game = container.read(gameControllerProvider);
      final open = [
        for (var b = 0; b < 9; b++)
          for (var c = 0; c < 9; c++)
            if (repo.isValidMove(game, b, c) &&
                repo.makeMove(game, b, c).boards.every((x) => x.status == BoardStatus.active))
              (b, c),
      ]..sort((x, y) => marks(game, x.$2).compareTo(marks(game, y.$2)));
      final (b, c) = open.first;
      controller.makeMove(b, c);
      await tester.pump();
      await tester.pump();
    }
    expect(container.read(gameControllerProvider).boards.every((b) => b.status == BoardStatus.active), isTrue);
    expect(find.text(l10n.coachDoneTitle), findsOneWidget);
    await tester.tap(find.text(l10n.coachKeepPracticing));
    await tester.pump();
    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('Play for real goes Home', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    final controller = container.read(gameControllerProvider.notifier);
    for (final (b, c) in _everyLesson) {
      controller.makeMove(b, c);
      await tester.pump();
      await tester.pump();
    }
    await tester.tap(find.text(l10n.coachPlayForReal));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('Hint rings a legal cell for the position you are in, in place of the arrow', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    // Let Ola answer, so her move has an arrow.
    await tester.tap(find.byKey(const ValueKey('b0c7')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text(l10n.coachNext));
    await tester.pump(CoachedGameScreen.botPause);
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
    await tester.pump();
    expect(container.read(gameControllerProvider).currentPlayer, Player.playerOne);
    expect(tester.widget<BoardPointer>(find.byType(BoardPointer)).from, isNotNull);

    await tester.tap(find.text(l10n.coachHint));
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
    await tester.pump();

    final pointer = tester.widget<BoardPointer>(find.byType(BoardPointer));
    final hint = pointer.hint;
    expect(hint, isNotNull);
    expect(GameRepository().isValidMove(container.read(gameControllerProvider), hint!.boardIdx, hint.cellIdx), isTrue);
    expect(pointer.from, isNull);

    await tester.tap(find.text(l10n.skip));
    await tester.pumpAndSettle();
  });

  testWidgets('a finished practice game offers the way back', (tester) async {
    final l10n = AppLocalizationsEn();
    final (_, container) = await pumpPractice(tester);
    // Play both sides, so the test does not wait on the bot.
    final controller = container.read(gameControllerProvider.notifier)..startGame();
    for (final (b, c) in _xWins) {
      controller.makeMove(b, c);
    }
    await tester.pump();
    expect(container.read(gameControllerProvider).result, GameResult.wonByPlayerOne);

    await tester.pump(winLineHold);
    // The celebration keeps animating, so step time instead of settling.
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(l10n.lockerBack));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('RULES'), findsOneWidget);
  });

  testWidgets('a practice game stays out of Stats', (tester) async {
    final stats = _StatsStore();
    final (_, container) = await pumpPractice(tester, stats: stats);
    // Ending the game is enough; a loss is the quickest way there.
    container.read(gameControllerProvider.notifier).timeOut();
    await tester.pump();
    expect(container.read(gameControllerProvider).result, isNot(GameResult.inProgress));
    await tester.pump(winLineHold);
    await tester.pump(const Duration(seconds: 2));
    expect(stats.recorded, isEmpty);
  });
}
