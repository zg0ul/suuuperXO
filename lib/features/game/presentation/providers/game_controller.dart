import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/bot/bot_engine.dart';
import 'package:suuuperxo/features/game/domain/enums/bot_difficulty.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

part 'game_controller.g.dart';

/// The bot always plays O (player two); the human moves first.
const botPlayer = Player.playerTwo;

// keepAlive: setup configures the game with ref.read before navigating, so an
// auto-disposed controller would drop the mode and bot before the game screen listens.
@Riverpod(keepAlive: true)
class GameController extends _$GameController {
  final List<({int boardIdx, int cellIdx})> _moveHistory = [];
  BotDifficulty? _bot;

  /// Minimum bot "thinking" time so instant replies don't feel jarring.
  static const _botMinDelay = Duration(milliseconds: 450);

  @override
  GameState build() {
    return GameState.initial();
  }

  void startGame({GameMode mode = GameMode.classic, BotDifficulty? bot}) {
    _bot = bot;
    _moveHistory.clear();
    state = GameState.initial().copyWith(mode: mode);
  }

  bool get vsBot => _bot != null;

  /// True while the bot owns the turn; the board should ignore taps.
  bool get isBotTurn => _bot != null && state.currentPlayer == botPlayer && state.result == GameResult.inProgress;

  void makeMove(int boardIndex, int cellIndex) {
    final repo = ref.read(gameRepositoryProvider);
    if (!repo.isValidMove(state, boardIndex, cellIndex)) return;
    _moveHistory.add((boardIdx: boardIndex, cellIdx: cellIndex));
    state = repo.makeMove(state, boardIndex, cellIndex);
    if (isBotTurn) unawaited(_playBotTurn());
  }

  Future<void> _playBotTurn() async {
    final bot = _bot;
    if (bot == null) return;
    final before = state;
    final (move, _) = await (chooseBotMoveAsync(before, bot), Future<void>.delayed(_botMinDelay)).wait;
    // Undo, restart or a new game during the search makes this answer stale.
    if (!ref.mounted || !identical(state, before) || move == null) return;
    makeMove(move.boardIdx, move.cellIdx);
  }

  /// Against the bot, undo takes back the bot's reply and your move together.
  void undoMove() {
    if (_moveHistory.isEmpty) return;
    final steps = _bot != null && state.currentPlayer != botPlayer && _moveHistory.length >= 2 ? 2 : 1;
    _moveHistory.removeRange(_moveHistory.length - steps, _moveHistory.length);
    final repo = ref.read(gameRepositoryProvider);
    var g = GameState.initial().copyWith(mode: state.mode);
    for (final m in _moveHistory) {
      g = repo.makeMove(g, m.boardIdx, m.cellIdx);
    }
    state = g;
  }

  void resetGame() {
    _moveHistory.clear();
    state = GameState.initial().copyWith(mode: state.mode);
  }

  bool get canUndo => _moveHistory.isNotEmpty;

  ({int boardIdx, int cellIdx})? get lastMove => canUndo ? _moveHistory.last : null;
}
