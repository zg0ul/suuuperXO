import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

enum MoveFeedback { none, place, capture }

typedef BoardMove = ({int boardIdx, int cellIdx});

/// Decides haptic feedback from two rendered snapshots, so local, bot and online
/// games behave the same. [previous] is null on first build, which is always silent.
MoveFeedback moveFeedback({
  required GameState? previous,
  required GameState next,
  required BoardMove? previousMove,
  required BoardMove? nextMove,
}) {
  if (previous == null || nextMove == null || nextMove == previousMove) return MoveFeedback.none;
  // Undo also changes the last move, but it removes marks rather than placing one.
  final placed =
      previous.boards[nextMove.boardIdx].cells[nextMove.cellIdx].owner == null &&
      next.boards[nextMove.boardIdx].cells[nextMove.cellIdx].owner != null;
  if (!placed) return MoveFeedback.none;

  final captured = Iterable<int>.generate(9)
      .any((i) => previous.boards[i].status == BoardStatus.active && next.boards[i].status != BoardStatus.active);
  final ended = previous.result == GameResult.inProgress && next.result != GameResult.inProgress;
  return captured || ended ? MoveFeedback.capture : MoveFeedback.place;
}
