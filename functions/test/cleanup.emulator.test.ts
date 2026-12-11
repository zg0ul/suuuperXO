import assert from 'node:assert/strict';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { processDueRooms } from '../src/deadlines.js';
import { closedRoomRetentionMs, expireRoom, purgeRoom } from '../src/matches.js';
import { callFunction, createUser, type TestUser } from './emulator_helpers.js';

interface Receipt {
  roomId: string;
  revision: number;
  matchId: string | null;
}
interface RoomDocument {
  phase: string;
  revision: number;
  inviteCode: string;
  dueAtMs: number | null;
}

const db = () => getFirestore();

async function receiptsFor(roomId: string) {
  return (await db().collection('receipts').where('receipt.roomId', '==', roomId).get()).docs;
}

/** A room both players joined and played to a finished match, so it has receipts and results. */
async function finishedRoom(host: TestUser, guest: TestUser) {
  const prefix = crypto.randomUUID();
  const created = await callFunction<Receipt>(host, 'createRoom', { commandId: `${prefix}-create`, turnSeconds: null });
  const roomRef = db().collection('rooms').doc(created.roomId);
  const { inviteCode } = (await roomRef.get()).data() as RoomDocument;
  await callFunction(guest, 'joinRoom', { commandId: `${prefix}-join`, code: inviteCode });
  const roomId = created.roomId;
  const started = await callFunction<Receipt>(host, 'startMatch', { commandId: `${prefix}-start`, roomId });
  await callFunction(guest, 'resign', { commandId: `${prefix}-resign`, roomId, matchId: started.matchId });
  return { roomRef, roomId: created.roomId, inviteCode, matchId: started.matchId! };
}

void test('leaving schedules the purge once, and leaving a closed room does not postpone it', async () => {
  const [host, guest] = await Promise.all([createUser(), createUser()]);
  const room = await finishedRoom(host, guest);

  const before = Date.now();
  const left = await callFunction<Receipt>(host, 'leaveRoom', { commandId: 'leave-1', roomId: room.roomId });
  const closed = (await room.roomRef.get()).data() as RoomDocument;
  assert.equal(closed.phase, 'closed');
  assert.ok(closed.dueAtMs !== null && closed.dueAtMs >= before + closedRoomRetentionMs);
  assert.ok(closed.dueAtMs <= Date.now() + closedRoomRetentionMs);

  const second = await callFunction<Receipt>(guest, 'leaveRoom', { commandId: 'leave-2', roomId: room.roomId });
  const after = (await room.roomRef.get()).data() as RoomDocument;
  assert.equal(second.revision, left.revision, 'a closed room is not closed again');
  assert.equal(after.revision, closed.revision);
  assert.equal(after.dueAtMs, closed.dueAtMs, 'the purge time stays where the first close put it');
});

void test('expiry schedules the purge of rooms it closes', async () => {
  const host = await createUser();
  const created = await callFunction<Receipt>(host, 'createRoom', { commandId: 'expire-create', turnSeconds: null });
  const roomRef = db().collection('rooms').doc(created.roomId);
  const now = Date.now() + 24 * 60 * 60 * 1000;
  assert.equal(await expireRoom(created.roomId, now), true);
  const closed = (await roomRef.get()).data() as RoomDocument;
  assert.equal(closed.phase, 'closed');
  assert.equal(closed.dueAtMs, now + closedRoomRetentionMs);
});

void test('purging a closed room removes its state, invite and receipts but keeps results', async () => {
  const [host, guest] = await Promise.all([createUser(), createUser()]);
  const room = await finishedRoom(host, guest);
  const other = await finishedRoom(host, guest);
  await callFunction(host, 'leaveRoom', { commandId: 'purge-leave', roomId: room.roomId });
  const { dueAtMs } = (await room.roomRef.get()).data() as RoomDocument;
  assert.ok((await receiptsFor(room.roomId)).length >= 5);

  assert.equal(await purgeRoom(room.roomId, dueAtMs! - 1), false, 'not before the grace period ends');
  assert.equal((await room.roomRef.get()).exists, true);
  assert.equal(await purgeRoom(other.roomId, dueAtMs!), false, 'an open room is never purged');

  assert.equal(await purgeRoom(room.roomId, dueAtMs!), true);
  assert.equal((await room.roomRef.get()).exists, false);
  assert.equal((await db().collection('invites').doc(room.inviteCode).get()).exists, false);
  assert.equal((await receiptsFor(room.roomId)).length, 0);
  assert.equal(await purgeRoom(room.roomId, dueAtMs!), false, 'purging twice is harmless');

  for (const uid of [host.uid, guest.uid]) {
    assert.equal((await db().doc(`players/${uid}/results/${room.matchId}`).get()).exists, true);
  }
  assert.equal((await other.roomRef.get()).exists, true);
  assert.ok((await receiptsFor(other.roomId)).length >= 4);
});

void test('purging leaves an invite code that another room has since taken', async () => {
  const [host, guest] = await Promise.all([createUser(), createUser()]);
  const room = await finishedRoom(host, guest);
  await callFunction(host, 'leaveRoom', { commandId: 'reuse-leave', roomId: room.roomId });
  await db().collection('invites').doc(room.inviteCode).set({ roomId: 'someone-else', expiresAtMs: 0 });
  const { dueAtMs } = (await room.roomRef.get()).data() as RoomDocument;
  assert.equal(await purgeRoom(room.roomId, dueAtMs!), true);
  assert.equal((await db().collection('invites').doc(room.inviteCode).get()).get('roomId'), 'someone-else');
  await db().collection('invites').doc(room.inviteCode).delete();
});

void test('the sweep purges closed rooms that are due', async () => {
  const [host, guest] = await Promise.all([createUser(), createUser()]);
  const room = await finishedRoom(host, guest);
  await callFunction(host, 'leaveRoom', { commandId: 'sweep-leave', roomId: room.roomId });
  await room.roomRef.update({ dueAtMs: Date.now() - 1 });
  await processDueRooms();
  assert.equal((await room.roomRef.get()).exists, false);
  assert.equal((await receiptsFor(room.roomId)).length, 0);
});
