import 'package:suuuperxo/features/game/domain/enums/player_enum.dart';
import 'package:suuuperxo/features/game/domain/models/board_state.dart';
import 'package:suuuperxo/features/game/domain/models/cell_state.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

/// Where the tutorial is. Dots show [dot]; the finish is the end of step three.
enum TutorialPhase {
  winBoard(0),
  boardWon(0),
  sendsOla(1),
  olaThinking(1),
  followRule(2),
  finish(2);

  const TutorialPhase(this.dot);
  final int dot;
}

const tutorialSteps = 3;

/// The board the player must win in step one, and the cell that wins it.
const tutorialWinBoard = 4;
const tutorialWinCell = 5;

/// Step two starts here: the player is sent to this board and picks a cell in it.
const tutorialSendBoard = 0;

GameState _withBoards(Map<int, Map<int, Player>> marks, {required int? next, required BoardStatus centerStatus}) {
  final boards = [
    for (var b = 0; b < 9; b++)
      BoardState(
        cells: [for (var c = 0; c < 9; c++) CellState(owner: marks[b]?[c])],
        status: b == tutorialWinBoard ? centerStatus : BoardStatus.active,
      ),
  ];
  return GameState.initial().copyWith(boards: boards, nextBoardIndex: next);
}

/// Step one: two X's in the middle row of the centre board; the winning cell is still open.
GameState tutorialStart() => _withBoards(
  {
    tutorialWinBoard: {
      3: Player.playerOne,
      4: Player.playerOne,
      0: Player.playerTwo,
      8: Player.playerTwo,
    },
  },
  next: tutorialWinBoard,
  centerStatus: BoardStatus.active,
);

/// Step two: the centre board is already X's and the player is sent to [tutorialSendBoard].
GameState tutorialSendState() => _withBoards(
  {
    tutorialWinBoard: {
      3: Player.playerOne,
      4: Player.playerOne,
      5: Player.playerOne,
      0: Player.playerTwo,
      2: Player.playerTwo,
      8: Player.playerTwo,
    },
  },
  next: tutorialSendBoard,
  centerStatus: BoardStatus.wonByPlayerOne,
);

/// Ola's scripted reply cell inside [boardIdx]: a free cell that neither points back at the same board
/// nor at the finished centre board, so step three is a plain "you are sent there" lesson.
int tutorialReplyCell(GameState game, int boardIdx) {
  const preferred = [8, 2, 6, 0, 1, 3, 5, 7];
  final cells = game.boards[boardIdx].cells;
  return preferred.firstWhere((c) => cells[c].owner == null && c != boardIdx);
}
