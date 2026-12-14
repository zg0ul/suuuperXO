import { createHash, randomBytes } from 'node:crypto';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import { initialBoard, knownVariants, type VariantId, type WireBoard } from './game_rules.js';

export type TurnSeconds = null | 15 | 30 | 60;
export type RoomPhase = 'waiting' | 'playing' | 'finished' | 'closed';

export interface CommandReceipt {
  roomId: string;
  revision: number;
  matchId: string | null;
  version: number | null;
}

export interface RoomRecord {
  id: string;
  revision: number;
  phase: RoomPhase;
  hostUid: string;
  guestUid: string | null;
  /** Catalog ids of the mascots both players brought; null or absent when the app did not send one. */
  hostCharacter?: string | null;
  guestCharacter?: string | null;
  turnSeconds: TurnSeconds;
  /** The rules every match in the room plays. Absent on rooms created before variants, which are Classic. */
  variant?: VariantId;
  inviteCode: string;
  createdAtMs: number;
  match: null | {
    id: string;
    version: number;
    xUid: string;
    oUid: string;
    board: WireBoard;
    deadlineMs: number | null;
    outcome: { reason: string; winner: 'X' | 'O' | null } | null;
  };
  rematchVotes: string[];
  rematchDeclinedBy?: string | null;
  dueAtMs?: number | null;
  dueMatchId?: string | null;
  dueVersion?: number | null;
}

interface InviteRecord {
  roomId: string;
  expiresAtMs: number;
  mode: 'classic' | 'speed';
  turnSeconds: TurnSeconds;
  hostCharacter: string | null;
  variant: VariantId;
}

if (getApps().length === 0) initializeApp();
export const db = getFirestore();
const inviteLifetimeMs = 24 * 60 * 60 * 1000;
const rateWindowMs = 60 * 60 * 1000;
const createLimit = 5;
const lookupLimit = 30;
const joinLimit = 20;
const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

function stableJson(value: unknown): string {
  if (Array.isArray(value)) return `[${value.map(stableJson).join(',')}]`;
  if (value !== null && typeof value === 'object') {
    const entries = Object.entries(value as Record<string, unknown>).sort(([a], [b]) => a.localeCompare(b));
    return `{${entries.map(([key, entry]) => `${JSON.stringify(key)}:${stableJson(entry)}`).join(',')}}`;
  }
  return JSON.stringify(value);
}

export function commandFingerprint(payload: unknown): string {
  return createHash('sha256').update(stableJson(payload)).digest('hex');
}

function normalizeCode(input: unknown): string {
  if (typeof input !== 'string') throw new HttpsError('invalid-argument', 'invalid_code');
  const code = input.toUpperCase().replace(/[\s-]/g, '');
  if (code.length !== 8 || [...code].some((character) => !alphabet.includes(character))) {
    throw new HttpsError('invalid-argument', 'invalid_code');
  }
  return code;
}

function parseInvite(input: unknown): InviteRecord {
  if (input === null || typeof input !== 'object' || Array.isArray(input)) {
    throw new HttpsError('internal', 'invalid_invite_record');
  }
  const data = input as Record<string, unknown>;
  if (
    typeof data.roomId !== 'string' ||
    typeof data.expiresAtMs !== 'number' ||
    (data.mode !== 'classic' && data.mode !== 'speed') ||
    (data.turnSeconds !== null && data.turnSeconds !== 15 && data.turnSeconds !== 30 && data.turnSeconds !== 60)
  )
    throw new HttpsError('internal', 'invalid_invite_record');
  // Invites written before variants have no `variant` and are Classic.
  const variant = data.variant ?? 'classic';
  if (!isKnownVariant(variant)) throw new HttpsError('internal', 'invalid_invite_record');
  return {
    roomId: data.roomId,
    expiresAtMs: data.expiresAtMs,
    mode: data.mode,
    turnSeconds: data.turnSeconds,
    hostCharacter: typeof data.hostCharacter === 'string' ? data.hostCharacter : null,
    variant,
  };
}

function isKnownVariant(value: unknown): value is VariantId {
  return typeof value === 'string' && (knownVariants as readonly string[]).includes(value);
}

/** The rules a room plays; absent means Classic. Unknown ids are refused, so no room is ever created as the wrong game. */
export function parseVariant(value: unknown): VariantId {
  if (value === undefined || value === null) return 'classic';
  if (!isKnownVariant(value)) throw new HttpsError('invalid-argument', 'unknown_variant');
  return value;
}

