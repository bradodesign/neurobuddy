import test from "node:test";
import assert from "node:assert/strict";
import { classify, newState, noteFocus, observeIdle, tick, snooze } from "../extension/drift.js";

const M = 60000;
const t0 = 1_700_000_000_000;

test("classify: trabalho, distração, depende, subdomínios", () => {
  assert.equal(classify("https://www.figma.com/file/x"), "work");
  assert.equal(classify("https://m.youtube.com/watch"), "distraction");
  assert.equal(classify("https://example.com"), "depends");
  assert.equal(classify("not a url"), "depends");
  assert.equal(classify("https://foo.com", { workHosts: ["foo.com"] }), "work");
});

test("trocas: 8 trocas em 2 min disparam 'switches' (média)", () => {
  const s = newState(t0);
  let ev = null;
  for (let i = 0; i < 8; i++) { noteFocus(s, "depends", t0 + i * 1000); ev = tick(s, 0, t0 + i * 1000, 2); }
  assert.equal(ev, "switches");
  assert.equal(s.nudges, 1);
});

test("trocas entre sites de trabalho não contam", () => {
  const s = newState(t0);
  for (let i = 0; i < 20; i++) { noteFocus(s, "work", t0 + i * 1000); assert.equal(tick(s, 0, t0 + i * 1000, 3), null); }
});

test("distração contínua dispara após o limiar", () => {
  const s = newState(t0);
  noteFocus(s, "distraction", t0);
  assert.equal(tick(s, 0, t0 + 1 * M, 2), null);
  assert.equal(tick(s, 0, t0 + 2 * M, 2), "distraction");
});

test("recuo: segundo aviso só depois do dobro do cooldown", () => {
  const s = newState(t0);
  noteFocus(s, "distraction", t0);
  assert.equal(tick(s, 0, t0 + 2 * M, 2), "distraction");      // cooldown base 5 min, streak 1 → 10 min
  assert.equal(tick(s, 0, t0 + 8 * M, 2), null);
  assert.equal(tick(s, 0, t0 + 12.5 * M, 2), "distraction");
});

test("BUG v0.2 corrigido: silenciado não gasta avisos nem aumenta o recuo", () => {
  const s = newState(t0);
  snooze(s, t0);
  noteFocus(s, "distraction", t0);
  assert.equal(tick(s, 0, t0 + 5 * M, 2), null);
  assert.equal(s.streak, 0);
  assert.equal(s.nudges, 0);
  assert.equal(tick(s, 0, t0 + 16 * M, 2), "distraction"); // silêncio acabou (15 min)
});

test("preso: parado 3 min dispara uma vez; ausente (10+ min) não", () => {
  const s = newState(t0);
  noteFocus(s, "work", t0);
  assert.equal(tick(s, 179, t0 + 3 * M, 2), null);
  assert.equal(tick(s, 181, t0 + 3 * M, 2), "stuck");
  assert.equal(tick(s, 200, t0 + 4 * M, 2), null);
  const a = newState(t0);
  assert.equal(tick(a, 700, t0 + 12 * M, 2), null);
});

test("paridade com Swift: parado a olhar para distração não é 'preso'", () => {
  const s = newState(t0);
  noteFocus(s, "distraction", t0);
  s.lastNudge = t0; // evita o aviso de distração neste teste
  assert.equal(tick(s, 200, t0 + 1 * M, 2), null);
});

test("pausa após 90 min ativo; parar 3+ min repõe", () => {
  const s = newState(t0);
  assert.equal(tick(s, 0, t0 + 89 * M, 2), null);
  assert.equal(tick(s, 0, t0 + 90 * M, 2), "pause");
  assert.equal(tick(s, 0, t0 + 100 * M, 2), null);
  const r = newState(t0);
  tick(r, 0, t0 + 60 * M, 2);
  tick(r, 200, t0 + 61 * M, 2); // pausa natural
  assert.equal(tick(r, 0, t0 + 95 * M, 2), null);
});

test("observeIdle converte estado do Chrome em segundos", () => {
  const s = newState(t0);
  assert.equal(observeIdle(s, true, t0), 15);
  assert.equal(observeIdle(s, true, t0 + 60000), 75);
  assert.equal(observeIdle(s, false, t0 + 61000), 0);
});
