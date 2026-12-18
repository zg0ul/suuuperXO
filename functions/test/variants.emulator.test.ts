import assert from 'node:assert/strict';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { finalizeDeadline } from '../src/matches.js';
import { callableError, callFunction, createUser, type TestUser } from './emulator_helpers.js';

interface Receipt {
  roomId: string;
  revision: number;
  matchId: string | null;
  version: number | null;
}
interface Board {
  cells: Array<string | null>;
  boards: string[];
  turn: string;
  nextBoard: number | null;
  winner: string | null;
  lastMove: { board: number; cell: number } | null;
  variant?: string;
  moves?: number;
  resets?: number;
  decidedBy?: string | null;
}
interface RoomState {
  phase: string;
  variant?: string;
  inviteCode: string;
  guestUid: string | null;
  match: {
    id: string;
    version: number;
    xUid: string;
    deadlineMs: number | null;
    board: Board;
    outcome: { reason: string; winner: string | null } | null;
  } | null;
}

const app = getApps()[0] ?? initializeApp({ projectId: 'demo-suuuperxo' });
const db = getFirestore(app);
const everyVariant = ['classic', 'reset_rush'];

async function room(roomId: string): Promise<RoomState> {
  return (await db.collection('rooms').doc(roomId).get()).data() as RoomState;
}

async function resetRushRoom(host: TestUser, prefix: string, turnSeconds: number | null = null) {
  const created = await callFunction<Receipt & { variant: string }>(host, 'createRoom', {
    commandId: `${prefix}-create`,
    turnSeconds,
    variant: 'reset_rush',
  });
  return { created, code: (await room(created.roomId)).inviteCode };
}

async function play(user: TestUser, roomId: string, board: number, cell: number): Promise<Receipt> {
  const { match } = await room(roomId);
  return callFunction<Receipt>(user, 'submitMove', {
    commandId: crypto.randomUUID(),
    roomId,
    matchId: match!.id,
    expectedVersion: match!.version,
    board,
    cell,
  });
}

void test('a Reset Rush room stores its variant and refuses apps that cannot play it', async () => {
  const host = await createUser();
  const oldGuest = await createUser();
  const guest = await createUser();
  const prefix = crypto.randomUUID();

  assert.equal(
    await callableError(host, 'createRoom', { commandId: `${prefix}-bad`, turnSeconds: null, variant: 'chaos' }),
    'unknown_variant',
  );
  const { created, code } = await resetRushRoom(host, prefix, 30);
  assert.equal(created.variant, 'reset_rush', 'the answer confirms the server applied the variant');
  const replay = await callFunction<Receipt & { variant: string }>(host, 'createRoom', {
    commandId: `${prefix}-create`,
    turnSeconds: 30,
    variant: 'reset_rush',
  });
  assert.deepEqual(replay, created, 'a retried create returns the first answer');
  assert.equal(
    await callableError(host, 'createRoom', { commandId: `${prefix}-create`, turnSeconds: 30 }),
    'command_id_reused',
    'the same command id for a Classic room is a different command',
  );
  assert.equal((await room(created.roomId)).variant, 'reset_rush');
  assert.equal((await db.collection('invites').doc(code).get()).get('variant'), 'reset_rush');

  // An app from before variants sends no list: it only knows Classic.
  assert.equal(await callableError(oldGuest, 'previewRoom', { code }), 'unsupported_variant');
  assert.equal(
    await callableError(oldGuest, 'joinRoom', { commandId: `${prefix}-old-join`, code }),
    'unsupported_variant',
  );
  assert.equal(
    await callableError(oldGuest, 'previewRoom', { code, supportedVariants: 'reset_rush' }),
    'invalid_request',
  );
  assert.equal((await room(created.roomId)).guestUid, null, 'the refused app took no seat');

  const preview = await callFunction(guest, 'previewRoom', { code, supportedVariants: everyVariant });
  assert.deepEqual(preview, { mode: 'speed', turnSeconds: 30, hostCharacter: null, variant: 'reset_rush' });
  const joined = await callFunction<Receipt>(guest, 'joinRoom', {
    commandId: `${prefix}-join`,
    code,
    supportedVariants: everyVariant,
  });
  assert.equal(joined.roomId, created.roomId);
  // A guest already seated gets back in, whatever the app sends.
  const rejoined = await callFunction<Receipt>(guest, 'joinRoom', { commandId: `${prefix}-rejoin`, code });
  assert.equal(rejoined.revision, joined.revision);
});

