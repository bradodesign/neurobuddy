// Dicas da primeira vez, "onde é que eu ia" e endereços de sítios.
import { test } from "node:test";
import assert from "node:assert/strict";
import { TIPS, nextTip, seeTip } from "../extension/tips.js";
import { leftOff, stillOpen } from "../extension/left.js";
import { siteOf } from "../extension/prefs.js";

test("tips show one at a time, only when on, and stop at the end", () => {
  assert.equal(nextTip(undefined, "morning"), null);
  let t = { on: true, seen: [] };
  assert.equal(nextTip(t, "idle").id, "task");
  t = seeTip(t, "task");
  assert.equal(nextTip(t, "idle").id, "minutes");
  for (const { id } of TIPS) t = seeTip(t, id);
  assert.equal(t.on, false);
});
test("where you stopped lasts for the day, until it is done or closed", () => {
  const now = new Date(2026, 11, 23, 15, 0).getTime();
  const left = leftOff({ task: "Write the brief", minutes: 40, endsAt: now + 12 * 60000 }, now);
  assert.equal(left.left, 12);
  assert.equal(stillOpen(left, null, new Date(now + 3600e3)), left);
  assert.equal(stillOpen(left, null, new Date(now + 86400e3)), null);
  assert.equal(stillOpen(left, { goals: [{ text: "Write the brief", done: true }] }, new Date(now)), null);
  assert.equal(stillOpen(left, { goals: [], closed: true }, new Date(now)), null);
  assert.equal(leftOff(null), null);
});
test("a site can be written in any way", () => {
  assert.equal(siteOf("https://www.YouTube.com/watch?v=1"), "youtube.com");
  assert.equal(siteOf(" pinterest.com "), "pinterest.com");
  assert.equal(siteOf("not a site"), "");
  assert.equal(siteOf("youtube"), "");
});
