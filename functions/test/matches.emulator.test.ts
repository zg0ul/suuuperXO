import assert from 'node:assert/strict';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { expireRoom, finalizeDeadline, submitMove } from '../src/matches.js';
import { callableError, callFunction, createUser, firestoreRequest, type TestUser } from './emulator_helpers.js';

interface Receipt {
  roomId: string;
  revision: number;
  matchId: string | null;
  version: number | null;
}
interface MatchState {
  id: string;
  version: number;
  xUid: string;
  oUid: string;
  deadlineMs: number | null;
  outcome?: { reason: string; winner: 'X' | 'O' | null } | null;
  board: { cells: Array<string | null>; turn: string };
}
interface RoomState {
  revision: number;
  phase: string;
  hostUid: string;
  guestUid: string;
  match: MatchState;
  rematchVotes: string[];
}

async function setup(host: TestUser, guest: TestUser, prefix: string, turnSeconds: number | null = null) {
  const created = await callFunction<Receipt>(host, 'createRoom', { commandId: `${prefix}-create`, turnSeconds });
  const db = getFirestore();
  const roomRef = db.collection('rooms').doc(created.roomId);
  const room = (await roomRef.get()).data() as { inviteCode: string };
  await callFunction(guest, 'joinRoom', { commandId: `${prefix}-join`, code: room.inviteCode });
  const started = await callFunction<Receipt>(host, 'startMatch', {
    commandId: `${prefix}-start`,
    roomId: created.roomId,
  });
  return { roomRef, roomId: created.roomId, matchId: started.matchId! };
}

