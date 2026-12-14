import { createHash } from 'node:crypto';
import { HttpsError } from 'firebase-functions/v2/https';
import { applyMove, initialBoard, type Move, type WireBoard } from './game_rules.js';
import { commandFingerprint, db, type CommandReceipt, type RoomRecord } from './rooms.js';

const dayMs = 24 * 60 * 60 * 1000;
/**
 * How long a closed room, its invite and its receipts are kept before the sweep purges them. Long enough for
 * retries and a last look at the result; the privacy page promises removal within seven days of closing.
 */
export const closedRoomRetentionMs = dayMs;
function commandRef(uid: string, commandId: unknown) {
  if (typeof commandId !== 'string' || commandId.length < 1 || commandId.length > 128) {
    throw new HttpsError('invalid-argument', 'invalid_command_id');
  }
  const key = createHash('sha256').update(commandId).digest('hex');
  return db.collection('receipts').doc(`${uid}_${key}`);
}
function roomRef(roomId: unknown) {
  if (typeof roomId !== 'string' || roomId.trim().length === 0 || roomId.includes('/') || roomId.length > 128) {
    throw new HttpsError('invalid-argument', 'invalid_room_id');
  }
  return db.collection('rooms').doc(roomId);
}
function participant(room: RoomRecord, uid: string): 'X' | 'O' | null {
  if (room.match?.xUid === uid) return 'X';
  if (room.match?.oUid === uid) return 'O';
  return null;
}
function receiptFrom(room: RoomRecord): CommandReceipt {
  return {
    roomId: room.id,
    revision: room.revision,
    matchId: room.match?.id ?? null,
    version: room.match?.version ?? null,
  };
}
function storedReceipt(snapshot: FirebaseFirestore.DocumentSnapshot, fingerprint: string): CommandReceipt | null {
  if (!snapshot.exists) return null;
  if (snapshot.get('fingerprint') !== fingerprint) throw new HttpsError('already-exists', 'command_id_reused');
  return snapshot.get('receipt') as CommandReceipt;
}
/** A finished match as each player's Stats reads it, kept apart from the room, which moves on or is purged. */
function resultData(room: RoomRecord, nowMs: number) {
  const match = room.match!;
  return {
    roomId: room.id,
    matchId: match.id,
    outcome: match.outcome,
    xUid: match.xUid,
    oUid: match.oUid,
    completedAtMs: nowMs,
    turnSeconds: room.turnSeconds,
    // Reset Rush wipes marks, so its board counts moves itself; a Classic board's marks are its moves.
    moveCount: match.board.moves ?? match.board.cells.filter((cell) => cell !== null).length,
    // Only non-Classic results carry it: a result without one is Classic, as every result before variants was.
    ...(room.variant !== undefined && room.variant !== 'classic' ? { variant: room.variant } : {}),
  };
}

/** Why a finished board ended the match, as the room's outcome reports it. */
export function boardOutcome(board: WireBoard): { reason: string; winner: 'X' | 'O' | null } | null {
  if (board.winner === null) return null;
  if (board.winner === 'draw') return { reason: 'draw', winner: null };
  const reason =
    board.decidedBy === 'majority' ? 'majority' : board.decidedBy === 'most_boards' ? 'most_boards' : 'board_win';
  return { reason, winner: board.winner };
}

