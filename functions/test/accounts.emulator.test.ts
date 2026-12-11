import assert from 'node:assert/strict';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { callFunction, createUser, type TestUser } from './emulator_helpers.js';

interface Receipt {
  roomId: string;
  matchId: string | null;
}

if (getApps().length === 0) initializeApp({ projectId: 'demo-suuuperxo' });
const db = () => getFirestore();

async function receiptsOf(uid: string) {
  const all = await db().collection('receipts').get();
  return all.docs.filter((document) => document.id.startsWith(`${uid}_`));
}

/** A room where [host] and [guest] finished one match; it stays open, as if both were still looking at the result. */
async function playedRoom(host: TestUser, guest: TestUser) {
  const prefix = crypto.randomUUID();
  const created = await callFunction<Receipt>(host, 'createRoom', { commandId: `${prefix}-create`, turnSeconds: null });
  const roomRef = db().collection('rooms').doc(created.roomId);
  const inviteCode = (await roomRef.get()).get('inviteCode') as string;
  await callFunction(guest, 'joinRoom', { commandId: `${prefix}-join`, code: inviteCode });
  const roomId = created.roomId;
  const started = await callFunction<Receipt>(host, 'startMatch', { commandId: `${prefix}-start`, roomId });
  await callFunction(guest, 'resign', { commandId: `${prefix}-resign`, roomId, matchId: started.matchId });
  return { roomRef, inviteCode, matchId: started.matchId! };
}

void test('deleting your online data removes identity, rooms, history and counters, and anonymises opponents', async () => {
  const [player, friend, bystander] = await Promise.all([createUser(), createUser(), createUser()]);
  const finished = await playedRoom(player, friend);
  const waiting = await callFunction<Receipt>(player, 'createRoom', { commandId: 'waiting-create', turnSeconds: 30 });
  const elsewhere = await playedRoom(friend, bystander);
  assert.ok((await receiptsOf(player.uid)).length > 0);

  assert.deepEqual(await callFunction(player, 'deleteMyData', {}), { deleted: true });

  // The player's rooms are gone with their invites and both players' receipts for them.
  assert.equal((await finished.roomRef.get()).exists, false);
  assert.equal((await db().collection('rooms').doc(waiting.roomId).get()).exists, false);
  assert.equal((await db().collection('invites').doc(finished.inviteCode).get()).exists, false);
  const friendReceipts = await receiptsOf(friend.uid);
  assert.ok(friendReceipts.every((document) => document.get('receipt.roomId') !== finished.roomRef.id));
  assert.equal((await receiptsOf(player.uid)).length, 0);

  // Their history and counters are gone; the friend keeps the result, without the player's ID in it.
  assert.equal((await db().collection(`players/${player.uid}/results`).get()).size, 0);
  const kept = (await db().doc(`players/${friend.uid}/results/${finished.matchId}`).get()).data();
  assert.ok(kept);
  assert.equal(kept.xUid, null, 'the host played X');
  assert.equal(kept.oUid, friend.uid);
  assert.deepEqual(kept.outcome, { reason: 'resign', winner: 'X' });
  for (const kind of ['create', 'lookup', 'join']) {
    assert.equal((await db().collection('rateLimits').doc(`${player.uid}_${kind}`).get()).exists, false);
  }

  // Nothing of anyone else changes.
  assert.equal((await elsewhere.roomRef.get()).exists, true);
  assert.equal((await db().doc(`players/${bystander.uid}/results/${elsewhere.matchId}`).get()).exists, true);
  const otherRoom = (await receiptsOf(friend.uid)).filter((r) => r.get('receipt.roomId') === elsewhere.roomRef.id);
  assert.equal(otherRoom.length, 2, "the friend's create and start in a room the player was never in");

  // The identity itself is gone, so the old sign-in can do nothing more.
  await assert.rejects(getAuth().getUser(player.uid), /no user record/i);
});

void test('deleting is safe to repeat and needs a signed-in caller', async () => {
  const player = await createUser();
  assert.deepEqual(await callFunction(player, 'deleteMyData', {}), { deleted: true });
  const fresh = await createUser();
  assert.deepEqual(await callFunction(fresh, 'deleteMyData', {}), { deleted: true }, 'nothing stored is not an error');
  const unsigned = await fetch('http://127.0.0.1:5001/demo-suuuperxo/europe-west1/deleteMyData', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ data: {} }),
  });
  assert.equal(unsigned.ok, false);
  assert.match(JSON.stringify(await unsigned.json()), /unauthenticated/i);
});
