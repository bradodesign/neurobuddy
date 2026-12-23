import test from "node:test";
import assert from "node:assert/strict";
import { REPORT_API, autoDue, autoShare, shareMonth, unshareMonth } from "../extension/share.js";
import { emptyMonth } from "../extension/stats.js";

const used = () => ({ ...emptyMonth(), activeDays: [1, 2] });
const stats = { "2026-10": used(), "2026-11": used(), "2026-12": used() };
const jan = new Date(2027, 0, 2, 10);
function world(data, ok = true) {
  const sent = [], S = data;
  globalThis.chrome = { storage: { local: { get: async (k) => Object.fromEntries(k.filter((x) => x in S).map((x) => [x, structuredClone(S[x])])), set: async (o) => { Object.assign(S, structuredClone(o)); }, remove: async (k) => { for (const x of [k].flat()) delete S[x]; } } } };
  globalThis.fetch = async (url, o) => { sent.push({ url, ...JSON.parse(o.body) }); return { ok, status: ok ? 200 : 500 }; };
  return { sent, S };
}

test("nothing is ever sent alone unless the person turned it on", async () => {
  const { sent } = world({ stats });
  assert.equal(autoDue(stats, {}, jan), null);
  assert.equal(await autoShare(jan), null);
  assert.equal(sent.length, 0);
});

test("only months that ended, from the month the person agreed", () => {
  assert.equal(autoDue(stats, { auto: { since: "2026-12" } }, new Date(2026, 11, 31)), null);
  assert.equal(autoDue(stats, { auto: { since: "2026-12" } }, jan), "2026-12");
  assert.equal(autoDue({ "2026-12": emptyMonth() }, { auto: { since: "2026-12" } }, jan), null);
});

test("sends once, without written answers, only to uxmessy.com", async () => {
  const { sent, S } = world({ stats, auto: { since: "2026-12" } });
  assert.equal(await autoShare(jan), "2026-12");
  assert.equal(await autoShare(jan), null);
  assert.equal(sent.length, 1);
  assert.equal(new URL(sent[0].url).origin, "https://uxmessy.com"); assert.equal(sent[0].url, REPORT_API);
  assert.deepEqual(sent[0].report.answers, {}); assert.equal(sent[0].report.settings.automatic, "yes");
  assert.equal(S.shared["2026-12"], sent[0].code);
});

test("a month the person deleted is not sent again", async () => {
  const { sent } = world({ stats, auto: { since: "2026-12" } });
  await autoShare(jan); await unshareMonth("2026-12");
  assert.equal(sent[1].remove, true); assert.equal(sent[1].code, sent[0].code);
  assert.equal(await autoShare(jan), null);
});

test("when it fails, it waits and keeps the same code", async () => {
  const w = world({ stats, auto: { since: "2026-12" } }, false);
  assert.equal(await autoShare(jan), null); assert.equal(await autoShare(jan), null);
  assert.equal(w.sent.length, 1); assert.equal(w.S.shared, undefined);
  await autoShare(new Date(jan.getTime() + 7 * 3600e3));
  assert.equal(w.sent.length, 2); assert.equal(w.sent[1].code, w.sent[0].code);
  await assert.rejects(shareMonth({ month: "2026-11" }));
});
