import assert from 'node:assert/strict';

const projectId = 'demo-suuuperxo';
const authBase = 'http://127.0.0.1:9099';
const firestoreBase = 'http://127.0.0.1:8080';
const functionsBase = `http://127.0.0.1:5001/${projectId}/europe-west1`;

export interface TestUser {
  uid: string;
  idToken: string;
}

export async function createUser(): Promise<TestUser> {
  const response = await fetch(`${authBase}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-api-key`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: `${crypto.randomUUID()}@example.test`,
      password: 'Password123!',
      returnSecureToken: true,
    }),
  });
  const body = await response.text();
  assert.equal(response.ok, true, body);
  const result = JSON.parse(body) as { localId: string; idToken: string };
  return { uid: result.localId, idToken: result.idToken };
}

export async function callFunction<T>(user: TestUser, name: string, data: unknown): Promise<T> {
  const response = await fetch(`${functionsBase}/${name}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${user.idToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ data }),
  });
  const payload = (await response.json()) as { result?: T; error?: { message?: string; status?: string } };
  if (!response.ok) throw new Error(payload.error?.message ?? `Callable ${name} failed (${response.status})`);
  assert.ok(payload.result);
  return payload.result;
}

export async function callableError(user: TestUser, name: string, data: unknown): Promise<string> {
  const response = await fetch(`${functionsBase}/${name}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${user.idToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ data }),
  });
  const payload = (await response.json()) as { error?: { message?: string } };
  assert.equal(response.ok, false);
  return payload.error?.message ?? '';
}

export async function firestoreRequest(
  user: TestUser,
  path: string,
  method = 'GET',
  body?: unknown,
): Promise<Response> {
  return fetch(`${firestoreBase}/v1/projects/${projectId}/databases/(default)/documents/${path}`, {
    method,
    headers: {
      Authorization: `Bearer ${user.idToken}`,
      'Content-Type': 'application/json',
    },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
}