/**
 * The variants the calling app can play. Apps that predate variants send nothing and only know Classic, so they are
 * refused a room of any other variant instead of playing it under the wrong rules. Ids this server does not know are
 * kept: a newer app may list them.
 */
export function parseSupportedVariants(value: unknown): string[] {
  if (value === undefined || value === null) return ['classic'];
  if (
    !Array.isArray(value) ||
    value.length > 32 ||
    value.some((entry) => typeof entry !== 'string' || entry.length < 1 || entry.length > 32)
  ) {
    throw new HttpsError('invalid-argument', 'invalid_request');
  }
  return value as string[];
}

function assertSupported(variant: VariantId, supported: string[]): void {
  if (!supported.includes(variant)) throw new HttpsError('failed-precondition', 'unsupported_variant');
}

/**
 * A mascot's catalog id. The server only checks its shape, so a new mascot needs no deploy; the other phone falls back
 * to a stand-in for an id it does not know. Older apps send nothing. Purely visual, so it is not part of a command's
 * fingerprint: a retry keeps the character of the first attempt.
 */
export function parseCharacter(value: unknown): string | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'string' || !/^character\.[a-z0-9_]{1,32}$/.test(value)) {
    throw new HttpsError('invalid-argument', 'invalid_character');
  }
  return value;
}

function codeToString(): string {
  const bytes = randomBytes(8);
  return [...bytes].map((byte) => alphabet[byte % alphabet.length]).join('');
}

function validateCommandId(value: unknown): string {
  if (typeof value !== 'string' || value.length < 1 || value.length > 128) {
    throw new HttpsError('invalid-argument', 'invalid_command_id');
  }
  return createHash('sha256').update(value).digest('hex');
}

async function countAttempt(uid: string, kind: 'create' | 'lookup' | 'join'): Promise<void> {
  const ref = db.collection('rateLimits').doc(`${uid}_${kind}`);
  const now = Date.now();
  const max = kind === 'create' ? createLimit : kind === 'lookup' ? lookupLimit : joinLimit;
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const current = snapshot.data();
    const startedAtMs = typeof current?.startedAtMs === 'number' ? current.startedAtMs : now;
    const count =
      now - startedAtMs >= rateWindowMs && now >= startedAtMs
        ? 0
        : typeof current?.count === 'number'
          ? current.count
          : 0;
    if (count >= max) throw new HttpsError('resource-exhausted', 'rate_limited');
    transaction.set(ref, { startedAtMs: count === 0 ? now : startedAtMs, count: count + 1 });
  });
}

function assertCommandReceipt(
  existing: FirebaseFirestore.DocumentSnapshot,
  fingerprint: string,
): CommandReceipt | null {
  if (!existing.exists) return null;
  const data = existing.data();
  if (data?.fingerprint !== fingerprint) {
    throw new HttpsError('already-exists', 'command_id_reused');
  }
  return data.receipt as CommandReceipt;
}

function makeReceipt(room: RoomRecord): CommandReceipt {
  return {
    roomId: room.id,
    revision: room.revision,
    matchId: room.match?.id ?? null,
    version: room.match?.version ?? null,
  };
}

/**
 * Opens a waiting room. The answer repeats the room's [variant], so an app can tell this server applied it: a server
 * from before variants ignores the field and would open a Classic room instead.
 */
