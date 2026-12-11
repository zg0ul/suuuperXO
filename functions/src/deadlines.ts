import { getFunctions } from 'firebase-admin/functions';
import { onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { onTaskDispatched } from 'firebase-functions/v2/tasks';
import { HttpsError } from 'firebase-functions/v2/https';
import { GAME_RUNTIME, REGION } from './options.js';
import { db, type RoomRecord } from './rooms.js';
import { expireRoom, finalizeDeadline, purgeRoom } from './matches.js';

export interface DeadlineTask {
  roomId: string;
  matchId: string;
  version: number;
  deadlineMs: number;
}

export function deadlineScheduleForUpdate(
  before: RoomRecord | null,
  after: RoomRecord,
): { data: DeadlineTask; scheduleTime: Date } | null {
  const match = after.match;
  if (after.phase !== 'playing' || after.turnSeconds === null || !match || match.deadlineMs === null) return null;
  const previous = before?.match;
  if (previous?.id === match.id && previous.version === match.version && previous.deadlineMs === match.deadlineMs)
    return null;
  return {
    data: { roomId: after.id, matchId: match.id, version: match.version, deadlineMs: match.deadlineMs },
    scheduleTime: new Date(match.deadlineMs),
  };
}

function parseDeadlineTask(input: unknown): DeadlineTask | null {
  if (input === null || typeof input !== 'object' || Array.isArray(input)) return null;
  const data = input as Record<string, unknown>;
  if (
    typeof data.roomId !== 'string' ||
    data.roomId.length === 0 ||
    data.roomId.includes('/') ||
    typeof data.matchId !== 'string' ||
    data.matchId.length === 0 ||
    data.matchId.includes('/') ||
    !Number.isInteger(data.version) ||
    !Number.isSafeInteger(data.deadlineMs)
  )
    return null;
  return {
    roomId: data.roomId,
    matchId: data.matchId,
    version: data.version as number,
    deadlineMs: data.deadlineMs as number,
  };
}

export const scheduleRoomDeadline = onDocumentUpdated('rooms/{roomId}', async (event) => {
  const change = event.data;
  if (!change) return;
  const afterSnapshot = change.after;
  if (!afterSnapshot?.exists) return;
  const beforeSnapshot = change.before;
  const before = beforeSnapshot.exists ? (beforeSnapshot.data() as unknown as RoomRecord) : null;
  const after = afterSnapshot.data() as unknown as RoomRecord;
  const scheduled = deadlineScheduleForUpdate(before, after);
  if (scheduled) {
    await getFunctions()
      .taskQueue<DeadlineTask>(`locations/${REGION}/functions/finalizeRoomDeadline`)
      .enqueue(scheduled.data, { scheduleTime: scheduled.scheduleTime });
  }
});

export const finalizeRoomDeadline = onTaskDispatched<DeadlineTask>(
  { invoker: GAME_RUNTIME ?? 'private', retry: true },
  async (request) => {
    const task = parseDeadlineTask(request.data);
    if (!task) throw new HttpsError('invalid-argument', 'invalid_deadline_task');
    await finalizeDeadline(task.roomId, task.matchId, task.version, task.deadlineMs);
  },
);

export async function processDueRooms(nowMs = Date.now()): Promise<number> {
  const due = await db.collection('rooms').where('dueAtMs', '<=', nowMs).orderBy('dueAtMs').limit(100).get();
  let processed = 0;
  for (const document of due.docs) {
    const data = document.data() as unknown as RoomRecord;
    if (data.phase === 'closed') {
      if (await purgeRoom(document.id, nowMs)) processed += 1;
    } else if (data.phase === 'playing' && typeof data.match?.deadlineMs === 'number') {
      if (await finalizeDeadline(document.id, data.match.id, data.match.version, data.match.deadlineMs)) processed += 1;
    } else if (await expireRoom(document.id, nowMs)) processed += 1;
  }
  return processed;
}

export const sweepRoomDeadlines = onSchedule('every 1 minutes', async () => {
  await processDueRooms();
});
