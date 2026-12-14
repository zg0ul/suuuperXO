import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/app/app_settings_provider.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/game/presentation/providers/game_controller.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/achievements.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart' as stats;
import 'package:suuuperxo/features/stats/domain/online_results_source.dart';

import '../../support/recording_analytics.dart';
import 'scripted_games.dart';

final _now = DateTime(2026, 12, 15, 18);

/// Every position of a scripted game, from the start.
List<GameState> _positions(List<ScriptedMove> moves) {
  final repo = GameRepository();
  final out = [GameState.initial()];
  for (final m in moves) {
    out.add(repo.makeMove(out.last, m.boardIdx, m.cellIdx));
  }
  return out;
}

void main() {
  late SharedPreferences prefs;
  late RecordingAnalytics analytics;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    analytics = RecordingAnalytics();
  });

  group('local games', () {
    late ProviderContainer container;
    late GameController controller;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          appAnalyticsProvider.overrideWithValue(analytics),
          progressionClockProvider.overrideWithValue(() => _now),
        ],
      );
      addTearDown(container.dispose);
      controller = container.read(gameControllerProvider.notifier);
    });

    ProgressionState progress() => container.read(progressionProvider);

    /// Plays every move of [moves] itself, the bot's included: a waiting bot never answers on its own.
    Future<void> play(List<ScriptedMove> moves) async {
      for (final m in moves) {
        controller.makeMove(m.boardIdx, m.cellIdx);
      }
      await pumpEventQueue();
    }

    test('a bot win pays once its history is saved, with achievements from the replay', () async {
      controller.startGame(bot: BotDifficulty.hard, botWaits: true);
      final eventId = controller.rewardEventId;
      await play(comebackWin);
      expect(container.read(gameControllerProvider).result, GameResult.wonByPlayerOne);
      final report = container.read(rewardReportProvider(eventId))!;
      expect(report.achievements, [AchievementIds.firstVictory, AchievementIds.comeback]);
      expect(report.xp, 39 + 20 + 60);
      expect(progress().matches.single.trust, RewardTrust.offline);
    });

    test('undoing the last move and finishing again pays nothing more', () async {
      controller.startGame();
      await play(flawlessCenterWin);
      final xp = progress().xp;
      expect(xp, greaterThan(0));
      controller.undoMove();
      final last = flawlessCenterWin.last;
      controller.makeMove(last.boardIdx, last.cellIdx);
      await pumpEventQueue();
      expect(container.read(gameControllerProvider).result, GameResult.wonByPlayerOne);
      expect(progress().xp, xp);
    });

    test('Play again is a new match and pays again', () async {
      controller.startGame(bot: BotDifficulty.medium, botWaits: true);
      await play(flawlessCenterWin);
      final first = progress().xp;
      controller.resetGame();
      await play(flawlessCenterWin);
      expect(progress().xp, first + 30, reason: 'the base reward only: its achievements are already unlocked');
    });

    test('a same-device game pays 10 XP and no coins, and unlocks nothing', () async {
      controller.startGame();
      await play(flawlessCenterWin);
      expect((progress().xp, progress().coins), (10, 0));
      expect(progress().achievements, isEmpty);
    });

    test('a practice game pays nothing', () async {
      controller.startGame(bot: BotDifficulty.easy, botWaits: true, countsInStats: false);
      await play(flawlessCenterWin);
      expect(progress().xp, 0);
      expect(progress().matches, isEmpty);
    });
  });

  group('online rooms', () {
    late _RoomClient client;
    late ProviderContainer container;

    ProviderContainer open() {
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          roomClientProvider.overrideWith((ref) async => client),
          appAnalyticsProvider.overrideWithValue(analytics),
          progressionClockProvider.overrideWithValue(() => _now),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    Future<RoomController> watch(ProviderContainer c) async {
      await c.read(roomClientProvider.future);
      c.listen(onlineRoomProvider('room'), (_, _) {});
      return c.read(onlineRoomProvider('room').notifier);
    }

    setUp(() async {
      client = _RoomClient();
      container = open();
      await watch(container);
    });

    tearDown(() async => client.rooms.close());

    ProgressionState progress([ProviderContainer? c]) => (c ?? container).read(progressionProvider);

    const hostWins = MatchOutcome(reason: MatchEndReason.boardWin, winner: Player.playerOne);

    test('pays the server-finished match once across re-emits, cached copies and reconnects', () async {
      final end = _positions(flawlessCenterWin).last;
      client
        ..emit(5, game: end, outcome: hostWins, fromCache: true)
        ..emit(5, game: end, outcome: hostWins)
        ..emit(6, game: end, outcome: hostWins);
      await pumpEventQueue();
      final xp = progress().xp;
      // Online win, then first_victory, center_stage, friend_win and flawless from the final board.
      expect(xp, 40 + 20 + 20 + 30 + 50);
      expect(progress().matches.single.trust, RewardTrust.verifiedOnline);

      container.read(onlineRoomProvider('room').notifier).reconnect();
      client.emit(7, game: end, outcome: hostWins);
      await pumpEventQueue();
      expect(progress().xp, xp);

      // The app restarts and the room is opened again.
      final reopened = open();
      await watch(reopened);
      client.emit(8, game: end, outcome: hostWins);
      await pumpEventQueue();
      expect(progress(reopened).xp, xp);

      // The same result arrives again from the server's results.
      final sync = reopened
          .read(progressionProvider.notifier)
          .recordOnlineResult(
            OnlineResult(
              matchId: 'match',
              completedAt: _now,
              outcome: stats.MatchOutcome.win,
              turnSeconds: null,
              moveCount: end.moveCount,
            ),
          );
      expect(sync, isNull);
    });

    test('a rematch has a new match id and pays again', () async {
      final end = _positions(flawlessCenterWin).last;
      client.emit(5, game: end, outcome: hostWins);
      await pumpEventQueue();
      final first = progress().xp;
      client.emit(6, game: end, outcome: hostWins, matchId: 'match2');
      await pumpEventQueue();
      expect(progress().xp, first + 40);
    });

    test('a match watched from the first move knows its capture order: comeback', () async {
      final positions = _positions(comebackWin);
      var revision = 1;
      for (final p in positions) {
        client.emit(revision++, game: p, outcome: identical(p, positions.last) ? hostWins : null, version: revision);
      }
      await pumpEventQueue();
      expect(progress().achievements.keys, contains(AchievementIds.comeback));
    });

    test('a room opened mid-match does not guess the order', () async {
      final positions = _positions(comebackWin);
      // First seen after both of the friend's captures.
      final seen = positions.sublist(47);
      var revision = 1;
      for (final p in seen) {
        client.emit(revision++, game: p, outcome: identical(p, seen.last) ? hostWins : null, version: revision);
      }
      await pumpEventQueue();
      expect(progress().achievements.keys, isNot(contains(AchievementIds.comeback)));
      expect(progress().achievements.keys, contains(AchievementIds.firstVictory));
    });

    test('the loser is paid a loss; an expired or too-short match pays nothing', () async {
      client.seat = 'guest';
      final end = _positions(flawlessCenterWin).last;
      client.emit(5, game: end, outcome: hostWins);
      await pumpEventQueue();
      expect((progress().xp, progress().coins), (16, 3));

      client.emit(
        6,
        matchId: 'expired',
        game: end,
        outcome: const MatchOutcome(reason: MatchEndReason.expired, winner: null),
      );
      client.emit(
        7,
        matchId: 'resigned',
        game: _positions(flawlessCenterWin.take(4).toList()).last,
        outcome: const MatchOutcome(reason: MatchEndReason.resign, winner: Player.playerTwo),
      );
      await pumpEventQueue();
      expect((progress().xp, progress().coins, progress().wins), (16, 3, 0));
    });
  });
}

class _RoomClient implements RoomClient {
  final rooms = StreamController<RoomUpdate>.broadcast(sync: true);
  String seat = 'host';

  @override
  String get uid => seat;

  @override
  String? get activeRoomId => null;

  @override
  Stream<RoomUpdate> watchRoom(String roomId) => rooms.stream;

  void emit(
    int revision, {
    bool fromCache = false,
    MatchOutcome? outcome,
    String matchId = 'match',
    int version = 1,
    GameState? game,
  }) => rooms.add(
    RoomUpdate(
      fromCache: fromCache,
      snapshot: RoomSnapshot(
        id: 'room',
        revision: revision,
        phase: outcome == null ? RoomPhase.playing : RoomPhase.finished,
        hostUid: 'host',
        guestUid: 'guest',
        turnSeconds: null,
        inviteCode: 'ABCDEFGH',
        createdAtMs: 0,
        rematchVotes: const [],
        match: RoomMatch(
          id: matchId,
          version: version,
          xUid: 'host',
          oUid: 'guest',
          deadlineMs: null,
          outcome: outcome,
          game: (game ?? GameState.initial()).copyWith(isOnline: true),
          lastMove: null,
        ),
      ),
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
