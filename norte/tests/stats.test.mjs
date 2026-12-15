import test from "node:test";
import assert from "node:assert/strict";
import { record, buildReport, monthKey, prevMonthKey, reportDue } from "../extension/stats.js";

const oct = (d, h = 10) => new Date(2026, 9, d, h);

test("conta eventos por mês e dias ativos sem horas", () => {
  const s = {};
  record(s, "plan", { goals: 3 }, oct(1));
  record(s, "sessionStart", { minutes: 40 }, oct(1));
  record(s, "nudge", { kind: "drift" }, oct(1));
  record(s, "nudge", { kind: "inventado" }, oct(1));
  record(s, "sessionEnd", {}, oct(1));
  record(s, "plan", { goals: 0 }, oct(2));
  record(s, "close", { goalsDone: 2, nextStep: true }, oct(2, 18));
  const m = s["2026-10"];
  assert.deepEqual(m.activeDays, [1, 2]);
  assert.equal(m.sessions.plannedMin, 40);
  assert.deepEqual(m.nudges, { drift: 1, stuck: 0, pause: 0 });
  assert.deepEqual(m.plans, { made: 1, skipped: 1, goals: 3 });
  assert.equal(m.closes.withNextStep, 1);
});

test("guarda só os últimos 3 meses", () => {
  const s = {};
  for (let mo = 0; mo < 6; mo++) record(s, "snooze", {}, new Date(2026, mo, 5));
  assert.deepEqual(Object.keys(s).sort(), ["2026-04", "2026-05", "2026-06"]);
});

test("relatório: só números, taxas certas, sem texto de tarefas", () => {
  const s = {};
  record(s, "plan", { goals: 3 }, oct(3));
  record(s, "sessionStart", { minutes: 40 }, oct(3));
  record(s, "sessionStart", { minutes: 25 }, oct(3));
  record(s, "sessionEnd", {}, oct(3));
  record(s, "close", { goalsDone: 3, nextStep: false }, oct(3));
  const { data, text } = buildReport(s, "2026-10", { settings: { voz: "on" }, answers: { score: "4" } });
  assert.equal(data.rates.completedPct, 50);
  assert.equal(data.rates.goalsDonePct, 100);
  assert.equal(data.rates.daysClosedPct, 100);
  assert.match(text, /Score: 4\/5/);
  assert.doesNotMatch(JSON.stringify(data), /Case study|youtube|figma/i);
});

test("aviso do relatório: mês anterior, uma vez", () => {
  const s = {};
  record(s, "snooze", {}, oct(20));
  const nov1 = new Date(2026, 10, 1, 9);
  assert.equal(prevMonthKey(nov1), "2026-10");
  assert.equal(reportDue(s, nov1, null), "2026-10");
  assert.equal(reportDue(s, nov1, "2026-10"), null);
  assert.equal(reportDue(s, oct(25), null), null); // setembro não tem dados
  assert.equal(monthKey(oct(1)), "2026-10");
});
