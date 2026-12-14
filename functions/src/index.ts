// Imported first so global options apply before any function is defined.
import './options.js';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';
import {
  createRoom as createRoomCommand,
  getRoomClock as getRoomClockCommand,
  joinRoom as joinRoomCommand,
  previewRoom as previewRoomCommand,
  startMatch as startMatchCommand,
} from './rooms.js';
import {
  leaveRoom as leaveRoomCommand,
  resign as resignCommand,
  submitMove as submitMoveCommand,
  voteRematch as voteRematchCommand,
} from './matches.js';
import { deletePlayerData } from './accounts.js';

export { finalizeRoomDeadline, scheduleRoomDeadline, sweepRoomDeadlines } from './deadlines.js';
export { capBilling } from './billing.js';

function authenticatedUid(request: CallableRequest<unknown>): string {
  if (!request.auth) throw new HttpsError('unauthenticated', 'unauthenticated');
  return request.auth.uid;
}

function inputField(request: CallableRequest<unknown>, key: string): unknown {
  const data: unknown = request.data;
  if (data === null || typeof data !== 'object' || Array.isArray(data)) {
    throw new HttpsError('invalid-argument', 'invalid_request');
  }
  return (data as Record<string, unknown>)[key];
}

export const createRoom = onCall(async (request) =>
  createRoomCommand(
    authenticatedUid(request),
    inputField(request, 'commandId'),
    inputField(request, 'turnSeconds'),
    inputField(request, 'character'),
    inputField(request, 'variant'),
  ),
);

export const previewRoom = onCall(async (request) =>
  previewRoomCommand(authenticatedUid(request), inputField(request, 'code'), inputField(request, 'supportedVariants')),
);

export const joinRoom = onCall(async (request) =>
  joinRoomCommand(
    authenticatedUid(request),
    inputField(request, 'commandId'),
    inputField(request, 'code'),
    inputField(request, 'character'),
    inputField(request, 'supportedVariants'),
  ),
);

export const startMatch = onCall(async (request) =>
  startMatchCommand(authenticatedUid(request), inputField(request, 'commandId'), inputField(request, 'roomId')),
);

export const getRoomClock = onCall(async (request) =>
  getRoomClockCommand(authenticatedUid(request), inputField(request, 'roomId')),
);

export const submitMove = onCall(async (request) =>
  submitMoveCommand(
    authenticatedUid(request),
    inputField(request, 'commandId'),
    inputField(request, 'roomId'),
    inputField(request, 'matchId'),
    inputField(request, 'expectedVersion'),
    inputField(request, 'board'),
    inputField(request, 'cell'),
  ),
);

export const resign = onCall(async (request) =>
  resignCommand(
    authenticatedUid(request),
    inputField(request, 'commandId'),
    inputField(request, 'roomId'),
    inputField(request, 'matchId'),
  ),
);

export const voteRematch = onCall(async (request) =>
  voteRematchCommand(
    authenticatedUid(request),
    inputField(request, 'commandId'),
    inputField(request, 'roomId'),
    inputField(request, 'matchId'),
    inputField(request, 'accept'),
  ),
);

export const leaveRoom = onCall(async (request) =>
  leaveRoomCommand(authenticatedUid(request), inputField(request, 'commandId'), inputField(request, 'roomId')),
);

/** Deletes the caller's online identity and data. Takes no input. */
export const deleteMyData = onCall(async (request) => deletePlayerData(authenticatedUid(request)));
