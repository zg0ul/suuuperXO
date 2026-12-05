import assert from 'node:assert/strict';
import { getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import test from 'node:test';
import { deadlineScheduleForUpdate } from '../src/deadlines.js';
import type { RoomRecord } from '../src/rooms.js';

function room(overrides: Partial<RoomRecord> = {}): RoomRecord {
  return {
    id: 'room-1',
    revision: 2,
    phase: 'playing',
    hostUid: 'host',
    guestUid: 'guest',
    turnSeconds: 15,
    inviteCode: '01234567',
    createdAtMs: 100,
    rematchVotes: [],
    match: {
      id: 'match-1',
      version: 2,
      xUid: 'host',
      oUid: 'guest',
      deadlineMs: 20_000,
      outcome: null,
      board: {
        cells: Array.from({ length: 81 }, () => null),
        boards: Array.from({ length: 9 }, () => 'open'),
        turn: 'O',
        nextBoard: null,
        winner: null,
        lastMove: null,
      },
    },
    ...overrides,
  };
}

void test('speed deadline schedule carries the current match guard and exact deadline', () => {
  const before = room({ revision: 1, match: { ...room().match!, version: 1, deadlineMs: 5_000 } });
  const after = room();
  assert.deepEqual(deadlineScheduleForUpdate(before, after), {
    data: { roomId: 'room-1', matchId: 'match-1', version: 2, deadlineMs: 20_000 },
    scheduleTime: new Date(20_000),
  });
});

void test('deadline scheduling skips classic, finished and unchanged room versions', () => {
  const before = room();
  assert.equal(deadlineScheduleForUpdate(before, room({ turnSeconds: null })), null);
  assert.equal(deadlineScheduleForUpdate(before, room({ phase: 'finished' })), null);
  assert.equal(deadlineScheduleForUpdate(before, room({ revision: 3 })), null);
  assert.equal(deadlineScheduleForUpdate(before, room({ match: { ...before.match!, deadlineMs: null } })), null);
});

void test('a queued Speed turn finalizes at its stored deadline in the emulator', async () => {
  const app = getApps()[0] ?? initializeApp({ projectId: 'demo-suuuperxo' });
  const db = getFirestore(app);
  const ref = db.collection('rooms').doc(`scheduled-${crypto.randomUUID()}`);
  const now = Date.now();
  await ref.set(room({ id: ref.id, phase: 'waiting', match: null, dueAtMs: now + 86_400_000 }));
  const deadlineMs = Date.now() + 1_500;
  await ref.update({ phase: 'playing', match: { ...room().match!, deadlineMs }, dueAtMs: deadlineMs });

  let current = (await ref.get()).data() as RoomRecord;
  const timeout = Date.now() + 8_000;
  while (current.phase === 'playing' && Date.now() < timeout) {
    await new Promise((resolve) => setTimeout(resolve, 100));
    current = (await ref.get()).data() as RoomRecord;
  }
  assert.equal(current.phase, 'finished');
  assert.deepEqual(current.match?.outcome, { reason: 'timeout', winner: 'X' });
});
