import assert from 'node:assert/strict';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { callableError, callFunction, createUser, type TestUser } from './emulator_helpers.js';

interface Receipt {
  roomId: string;
  revision: number;
  matchId: string | null;
  version: number | null;
}

interface RoomDocument {
  id: string;
  revision: number;
  phase: string;
  hostUid: string;
  guestUid: string | null;
  inviteCode: string;
}

async function createRoom(host: TestUser, commandId: string): Promise<Receipt> {
  return callFunction(host, 'createRoom', { commandId, turnSeconds: null });
}

void test('private lobby commands enforce ownership, expiry, retries and seat races', async () => {
  initializeApp({ projectId: 'demo-suuuperxo' });
  const db = getFirestore();
  const host = await createUser();
  const guestA = await createUser();
  const guestB = await createUser();
  const outsider = await createUser();

  const created = await createRoom(host, 'create-once');
  const retried = await createRoom(host, 'create-once');
  assert.deepEqual(retried, created, 'repeating the same create command returns its receipt');
  const roomRef = db.collection('rooms').doc(created.roomId);
  const room = (await roomRef.get()).data() as RoomDocument;
  assert.equal(room.phase, 'waiting');
  assert.equal(room.guestUid, null);
  assert.equal(
    await callableError(host, 'startMatch', { commandId: 'start-empty', roomId: created.roomId }),
    'invalid_phase',
  );
  assert.equal(
    await callableError(host, 'joinRoom', { commandId: 'host-claims-seat', code: room.inviteCode }),
    'forbidden',
  );
  assert.equal(await callableError(outsider, 'getRoomClock', { roomId: created.roomId }), 'forbidden');

  const preview = await callFunction<{ mode: string; turnSeconds: number | null }>(guestA, 'previewRoom', {
    code: room.inviteCode.toLowerCase(),
  });
  assert.deepEqual(preview, { mode: 'classic', turnSeconds: null });

  const joinResults = await Promise.allSettled([
    callFunction<Receipt>(guestA, 'joinRoom', { commandId: 'claim-a', code: room.inviteCode }),
    callFunction<Receipt>(guestB, 'joinRoom', { commandId: 'claim-b', code: room.inviteCode }),
  ]);
  assert.equal(joinResults.filter((result) => result.status === 'fulfilled').length, 1);
  const failedJoin = joinResults.find((result) => result.status === 'rejected');
  assert.ok(failedJoin && failedJoin.status === 'rejected');
  assert.match(String(failedJoin.reason), /room_full/);
  const claimedRoom = (await roomRef.get()).data() as RoomDocument;
  const assignedGuest = claimedRoom.guestUid === guestA.uid ? guestA : guestB;
  const acceptedJoin = await callFunction<Receipt>(assignedGuest, 'joinRoom', {
    commandId: 'claim-retry',
    code: room.inviteCode,
  });
  assert.equal(acceptedJoin.roomId, created.roomId, 'the assigned guest can retry joining');
  const started = await callFunction<Receipt>(host, 'startMatch', {
    commandId: 'start-filled',
    roomId: created.roomId,
  });
  assert.equal(started.revision, 3);
  assert.ok(started.matchId);
  assert.equal(started.version, 1);
  const playingRoom = (await roomRef.get()).data() as RoomDocument & {
    match: { board: { cells: unknown[]; turn: string } };
  };
  assert.equal(playingRoom.phase, 'playing');
  assert.equal(playingRoom.match.board.cells.length, 81);
  assert.equal(playingRoom.match.board.turn, 'X');

  const expiring = await createRoom(host, 'create-expiring');
  const expiringRoom = (await db.collection('rooms').doc(expiring.roomId).get()).data() as RoomDocument;
  await db
    .collection('invites')
    .doc(expiringRoom.inviteCode)
    .update({ expiresAtMs: Date.now() - 1 });
  assert.equal(
    await callableError(outsider, 'joinRoom', { commandId: 'join-expired', code: expiringRoom.inviteCode }),
    'expired_invite',
  );
});
