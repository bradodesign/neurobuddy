import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { nextIndex, nextClip } from "../extension/voice.js";

test("saco baralhado: passa por todas antes de repetir", () => {
  const bags = {};
  for (let round = 0; round < 5; round++) {
    const seen = new Set();
    for (let i = 0; i < 20; i++) seen.add(nextIndex(bags, "drift", 20));
    assert.equal(seen.size, 20);
  }
});

test("nunca a mesma duas vezes seguidas, mesmo entre sacos", () => {
  const bags = {};
  let prev = null;
  for (let i = 0; i < 2000; i++) {
    const n = nextIndex(bags, "stuck", 3);
    assert.notEqual(n, prev);
    prev = n;
  }
});

test("tipos são independentes; sem clips devolve null", () => {
  const bags = {};
  const m = { kinds: { drift: [{ file: "drift/01.wav" }], end: [] } };
  assert.equal(nextClip(bags, m, "drift"), "drift/01.wav");
  assert.equal(nextClip(bags, m, "drift"), "drift/01.wav");
  assert.equal(nextClip(bags, m, "end"), null);
  assert.equal(nextClip(bags, m, "nada"), null);
  assert.equal(nextClip(bags, null, "drift"), null);
});

test("voice-lines.json: tipos usados pelas apps existem e não há frases repetidas", () => {
  const d = JSON.parse(readFileSync(new URL("../shared/voice-lines.json", import.meta.url)));
  for (const k of ["drift", "stuck", "pause", "end", "morning", "closePrompt", "closed"]) {
    assert.ok(d.kinds[k]?.length >= 10, k);
  }
  const all = Object.values(d.kinds).flat();
  assert.equal(new Set(all).size, all.length);
  for (const line of all) assert.ok(!/\{[ntm]\}/.test(line), `sem placeholders: ${line}`);
});
