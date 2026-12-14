import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/rooms/application/room_controller.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/stats/data/match_history_store.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart' as stats;

import '../../support/recording_analytics.dart';
import 'fake_room_client.dart' show wireMatch;

void main() {
  late _RoomClient client;
  late ProviderContainer container;
  late RoomController controller;
  late RecordingAnalytics analytics;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    client = _RoomClient();
    analytics = RecordingAnalytics();
    container = ProviderContainer(
      overrides: [
        roomClientProvider.overrideWith((ref) async => client),
        appAnalyticsProvider.overrideWithValue(analytics),
      ],
    );
    await container.read(roomClientProvider.future);
    // Keep the auto-dispose family alive for the whole test, as a mounted screen would.
    container.listen(onlineRoomProvider('room'), (_, _) {});
    controller = container.read(onlineRoomProvider('room').notifier);
  });

  tearDown(() async {
    container.dispose();
    await client.rooms.close();
  });

  test('cached and older revisions cannot restore move input', () {
    client.emit(5, fromCache: true);
    expect(controller.view.canMove, isFalse);

    client.emit(4);
    expect(controller.view.snapshot?.revision, 5);
    expect(controller.view.canMove, isFalse);

    client.emit(5);
    expect(controller.view.canMove, isTrue);
  });

  test('an ambiguous retry reuses its command ID and waits for the confirmed revision', () async {
    client.emit(5);
    await controller.move(0, 4);
    expect(controller.view.canRetry, isTrue);
    expect(controller.view.canMove, isFalse);

    await controller.retry();
    expect(client.commands, [client.commands.first, client.commands.first]);
    expect(controller.view.canMove, isFalse);

    client.emit(6);
    expect(controller.view.canMove, isTrue);
    expect(controller.view.canRetry, isFalse);
  });

  group('an unconfirmed move', () {
    Player? owner() => controller.view.snapshot!.match!.game.boards[0].cells[4].owner;

    test('is on the board before the server answers, and survives a re-sent old snapshot', () async {
      client.emit(5);
      client.reply = Completer();
      final move = controller.move(0, 4);
      expect(owner(), Player.playerOne);
      expect(controller.view.snapshot!.match!.lastMove, (boardIdx: 0, cellIdx: 4));
      expect(controller.view.movePending, isTrue);
      expect(controller.view.canMove, isFalse);

      client.emit(5);
      expect(owner(), Player.playerOne);

      client.reply!.complete(const RoomReceipt(roomId: 'room', revision: 6, matchId: 'match', version: 2));
      await move;
      expect(owner(), Player.playerOne);

      // From here on only the server's board counts.
      client.emit(6, version: 2);
      expect(controller.view.movePending, isFalse);
      expect(owner(), isNull);
    });

    test('is taken back when the server refuses it', () async {
      client.emit(5);
      client.reply = Completer()..completeError(const RoomFailure('illegal_move'));
      await controller.move(0, 4);
      expect(owner(), isNull);
      expect(controller.view.movePending, isFalse);
      expect(controller.view.error, RoomError.unexpected);
      expect(controller.view.canMove, isTrue);
    });

    test('stays next to Retry when the reply is lost', () async {
      client.emit(5);
      await controller.move(0, 4);
      expect(controller.view.canRetry, isTrue);
      expect(owner(), Player.playerOne);
    });

    test('is never sent when the rules forbid it', () async {
      client.emit(5);
      await controller.move(0, 9);
      expect(client.commands, isEmpty);
      expect(controller.view.movePending, isFalse);
    });
  });

  group('Reset Rush', () {
    // X holds two cells of board 0 and must play there; O has a mark on board 4.
    final position = RoomMatch.fromWire(
      wireMatch(nextBoard: 0, resetRush: (moves: 3, resets: 0, decidedBy: null))..update(
        'board',
        (board) => {
          ...board as Map,
          'cells': _cells({0: 'X', 1: 'X', 36: 'O'}),
        },
      ),
    ).game;
    BoardStatus status(int board) => controller.view.snapshot!.match!.game.boards[board].status;
    Player? owner(int board, int cell) => controller.view.snapshot!.match!.game.boards[board].cells[cell].owner;

    test('an unconfirmed capture clears the open boards at once, as the server will', () async {
      client.emit(5, game: position, variant: GameVariant.resetRush);
      client.reply = Completer();
      final move = controller.move(0, 2);
      final game = controller.view.snapshot!.match!.game;
      expect(status(0), BoardStatus.wonByPlayerOne);
      expect(owner(4, 0), isNull, reason: 'board 4 was cleared');
      expect(game.resets, 1);
      expect(game.moveCount, 4);
      expect(game.nextBoardIndex, isNull, reason: 'O may restart anywhere');
      client.reply!.completeError(const RoomFailure('illegal_move'));
      await move;
    });

    test('a refused capture puts the cleared marks back', () async {
      client.emit(5, game: position, variant: GameVariant.resetRush);
      client.reply = Completer()..completeError(const RoomFailure('illegal_move'));
      await controller.move(0, 2);
      expect(controller.view.movePending, isFalse);
      expect(status(0), BoardStatus.active);
      expect(owner(4, 0), Player.playerTwo);
      expect(controller.view.snapshot!.match!.game.resets, 0);
      expect(controller.view.snapshot!.match!.game.moveCount, 3);
    });

    test('reconnecting mid-match restores the move and reset counts from the room', () {
      final midway = RoomMatch.fromWire(wireMatch(resetRush: (moves: 23, resets: 2, decidedBy: null))).game;
      client.emit(5, game: midway, variant: GameVariant.resetRush);
      controller.reconnect();
      expect(controller.view.fresh, isFalse);
      client.emit(6, game: midway, variant: GameVariant.resetRush);
      final game = controller.view.snapshot!.match!.game;
      expect(controller.view.fresh, isTrue);
      expect(controller.view.snapshot!.variant, GameVariant.resetRush);
      expect(game.variant, GameVariant.resetRush);
      expect(game.moveCount, 23);
      expect(game.resets, 2);
    });

    test('a majority win is recorded and reported as Reset Rush', () async {
      final won = RoomMatch.fromWire(
        wireMatch(
          boards: ['X', 'X', 'O', 'O', 'open', 'X', 'X', 'X', 'open'],
          winner: 'X',
          resetRush: (moves: 41, resets: 6, decidedBy: 'majority'),
        ),
      ).game;
      client.emit(
        5,
        game: won,
        variant: GameVariant.resetRush,
        outcome: const MatchOutcome(reason: MatchEndReason.majority, winner: Player.playerOne),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final saved = await MatchHistoryStore().load();
      expect(saved.single.variant, GameVariant.resetRush);
      expect(saved.single.moveCount, 41);
      expect(analytics.events.last, startsWith('match_end reset_rush untimed online private win 41'));
    });
  });

  group('stats recording', () {
    Future<List<stats.MatchSummary>> history() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return MatchHistoryStore().load();
    }

    test('records a finished match once per seat with the right outcome', () async {
      for (final (uid, reason, winner, expected) in [
        ('host', MatchEndReason.boardWin, Player.playerOne, stats.MatchOutcome.win),
        ('guest', MatchEndReason.boardWin, Player.playerOne, stats.MatchOutcome.loss),
        ('guest', MatchEndReason.resign, Player.playerTwo, stats.MatchOutcome.win),
        ('host', MatchEndReason.timeout, Player.playerTwo, stats.MatchOutcome.loss),
        ('guest', MatchEndReason.draw, null, stats.MatchOutcome.draw),
      ]) {
        SharedPreferences.setMockInitialValues({});
        client.seat = uid;
        client.emit(
          5,
          outcome: MatchOutcome(reason: reason, winner: winner),
        );
        client.emit(
          6,
          outcome: MatchOutcome(reason: reason, winner: winner),
        ); // re-emit
        final saved = await history();
        expect(saved.length, 1, reason: '$uid $reason');
        expect(saved.single.outcome, expected, reason: '$uid $reason');
        expect(saved.single.online, isTrue);
      }
    });

    test('a rematch (new match id) adds a second entry; expired matches are skipped', () async {
      const win = MatchOutcome(reason: MatchEndReason.boardWin, winner: Player.playerOne);
      client.emit(5, outcome: win);
      client.emit(6, outcome: win, matchId: 'match2');
      client.emit(
        7,
        outcome: const MatchOutcome(reason: MatchEndReason.expired, winner: null),
        matchId: 'match3',
      );
      expect((await history()).map((m) => m.matchId), ['match2', 'match']);
    });
  });

  group('analytics', () {
    test('a match starts once when first seen live, and ends once with this seat\'s result', () async {
      client.seat = 'guest';
      client.emit(4, fromCache: true);
      expect(analytics.events, isEmpty, reason: 'a cached snapshot may be stale');
      client
        ..emit(5)
        ..emit(6);
      const win = MatchOutcome(reason: MatchEndReason.resign, winner: Player.playerTwo);
      client
        ..emit(7, outcome: win)
        ..emit(8, outcome: win);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(analytics.events, [
        'match_start classic untimed online private',
        'match_end classic untimed online private win 0 resign boards=0-0',
      ]);
    });

    test('reopening a room mid-match does not start the match again', () {
      // As RoomMatch.fromWire builds it: two marks on the board, two moves played.
      final played = GameState.initial().copyWith(
        moveCount: 2,
        boards: [
          for (var b = 0; b < 9; b++)
            BoardState.initial().copyWith(
              cells: [
                for (var c = 0; c < 9; c++)
                  BoardState.initial().cells[c].copyWith(owner: b < 2 && c == 0 ? Player.playerOne : null),
              ],
            ),
        ],
      );
      client.emit(5, game: played);
      expect(analytics.events, isEmpty);
    });

    test('an expired match is not reported as ended', () async {
      client.emit(5, outcome: const MatchOutcome(reason: MatchEndReason.expired, winner: null));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(analytics.events.where((e) => e.startsWith('match_end')), isEmpty);
    });
  });
}

