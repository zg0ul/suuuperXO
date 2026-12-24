import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

typedef CoachMove = ({int boardIdx, int cellIdx});

/// The facts a new player needs about a position: what the last move did, and where the side to move may play
/// and why. The screens turn it into words.
class CoachNote {
  const CoachNote({
    this.last,
    this.lastMover,
    this.closed,
    this.lastFreeFrom,
    this.lastForced = false,
    this.sentTo,
    this.freeFrom,
    this.wiped = false,
    this.lastAfterWipe = false,
  });

  /// The move that made this position. Null before the first move.
  final CoachMove? last;

  /// Who played [last].
  final Player? lastMover;

  /// How [last] finished its small board (won or tied). Null when that board is still open.
  final BoardStatus? closed;

  /// [last] was a free move: its player had been sent to this finished board.
  final int? lastFreeFrom;

  /// [last] was played in the board its player had been sent to.
  final bool lastForced;

  /// The board the side to move must play in. Null when they may play anywhere, or the game is over.
  final int? sentTo;

  /// The side to move may play anywhere because they were sent to this finished board.
  final int? freeFrom;

  /// Reset Rush: [last] captured a board and wiped every open board, so the side to move may play anywhere.
  final bool wiped;

  /// Reset Rush: [last] was played anywhere because the move before it wiped the boards.
  final bool lastAfterWipe;

  bool get opening => last == null;
}

/// Describes [game], reached by [last]. [previous] is the move before it, needed to tell whether [last] was a
/// free move; leave it out when it is not known (an online room only keeps the last move).
CoachNote coachNote(GameState game, {CoachMove? last, CoachMove? previous}) {
  if (last == null) return const CoachNote();
  final closed = game.boards[last.boardIdx].status;
  final playing = game.result == GameResult.inProgress;
  final next = game.nextBoardIndex;
  final sentTo = playing && next != null && game.boards[next].status == BoardStatus.active ? next : null;
  final rush = game.variant == GameVariant.resetRush;
  // In Reset Rush every capture that leaves the game running wipes the open boards.
  final wiped = rush && playing && _won(closed);
  // A won board never reopens and nobody plays in one, so the move before [last] captured it: a wipe.
  final afterWipe = rush && previous != null && _won(game.boards[previous.boardIdx].status);
  final elsewhere = previous != null && previous.cellIdx != last.boardIdx;
  return CoachNote(
    last: last,
    lastMover: game.boards[last.boardIdx].cells[last.cellIdx].owner,
    closed: closed == BoardStatus.active ? null : closed,
    // A constrained move lands in the board the previous move pointed at; any other board means it was free.
    lastFreeFrom: elsewhere && !afterWipe ? previous.cellIdx : null,
    lastForced: previous != null && !afterWipe && previous.cellIdx == last.boardIdx,
    sentTo: sentTo,
    freeFrom: playing && sentTo == null && !wiped ? last.cellIdx : null,
    wiped: wiped,
    lastAfterWipe: elsewhere && afterWipe,
  );
}

bool _won(BoardStatus status) => status == BoardStatus.wonByPlayerOne || status == BoardStatus.wonByPlayerTwo;

/// The rules a new player should see happen once in the practice game before it calls them done.
enum CoachLesson {
  /// A move sent the other side to the matching board.
  send,

  /// A move was played in the board its player had been sent to.
  forced,

  /// A small board was finished, won or tied.
  boardDone,

  /// A player sent to a finished board played anywhere.
  freeMove,
}

/// The lessons [note] shows happening.
Set<CoachLesson> coachLessons(CoachNote note) => {
  if (note.last != null && note.sentTo != null) CoachLesson.send,
  if (note.lastForced) CoachLesson.forced,
  if (note.closed != null) CoachLesson.boardDone,
  if (note.lastFreeFrom != null) CoachLesson.freeMove,
};
