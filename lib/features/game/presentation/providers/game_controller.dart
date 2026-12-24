import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:suuuperxo/core/telemetry/app_analytics.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/match_setup.dart';
import 'package:suuuperxo/features/game/domain/match/time_control.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';
import 'package:suuuperxo/features/progression/application/progression_controller.dart';
import 'package:suuuperxo/features/progression/domain/progression_state.dart';
import 'package:suuuperxo/features/stats/domain/match_summary.dart';
import 'package:suuuperxo/features/stats/presentation/providers/match_history_provider.dart';

part 'game_controller.g.dart';

/// The bot always plays O (player two); the human moves first.
const botPlayer = Player.playerTwo;

// keepAlive: setup configures the game with ref.read before navigating, so an
// auto-disposed controller would drop the mode and bot before the game screen listens.
@Riverpod(keepAlive: true)
class GameController extends _$GameController {
  final List<({int boardIdx, int cellIdx})> _moveHistory = [];
  BotDifficulty? _bot;
  TimeControl _timeControl = const TimeControl.untimed();
  DateTime _startedAt = DateTime.now();
  Duration _botPause = _botMinDelay;
  bool _botWaits = false;
  bool _countsInStats = true;
  int _playerMoves = 0;
  String _matchId = _newMatchId();
  bool _timedOut = false;

  /// The match whose end analytics has seen, so an undo and a second finish never count twice.
  String? _endLogged;

  static String _newMatchId() => DateTime.now().microsecondsSinceEpoch.toString();

  /// Minimum bot "thinking" time so instant replies don't feel jarring.
  static const _botMinDelay = Duration(milliseconds: 450);

  @override
  GameState build() {
    return GameState.initial();
  }

  /// [botPause] is the least time the bot takes to answer. With [botWaits] the bot does not answer until
  /// [letBotPlay], so the practice game can let the player read the coach first. A game that is not
  /// [countsInStats], like practice, is never recorded.
  void startGame({
    GameVariant variant = GameVariant.classic,
    TimeControl timeControl = const TimeControl.untimed(),
    BotDifficulty? bot,
    Duration botPause = _botMinDelay,
    bool botWaits = false,
    bool countsInStats = true,
  }) {
    _bot = bot;
    _timeControl = timeControl;
    _botPause = botPause;
    _botWaits = botWaits;
    _countsInStats = countsInStats;
    _matchId = _newMatchId();
    _moveHistory.clear();
    _timedOut = false;
    _startedAt = DateTime.now();
    state = GameState.initial(variant: variant);
    _logStart();
  }

  /// The choices this match was started with.
  MatchSetup get setup => MatchSetup(
    variant: state.variant,
    timeControl: _timeControl,
    opponent: _bot == null ? OpponentKind.sameDevice : OpponentKind.bot,
    matchType: _countsInStats ? MatchType.casual : MatchType.practice,
    bot: _bot,
  );

  bool get vsBot => _bot != null;

  /// True while the bot owns the turn; the board should ignore taps.
  bool get isBotTurn => _bot != null && state.currentPlayer == botPlayer && state.result == GameResult.inProgress;

  void makeMove(int boardIndex, int cellIndex) {
    final repo = ref.read(gameRepositoryProvider);
    if (!repo.isValidMove(state, boardIndex, cellIndex)) return;
    if (!isBotTurn) _playerMoves++;
    _moveHistory.add((boardIdx: boardIndex, cellIdx: cellIndex));
    state = repo.makeMove(state, boardIndex, cellIndex);
    if (state.result != GameResult.inProgress) {
      _logEnd();
      unawaited(_recordResult());
    }
    if (isBotTurn && !_botWaits) unawaited(_playBotTurn());
  }

  /// Counts moves made by a person (not the bot), across games. It never goes back, not even on undo, so a
  /// screen can key the undo window to it.
  int get playerMoves => _playerMoves;

  /// Stops the bot waiting for [letBotPlay] for the rest of this game, and answers now if it is its turn.
  void stopWaiting() {
    _botWaits = false;
    if (isBotTurn) unawaited(_playBotTurn());
  }

  /// Lets a waiting bot answer (see `botWaits` on [startGame]). Does nothing when it is not the bot's turn.
  void letBotPlay() {
    if (isBotTurn) unawaited(_playBotTurn());
  }

  Future<void> _playBotTurn() async {
    final bot = _bot;
    if (bot == null) return;
    final before = state;
    final (move, _) = await (chooseBotMoveAsync(before, bot), Future<void>.delayed(_botPause)).wait;
    // Undo, restart or a new game during the search makes this answer stale.
    if (!ref.mounted || !identical(state, before) || move == null) return;
    makeMove(move.boardIdx, move.cellIdx);
  }

  /// True when the finished game ended because the mover's clock ran out.
  bool get timedOut => _timedOut;

  /// Speed mode: the player to move ran out of time and loses (same rule as online rooms).
  void timeOut() {
    if (state.result != GameResult.inProgress) return;
    _timedOut = true;
    final winner = state.currentPlayer == Player.playerOne ? GameResult.wonByPlayerTwo : GameResult.wonByPlayerOne;
    state = state.copyWith(result: winner);
    _logEnd();
    unawaited(_recordResult());
  }

  /// Against the bot, undo takes back the bot's reply and your move together.
  void undoMove() {
    if (_moveHistory.isEmpty || _timedOut) return;
    final steps = _bot != null && state.currentPlayer != botPlayer && _moveHistory.length >= 2 ? 2 : 1;
    // Taking back a finished game's last move un-finishes it; it is recorded again if it ends again.
    if (state.result != GameResult.inProgress) unawaited(_forgetResult());
    _moveHistory.removeRange(_moveHistory.length - steps, _moveHistory.length);
    final repo = ref.read(gameRepositoryProvider);
    var g = GameState.initial(variant: state.variant);
    for (final m in _moveHistory) {
      g = repo.makeMove(g, m.boardIdx, m.cellIdx);
    }
    state = g;
  }

