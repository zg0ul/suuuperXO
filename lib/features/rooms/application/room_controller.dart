import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/ads/interstitial_controller.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/match_facts.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/rooms/application/room_providers.dart';
import 'package:suuuperxo/features/rooms/domain/room_client.dart';
import 'package:suuuperxo/features/rooms/domain/room_models.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart' as stats;
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';

enum RoomError {
  unavailable,
  invalidCode,
  expiredInvite,
  full,
  forbidden,
  tooManyAttempts,
  outOfDate,

  /// The room plays a variant this build does not have: the player needs to update the app.
  unsupportedVariant,

  /// The server cannot open a room of the chosen variant yet.
  variantUnavailable,

  /// The room no longer exists: the server removes closed rooms after a day.
  closed,
  unexpected;

  static RoomError from(Object failure) => switch (failure) {
    RoomFailure(code: 'unavailable' || 'deadline-exceeded' || 'network-request-failed' || 'cancelled') => unavailable,
    RoomFailure(code: 'invalid_code') => invalidCode,
    RoomFailure(code: 'expired_invite') => expiredInvite,
    RoomFailure(code: 'room_full') => full,
    RoomFailure(code: 'forbidden' || 'permission-denied' || 'unauthenticated' || 'user-disabled') => forbidden,
    RoomFailure(code: 'rate_limited') => tooManyAttempts,
    RoomFailure(code: 'stale_version' || 'deadline_passed') => outOfDate,
    RoomFailure(code: 'room_gone') => closed,
    RoomFailure(code: 'unsupported_variant') => unsupportedVariant,
    RoomFailure(code: 'unknown_variant') => variantUnavailable,
    _ => unexpected,
  };
}

typedef RoomViewState = ({
  /// The server's latest room, plus this player's own move while [movePending].
  RoomSnapshot? snapshot,
  bool movePending,
  bool fresh,
  bool busy,
  bool canRetry,
  bool canMove,
  RoomError? error,
  int? remainingSeconds,
});

extension RoomViewActions on RoomViewState {
  /// A new command may be sent: the snapshot is live and nothing is waiting for an answer.
  bool get canAct => fresh && !busy && !canRetry;
}

typedef _RoomAction = Future<RoomReceipt> Function(String commandId);

class RoomController extends Notifier<RoomViewState> {
  RoomController(this._roomId);

  final String _roomId;
  late RoomClient _client;
  final Stopwatch _clock = Stopwatch();
  StreamSubscription<RoomUpdate>? _subscription;
  Timer? _ticker;
  RoomSnapshot? _latest;

  /// The room with this player's move already on the board, until the server confirms or rejects it.
  RoomMatch? _optimistic;
  RoomError? _error;
  ({String id, _RoomAction action})? _unconfirmed;
  int? _receiptRevision;
  int? _serverTimeMs;
  int _subscriptionId = 0;
  bool _fresh = false;
  bool _sending = false;

  /// Matches whose start analytics has seen on this screen.
  final Set<String> _startsLogged = {};

  RoomViewState get view => state;

  @override
  RoomViewState build() {
    _client = ref.watch(roomClientProvider).requireValue;
    ref.onDispose(() {
      _subscriptionId++;
      unawaited(_subscription?.cancel());
      _ticker?.cancel();
    });
    _subscribe();
    return _view();
  }

  void reconnect() {
    _subscribe();
    _emit();
  }

  void _subscribe() {
    final subscriptionId = ++_subscriptionId;
    unawaited(_subscription?.cancel());
    _fresh = false;
    _serverTimeMs = null;
    _ticker?.cancel();
    _ticker = null;
    _subscription = _client
        .watchRoom(_roomId)
        .listen(
          (update) {
            if (_subscriptionId == subscriptionId) _receive(update);
          },
          onError: (Object error) {
            if (_subscriptionId != subscriptionId) return;
            _fresh = false;
            _error = RoomError.from(error);
            // A room that is gone can never be resumed, even if this phone missed it closing.
            if (_error == RoomError.closed && _client.activeRoomId == _roomId) unawaited(_clearActiveRoom());
            _emit();
          },
        );
  }

  void _receive(RoomUpdate update) {
    if (update.snapshot.revision < (_latest?.revision ?? 0)) return;
    _latest = update.snapshot;
    _track(update.snapshot);
    final confirmed = _latest?.match;
    if (confirmed?.id != _optimistic?.id || (confirmed?.version ?? 0) > (_optimistic?.version ?? 0)) _optimistic = null;
    _fresh = !update.fromCache;
    _logStart(update.snapshot);
    unawaited(_recordFinishedMatch(update.snapshot));
    if (_fresh && update.snapshot.phase == RoomPhase.closed && _client.activeRoomId == _roomId) {
      unawaited(_clearActiveRoom());
    }
    if (_fresh && _receiptRevision != null && update.snapshot.revision >= _receiptRevision!) {
      _receiptRevision = null;
    }
    if (_fresh && (_error == RoomError.unavailable || _error == RoomError.outOfDate) && _unconfirmed == null) {
      _error = null;
    }
    if (_latest?.phase == RoomPhase.playing && _latest?.match?.deadlineMs != null) {
      if (_fresh && _serverTimeMs == null && _ticker == null) {
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _emit());
        unawaited(_syncClock());
      }
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
    _emit();
  }

