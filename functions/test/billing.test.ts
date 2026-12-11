import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import test from 'node:test';
import { GoogleAuth } from 'google-auth-library';
import { budgetExceeded, capBilling } from '../src/billing.js';

void test('production functions use separate game and billing runtime identities', () => {
  const inspect = (project: string) => JSON.parse(execFileSync(process.execPath, ['-e', `
    const f = require('./lib/src/index.js');
    console.log(JSON.stringify(Object.fromEntries(Object.entries(f).map(([name, fn]) =>
      [name, fn.__endpoint?.serviceAccountEmail ?? null]))));
  `], { env: { ...process.env, GCLOUD_PROJECT: project }, encoding: 'utf8' })) as Record<string, string | null>;
  const prod = inspect('suuuperxo');
  for (const name of ['createRoom', 'previewRoom', 'joinRoom', 'startMatch', 'getRoomClock', 'submitMove',
    'resign', 'voteRematch', 'leaveRoom', 'scheduleRoomDeadline', 'finalizeRoomDeadline', 'sweepRoomDeadlines']) {
    assert.equal(prod[name], 'game-runtime@suuuperxo.iam.gserviceaccount.com', name);
  }
  assert.equal(prod.capBilling, 'billing-cutoff@suuuperxo.iam.gserviceaccount.com');
  assert.ok(Object.values(inspect('suuuperxo-dev')).every((identity) => identity === null));
});

void test('deadline queue allows only the production game identity to enqueue and invoke', () => {
  const invokers = (project: string) => JSON.parse(execFileSync(process.execPath, ['-e', `
    console.log(JSON.stringify(require('./lib/src/index.js').finalizeRoomDeadline.__endpoint.taskQueueTrigger.invoker));
  `], { env: { ...process.env, GCLOUD_PROJECT: project }, encoding: 'utf8' })) as string[];
  assert.deepEqual(invokers('suuuperxo'), ['game-runtime@suuuperxo.iam.gserviceaccount.com']);
  assert.deepEqual(invokers('suuuperxo-dev'), ['private']);
});

void test('caps only when actual cost passes the budget', () => {
  assert.equal(budgetExceeded({ costAmount: 5.01, budgetAmount: 5 }), true);
  assert.equal(budgetExceeded({ costAmount: 5, budgetAmount: 5 }), false);
  assert.equal(budgetExceeded({ costAmount: 1, budgetAmount: 5 }), false);
  assert.equal(budgetExceeded({ costAmount: 9, budgetAmount: 0 }), false);
  assert.equal(budgetExceeded({ costAmount: '9', budgetAmount: 5 }), false);
  assert.equal(budgetExceeded({ forecastAmount: 20, budgetAmount: 5 }), false);
  assert.equal(budgetExceeded(null), false);
});

void test('cutoff handler checks message attributes before making project-scoped billing requests', async (t) => {
  const previousProject = process.env.GCLOUD_PROJECT;
  process.env.GCLOUD_PROJECT = 'suuuperxo';
  t.after(() => {
    if (previousProject === undefined) delete process.env.GCLOUD_PROJECT;
    else process.env.GCLOUD_PROJECT = previousProject;
  });
  const calls: unknown[] = [];
  let enabled = false;
  const request = (options: unknown) => {
    calls.push(options);
    return Promise.resolve({ data: { billingEnabled: enabled } });
  };
  t.mock.method(GoogleAuth.prototype, 'getClient', (() => Promise.resolve({ request })) as unknown as typeof GoogleAuth.prototype.getClient);
  const payload = { costAmount: 10.01, budgetAmount: 10, currencyCode: 'USD' };
  const message = (data: unknown, budgetId: string) => ({
    data: { message: { json: data, attributes: { budgetId } } },
  }) as unknown as Parameters<typeof capBilling.run>[0];
  const budgetId = '9eeef12f-fe17-4d99-83b1-e96a0d994d5f';
  await capBilling.run(message(payload, 'unrelated'));
  await capBilling.run(message({ ...payload, currencyCode: 'EUR' }, budgetId));
  await capBilling.run(message({ ...payload, costAmount: 0 }, budgetId));
  assert.deepEqual(calls, []);
  const url = 'https://cloudbilling.googleapis.com/v1/projects/suuuperxo/billingInfo';
  await capBilling.run(message(payload, budgetId));
  assert.deepEqual(calls, [{ url }]);
  calls.length = 0;
  enabled = true;
  await capBilling.run(message(payload, budgetId));
  assert.deepEqual(calls, [{ url }, { url, method: 'PUT', data: { billingAccountName: '' } }]);
});

void test('production cutoff accepts only the configured budget and currency', () => {
  const payload = { costAmount: 10.01, budgetAmount: 10, currencyCode: 'USD' };
  const attributes = { budgetId: '9eeef12f-fe17-4d99-83b1-e96a0d994d5f' };
  assert.equal(budgetExceeded(payload, 'suuuperxo', attributes), true);
  assert.equal(budgetExceeded(payload, 'suuuperxo', { budgetId: 'unrelated' }), false);
  assert.equal(budgetExceeded(payload, 'suuuperxo', {}), false);
  assert.equal(budgetExceeded({ ...payload, currencyCode: 'EUR' }, 'suuuperxo', attributes), false);
  assert.equal(budgetExceeded(payload, 'suuuperxo-dev', {}), true);
});
