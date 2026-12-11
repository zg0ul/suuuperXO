import { getAuth } from 'firebase-admin/auth';
import { FieldPath } from 'firebase-admin/firestore';
import { closeRoomForPurge, purgeRoom } from './matches.js';
import { db } from './rooms.js';

const pageSize = 300;

async function deleteAll(query: FirebaseFirestore.Query): Promise<void> {
  const page = query.limit(pageSize);
  for (let snapshot = await page.get(); !snapshot.empty; snapshot = await page.get()) {
    const batch = db.batch();
    for (const document of snapshot.docs) batch.delete(document.ref);
    await batch.commit();
  }
}

/** Removes [uid] from the copy of a shared result that the other player keeps. */
async function anonymiseOpponentCopy(uid: string, result: FirebaseFirestore.QueryDocumentSnapshot): Promise<void> {
  const { xUid, oUid } = result.data() as { xUid?: unknown; oUid?: unknown };
  const opponent = xUid === uid ? oUid : xUid;
  if (typeof opponent !== 'string' || opponent === uid) return;
  const copy = db.doc(`players/${opponent}/results/${result.id}`);
  await db.runTransaction(async (tx) => {
    const snapshot = await tx.get(copy);
    if (!snapshot.exists) return;
    tx.update(copy, {
      ...(snapshot.get('xUid') === uid ? { xUid: null } : {}),
      ...(snapshot.get('oUid') === uid ? { oUid: null } : {}),
    });
  });
}

/**
 * Deletes everything the server holds about a player, as the privacy page promises: their rooms (closed for
 * both players, with invites and receipts), their results, their receipts and rate-limit counters, and the
 * sign-in itself. Opponents keep their own results with the player's ID removed.
 *
 * Every step tolerates work already done, so a retry after a failure finishes the job. The sign-in goes last:
 * until then the player can still call this again.
 */
export async function deletePlayerData(uid: string): Promise<{ deleted: true }> {
  const rooms = db.collection('rooms');
  const [hosted, joined] = await Promise.all([
    rooms.where('hostUid', '==', uid).get(),
    rooms.where('guestUid', '==', uid).get(),
  ]);
  const nowMs = Date.now();
  for (const roomId of new Set([...hosted.docs, ...joined.docs].map((document) => document.id))) {
    await closeRoomForPurge(roomId, nowMs);
    await purgeRoom(roomId, nowMs);
  }

  const results = db.collection(`players/${uid}/results`);
  for (let page = await results.limit(pageSize).get(); !page.empty; page = await results.limit(pageSize).get()) {
    for (const result of page.docs) await anonymiseOpponentCopy(uid, result);
    const batch = db.batch();
    for (const result of page.docs) batch.delete(result.ref);
    await batch.commit();
  }

  // Receipt IDs are `${uid}_${hash}`; Firebase UIDs never contain `_`, so this range holds only this player's.
  const receipts = db
    .collection('receipts')
    .where(FieldPath.documentId(), '>=', `${uid}_`)
    .where(FieldPath.documentId(), '<', `${uid}_`);
  await deleteAll(receipts);
  const counters = db.batch();
  for (const kind of ['create', 'lookup', 'join']) counters.delete(db.collection('rateLimits').doc(`${uid}_${kind}`));
  await counters.commit();

  try {
    await getAuth().deleteUser(uid);
  } catch (error) {
    if ((error as { code?: unknown }).code !== 'auth/user-not-found') throw error;
  }
  return { deleted: true };
}
