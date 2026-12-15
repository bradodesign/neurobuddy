// Jornadas completas: linha do tempo de janelas → o que o Norte faz.
// Simula o que a app Mac faz a cada 5 s (lê o título) e a cada 15 s (motor de deriva).
import test from "node:test";
import assert from "node:assert/strict";
import core from "../extension/core.js";
import { newState, noteFocus, tick } from "../extension/drift.js";
import { makeContext, classify, engineClass, learn, newWatcher, watch, newLedger, attribute, summary } from "../extension/context.js";

const GOALS = ["Rever case study NeuroBuddy", "Preparar aula do Core", "Benchmarking do Norte"];
const C = core.context;

/**
 * timeline: [{ from: s, app, appClass, title, idle? }] — cada entrada vale até à seguinte; termina em `end` s.
 * task: tarefa da sessão (null = sem sessão). learnAt: { s: título } para simular "Faz parte".
 */
function simulate({ task = null, goals = GOALS, timeline, end, level = 2, learnTitles = [] }) {
  const ctx = makeContext({ task: task ?? "", goals });
  learnTitles.forEach((t) => learn(ctx, t));
  const s = newState(0);
  const watcher = newWatcher(), forgot = newWatcher();
  const ledger = newLedger();
  const out = [];
  let lastKey = null;
  for (let t = 0; t <= end; t += 5) {
    const now = t * 1000;
    const cur = [...timeline].reverse().find((e) => e.from <= t);
    const m = classify(ctx, cur);
    const key = `${cur.app}|${cur.title}`;
    if (key !== lastKey) { noteFocus(s, engineClass(m), now, m.kind === "task"); lastKey = key; }
    const idle = cur.idle ? (t - cur.from) : 0;
    if (idle < 60) attribute(ledger, ctx, cur, 5);
    if (task) {
      const g = watch(watcher, m, now, C.otherGoalAfter);
      if (g != null) out.push({ t, kind: "otherGoal", goal: g });
      if (t % 15 === 0) { const ev = tick(s, idle, now, level); if (ev) out.push({ t, kind: ev }); }
    } else {
      const g = watch(forgot, m, now, C.forgotSessionAfter);
      if (g != null) out.push({ t, kind: "forgotSession", goal: g });
    }
  }
  return { out, ledger: summary(ledger, goals) };
}

const kinds = (r) => r.out.map((e) => e.kind);

test("J1 · Foco puro no Figma, 40 min: nenhum aviso", () => {
  const r = simulate({ task: GOALS[0], end: 2400, timeline: [{ from: 0, app: "Figma", appClass: "work", title: "Case study NeuroBuddy — v3" }] });
  assert.deepEqual(kinds(r), []);
  assert.equal(r.ledger.perGoal[0].minutes, 40);
});

test("J2 · IA no browser sobre a tarefa, a saltar Figma ↔ Chrome: nenhum aviso", () => {
  const tl = [];
  for (let i = 0; i < 20; i++) tl.push({ from: i * 10, app: i % 2 ? "Chrome" : "Figma", appClass: i % 2 ? "depends" : "work",
    title: i % 2 ? "NeuroBuddy Norte Benchmarking – Claude" : "Benchmarking Norte — FigJam" });
  const r = simulate({ task: GOALS[2], end: 300, timeline: tl });
  assert.deepEqual(kinds(r), []);
});

test("J3 · O mesmo vaivém mas com separadores sem relação: aviso de dispersão", () => {
  const titles = ["Inbox (12) - Gmail", "Notícias - Público", "Amazon.es", "Booking.com"];
  const tl = [];
  for (let i = 0; i < 20; i++) tl.push({ from: i * 10, app: "Chrome", appClass: "depends", title: titles[i % 4] });
  const r = simulate({ task: GOALS[2], end: 300, timeline: tl });
  assert.ok(kinds(r).includes("switches"));
});

test("J4 · Lofi no YouTube: aviso ao fim de ~2 min (sensibilidade média)", () => {
  const r = simulate({ task: GOALS[0], end: 400, timeline: [
    { from: 0, app: "Figma", appClass: "work", title: "Case study NeuroBuddy" },
    { from: 60, app: "Chrome", appClass: "depends", title: "Lofi hip hop radio - YouTube" }] });
  const d = r.out.find((e) => e.kind === "distraction");
  assert.ok(d && d.t >= 180 && d.t <= 200, `aviso aos ${d?.t}s`);
});

