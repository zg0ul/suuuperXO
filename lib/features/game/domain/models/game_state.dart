import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';

export 'package:suuuperxo/features/game/domain/match/game_variant.dart' show GameVariant;

part 'game_state.freezed.dart';
part 'game_state.g.dart';

enum GameStatus {
  waiting, // Waiting for second player (online)
  playing, // Game in progress
  abandoned, // Player disconnected/quit
}

enum GameResult {
  inProgress, // Game still being played
  wonByPlayerOne, // Player One won
  wonByPlayerTwo, // Player Two won
  tied, // No winner possible
}

/// How a finished game was decided on the board. Timeouts and resignations are not board results and stay null.
enum ResultReason {
  /// Three small boards in a line.
  line,

  /// Reset Rush: a player captured the majority of the nine boards.
  majority,

  /// No board left to play: the player with more captured boards wins. Classic never decides this way; equal
  /// counts are [boardsFull].
  mostBoards,

  /// No board left to play and nothing to separate the players: a draw.
  boardsFull,
}

@freezed
abstract class GameState with _$GameState {
  const factory GameState({
    required List<BoardState> boards, // 9 small boards
    required Player currentPlayer,
    required int? nextBoardIndex, // null = can play anywhere
    required GameStatus status,
    required GameResult result,
    required DateTime createdAt,
    required DateTime? lastMoveAt,
    @Default(GameVariant.classic) GameVariant variant,
    @Default(false) bool isOnline,

    /// Moves played. Reset Rush clears marks, so counting marks is not the same.
    @Default(0) int moveCount,

    /// Reset Rush: how many captures have cleared the open boards.
    @Default(0) int resets,

    /// Set when [result] is decided on the board.
    ResultReason? reason,
  }) = _GameState;

  factory GameState.fromJson(Map<String, dynamic> json) => _$GameStateFromJson(json);

  factory GameState.initial({GameVariant variant = GameVariant.classic}) => GameState(
    boards: List.generate(9, (index) => BoardState.initial()),
    currentPlayer: Player.playerOne,
    nextBoardIndex: null,
    status: GameStatus.playing,
    result: GameResult.inProgress,
    createdAt: DateTime.now(),
    lastMoveAt: DateTime.now(),
    variant: variant,
  );
}