void test('match commands serialize versions, replay receipts, enforce deadlines and rematch once', async () => {
  const app = getApps()[0] ?? initializeApp({ projectId: 'demo-suuuperxo' });
  const db = getFirestore(app);
  const host = await createUser();
  const guest = await createUser();
  const outsider = await createUser();
  const { roomRef, roomId, matchId } = await setup(host, guest, crypto.randomUUID());
  assert.equal(
    await callableError(guest, 'submitMove', {
      commandId: 'out-of-turn',
      roomId,
      matchId,
      expectedVersion: 1,
      board: 0,
      cell: 0,
    }),
    'forbidden',
  );
  assert.equal(
    await callableError(host, 'submitMove', {
      commandId: 'malformed',
      roomId,
      matchId,
      expectedVersion: 1,
      board: 9,
      cell: 0,
    }),
    'illegal_move',
  );

  const competing = await Promise.allSettled([
    callFunction<Receipt>(host, 'submitMove', {
      commandId: 'move-race-a',
      roomId,
      matchId,
      expectedVersion: 1,
      board: 0,
      cell: 0,
    }),
    callFunction<Receipt>(host, 'submitMove', {
      commandId: 'move-race-b',
      roomId,
      matchId,
      expectedVersion: 1,
      board: 0,
      cell: 1,
    }),
  ]);
  assert.equal(competing.filter((result) => result.status === 'fulfilled').length, 1);
  assert.equal((await roomRef.get()).get('match.version'), 2);
  const acceptedIndex = competing.findIndex((result) => result.status === 'fulfilled');
  const acceptedCommand = acceptedIndex === 0 ? 'move-race-a' : 'move-race-b';
  const acceptedCell = acceptedIndex === 0 ? 0 : 1;
  const accepted = await callFunction<Receipt>(host, 'submitMove', {
    commandId: acceptedCommand,
    roomId,
    matchId,
    expectedVersion: 1,
    board: 0,
    cell: acceptedCell,
  });
  assert.equal(accepted.version, 2, 'retry of the winning race command returns its original receipt');
  const rejectedCell = acceptedIndex === 0 ? 1 : 0;
  assert.equal(
    await callableError(host, 'submitMove', {
      commandId: acceptedIndex === 0 ? 'move-race-b' : 'move-race-a',
      roomId,
      matchId,
      expectedVersion: 1,
      board: 0,
      cell: rejectedCell,
    }),
    'stale_version',
  );
  const current = (await roomRef.get()).data() as RoomState;
  const winner = current.match.board.turn === 'X' ? host : guest;
  const retryId = `retry-${crypto.randomUUID()}`;
  const move = { commandId: retryId, roomId, matchId, expectedVersion: 2, board: acceptedCell, cell: 2 };
  const retryReceipt = await callFunction<Receipt>(winner, 'submitMove', move);
  assert.deepEqual(
    await callFunction<Receipt>(winner, 'submitMove', move),
    retryReceipt,
    'lost-response retry returns the original receipt',
  );
  assert.equal(await callableError(winner, 'submitMove', { ...move, cell: 3 }), 'command_id_reused');
  assert.equal(await callableError(outsider, 'submitMove', { ...move, commandId: 'outsider-move' }), 'forbidden');

  const controlled = await setup(host, guest, crypto.randomUUID(), 15);
  const timed = (await controlled.roomRef.get()).data() as RoomState;
  const deadline = timed.match.deadlineMs!;
  const realNow = Date.now;
  try {
    Date.now = () => deadline - 1;
    const before = await submitMove(host.uid, 'one-before-deadline', controlled.roomId, controlled.matchId, 1, 0, 0);
    assert.equal(before.version, 2);
    const nextDeadline = (await controlled.roomRef.get()).get('match.deadlineMs') as number;
    Date.now = () => nextDeadline;
    await assert.rejects(
      submitMove(guest.uid, 'at-deadline', controlled.roomId, controlled.matchId, 2, 0, 1),
      /deadline_passed/,
    );
  } finally {
    Date.now = realNow;
  }

  const staleTask = await setup(host, guest, crypto.randomUUID(), 15);
  const stale = (await staleTask.roomRef.get()).data() as RoomState;
  const oldDeadline = stale.match.deadlineMs!;
  const staleNow = Date.now;
  try {
    Date.now = () => oldDeadline - 1;
    await submitMove(host.uid, 'advance-before-task', staleTask.roomId, staleTask.matchId, 1, 0, 0);
    Date.now = () => oldDeadline + 1;
    await callFunction<Receipt>(host, 'resign', {
      commandId: 'finish-before-stale-task',
      roomId: staleTask.roomId,
      matchId: staleTask.matchId,
    });
    const resignation = (await staleTask.roomRef.get()).data() as RoomState;
    assert.equal(resignation.match.outcome?.reason, 'resign');
    const staleResult = (await db.doc(`players/${host.uid}/results/${staleTask.matchId}`).get()).data();
    assert.equal((await db.doc(`players/${host.uid}/results/${staleTask.matchId}`).get()).get('outcome.winner'), 'O');
    // Stats can show the mode and length even after the room has moved on to a rematch or been purged.
    assert.equal(staleResult?.turnSeconds, 15);
    assert.equal(staleResult?.moveCount, 1);
    await Promise.all([
      callFunction(host, 'voteRematch', {
        commandId: 'rematch-host',
        roomId: staleTask.roomId,
        matchId: staleTask.matchId,
        accept: true,
      }),
      callFunction(guest, 'voteRematch', {
        commandId: 'rematch-guest',
        roomId: staleTask.roomId,
        matchId: staleTask.matchId,
        accept: true,
      }),
    ]);
    const rematched = (await staleTask.roomRef.get()).data() as RoomState;
    assert.notEqual(rematched.match.id, staleTask.matchId);
    assert.equal(rematched.match.xUid, guest.uid);
    assert.equal(rematched.match.oUid, host.uid);
    assert.equal(rematched.match.version, 1);
    const rematchRevision = rematched.revision;
    assert.equal(await finalizeDeadline(staleTask.roomId, staleTask.matchId, 1, oldDeadline), false);
    assert.equal((await staleTask.roomRef.get()).get('match.id'), rematched.match.id);
    assert.equal(
      (await staleTask.roomRef.get()).get('revision'),
      rematchRevision,
      'a stale task adds no revision/history change',
    );
  } finally {
    Date.now = staleNow;
  }

  const timeout = await setup(host, guest, crypto.randomUUID(), 60);
  const timeoutState = (await timeout.roomRef.get()).data() as RoomState;
  const deadlineMs = timeoutState.match.deadlineMs!;
  const timeoutMover = timeoutState.match.board.turn === 'X' ? host : guest;
  // Keep the queued task in the future while driving this transaction with a controlled clock.
  const timeoutNow = Date.now;
  try {
    Date.now = () => deadlineMs;
    await assert.rejects(
      submitMove(timeoutMover.uid, 'late-move', timeout.roomId, timeout.matchId, 1, 0, 0),
      /deadline_passed/,
    );
    assert.equal(await finalizeDeadline(timeout.roomId, timeout.matchId, 1, deadlineMs), true);
    assert.equal(
      await finalizeDeadline(timeout.roomId, timeout.matchId, 1, deadlineMs),
      false,
      'replayed timeout finalization is idempotent',
    );
  } finally {
    Date.now = timeoutNow;
  }
  const resultPath = `players/${timeoutState.match.xUid}/results/${timeout.matchId}`;
  const timeoutResult = (await db.doc(resultPath).get()).data();
  assert.equal(timeoutResult?.turnSeconds, 60);
  assert.equal(timeoutResult?.moveCount, 0);
  assert.equal((await db.doc(`players/${outsider.uid}/results/${timeout.matchId}`).get()).exists, false);
  assert.equal((await firestoreRequest(host, resultPath)).status, 200);
  const nonOwner = timeoutState.match.xUid === host.uid ? guest : host;
  assert.equal((await firestoreRequest(nonOwner, resultPath)).status, 403);

  const classic = await setup(host, guest, crypto.randomUUID());
  assert.equal(
    await callableError(host, 'leaveRoom', { commandId: 'leave-playing', roomId: classic.roomId }),
    'invalid_phase',
  );
  const now = Date.now();
  await classic.roomRef.update({ createdAtMs: now - 24 * 60 * 60 * 1000 - 1, dueAtMs: now + 1000 });
  assert.equal(await expireRoom(classic.roomId, now), false, 'a recently active Classic match does not expire');
  await classic.roomRef.update({ dueAtMs: now - 1 });
  assert.equal(await expireRoom(classic.roomId, Date.now()), true);
  const expired = (await classic.roomRef.get()).data() as RoomState;
  assert.equal(expired.match.outcome?.reason, 'expired');
  assert.equal(expired.match.outcome?.winner, null);

  const vote = { roomId: classic.roomId, matchId: classic.matchId };
  await callFunction(host, 'voteRematch', { ...vote, commandId: 'offer-rematch', accept: true });
  await callFunction(guest, 'voteRematch', { ...vote, commandId: 'decline-rematch', accept: false });
  await callFunction(guest, 'voteRematch', { ...vote, commandId: 'new-rematch', accept: true });
  const afterDecline = (await classic.roomRef.get()).data() as RoomState;
  assert.equal(afterDecline.phase, 'finished', 'a new offer after a decline needs consent from both players');
  assert.deepEqual(afterDecline.rematchVotes, [guest.uid]);
});
