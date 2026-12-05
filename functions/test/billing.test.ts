import assert from 'node:assert/strict';
import test from 'node:test';
import { budgetExceeded } from '../src/billing.js';

void test('caps only when actual cost passes the budget', () => {
  assert.equal(budgetExceeded({ costAmount: 5.01, budgetAmount: 5 }), true);
  assert.equal(budgetExceeded({ costAmount: 5, budgetAmount: 5 }), false);
  assert.equal(budgetExceeded({ costAmount: 1, budgetAmount: 5 }), false);
  assert.equal(budgetExceeded({ costAmount: 9, budgetAmount: 0 }), false);
  assert.equal(budgetExceeded({ costAmount: '9', budgetAmount: 5 }), false);
  assert.equal(budgetExceeded(null), false);
});
