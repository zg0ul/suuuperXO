import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import test from 'node:test';
import { applyMove, standardResetRush, type Move, type ResetRushRules, type WireBoard } from '../src/game_rules.js';

interface Fixture {
  name: string;
  before: WireBoard;
  move: Move;
  after?: WireBoard;
  illegal?: true;
  /** Reset Rush settings other than the standard ones, for playtest options. */
  rules?: ResetRushRules;
}

const fixtures = JSON.parse(readFileSync(join(process.cwd(), '../test/fixtures/game_rules.json'), 'utf8')) as Fixture[];

for (const fixture of fixtures) {
  void test(fixture.name, () => {
    const result = applyMove(fixture.before, fixture.move, fixture.rules ?? standardResetRush);
    if (fixture.illegal) assert.equal(result, null);
    else assert.deepEqual(result, fixture.after);
  });
}

void test('rejects fractional coordinates at the runtime boundary', () => {
  const empty: WireBoard = {
    cells: Array.from({ length: 81 }, () => null),
    boards: Array.from({ length: 9 }, () => 'open'),
    turn: 'X',
    nextBoard: null,
    winner: null,
    lastMove: null,
  };
  assert.equal(applyMove(empty, { board: 0.5, cell: 1 }), null);
  assert.equal(applyMove(empty, { board: 0, cell: 1.5 }), null);
});