export async function submitMove(
  uid: string,
  commandId: unknown,
  roomId: unknown,
  matchId: unknown,
  expectedVersion: unknown,
  board: unknown,
  cell: unknown,
): Promise<CommandReceipt> {
  const ref = roomRef(roomId);
  const receiptRef = commandRef(uid, commandId);
  const move: Move = { board: board as number, cell: cell as number };
  if (!Number.isInteger(board) || !Number.isInteger(cell)) throw new HttpsError('invalid-argument', 'illegal_move');
  const fingerprint = commandFingerprint({ operation: 'submitMove', roomId, matchId, expectedVersion, board, cell });
  return db.runTransaction(async (tx) => {
    const [roomSnap, receiptSnap] = await Promise.all([tx.get(ref), tx.get(receiptRef)]);
    if (!roomSnap.exists) throw new HttpsError('not-found', 'invalid_room');
    const room = roomSnap.data() as RoomRecord;
    if (participant(room, uid) === null) throw new HttpsError('permission-denied', 'forbidden');
    const replay = storedReceipt(receiptSnap, fingerprint);
    if (replay) return replay;
    const match = room.match;
    if (room.phase !== 'playing' || !match || matchId !== match.id)
      throw new HttpsError('failed-precondition', 'invalid_phase');
    if (expectedVersion !== match.version) throw new HttpsError('failed-precondition', 'stale_version');
    if (participant(room, uid) !== match.board.turn) throw new HttpsError('permission-denied', 'forbidden');
    const now = Date.now();
    if (match.deadlineMs !== null && now >= match.deadlineMs)
      throw new HttpsError('failed-precondition', 'deadline_passed');
    const nextBoard = applyMove(match.board, move);
    if (!nextBoard) throw new HttpsError('failed-precondition', 'illegal_move');
    const version = match.version + 1;
    const outcome = boardOutcome(nextBoard);
    const updatedMatch = {
      ...match,
      version,
      board: nextBoard,
      outcome,
      deadlineMs: outcome ? null : room.turnSeconds === null ? null : now + room.turnSeconds * 1000,
    };
    const updatedRoom: RoomRecord = {
      ...room,
      revision: room.revision + 1,
      phase: outcome ? 'finished' : 'playing',
      match: updatedMatch,
      rematchVotes: [],
      rematchDeclinedBy: null,
      dueAtMs: outcome ? now + dayMs : (updatedMatch.deadlineMs ?? now + dayMs),
      dueMatchId: match.id,
      dueVersion: version,
    };
    const receipt = receiptFrom(updatedRoom);
    tx.update(ref, {
      revision: updatedRoom.revision,
      phase: updatedRoom.phase,
      match: updatedMatch,
      rematchVotes: [],
      rematchDeclinedBy: null,
      dueAtMs: updatedRoom.dueAtMs,
      dueMatchId: match.id,
      dueVersion: version,
    });
    if (outcome) {
      const summary = resultData(updatedRoom, now);
      tx.set(db.doc(`players/${match.xUid}/results/${match.id}`), summary);
      tx.set(db.doc(`players/${match.oUid}/results/${match.id}`), summary);
    }
    tx.create(receiptRef, { fingerprint, receipt });
    return receipt;
  });
}

export async function resign(
  uid: string,
  commandId: unknown,
  roomId: unknown,
  matchId: unknown,
): Promise<CommandReceipt> {
  const ref = roomRef(roomId);
  const receiptRef = commandRef(uid, commandId);
  const fingerprint = commandFingerprint({ operation: 'resign', roomId, matchId });
  return db.runTransaction(async (tx) => {
    const [roomSnap, receiptSnap] = await Promise.all([tx.get(ref), tx.get(receiptRef)]);
    if (!roomSnap.exists) throw new HttpsError('not-found', 'invalid_room');
    const room = roomSnap.data() as RoomRecord;
    const mark = participant(room, uid);
    if (mark === null) throw new HttpsError('permission-denied', 'forbidden');
    const replay = storedReceipt(receiptSnap, fingerprint);
    if (replay) return replay;
    const match = room.match;
    if (room.phase !== 'playing' || !match || match.id !== matchId) {
      throw new HttpsError('failed-precondition', 'invalid_phase');
    }
    const now = Date.now();
    const winner = mark === 'X' ? 'O' : 'X';
    const finished: NonNullable<RoomRecord['match']> = {
      ...match,
      version: match.version + 1,
      deadlineMs: null,
      outcome: { reason: 'resign', winner },
    };
    const updated: RoomRecord = {
      ...room,
      revision: room.revision + 1,
      phase: 'finished',
      match: finished,
      rematchVotes: [],
      dueAtMs: now + dayMs,
      dueMatchId: match.id,
      dueVersion: finished.version,
    };
    const receipt = receiptFrom(updated);
    tx.update(ref, {
      revision: updated.revision,
      phase: 'finished',
      match: finished,
      rematchVotes: [],
      dueAtMs: updated.dueAtMs,
      dueMatchId: match.id,
      dueVersion: finished.version,
    });
    const summary = resultData(updated, now);
    tx.set(db.doc(`players/${match.xUid}/results/${match.id}`), summary);
    tx.set(db.doc(`players/${match.oUid}/results/${match.id}`), summary);
    tx.create(receiptRef, { fingerprint, receipt });
    return receipt;
  });
}

