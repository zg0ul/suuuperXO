export type Mark = 'X' | 'O';
export type BoardStatus = 'open' | Mark | 'draw';
export type Winner = Mark | 'draw' | null;

/** Variants other than Classic. A board without `variant` is Classic, which is everything stored before variants. */
export type Variant = 'reset_rush';
export const knownVariants = ['classic', 'reset_rush'] as const;
export type VariantId = (typeof knownVariants)[number];

/** How a finished board was decided. Only Reset Rush boards carry it, so Classic's wire stays exactly as it was. */
export type DecidedBy = 'line' | 'majority' | 'most_boards' | 'boards_full';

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
  /** Absent for Classic. The next four fields are present exactly when this is. */
  variant?: Variant;
  /** Moves played; Reset Rush clears marks, so the marks on the board do not count them. */
  moves?: number;
  /** Captures that cleared the open boards. */
  resets?: number;
  decidedBy?: DecidedBy | null;
}

/** Reset Rush settings, mirrored from `ResetRushRules` in the Dart rules. */
export interface ResetRushRules {
  /** Where the next player may move after a reset: anywhere, or the board the captured cell points at. */
  routing: 'free' | 'forced';
  /** Captured boards that win outright; null turns it off. */
  majority: number | null;
}

export const standardResetRush: ResetRushRules = { routing: 'free', majority: 5 };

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

function judge(boards: BoardStatus[], rush: ResetRushRules | null): { winner: Winner; decidedBy: DecidedBy | null } {
  const line = lineWinner(boards.map((board) => (board === 'X' || board === 'O' ? board : null)));
  if (line !== null) return { winner: line, decidedBy: 'line' };
  const x = boards.filter((board) => board === 'X').length;
  const o = boards.filter((board) => board === 'O').length;
  if (rush !== null && rush.majority !== null) {
    if (x >= rush.majority) return { winner: 'X', decidedBy: 'majority' };
    if (o >= rush.majority) return { winner: 'O', decidedBy: 'majority' };
  }
  if (boards.some((board) => board === 'open')) return { winner: null, decidedBy: null };
  if (rush !== null && x !== o) return { winner: x > o ? 'X' : 'O', decidedBy: 'most_boards' };
  return { winner: 'draw', decidedBy: 'boards_full' };
}

/** The empty board a new match starts from. */
export function initialBoard(variant: VariantId = 'classic'): WireBoard {
  const board: WireBoard = {
    cells: Array.from({ length: 81 }, () => null),
    boards: Array.from({ length: 9 }, () => 'open'),
    turn: 'X',
    nextBoard: null,
    winner: null,
    lastMove: null,
  };
  return variant === 'classic' ? board : { ...board, variant, moves: 0, resets: 0, decidedBy: null };
}

/**
 * Applies [move] for the player to move, or returns null when it is illegal. Pure; mirrors `GameRepository` in the
 * app. In Reset Rush, winning a small board clears every board nobody owns (tied ones too), unless the capture ends
 * the game, and the next player may then move anywhere ([rules].routing).
 */
export function applyMove(board: WireBoard, move: Move, rules: ResetRushRules = standardResetRush): WireBoard | null {
  if (
    !Array.isArray(board.cells) ||
    board.cells.length !== 81 ||
    !Array.isArray(board.boards) ||
    board.boards.length !== 9 ||
    (board.turn !== 'X' && board.turn !== 'O') ||
    board.winner !== null ||
    (board.variant !== undefined && board.variant !== 'reset_rush') ||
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

  const rush = board.variant === 'reset_rush' ? rules : null;
  const cells = [...board.cells];
  const boards = [...board.boards];
  cells[index] = board.turn;
  const localCells = cells.slice(move.board * 9, move.board * 9 + 9);
  boards[move.board] = updateBoardStatus(localCells, boardStatus);
  const captured = boards[move.board] === 'X' || boards[move.board] === 'O';

  let result = judge(boards, rush);
  // A capture that wins keeps the final position; one that only left no open board reopens the tied ones.
  const resets =
    rush !== null &&
    captured &&
    (result.winner === null || result.decidedBy === 'most_boards' || result.decidedBy === 'boards_full');
  if (resets) {
    for (let other = 0; other < 9; other += 1) {
      if (boards[other] === 'open' || boards[other] === 'draw') {
        boards[other] = 'open';
        for (let cell = 0; cell < 9; cell += 1) cells[other * 9 + cell] = null;
      }
    }
    result = judge(boards, rush);
  }

  const destinationOpen = boards[move.cell] === 'open';
  const next: WireBoard = {
    cells,
    boards,
    turn: board.turn === 'X' ? 'O' : 'X',
    nextBoard: resets && rush.routing === 'free' ? null : destinationOpen ? move.cell : null,
    winner: result.winner,
    lastMove: { board: move.board, cell: move.cell },
  };
  if (rush === null) return next;
  return {
    ...next,
    variant: 'reset_rush',
    moves: (board.moves ?? 0) + 1,
    resets: (board.resets ?? 0) + (resets ? 1 : 0),
    decidedBy: result.decidedBy,
  };
}