void test('Reset Rush matches clear the open boards, end on a majority and rematch as Reset Rush', async () => {
  const host = await createUser();
  const guest = await createUser();
  const prefix = crypto.randomUUID();
  const { created, code } = await resetRushRoom(host, prefix);
  await callFunction(guest, 'joinRoom', { commandId: `${prefix}-join`, code, supportedVariants: everyVariant });
  await callFunction(host, 'startMatch', { commandId: `${prefix}-start`, roomId: created.roomId });
  const roomId = created.roomId;
  const started = await room(roomId);
  assert.equal(started.match!.board.variant, 'reset_rush');
  assert.equal(started.match!.board.moves, 0);
  assert.equal(started.match!.board.resets, 0);

  // X takes the top row of board 0; O's replies keep sending X back there.
  const script: Array<[TestUser, number, number]> = [
    [host, 1, 1],
    [guest, 1, 0],
    [host, 0, 0],
    [guest, 0, 3],
    [host, 3, 3],
    [guest, 3, 0],
    [host, 0, 1],
    [guest, 1, 2],
    [host, 2, 2],
    [guest, 2, 0],
  ];
  for (const [player, board, cell] of script) await play(player, roomId, board, cell);
  const before = (await room(roomId)).match!;
  const capture = { commandId: `${prefix}-capture`, roomId, matchId: before.id, expectedVersion: before.version };
  const captured = await callFunction<Receipt>(host, 'submitMove', { ...capture, board: 0, cell: 2 });
  assert.deepEqual(
    await callFunction<Receipt>(host, 'submitMove', { ...capture, board: 0, cell: 2 }),
    captured,
    'a retried move returns its first receipt',
  );
  const reset = (await room(roomId)).match!.board;
  assert.equal(reset.boards[0], 'X');
  assert.deepEqual(
    reset.boards.slice(1),
    Array.from({ length: 8 }, () => 'open'),
  );
  assert.ok(
    reset.cells.slice(9).every((cell) => cell === null),
    'every board but the captured one was cleared',
  );
  assert.deepEqual(reset.cells.slice(0, 3), ['X', 'X', 'X']);
  assert.equal(reset.nextBoard, null, 'O may restart anywhere');
  assert.equal(reset.moves, 11);
  assert.equal(reset.resets, 1);
  assert.equal(reset.winner, null);

  // Skip ahead: X owns four boards without a line and is one cell from a fifth.
  const position: Board = {
    cells: Array.from({ length: 81 }, (_, index) => (index === 63 || index === 64 ? 'X' : null)),
    boards: ['X', 'X', 'O', 'O', 'open', 'X', 'X', 'open', 'open'],
    turn: 'X',
    nextBoard: 7,
    winner: null,
    lastMove: null,
    variant: 'reset_rush',
    moves: 40,
    resets: 6,
    decidedBy: null,
  };
  await db.collection('rooms').doc(roomId).update({ 'match.board': position });
  await play(host, roomId, 7, 2);
  const finished = await room(roomId);
  assert.equal(finished.phase, 'finished');
  assert.deepEqual(finished.match!.outcome, { reason: 'majority', winner: 'X' });
  assert.equal(finished.match!.board.decidedBy, 'majority');
  const result = (await db.doc(`players/${guest.uid}/results/${finished.match!.id}`).get()).data();
  assert.equal(result?.variant, 'reset_rush');
  assert.equal(result?.moveCount, 41, 'moves are counted, not the marks left on the board');

  for (const voter of [host, guest]) {
    await callFunction(voter, 'voteRematch', {
      commandId: crypto.randomUUID(),
      roomId,
      matchId: finished.match!.id,
      accept: true,
    });
  }
  const rematch = await room(roomId);
  assert.equal(rematch.phase, 'playing');
  assert.notEqual(rematch.match!.id, finished.match!.id);
  assert.equal(rematch.match!.board.variant, 'reset_rush', 'a rematch keeps the room variant');
  assert.equal(rematch.match!.board.moves, 0);
  assert.equal(rematch.match!.board.resets, 0);
});

void test('a Reset Rush Speed turn times out like any other', async () => {
  const host = await createUser();
  const guest = await createUser();
  const prefix = crypto.randomUUID();
  const { created, code } = await resetRushRoom(host, prefix, 15);
  await callFunction(guest, 'joinRoom', { commandId: `${prefix}-join`, code, supportedVariants: everyVariant });
  await callFunction(host, 'startMatch', { commandId: `${prefix}-start`, roomId: created.roomId });
  const { match } = await room(created.roomId);
  const deadlineMs = Date.now() - 1000;
  await db.collection('rooms').doc(created.roomId).update({ 'match.deadlineMs': deadlineMs });
  // The emulator's task queue may finalize the passed deadline first; either way the turn ends once.
  await finalizeDeadline(created.roomId, match!.id, match!.version, deadlineMs);
  for (let attempt = 0; attempt < 50 && (await room(created.roomId)).phase !== 'finished'; attempt += 1) {
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  const finished = await room(created.roomId);
  assert.deepEqual(finished.match!.outcome, { reason: 'timeout', winner: 'O' });
  const result = (await db.doc(`players/${host.uid}/results/${match!.id}`).get()).data();
  assert.equal(result?.variant, 'reset_rush');
  assert.equal(result?.moveCount, 0);
});

void test('Classic rooms are as before: no variant on results, old apps still join', async () => {
  const host = await createUser();
  const oldGuest = await createUser();
  const prefix = crypto.randomUUID();
  const created = await callFunction<Receipt & { variant: string }>(host, 'createRoom', {
    commandId: `${prefix}-create`,
    turnSeconds: null,
  });
  assert.equal(created.variant, 'classic');
  const { inviteCode } = await room(created.roomId);
  assert.deepEqual(await callFunction(oldGuest, 'previewRoom', { code: inviteCode }), {
    mode: 'classic',
    turnSeconds: null,
    hostCharacter: null,
  });
  await callFunction(oldGuest, 'joinRoom', { commandId: `${prefix}-join`, code: inviteCode });
  await callFunction(host, 'startMatch', { commandId: `${prefix}-start`, roomId: created.roomId });
  const started = await room(created.roomId);
  assert.deepEqual(Object.keys(started.match!.board).sort(), [
    'boards',
    'cells',
    'lastMove',
    'nextBoard',
    'turn',
    'winner',
  ]);
  await callFunction(oldGuest, 'resign', {
    commandId: `${prefix}-resign`,
    roomId: created.roomId,
    matchId: started.match!.id,
  });
  const result = (await db.doc(`players/${host.uid}/results/${started.match!.id}`).get()).data();
  assert.ok(result);
  assert.equal('variant' in result, false);
});
