import test from "node:test";
import assert from "node:assert/strict";
import { dayKey, newPlan, needsMorning, seedGoals, shouldPromptClose, closeDay } from "../extension/day.js";
import { fill, say } from "../extension/say.js";

const mon = new Date(2026, 9, 19, 9, 0);
const monLate = new Date(2026, 9, 19, 17, 30);
const tue = new Date(2026, 9, 20, 9, 0);

test("dayKey usa a data local", () => assert.equal(dayKey(mon), "2026-10-19"));

test("Arranque: limpa vazios e limita a 3", () => {
  const p = newPlan([" a ", "", "b", "c", "d"], mon);
  assert.deepEqual(p.goals.map((g) => g.text), ["a", "b", "c"]);
  assert.equal(needsMorning(p, mon), false);
  assert.equal(needsMorning(p, tue), true);
  assert.equal(needsMorning(undefined, tue), true);
});

test("Saltar = plano vazio, não volta a perguntar hoje", () => {
  assert.equal(needsMorning(newPlan([], mon), mon), false);
});

test("Fecho alimenta o Arranque seguinte", () => {
  const p = newPlan(["case study", "emails"], mon);
  const { plan, carry } = closeDay(p, { done: [1], open: "secção 3", nextStep: "rever ecrã 3" }, monLate);
  assert.equal(plan.closed, true);
  assert.deepEqual(plan.goals.map((g) => g.done), [false, true]);
  assert.deepEqual(seedGoals(plan, carry), ["rever ecrã 3"]);
});

test("Sem Fecho, o Arranque sugere o que ficou por fazer", () => {
  const p = newPlan(["a", "b"], mon);
  p.goals[0].done = true;
  assert.deepEqual(seedGoals(p, null), ["b"]);
});

test("Sugerir fecho só depois da hora, hoje, e se não fechado", () => {
  const p = newPlan(["a"], mon);
  assert.equal(shouldPromptClose(p, mon, 17), false);
  assert.equal(shouldPromptClose(p, monLate, 17), true);
  assert.equal(shouldPromptClose(closeDay(p, {}, monLate).plan, monLate, 17), false);
  assert.equal(shouldPromptClose(p, new Date(2026, 9, 20, 18), 17), false);
});

test("frases sem nome não deixam vírgulas soltas", () => {
  assert.equal(fill("{n}, still on {t}?", { task: "Figma" }), "Still on Figma?");
  assert.equal(fill("Good morning, {n}. What's today's north?", {}), "Good morning. What's today's north?");
  assert.equal(say("closedEmpty", { name: "Sam" }), "Day closed, Sam. See you tomorrow.");
  assert.throws(() => say("nada"));
});

test("depois da meia-noite ainda é o mesmo dia, até às 5h", () => {
  const plan = newPlan(["Finish the slides"], new Date(2026, 9, 19, 22));
  const night = new Date(2026, 9, 20, 3, 50), morning = new Date(2026, 9, 20, 5, 1);
  assert.equal(needsMorning(plan, night), false);
  assert.equal(shouldPromptClose(plan, night), true);
  assert.equal(needsMorning(plan, morning), true);
  assert.equal(dayKey(new Date(2027, 0, 1, 1)), "2026-12-31");
});