test("J5 · Esqueci-me da tarefa e fui para outro objetivo: sugere mudar a sessão, sem ralhar", () => {
  const r = simulate({ task: GOALS[0], end: 600, timeline: [
    { from: 0, app: "Figma", appClass: "work", title: "Case study NeuroBuddy" },
    { from: 30, app: "Keynote", appClass: "work", title: "Aula Core semana 4" }] });
  assert.deepEqual(kinds(r), ["otherGoal"]);
  assert.equal(r.out[0].goal, 1);
  assert.ok(r.out[0].t >= 210 && r.out[0].t <= 215);
});

test("J6 · Ler um documento da tarefa sem mexer no rato: não é 'preso' antes de 8 min", () => {
  const reading = simulate({ task: GOALS[0], end: 400, timeline: [
    { from: 0, app: "Preview", appClass: "work", title: "NeuroBuddy research findings.pdf", idle: true }] });
  assert.deepEqual(kinds(reading), []);
  const lost = simulate({ task: GOALS[0], end: 400, timeline: [
    { from: 0, app: "Finder", appClass: "work", title: "Transferências", idle: true }] });
  assert.ok(kinds(lost).includes("stuck"));
});

test("J7 · Comecei a trabalhar sem iniciar sessão: sugere começar ao fim de 8 min", () => {
  const r = simulate({ task: null, end: 600, timeline: [{ from: 0, app: "Keynote", appClass: "work", title: "Aula Core semana 4" }] });
  assert.deepEqual(kinds(r), ["forgotSession"]);
  assert.equal(r.out[0].goal, 1);
});

test("J8 · 'Faz parte da tarefa' acaba com o falso positivo", () => {
  const tl = [{ from: 0, app: "Chrome", appClass: "depends", title: "Persona Ana — Dovetail" },
              { from: 10, app: "Chrome", appClass: "depends", title: "Entrevista 3 — Dovetail" }];
  for (let i = 2; i < 20; i++) tl.push({ from: i * 10, app: "Chrome", appClass: "depends", title: i % 2 ? "Persona Ana — Dovetail" : "Entrevista 3 — Dovetail" });
  assert.ok(kinds(simulate({ task: "Rever case study", end: 300, timeline: tl })).length > 0);
  const after = simulate({ task: "Rever case study", end: 300, timeline: tl, learnTitles: ["Persona Ana — Dovetail", "Entrevista 3 — Dovetail"] });
  assert.deepEqual(kinds(after), []);
});

test("J9 · Ignorar avisos: o segundo vem bem mais tarde (recuo)", () => {
  const r = simulate({ task: GOALS[0], end: 1500, timeline: [{ from: 0, app: "Chrome", appClass: "depends", title: "Lofi - YouTube" }] });
  const ts = r.out.filter((e) => e.kind === "distraction").map((e) => e.t);
  assert.ok(ts.length >= 2, JSON.stringify(r.out));
  assert.ok(ts[1] - ts[0] >= 600, `intervalo ${ts[1] - ts[0]}s`);
});

test("J10 · Fim do dia: para onde foi o tempo", () => {
  const r = simulate({ task: GOALS[0], end: 3600, timeline: [
    { from: 0, app: "Figma", appClass: "work", title: "Case study NeuroBuddy" },
    { from: 1500, app: "Chrome", appClass: "depends", title: "NeuroBuddy Norte Benchmarking – Claude" },
    { from: 2100, app: "Chrome", appClass: "depends", title: "Lofi - YouTube" },
    { from: 2700, app: "Keynote", appClass: "work", title: "Aula Core semana 4" }] });
  const s = r.ledger;
  assert.equal(s.perGoal[1].minutes, 15);
  assert.equal(s.others[0].app, "Chrome");
  assert.ok(s.onGoalsPct >= 70 && s.onGoalsPct <= 90, `${s.onGoalsPct}%`);
});
