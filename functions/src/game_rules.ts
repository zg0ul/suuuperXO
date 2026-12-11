export type Mark = 'X' | 'O';
export type BoardStatus = 'open' | Mark | 'draw';
export type Winner = Mark | 'draw' | null;

export interface Move {
  board: number;
  cell: number;
}

export interface WireBoard {
  cells: Array<Mark | null>;
  boards: BoardStatus[];
  turn: Mark;
  nextBoard: number | null;
  winner: Winner;
  lastMove: Move | null;
}

const winningPatterns = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
] as const;

function lineWinner(values: Array<Mark | null>): Mark | null {
  for (const [a, b, c] of winningPatterns) {
    const mark = values[a];
    if (mark !== undefined && mark !== null && mark === values[b] && mark === values[c]) return mark;
  }
  return null;
}

function updateBoardStatus(cells: Array<Mark | null>, previous: BoardStatus): BoardStatus {
  if (previous !== 'open') return previous;
  const winner = lineWinner(cells);
  if (winner !== null) return winner;
  return cells.every((cell) => cell !== null) ? 'draw' : 'open';
}

function gameWinner(boards: BoardStatus[]): Winner {
  const winner = lineWinner(boards.map((board) => (board === 'X' || board === 'O' ? board : null)));
  if (winner !== null) return winner;
  return boards.every((board) => board !== 'open') ? 'draw' : null;
}

export function applyMove(board: WireBoard, move: Move): WireBoard | null {
  if (
    !Array.isArray(board.cells) ||
    board.cells.length !== 81 ||
    !Array.isArray(board.boards) ||
    board.boards.length !== 9 ||
    (board.turn !== 'X' && board.turn !== 'O') ||
    board.winner !== null ||
    !Number.isInteger(move.board) ||
    move.board < 0 ||
    move.board > 8 ||
    !Number.isInteger(move.cell) ||
    move.cell < 0 ||
    move.cell > 8
  )
    return null;

  const boardStatus = board.boards[move.board];
  const index = move.board * 9 + move.cell;
  if (boardStatus !== 'open' || board.cells[index] !== null) return null;

  if (board.nextBoard !== null) {
    if (!Number.isInteger(board.nextBoard) || board.nextBoard < 0 || board.nextBoard > 8) return null;
    if (board.boards[board.nextBoard] === 'open' && board.nextBoard !== move.board) return null;
  }

  const cells = [...board.cells];
  const boards = [...board.boards];
  cells[index] = board.turn;
  const localCells = cells.slice(move.board * 9, move.board * 9 + 9);
  boards[move.board] = updateBoardStatus(localCells, boardStatus);
  const destinationOpen = boards[move.cell] === 'open';

  return {
    cells,
    boards,
    turn: board.turn === 'X' ? 'O' : 'X',
    nextBoard: destinationOpen ? move.cell : null,
    winner: gameWinner(boards),
    lastMove: { board: move.board, cell: move.cell },
  };
}
