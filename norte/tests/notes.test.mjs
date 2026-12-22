import test from "node:test";
import assert from "node:assert/strict";
import { HERE, NEXT, monthNotes, returns } from "../extension/notes.js";

const month = (activeDays, started = 0, completed = 0, goals = 0, goalsDone = 0) =>
  ({ activeDays, sessions: { started, completed }, plans: { goals }, closes: { goalsDone } });

test("counts how often someone came back after days away", () => {
  assert.equal(returns([]), 0);
  assert.equal(returns([3, 4, 5]), 0);
  assert.equal(returns([9, 2, 3, 12]), 2);
});

test("the notes change every month and stay the same within one", () => {
  for (const m of [month([1, 2]), month([1, 2, 5, 6, 9], 5, 2, 6, 1), month([1, 2, 3, 4, 5, 6], 3, 3, 2, 2)]) {
    let last = [];
    for (let k = 0; k < 48; k++) {
      const key = `${2026 + Math.floor(k / 12)}-${String((k % 12) + 1).padStart(2, "0")}`, now = monthNotes(key, m);
      assert.deepEqual(now, monthNotes(key, m));
      assert.notEqual(now[0], last[0]); assert.notEqual(now[1], last[1]);
      last = now;
    }
  }
});

test("no praise, no blame, no shouting, and good grammar for one", () => {
  for (const f of Object.values({ ...HERE, ...NEXT }).flat()) for (const n of [1, 2, 6]) {
    const s = f(n);
    assert.doesNotMatch(s, /!|great|well done|amazing|proud|should|only \d|streak|in a row|better than/i, s);
    assert.doesNotMatch(s, /undefined|NaN|\b1 (days|sessions|goals)\b/, s);
    assert.ok(s.length <= 85, s);
  }
});