export async function createRoom(
  uid: string,
  commandId: unknown,
  turnSeconds: unknown,
  characterInput?: unknown,
  variantInput?: unknown,
): Promise<CommandReceipt & { variant: VariantId }> {
  const hostCharacter = parseCharacter(characterInput);
  const variant = parseVariant(variantInput);
  const commandKey = validateCommandId(commandId);
  // Classic keeps the fingerprint it had before variants, so a retry across the deploy still matches.
  const payload =
    variant === 'classic'
      ? { operation: 'createRoom', turnSeconds }
      : { operation: 'createRoom', turnSeconds, variant };
  const fingerprint = commandFingerprint(payload);
  const receipt = db.collection('receipts').doc(`${uid}_${commandKey}`);
  const existing = await receipt.get();
  const previousReceipt = assertCommandReceipt(existing, fingerprint);
  if (previousReceipt) return { ...previousReceipt, variant };
  await countAttempt(uid, 'create');
  if (turnSeconds !== null && turnSeconds !== 15 && turnSeconds !== 30 && turnSeconds !== 60) {
    throw new HttpsError('invalid-argument', 'invalid_turn_seconds');
  }

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const roomId = db.collection('rooms').doc().id;
    const inviteCode = codeToString();
    const roomRef = db.collection('rooms').doc(roomId);
    const inviteRef = db.collection('invites').doc(inviteCode);
    const result = await db.runTransaction(async (transaction) => {
      const [receiptSnapshot, inviteSnapshot] = await Promise.all([
        transaction.get(receipt),
        transaction.get(inviteRef),
      ]);
      const replay = assertCommandReceipt(receiptSnapshot, fingerprint);
      if (replay) return replay;
      if (inviteSnapshot.exists) return null;
      const room: RoomRecord = {
        id: roomId,
        revision: 1,
        phase: 'waiting',
        hostUid: uid,
        guestUid: null,
        hostCharacter,
        guestCharacter: null,
        turnSeconds,
        variant,
        inviteCode,
        createdAtMs: Date.now(),
        match: null,
        rematchVotes: [],
        dueAtMs: Date.now() + inviteLifetimeMs,
      };
      const result = makeReceipt(room);
      transaction.create(roomRef, room);
      transaction.create(inviteRef, {
        roomId,
        createdAtMs: room.createdAtMs,
        expiresAtMs: room.createdAtMs + inviteLifetimeMs,
        mode: turnSeconds === null ? 'classic' : 'speed',
        turnSeconds,
        hostCharacter,
        variant,
      });
      transaction.create(receipt, { fingerprint, receipt: result });
      return result;
    });
    if (result !== null) return { ...result, variant };
  }
  throw new HttpsError('internal', 'room_creation_failed');
}

export async function previewRoom(
  uid: string,
  codeInput: unknown,
  supportedInput?: unknown,
): Promise<{
  mode: 'classic' | 'speed';
  turnSeconds: TurnSeconds;
  hostCharacter: string | null;
  variant?: VariantId;
}> {
  const supported = parseSupportedVariants(supportedInput);
  await countAttempt(uid, 'lookup');
  const code = normalizeCode(codeInput);
  const snapshot = await db.collection('invites').doc(code).get();
  if (!snapshot.exists) throw new HttpsError('not-found', 'invalid_code');
  const inviteData: unknown = snapshot.data();
  const invite = parseInvite(inviteData);
  if (isInviteExpired(invite.expiresAtMs, Date.now())) throw new HttpsError('failed-precondition', 'expired_invite');
  assertSupported(invite.variant, supported);
  // A Classic answer stays as it was before variants; apps read a missing variant as Classic.
  return {
    mode: invite.mode,
    turnSeconds: invite.turnSeconds,
    hostCharacter: invite.hostCharacter,
    ...(invite.variant === 'classic' ? {} : { variant: invite.variant }),
  };
}

export async function joinRoom(
  uid: string,
  commandId: unknown,
  codeInput: unknown,
  characterInput?: unknown,
  supportedInput?: unknown,
): Promise<CommandReceipt> {
  const guestCharacter = parseCharacter(characterInput);
  const supported = parseSupportedVariants(supportedInput);
  const commandKey = validateCommandId(commandId);
  let code: string;
  try {
    code = normalizeCode(codeInput);
  } catch (error) {
    await countAttempt(uid, 'join');
    throw error;
  }
  const fingerprint = commandFingerprint({ operation: 'joinRoom', code });
  const receipt = db.collection('receipts').doc(`${uid}_${commandKey}`);
  const existing = await receipt.get();
  const previousReceipt = assertCommandReceipt(existing, fingerprint);
  if (previousReceipt) return previousReceipt;
  await countAttempt(uid, 'join');
  const inviteRef = db.collection('invites').doc(code);

  return db.runTransaction(async (transaction) => {
    const receiptSnapshot = await transaction.get(receipt);
    const replay = assertCommandReceipt(receiptSnapshot, fingerprint);
    if (replay) return replay;
    const inviteSnapshot = await transaction.get(inviteRef);
    if (!inviteSnapshot.exists) throw new HttpsError('not-found', 'invalid_code');
    const inviteData: unknown = inviteSnapshot.data();
    const invite = parseInvite(inviteData);
    const roomRef = db.collection('rooms').doc(invite.roomId);
    const roomSnapshot = await transaction.get(roomRef);
    if (!roomSnapshot.exists) throw new HttpsError('not-found', 'invalid_code');
    const room = roomSnapshot.data() as RoomRecord;
    if (isInviteExpired(invite.expiresAtMs, Date.now())) throw new HttpsError('failed-precondition', 'expired_invite');
    if (room.hostUid === uid) throw new HttpsError('permission-denied', 'forbidden');
    if (room.guestUid === uid) {
      const result = makeReceipt(room);
      transaction.create(receipt, { fingerprint, receipt: result });
      return result;
    }
    if (room.phase === 'waiting' && Date.now() >= room.createdAtMs + inviteLifetimeMs) {
      transaction.update(roomRef, { phase: 'closed', revision: room.revision + 1, dueAtMs: null });
      transaction.delete(inviteRef);
      throw new HttpsError('failed-precondition', 'expired_invite');
    }
    if (room.phase !== 'waiting' || room.guestUid !== null) throw new HttpsError('failed-precondition', 'room_full');
    // Checked only for a new seat: a guest already in the room joined with an app that plays it.
    assertSupported(room.variant ?? 'classic', supported);
    const updated = { ...room, guestUid: uid, guestCharacter, revision: room.revision + 1 };
    const result = makeReceipt(updated);
    transaction.update(roomRef, { guestUid: uid, guestCharacter, revision: updated.revision });
    transaction.create(receipt, { fingerprint, receipt: result });
    return result;
  });
}

