import assert from 'node:assert/strict';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { createUser, firestoreRequest } from './emulator_helpers.js';

void test('room state is member-readable and all client writes and invite reads are denied', async () => {
  initializeApp({ projectId: 'demo-suuuperxo' });
  const db = getFirestore();
  const host = await createUser();
  const guest = await createUser();
  const outsider = await createUser();
  const roomId = `rules-${crypto.randomUUID()}`;
  await db.collection('rooms').doc(roomId).set({
    id: roomId,
    revision: 1,
    phase: 'waiting',
    hostUid: host.uid,
    guestUid: guest.uid,
    turnSeconds: null,
    inviteCode: '01234567',
    createdAtMs: Date.now(),
    match: null,
    rematchVotes: [],
  });
  await db.collection('invites').doc('01234567').set({ roomId, mode: 'classic', turnSeconds: null });

  assert.equal((await firestoreRequest(host, `rooms/${roomId}`)).status, 200);
  assert.equal((await firestoreRequest(guest, `rooms/${roomId}`)).status, 200);
  assert.equal((await firestoreRequest(outsider, `rooms/${roomId}`)).status, 403);
  assert.equal(
    (await firestoreRequest(host, `rooms/${roomId}`, 'PATCH', { fields: { phase: { stringValue: 'closed' } } })).status,
    403,
  );
  assert.equal((await firestoreRequest(host, 'invites/01234567')).status, 403);
  assert.equal((await firestoreRequest(host, 'receipts/host-command')).status, 403);
  await db.doc(`players/${host.uid}/results/${roomId}`).set({ roomId });
  await db.doc(`players/${guest.uid}/results/${roomId}`).set({ roomId });
  assert.equal((await firestoreRequest(host, `players/${host.uid}/results/${roomId}`)).status, 200);
  assert.equal((await firestoreRequest(host, `players/${guest.uid}/results/${roomId}`)).status, 403);
  assert.equal(
    (
      await firestoreRequest(host, `players/${host.uid}/results/${roomId}`, 'PATCH', {
        fields: { roomId: { stringValue: 'changed' } },
      })
    ).status,
    403,
  );
});