class _RoomClient implements RoomClient {
  final rooms = StreamController<RoomUpdate>.broadcast(sync: true);
  final commands = <String>[];

  /// Answers the next move when set, so a test can look at the board while it waits.
  Completer<RoomReceipt>? reply;
  String seat = 'host';

  @override
  String get uid => seat;

  @override
  Stream<RoomUpdate> watchRoom(String roomId) => rooms.stream;

  @override
  Future<RoomReceipt> submitMove({
    required String commandId,
    required String roomId,
    required String matchId,
    required int expectedVersion,
    required int board,
    required int cell,
  }) async {
    commands.add(commandId);
    if (reply case final reply?) return reply.future;
    if (commands.length == 1) throw const RoomFailure('unavailable');
    return const RoomReceipt(roomId: 'room', revision: 6, matchId: 'match', version: 2);
  }

  void emit(
    int revision, {
    bool fromCache = false,
    MatchOutcome? outcome,
    String matchId = 'match',
    int version = 1,
    GameState? game,
    GameVariant variant = GameVariant.classic,
  }) {
    rooms.add(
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
          variant: variant,
          match: RoomMatch(
            id: matchId,
            version: version,
            xUid: 'host',
            oUid: 'guest',
            deadlineMs: null,
            outcome: outcome,
            game: game ?? GameState.initial(),
            lastMove: null,
          ),
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 81 cells with the given marks, by index.
List<String?> _cells(Map<int, String> marks) => List.generate(81, (index) => marks[index]);