  /// Captures per match id, in the order the server's snapshots showed them (never this phone's unconfirmed move).
  /// A room opened mid-match has no known order, and the comeback achievement is then skipped, not guessed.
  final Map<String, CaptureTracker> _captures = {};

  void _track(RoomSnapshot room) {
    final match = room.match;
    final uid = _client.uid;
    if (match == null || (uid != match.xUid && uid != match.oUid)) return;
    _captures.putIfAbsent(match.id, () => CaptureTracker(match.playerFor(uid))).observe(match.game);
  }

  /// XP, coins and achievements for a match the server finished, once per match id: re-emitted and cached snapshots,
  /// reopening the room and the synced result doc pay nothing more, and a rematch has a new id. Never throws.
  void _reward(RoomMatch match, stats.MatchOutcome outcome) {
    try {
      final facts = MatchFacts.fromPosition(
        match.game,
        me: match.playerFor(_client.uid),
        opponent: OpponentKind.online,
        outcome: outcome,
        moveCount: match.game.moveCount,
        captures: _captures[match.id]?.captures,
      );
      ref
          .read(progressionProvider.notifier)
          .recordMatch(matchId: match.id, facts: facts, trust: RewardTrust.verifiedOnline);
    } on Object catch (e) {
      debugPrint('Rewards for online match ${match.id} failed: $e');
    }
  }

  /// A match counts as started when this player first sees it live with at most the opening move on the board,
  /// so reopening a room mid-match does not start it again.
  void _logStart(RoomSnapshot room) {
    final match = room.match;
    if (!_fresh || room.phase != RoomPhase.playing || match == null || _startsLogged.contains(match.id)) return;
    _startsLogged.add(match.id);
    if (match.game.moveCount > 1 || (_client.uid != match.xUid && _client.uid != match.oUid)) return;
    // Every match after a room's first is a rematch: a new match id in the same room.
    _matchesSeen++;
    ref.read(appAnalyticsProvider).matchStart(_analyticsMatch(room), rematch: _matchesSeen > 1);
  }

  int _matchesSeen = 0;

  static AnalyticsMatch _analyticsMatch(RoomSnapshot room) => AnalyticsMatch(
    variant: (room.variant ?? GameVariant.classic).wire,
    timeControl: TimeControl.fromTurnSeconds(room.turnSeconds).wire,
    opponent: AnalyticsOpponent.online,
    matchType: 'private',
  );

  /// Records this seat's result in Stats. recordOnce is idempotent per match id, so stream re-emits,
  /// cached snapshots and reopening the room never duplicate or re-date it; a rematch has a new id.
  Future<void> _recordFinishedMatch(RoomSnapshot room) async {
    final match = room.match;
    final outcome = match?.outcome;
    if (match == null || outcome == null || outcome.reason == MatchEndReason.expired) return;
    if (_client.uid != match.xUid && _client.uid != match.oUid) return;
    final me = match.playerFor(_client.uid);
    final result = switch (outcome.winner) {
      null => stats.MatchOutcome.draw,
      final winner when winner == me => stats.MatchOutcome.win,
      _ => stats.MatchOutcome.loss,
    };
    _reward(match, result);
    try {
      final isNew = await ref
          .read(matchHistoryStoreProvider)
          .recordOnce(
            stats.MatchSummary(
              matchId: match.id,
              completedAt: DateTime.now(),
              variant: room.variant ?? GameVariant.classic,
              timeControl: TimeControl.fromTurnSeconds(room.turnSeconds),
              bot: null,
              outcome: result,
              moveCount: match.game.moveCount,
              online: true,
            ),
          );
      if (!ref.mounted) return;
      ref.invalidate(matchHistoryProvider);
      // Counted once per match (recordOnce dedups re-emitted snapshots) toward the interstitial cap and analytics.
      if (!isNew) return;
      ref.read(interstitialControllerProvider).onMatchFinished();
      ref
          .read(appAnalyticsProvider)
          .matchEnd(
            _analyticsMatch(room),
            outcome: switch (result) {
              stats.MatchOutcome.win => AnalyticsOutcome.win,
              stats.MatchOutcome.loss => AnalyticsOutcome.loss,
              stats.MatchOutcome.draw => AnalyticsOutcome.draw,
            },
            moves: match.game.moveCount,
            resets: room.variant == GameVariant.resetRush ? match.game.resets : null,
            boardsWon: _boards(match, mine: true),
            boardsLost: _boards(match, mine: false),
            reason: switch (outcome.reason) {
              MatchEndReason.boardWin => AnalyticsEndReason.boardWin,
              MatchEndReason.majority => AnalyticsEndReason.majority,
              MatchEndReason.mostBoards => AnalyticsEndReason.mostBoards,
              MatchEndReason.draw => AnalyticsEndReason.draw,
              MatchEndReason.timeout => AnalyticsEndReason.timeout,
              MatchEndReason.resign => AnalyticsEndReason.resign,
              MatchEndReason.expired => null, // never reached: expired matches return above
            },
          );
    } on Exception {
      // Stats are best-effort and must never disturb the live room.
    }
  }