  /// A new game with the same setup: Play again after a result, or Restart from the menu (which abandons a
  /// game in progress).
  void resetGame() {
    abandon();
    _matchId = _newMatchId();
    _moveHistory.clear();
    _timedOut = false;
    _startedAt = DateTime.now();
    state = GameState.initial(variant: state.variant);
    _logStart(rematch: true);
  }

  /// Records that the player left this game unfinished (Quit or Restart). Does nothing for a finished game or
  /// one with no moves yet.
  void abandon() {
    if (state.result != GameResult.inProgress || _moveHistory.isEmpty || _endLogged == _matchId) return;
    _endLogged = _matchId;
    ref.read(appAnalyticsProvider).matchAbandon(_analyticsMatch, moves: state.moveCount);
  }

  AnalyticsMatch get _analyticsMatch => AnalyticsMatch(
    variant: state.variant.wire,
    timeControl: _timeControl.wire,
    opponent: _bot == null ? AnalyticsOpponent.sameDevice : AnalyticsOpponent.bot,
    matchType: setup.matchType.name,
    difficulty: _bot?.name,
  );

  void _logStart({bool rematch = false}) =>
      ref.read(appAnalyticsProvider).matchStart(_analyticsMatch, rematch: rematch);

  void _logEnd() {
    if (_endLogged == _matchId) return;
    _endLogged = _matchId;
    final result = state.result;
    int boards(BoardStatus status) => state.boards.where((b) => b.status == status).length;
    ref
        .read(appAnalyticsProvider)
        .matchEnd(
          _analyticsMatch,
          outcome: switch (result) {
            GameResult.tied => AnalyticsOutcome.draw,
            _ when _bot == null => result == GameResult.wonByPlayerOne ? AnalyticsOutcome.xWon : AnalyticsOutcome.oWon,
            GameResult.wonByPlayerOne => AnalyticsOutcome.win,
            _ => AnalyticsOutcome.loss,
          },
          moves: _moveHistory.length,
          reason: _timedOut
              ? AnalyticsEndReason.timeout
              : switch (state.reason) {
                  ResultReason.majority => AnalyticsEndReason.majority,
                  ResultReason.mostBoards => AnalyticsEndReason.mostBoards,
                  _ when result == GameResult.tied => AnalyticsEndReason.draw,
                  _ => AnalyticsEndReason.boardWin,
                },
          durationSeconds: DateTime.now().difference(_startedAt).inSeconds,
          resets: state.variant == GameVariant.resetRush ? state.resets : null,
          // From player one's side: the person against the bot, or X on a shared phone.
          boardsWon: boards(BoardStatus.wonByPlayerOne),
          boardsLost: boards(BoardStatus.wonByPlayerTwo),
        );
  }

  Future<void> _recordResult() async {
    // Practice is not a real match: no Stats, no rewards.
    if (!_countsInStats) return;
    // Taken now: an undo or a new game may change them while the history is saved.
    final matchId = _matchId;
    final bot = _bot;
    final finalPosition = state;
    final moves = [..._moveHistory];
    try {
      // Stats are the player's record vs the bot; a same-device game has no single "you" to credit.
      if (bot != null) await _recordHistory(matchId, bot, finalPosition, moves.length);
    } finally {
      if (ref.mounted) _reward(matchId, moves, finalPosition, bot);
    }
  }

  Future<void> _recordHistory(String matchId, BotDifficulty bot, GameState finalPosition, int moveCount) async {
    final outcome = switch (finalPosition.result) {
      GameResult.wonByPlayerOne => MatchOutcome.win,
      GameResult.wonByPlayerTwo => MatchOutcome.loss,
      _ => MatchOutcome.draw,
    };
    final summary = MatchSummary(
      matchId: matchId,
      completedAt: DateTime.now(),
      variant: finalPosition.variant,
      timeControl: _timeControl,
      bot: bot,
      outcome: outcome,
      moveCount: moveCount,
    );
    await ref.read(matchHistoryStoreProvider).record(summary);
    if (ref.mounted) ref.invalidate(matchHistoryProvider);
  }

  /// XP, coins and achievements, once per match id: finishing again after an undo pays nothing more. Never throws.
  void _reward(String matchId, List<({int boardIdx, int cellIdx})> moves, GameState finalPosition, BotDifficulty? bot) {
    try {
      ref
          .read(progressionProvider.notifier)
          .recordLocalMatch(
            matchId: matchId,
            moves: moves,
            finalPosition: finalPosition,
            bot: bot,
            rules: ref.read(gameRepositoryProvider),
          );
    } on Object {
      // recordLocalMatch logs its own failures; nothing about rewards may reach the match.
    }
  }

  Future<void> _forgetResult() async {
    await ref.read(matchHistoryStoreProvider).remove(_matchId);
    if (ref.mounted) ref.invalidate(matchHistoryProvider);
  }

  /// Changes on every new game (start, restart, play again).
  String get matchId => _matchId;

  /// The key its rewards are paid under (see `rewardReportProvider`).
  String get rewardEventId => matchEventId(_matchId);

  bool get canUndo => _moveHistory.isNotEmpty && !_timedOut;

  ({int boardIdx, int cellIdx})? get lastMove => canUndo ? _moveHistory.last : null;

  /// The move before [lastMove], so the coach can tell whether [lastMove] was a free move.
  ({int boardIdx, int cellIdx})? get previousMove =>
      canUndo && _moveHistory.length >= 2 ? _moveHistory[_moveHistory.length - 2] : null;
}