export async function voteRematch(
  uid: string,
  commandId: unknown,
  roomId: unknown,
  matchId: unknown,
  accept: unknown,
): Promise<CommandReceipt> {
  if (typeof accept !== 'boolean') throw new HttpsError('invalid-argument', 'invalid_request');
  const ref = roomRef(roomId);
  const receiptRef = commandRef(uid, commandId);
  const fingerprint = commandFingerprint({ operation: 'voteRematch', roomId, matchId, accept });
  return db.runTransaction(async (tx) => {
    const [roomSnap, receiptSnap] = await Promise.all([tx.get(ref), tx.get(receiptRef)]);
    if (!roomSnap.exists) throw new HttpsError('not-found', 'invalid_room');
    const room = roomSnap.data() as RoomRecord;
    if (participant(room, uid) === null) throw new HttpsError('permission-denied', 'forbidden');
    const replay = storedReceipt(receiptSnap, fingerprint);
    if (replay) return replay;
    if (room.phase !== 'finished' || !room.match || room.match.id !== matchId)
      throw new HttpsError('failed-precondition', 'invalid_phase');
    let votes = [...room.rematchVotes];
    let declined: string | null = room.rematchDeclinedBy ?? null;
    if (accept) {
      if (!votes.includes(uid)) votes.push(uid);
      declined = null;
    } else {
      votes = [];
      declined = uid;
    }
    let phase: RoomRecord['phase'] = 'finished';
    let match = room.match;
    let dueAtMs = Date.now() + dayMs;
    let dueMatchId: string | null = room.match.id;
    let dueVersion: number | null = room.match.version;
    if (votes.length === 2) {
      const newMatchId = db.collection('matchIds').doc().id;
      const previous = room.match;
      match = {
        id: newMatchId,
        version: 1,
        xUid: previous.oUid,
        oUid: previous.xUid,
        // A rematch plays the room's rules again.
        board: initialBoard(room.variant ?? 'classic'),
        deadlineMs: room.turnSeconds === null ? null : Date.now() + room.turnSeconds * 1000,
        outcome: null,
      };
      phase = 'playing';
      votes = [];
      declined = null;
      dueAtMs = match.deadlineMs ?? Date.now() + dayMs;
      dueMatchId = match.id;
      dueVersion = match.version;
    }
    const updated: RoomRecord = {
      ...room,
      revision: room.revision + 1,
      phase,
      match,
      rematchVotes: votes,
      rematchDeclinedBy: declined,
      dueAtMs,
      dueMatchId,
      dueVersion,
    };
    const receipt = receiptFrom(updated);
    tx.update(ref, {
      revision: updated.revision,
      phase,
      match,
      rematchVotes: votes,
      rematchDeclinedBy: declined,
      dueAtMs,
      dueMatchId,
      dueVersion,
    });
    tx.create(receiptRef, { fingerprint, receipt });
    return receipt;
  });
}

export async function leaveRoom(uid: string, commandId: unknown, roomId: unknown): Promise<CommandReceipt> {
  const ref = roomRef(roomId);
  const receiptRef = commandRef(uid, commandId);
  const fingerprint = commandFingerprint({ operation: 'leaveRoom', roomId });
  return db.runTransaction(async (tx) => {
    const [roomSnap, receiptSnap] = await Promise.all([tx.get(ref), tx.get(receiptRef)]);
    if (!roomSnap.exists) throw new HttpsError('not-found', 'invalid_room');
    const room = roomSnap.data() as RoomRecord;
    if (room.hostUid !== uid && room.guestUid !== uid) throw new HttpsError('permission-denied', 'forbidden');
    const replay = storedReceipt(receiptSnap, fingerprint);
    if (replay) return replay;
    if (room.phase === 'playing') throw new HttpsError('failed-precondition', 'invalid_phase');
    // The second player out finds the room already closed: answer without postponing its purge.
    if (room.phase === 'closed') {
      const receipt = receiptFrom(room);
      tx.create(receiptRef, { fingerprint, receipt });
      return receipt;
    }
    const dueAtMs = Date.now() + closedRoomRetentionMs;
    const updated = { ...room, revision: room.revision + 1, phase: 'closed' as const, dueAtMs };
    const receipt = receiptFrom(updated);
    tx.update(ref, { revision: updated.revision, phase: 'closed', dueAtMs });
    tx.create(receiptRef, { fingerprint, receipt });
    return receipt;
  });
}

export async function finalizeDeadline(
  roomId: string,
  matchId: string,
  version: number,
  deadlineMs: number,
): Promise<boolean> {
  const ref = roomRef(roomId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return false;
    const room = snap.data() as RoomRecord;
    const match = room.match;
    if (
      room.phase !== 'playing' ||
      !match ||
      match.id !== matchId ||
      match.version !== version ||
      match.deadlineMs !== deadlineMs ||
      Date.now() < deadlineMs
    )
      return false;
    const winner: 'X' | 'O' = match.board.turn === 'X' ? 'O' : 'X';
    const finished = { ...match, version: match.version + 1, deadlineMs: null, outcome: { reason: 'timeout', winner } };
    const updated: RoomRecord = {
      ...room,
      revision: room.revision + 1,
      phase: 'finished',
      match: finished,
      rematchVotes: [],
      dueAtMs: Date.now() + dayMs,
      dueMatchId: match.id,
      dueVersion: finished.version,
    };
    tx.update(ref, {
      revision: updated.revision,
      phase: 'finished',
      match: finished,
      rematchVotes: [],
      dueAtMs: updated.dueAtMs,
      dueMatchId: match.id,
      dueVersion: finished.version,
    });
    const summary = resultData(updated, Date.now());
    tx.set(db.doc(`players/${match.xUid}/results/${match.id}`), summary);
    tx.set(db.doc(`players/${match.oUid}/results/${match.id}`), summary);
    return true;
  });
}

