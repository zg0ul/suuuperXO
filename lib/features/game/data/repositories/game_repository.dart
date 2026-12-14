import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/match/game_variant.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

part 'game_repository.g.dart';

@riverpod
GameRepository gameRepository(Ref ref) {
  return GameRepository();
}

/// The rules of every [GameVariant]. Pure: the same state and move always give the same result.
///
/// Mirrored by `functions/src/game_rules.ts` (the server decides online games) and by `Position` in the bot engine.
/// `test/fixtures/game_rules.json` holds the cases all of them must agree on.
class GameRepository {
  GameRepository({this.resetRush = ResetRushRules.standard});

  /// Reset Rush settings; the default is what players get. Tests and playtests may try others.
  final ResetRushRules resetRush;

  static const List<List<int>> _winningPatterns = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8], // rows
    [0, 3, 6], [1, 4, 7], [2, 5, 8], // columns
    [0, 4, 8], [2, 4, 6], // diagonals
  ];

  /// Validates whether a move is legal according to Ultimate Tic Tac Toe rules.
  ///
  /// Checks four core validation rules:
  /// 1. Game must be in [GameStatus.playing] state with no winner
  /// 2. Target cell must be unoccupied (owner is null)
  /// 3. Target board must be [BoardStatus.active]
  /// 4. Move must respect [GameState.nextBoardIndex] constraint when applicable
  ///
  /// The [nextBoardIndex] constraint follows the "completed board" rule:
  /// - If [nextBoardIndex] is null, player may choose any active board
  /// - If [nextBoardIndex] points to an active board, player must play there
  /// - If [nextBoardIndex] points to a completed board (won/tied), player may
  ///   choose any active board
  ///
  /// Example:
  /// ```dart
  /// final state = GameState.initial();
  /// final isValid = repo.isValidMove(state, boardIndex: 0, cellIndex: 4);
  /// if (isValid) {
  ///   // Apply the move
  /// }
  /// ```
  ///
  /// Returns `true` if the move is legal, `false` otherwise.
  ///
  /// See also:
  /// - [makeMove] for applying validated moves
  /// - [GameState.nextBoardIndex] for the board constraint mechanism
  bool isValidMove(GameState state, int boardIndex, int cellIndex) {
    // Reject malformed coordinates before any list access.
    if (boardIndex < 0 || boardIndex >= state.boards.length) return false;
    if (cellIndex < 0 || cellIndex >= state.boards[boardIndex].cells.length) return false;

    // Check 1: Verify game is in progress
    // A finished or abandoned game cannot accept new moves
    if (state.status != GameStatus.playing || state.result != GameResult.inProgress) {
      return false;
    }

    // Check 2: Verify target cell is empty
    // Cannot overwrite a cell already owned by a player
    if (state.boards[boardIndex].cells[cellIndex].owner != null) {
      return false;
    }

    // Check 3: Verify target board is playable
    // Cannot play in boards that are already won or tied
    if (state.boards[boardIndex].status != BoardStatus.active) {
      return false;
    }

    // Check 4: Enforce nextBoardIndex constraint (Ultimate Tic Tac Toe rule)
    // "Where you play determines where your opponent plays next"
    if (state.nextBoardIndex != null) {
      if (state.nextBoardIndex! < 0 || state.nextBoardIndex! >= state.boards.length) return false;
      final targetBoard = state.boards[state.nextBoardIndex!];

      // Only enforce the constraint if the target board is still playable
      // If sent to a completed board, player may choose any active board
      if (targetBoard.status == BoardStatus.active) {
        if (state.nextBoardIndex != boardIndex) {
          return false;
        }
      }
    }

    return true;
  }

  /// Determines the current status of a small board.
  ///
  /// Checks all possible winning patterns (3 rows, 3 columns, 2 diagonals)
  /// to determine if either player has won the board, if it's tied, or still active.
  ///
  /// Returns:
  /// - [BoardStatus.wonByPlayerOne] if Player One has three in a row
  /// - [BoardStatus.wonByPlayerTwo] if Player Two has three in a row
  /// - [BoardStatus.tied] if all 9 cells are filled with no winner
  /// - [BoardStatus.active] if the board still has empty cells and no winner
  ///
  /// This method is used for both:
  /// 1. Checking individual small boards within the meta-board
  /// 2. Checking the meta-board itself (by treating board statuses as "cells")
  BoardStatus checkBoardWinner(BoardState board) {
    // Check all 8 possible winning patterns
    for (final pattern in _winningPatterns) {
      final [a, b, c] = pattern;
      final (ownerA, ownerB, ownerC) = (board.cells[a].owner, board.cells[b].owner, board.cells[c].owner);

      // Three in a row: all cells owned by same player (not empty)
      if (ownerA != null && ownerA == ownerB && ownerA == ownerC) {
        return ownerA == Player.playerOne ? BoardStatus.wonByPlayerOne : BoardStatus.wonByPlayerTwo;
      }
    }

    // No winner found - determine if tied or still playable
    final allCellsFilled = board.cells.every((cell) => cell.owner != null);
    return allCellsFilled ? BoardStatus.tied : BoardStatus.active;
  }

  /// The result of [state] judged from its boards, and how it was decided. Does not look at timeouts.
  ///
  /// Three won boards in a line win in every variant. When no board is left to play, Classic is a draw and Reset
  /// Rush goes to the player with more captured boards. Reset Rush also ends when one player holds
  /// [ResetRushRules.majority] boards.
  (GameResult, ResultReason?) judge(GameState state) {
    for (final [a, b, c] in _winningPatterns) {
      final status = state.boards[a].status;
      if (status == state.boards[b].status && status == state.boards[c].status) {
        if (status == BoardStatus.wonByPlayerOne) return (GameResult.wonByPlayerOne, ResultReason.line);
        if (status == BoardStatus.wonByPlayerTwo) return (GameResult.wonByPlayerTwo, ResultReason.line);
      }
    }
    final one = state.boards.where((b) => b.status == BoardStatus.wonByPlayerOne).length;
    final two = state.boards.where((b) => b.status == BoardStatus.wonByPlayerTwo).length;
    final rush = state.variant == GameVariant.resetRush;
    final majority = resetRush.majority;
    if (rush && majority != null) {
      if (one >= majority) return (GameResult.wonByPlayerOne, ResultReason.majority);
      if (two >= majority) return (GameResult.wonByPlayerTwo, ResultReason.majority);
    }
    if (state.boards.any((board) => board.status == BoardStatus.active)) return (GameResult.inProgress, null);
    if (rush && one != two) {
      return (one > two ? GameResult.wonByPlayerOne : GameResult.wonByPlayerTwo, ResultReason.mostBoards);
    }
    return (GameResult.tied, ResultReason.boardsFull);
  }

  /// The game's result from its boards: three won boards in a line, or every board finished. See [judge].
  GameResult checkGameWinner(GameState state) => judge(state).$1;

  /// Applies a legal move and returns the new state; [state] is not changed. Check [isValidMove] first: this
  /// applies the move unconditionally.
  ///
  /// The mark goes in, its small board may be won or tied, and the cell sends the other player to the matching
  /// board (anywhere if that board is finished). In Reset Rush, winning a small board also clears every board that
  /// nobody owns, tied ones included, and the other player may then play anywhere ([ResetRushRules.routing]).
  GameState makeMove(GameState state, int boardIndex, int cellIndex) {
    final boards = List<BoardState>.from(state.boards);
    final played = boards[boardIndex];
    final cells = List<CellState>.from(played.cells);
    cells[cellIndex] = CellState(owner: state.currentPlayer);
    final status = checkBoardWinner(played.copyWith(cells: cells));
    boards[boardIndex] = BoardState(cells: cells, status: status);

    var (result, reason) = judge(state.copyWith(boards: boards));
    final captured = status == BoardStatus.wonByPlayerOne || status == BoardStatus.wonByPlayerTwo;
    // A capture that wins (a line or a majority) keeps the final position on screen and clears nothing. One that
    // only left no open board reopens the tied ones, so the game goes on.
    final resets =
        state.variant == GameVariant.resetRush &&
        captured &&
        (result == GameResult.inProgress || reason == ResultReason.mostBoards || reason == ResultReason.boardsFull);
    if (resets) {
      for (var i = 0; i < boards.length; i++) {
        final other = boards[i].status;
        if (other == BoardStatus.active || other == BoardStatus.tied) boards[i] = BoardState.initial();
      }
      (result, reason) = judge(state.copyWith(boards: boards));
    }

    final sendsTo = boards[cellIndex].status == BoardStatus.active ? cellIndex : null;
    return state.copyWith(
      boards: boards,
      currentPlayer: state.currentPlayer == Player.playerOne ? Player.playerTwo : Player.playerOne,
      nextBoardIndex: resets && resetRush.routing == ResetRouting.free ? null : sendsTo,
      result: result,
      reason: reason,
      moveCount: state.moveCount + 1,
      resets: state.resets + (resets ? 1 : 0),
      lastMoveAt: DateTime.now(),
    );
  }
}
