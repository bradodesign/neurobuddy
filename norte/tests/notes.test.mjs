import test from "node:test";
import assert from "node:assert/strict";
import { HERE, HELPS, monthNotes, returns } from "../extension/notes.js";
import { emptyMonth } from "../extension/stats.js";

const month = (activeDays, more = {}) => ({ ...emptyMonth(), activeDays, ...more });
const busy = { sessions: { started: 9, completed: 4, stoppedEarly: 5 }, nudges: { drift: 8, stuck: 4, pause: 1 }, snoozes: 4, plans: { goals: 6 }, closes: { count: 5, goalsDone: 1, withNextStep: 2 } };

test("counts how often someone came back after days away", () => {
  assert.equal(returns([]), 0);
  assert.equal(returns([3, 4, 5]), 0);
  assert.equal(returns([9, 2, 3, 12]), 2);
});

test("the closing texts change every month and stay the same within one", () => {
  for (const m of [month([1]), month([1, 2, 3], { sessions: { started: 2, completed: 2, stoppedEarly: 0 } }), month([1, 2, 5, 9], busy)]) {
    let last = { helps: [] };
    for (let k = 0; k < 48; k++) {
      const key = `${2026 + Math.floor(k / 12)}-${String((k % 12) + 1).padStart(2, "0")}`, now = monthNotes(key, m);
      assert.deepEqual(now, monthNotes(key, m));
      assert.notEqual(now.line, last.line);
      assert.ok(now.helps.length >= 2 && now.helps.length <= 3);
      assert.equal(new Set(now.helps).size, now.helps.length);
      assert.ok(now.helps.every((h) => !last.helps.includes(h)));
      last = now;
    }
  }
});

test("a tip only shows when the month gives a reason for it", () => {
  const { helps } = monthNotes("2026-11", month([1, 2], { snoozes: 3 }));
  assert.ok(HELPS.muted.includes(helps[0]));
  assert.ok(!helps.some((h) => HELPS.drift.includes(h) || HELPS.goals.includes(h)));
});

test("no praise, no blame, no shouting, and good grammar for one", () => {
  const all = [...Object.values(HERE).flat().flatMap((f) => [`1 ${f(1)}`, `6 ${f(6)}`]), ...Object.values(HELPS).flat()];
  for (const t of all) {
    assert.doesNotMatch(t, /!|great|well done|amazing|proud|should|must|fail|streak|in a row|better than/i, t);
    assert.doesNotMatch(t, /undefined|NaN|^1 (fresh )?(days|times|sessions|starts|returns|breaks|gaps|beginnings)\b/, t);
    assert.ok(t.length <= 70, t);
  }
});
