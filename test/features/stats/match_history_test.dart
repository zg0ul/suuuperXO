import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/screens/stats_screen.dart';
import 'package:suuuperxo/l10n/l10n.dart';

MatchSummary summary(String id, MatchOutcome outcome, {BotDifficulty? bot}) =>
    MatchSummary(matchId: id, completedAt: DateTime(2026, 12, 1), bot: bot, outcome: outcome, moveCount: 20);

/// Plays the first valid move for whoever is on turn until the game ends (or [stopAfter] moves).
void play(ProviderContainer c, {int? stopAfter}) {
  final repo = GameRepository();
  final ctrl = c.read(gameControllerProvider.notifier);
  var n = 0;
  while (c.read(gameControllerProvider).result == GameResult.inProgress && n != stopAfter) {
    final s = c.read(gameControllerProvider);
    final move = [
      for (var b = 0; b < 9; b++)
        for (var i = 0; i < 9; i++)
          if (repo.isValidMove(s, b, i)) (b, i),
    ].first;
    ctrl.makeMove(move.$1, move.$2);
    n++;
  }
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('MatchHistoryStore', () {
    test('round-trips and replaces by matchId', () async {
      final store = MatchHistoryStore();
      await store.record(summary('a', MatchOutcome.win, bot: BotDifficulty.hard));
      await store.record(summary('b', MatchOutcome.draw));
      await store.record(summary('a', MatchOutcome.loss, bot: BotDifficulty.hard));
      final list = await store.load();
      expect(list.map((m) => m.matchId), ['a', 'b']);
      expect(list.first.outcome, MatchOutcome.loss);
      expect(list.first.bot, BotDifficulty.hard);
      expect(list.last.bot, isNull);
    });

    test('decodes entries stored before online stats as not online', () {
      final old = MatchSummary.fromJson({
        'matchId': 'x',
        'completedAt': '2026-12-01T00:00:00.000',
        'mode': 'classic',
        'bot': null,
        'outcome': 'win',
        'moveCount': 3,
      });
      expect(old.online, isFalse);
      expect(MatchSummary.fromJson(old.toJson()).online, isFalse);
    });

    test('reads entries stored before variants: mode speed means Classic with a 15 s clock', () {
      final old = MatchSummary.fromJson({
        'matchId': 'a',
        'completedAt': '2026-12-01T00:00:00.000',
        'mode': 'speed',
        'bot': null,
        'outcome': 'win',
        'moveCount': 30,
      });
      expect(old.variant, GameVariant.classic);
      expect(old.timeControl, TimeControl.speed);
    });

    test('writes the old mode name too, so an older build can still read the entry', () {
      final json = MatchSummary(
        matchId: 'r',
        completedAt: DateTime.utc(2026, 12, 2),
        variant: GameVariant.resetRush,
        bot: null,
        outcome: MatchOutcome.draw,
        moveCount: 90,
      ).toJson();
      expect(json['mode'], 'classic');
      expect(json['variant'], 'reset_rush');
      expect(MatchSummary.fromJson(json).variant, GameVariant.resetRush);
    });

    test('an entry from a newer app is skipped, not the whole history', () async {
      SharedPreferences.setMockInitialValues({
        MatchHistoryStore.key: jsonEncode([
          summary('kept', MatchOutcome.win).toJson(),
          {...summary('future', MatchOutcome.win).toJson(), 'variant': 'vanishing_xo'},
        ]),
      });
      expect((await MatchHistoryStore().load()).map((m) => m.matchId), ['kept']);
    });

    test('recordOnce keeps the first entry for a matchId', () async {
      final store = MatchHistoryStore();
      await store.recordOnce(summary('a', MatchOutcome.win));
      await store.recordOnce(summary('b', MatchOutcome.loss));
      await store.recordOnce(summary('a', MatchOutcome.loss));
      final list = await store.load();
      expect(list.map((m) => m.matchId), ['b', 'a']);
      expect(list.last.outcome, MatchOutcome.win);
    });

    test('keeps only the latest 100', () async {
      final store = MatchHistoryStore();
      await Future.wait([for (var i = 0; i < 105; i++) store.record(summary('m$i', MatchOutcome.win))]);
      final list = await store.load();
      expect(list, hasLength(100));
      expect(list.first.matchId, 'm104');
      expect(list.last.matchId, 'm5');
    });
  });

  group('GameController recording', () {
    late ProviderContainer container;
    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    test('does not record same-device games', () async {
      container.read(gameControllerProvider.notifier).startGame();
      play(container);
      await settle();
      expect(await MatchHistoryStore().load(), isEmpty);
    });

    test('records bot games with their difficulty and outcome', () async {
      container.read(gameControllerProvider.notifier).startGame(bot: BotDifficulty.easy);
      play(container); // bot replies arrive stale, so this drives both sides synchronously
      await settle();
      final list = await MatchHistoryStore().load();
      expect(list, hasLength(1));
      expect(list.single.bot, BotDifficulty.easy);
      expect(list.single.moveCount, greaterThan(8));
      final expected = switch (container.read(gameControllerProvider).result) {
        GameResult.wonByPlayerOne => MatchOutcome.win,
        GameResult.wonByPlayerTwo => MatchOutcome.loss,
        _ => MatchOutcome.draw,
      };
      expect(list.single.outcome, expected);
    });

    test('does not record on mid-game undo', () async {
      final ctrl = container.read(gameControllerProvider.notifier)..startGame(bot: BotDifficulty.easy);
      play(container, stopAfter: 3);
      ctrl.undoMove();
      await settle();
      expect(await MatchHistoryStore().load(), isEmpty);
    });

    test('undo after finish removes the summary; finishing again records exactly one', () async {
      final ctrl = container.read(gameControllerProvider.notifier)..startGame(bot: BotDifficulty.easy);
      play(container);
      await settle();
      ctrl.undoMove();
      await settle();
      expect(await MatchHistoryStore().load(), isEmpty);
      play(container);
      await settle();
      expect(await MatchHistoryStore().load(), hasLength(1));
    });

    test('a new game gets a new matchId', () async {
      final ctrl = container.read(gameControllerProvider.notifier)..startGame(bot: BotDifficulty.easy);
      play(container);
      ctrl.startGame(bot: BotDifficulty.easy);
      play(container);
      await settle();
      expect(await MatchHistoryStore().load(), hasLength(2));
    });
  });

  group('StatsScreen', () {
    Future<void> pumpStats(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 1600); // tall enough that ListView builds every row
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatsScreen(),
          ),
        ),
      );
      await tester.runAsync(settle);
      await tester.pump();
    }

    testWidgets('labels online matches and counts them in totals', (tester) async {
      SharedPreferences.setMockInitialValues({
        MatchHistoryStore.key: jsonEncode([
          MatchSummary(
            matchId: 'o',
            completedAt: DateTime(2026, 12, 1),
            bot: null,
            outcome: MatchOutcome.win,
            moveCount: 12,
            online: true,
          ).toJson(),
        ]),
      });
      await pumpStats(tester);
      expect(find.text('Online · Friend'), findsOneWidget);
      expect(find.text('Same Device'), findsNothing);
      expect(find.text('100%'), findsOneWidget);
    });

    testWidgets('shows the empty state with no data', (tester) async {
      await pumpStats(tester);
      expect(find.text('No games yet'), findsOneWidget);
      expect(find.text('Games Played'), findsNothing);
    });

    testWidgets('shows real totals and recent matches', (tester) async {
      await tester.runAsync(() async {
        final store = MatchHistoryStore();
        await store.record(summary('1', MatchOutcome.win, bot: BotDifficulty.hard));
        await store.record(summary('2', MatchOutcome.win));
        await store.record(summary('3', MatchOutcome.loss, bot: BotDifficulty.easy));
        await store.record(summary('4', MatchOutcome.draw));
      });
      await pumpStats(tester);
      expect(find.text('No games yet'), findsNothing);
      expect(find.text('50%'), findsOneWidget); // 2 wins of 4
      // games 4, wins 2, losses 1, draws 1
      // Inside the list: the level badge above it shows a "1" of its own.
      Finder inList(String text) => find.descendant(of: find.byType(ListView), matching: find.text(text));
      expect(inList('4'), findsOneWidget);
      expect(inList('2'), findsOneWidget);
      expect(inList('1'), findsNWidgets(2));
      expect(find.text('Bot (Hard)'), findsOneWidget);
      expect(find.text('Bot (Easy)'), findsOneWidget);
      expect(find.text('Same Device'), findsNWidgets(2));
      expect(find.text('Draw'), findsOneWidget);
    });
  });
}