  int _boards(RoomMatch match, {required bool mine}) {
    final me = match.playerFor(_client.uid);
    final mark = (me == Player.playerOne) == mine ? BoardStatus.wonByPlayerOne : BoardStatus.wonByPlayerTwo;
    return match.game.boards.where((board) => board.status == mark).length;
  }

  Future<void> _clearActiveRoom() async {
    try {
      await _client.clearActiveRoom(_roomId);
    } on Exception {
      if (!ref.mounted) return;
      _error = RoomError.unexpected;
      _emit();
    }
  }

  Future<void> _syncClock() async {
    final subscriptionId = _subscriptionId;
    try {
      final serverTime = await _client.getRoomClock(_roomId);
      if (!ref.mounted || subscriptionId != _subscriptionId) return;
      _serverTimeMs = serverTime;
      _clock
        ..reset()
        ..start();
      _emit();
    } on Exception {
      if (!ref.mounted || subscriptionId != _subscriptionId) return;
      _fresh = false;
      _error = RoomError.unavailable;
      _ticker?.cancel();
      _ticker = null;
      _emit();
    }
  }

  Future<void> start() => _run((id) => _client.startMatch(commandId: id, roomId: _roomId));

  Future<void> move(int board, int cell) async {
    final match = _latest?.match;
    if (!view.canMove || match == null) return;
    final rules = ref.read(gameRepositoryProvider);
    if (!rules.isValidMove(match.game, board, cell)) return;
    // Shown at once so a tap never waits for the network; the server still decides, and a refusal takes it back.
    _optimistic = match.withUnconfirmedMove(rules.makeMove(match.game, board, cell), (boardIdx: board, cellIdx: cell));
    await _run(
      (id) => _client.submitMove(
        commandId: id,
        roomId: _roomId,
        matchId: match.id,
        expectedVersion: match.version,
        board: board,
        cell: cell,
      ),
    );
  }

  Future<void> resign() async {
    final match = _latest?.match;
    if (match == null) return;
    await _run((id) => _client.resign(commandId: id, roomId: _roomId, matchId: match.id));
  }

  Future<void> voteRematch({required bool accept}) async {
    final match = _latest?.match;
    final room = _latest;
    if (match == null || room == null) return;
    ref.read(appAnalyticsProvider).rematchVote(_analyticsMatch(room), accept: accept);
    await _run((id) => _client.voteRematch(commandId: id, roomId: _roomId, matchId: match.id, accept: accept));
  }

  Future<void> leave() => _run((id) => _client.leaveRoom(commandId: id, roomId: _roomId));

  Future<void> retry() async {
    final command = _unconfirmed;
    if (command != null && !_sending) await _send(command);
  }

  Future<void> _run(_RoomAction action) async {
    if (!_fresh || view.busy || _unconfirmed != null) return;
    await _send((id: newRoomCommandId(), action: action));
  }

  Future<void> _send(({String id, _RoomAction action}) command) async {
    _sending = true;
    _unconfirmed = command;
    _error = null;
    _emit();
    try {
      final receipt = await command.action(command.id);
      if (!ref.mounted) return;
      _unconfirmed = null;
      if (!_fresh || receipt.revision > (_latest?.revision ?? 0)) _receiptRevision = receipt.revision;
    } on Exception catch (failure) {
      if (!ref.mounted) return;
      _error = RoomError.from(failure);
      // A lost reply may still have been accepted, so that move stays on the board next to Retry.
      if (_error != RoomError.unavailable) {
        _unconfirmed = null;
        _optimistic = null;
      }
      if (_error == RoomError.outOfDate) reconnect();
    } finally {
      _sending = false;
      if (ref.mounted) _emit();
    }
  }

  void _emit() => state = _view();

  RoomViewState _view() {
    final match = _latest?.match;
    final deadline = match?.deadlineMs;
    final serverTime = _serverTimeMs;
    final turnSeconds = _latest?.turnSeconds;
    final remaining = deadline == null || serverTime == null || turnSeconds == null
        ? null
        : ((deadline - serverTime - _clock.elapsedMilliseconds) / 1000).ceil().clamp(0, turnSeconds);
    final busy = _sending || _receiptRevision != null;
    final optimistic = _optimistic;
    return (
      snapshot: optimistic == null ? _latest : _latest?.withMatch(optimistic),
      movePending: optimistic != null,
      fresh: _fresh,
      busy: busy,
      canRetry: !_sending && _unconfirmed != null,
      canMove:
          _fresh &&
          !busy &&
          _unconfirmed == null &&
          _latest?.phase == RoomPhase.playing &&
          match != null &&
          (deadline == null || remaining != null && remaining > 0) &&
          match.playerFor(_client.uid) == match.game.currentPlayer,
      error: _error,
      remainingSeconds: remaining,
    );
  }
}