export async function expireRoom(roomId: string, nowMs: number): Promise<boolean> {
  const ref = roomRef(roomId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return false;
    const room = snap.data() as RoomRecord;
    if (room.phase === 'waiting' && nowMs >= room.createdAtMs + dayMs) {
      tx.update(ref, { phase: 'closed', revision: room.revision + 1, dueAtMs: nowMs + closedRoomRetentionMs });
      return true;
    }
    if (room.phase === 'finished' && typeof room.dueAtMs === 'number' && nowMs >= room.dueAtMs) {
      tx.update(ref, { phase: 'closed', revision: room.revision + 1, dueAtMs: nowMs + closedRoomRetentionMs });
      return true;
    }
    if (
      room.phase === 'playing' &&
      room.turnSeconds === null &&
      room.match &&
      typeof room.dueAtMs === 'number' &&
      nowMs >= room.dueAtMs
    ) {
      const match = {
        ...room.match,
        version: room.match.version + 1,
        outcome: { reason: 'expired', winner: null },
        deadlineMs: null,
      };
      const updated: RoomRecord = {
        ...room,
        revision: room.revision + 1,
        phase: 'finished',
        match,
        dueAtMs: nowMs + dayMs,
        dueMatchId: match.id,
        dueVersion: match.version,
      };
      tx.update(ref, {
        revision: updated.revision,
        phase: 'finished',
        match,
        dueAtMs: updated.dueAtMs,
        dueMatchId: match.id,
        dueVersion: match.version,
      });
      const summary = resultData(updated, nowMs);
      tx.set(db.doc(`players/${match.xUid}/results/${match.id}`), summary);
      tx.set(db.doc(`players/${match.oUid}/results/${match.id}`), summary);
      return true;
    }
    return false;
  });
}

/**
 * Closes a room at once and makes it due for purging now, whatever its phase. Used when a player deletes their
 * data: a match in progress ends without a result, and the other player sees the room close.
 */
export async function closeRoomForPurge(roomId: string, nowMs: number): Promise<void> {
  const ref = roomRef(roomId);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return;
    const room = snap.data() as RoomRecord;
    if (room.phase === 'closed') {
      tx.update(ref, { dueAtMs: nowMs });
    } else {
      tx.update(ref, { phase: 'closed', revision: room.revision + 1, dueAtMs: nowMs });
    }
  });
}

function purgeDue(snapshot: FirebaseFirestore.DocumentSnapshot, nowMs: number): boolean {
  const room = snapshot.data() as RoomRecord | undefined;
  return room?.phase === 'closed' && typeof room.dueAtMs === 'number' && nowMs >= room.dueAtMs;
}

/**
 * Deletes a closed room once its retention has passed, with its invite and every command receipt for it.
 * Match results under `players/` are history, not room state, and stay.
 */
export async function purgeRoom(roomId: string, nowMs: number): Promise<boolean> {
  const ref = roomRef(roomId);
  if (!purgeDue(await ref.get(), nowMs)) return false;
  const receipts = db.collection('receipts').where('receipt.roomId', '==', roomId).limit(400);
  // A long session can hold more receipts than one transaction may write, so clear them in batches first.
  for (let page = await receipts.get(); !page.empty; page = await receipts.get()) {
    const batch = db.batch();
    for (const document of page.docs) batch.delete(document.ref);
    await batch.commit();
  }
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!purgeDue(snap, nowMs)) return false;
    const { inviteCode } = snap.data() as RoomRecord;
    const inviteRef =
      typeof inviteCode === 'string' && inviteCode.length > 0 ? db.collection('invites').doc(inviteCode) : null;
    // Any command that wrote a receipt since the batches read the room too, so it conflicts with this transaction.
    const [invite, late] = await Promise.all([inviteRef ? tx.get(inviteRef) : null, tx.get(receipts)]);
    if (inviteRef && invite?.get('roomId') === roomId) tx.delete(inviteRef);
    for (const document of late.docs) tx.delete(document.ref);
    tx.delete(ref);
    return true;
  });
}