export async function startMatch(uid: string, commandId: unknown, roomIdInput: unknown): Promise<CommandReceipt> {
  if (
    typeof roomIdInput !== 'string' ||
    roomIdInput.trim().length === 0 ||
    roomIdInput.includes('/') ||
    roomIdInput.length > 128
  ) {
    throw new HttpsError('invalid-argument', 'invalid_room_id');
  }
  const commandKey = validateCommandId(commandId);
  const fingerprint = commandFingerprint({ operation: 'startMatch', roomId: roomIdInput });
  const receipt = db.collection('receipts').doc(`${uid}_${commandKey}`);
  const roomRef = db.collection('rooms').doc(roomIdInput);
  return db.runTransaction(async (transaction) => {
    const receiptSnapshot = await transaction.get(receipt);
    const replay = assertCommandReceipt(receiptSnapshot, fingerprint);
    if (replay) return replay;
    const roomSnapshot = await transaction.get(roomRef);
    if (!roomSnapshot.exists) throw new HttpsError('not-found', 'invalid_room');
    const room = roomSnapshot.data() as RoomRecord;
    if (room.hostUid !== uid) throw new HttpsError('permission-denied', 'forbidden');
    if (room.phase !== 'waiting' || room.guestUid === null) {
      throw new HttpsError('failed-precondition', 'invalid_phase');
    }
    const matchId = db.collection('matchIds').doc().id;
    const now = Date.now();
    const match: NonNullable<RoomRecord['match']> = {
      id: matchId,
      version: 1,
      xUid: room.hostUid,
      oUid: room.guestUid,
      board: initialBoard(room.variant ?? 'classic'),
      deadlineMs: room.turnSeconds === null ? null : now + room.turnSeconds * 1000,
      outcome: null,
    };
    const updated = { ...room, revision: room.revision + 1, phase: 'playing' as const, match };
    const result = makeReceipt(updated);
    const dueAtMs = match.deadlineMs ?? now + 24 * 60 * 60 * 1000;
    transaction.update(roomRef, {
      revision: updated.revision,
      phase: 'playing',
      match,
      dueAtMs,
      dueMatchId: match.id,
      dueVersion: match.version,
    });
    transaction.create(receipt, { fingerprint, receipt: result });
    return result;
  });
}

export async function getRoomClock(uid: string, roomIdInput: unknown): Promise<{ serverNowMs: number }> {
  if (
    typeof roomIdInput !== 'string' ||
    roomIdInput.trim().length === 0 ||
    roomIdInput.includes('/') ||
    roomIdInput.length > 128
  ) {
    throw new HttpsError('invalid-argument', 'invalid_room_id');
  }
  const snapshot = await db.collection('rooms').doc(roomIdInput).get();
  if (!snapshot.exists) throw new HttpsError('not-found', 'invalid_room');
  const room = snapshot.data() as RoomRecord;
  if (room.hostUid !== uid && room.guestUid !== uid) throw new HttpsError('permission-denied', 'forbidden');
  return { serverNowMs: Date.now() };
}

export function isInviteExpired(expiresAtMs: number, nowMs: number): boolean {
  return nowMs >= expiresAtMs;
}
