import test from "node:test";
import assert from "node:assert/strict";
import { tokens, relevance, makeContext, classify, learn, goalFor, THRESHOLD } from "../extension/context.js";

const GOALS = ["Rever case study NeuroBuddy", "Preparar aula do Core", "Benchmarking do Norte"];

test("tokens: sem acentos, sem ruído de apps, sem repetidos", () => {
  assert.deepEqual(tokens("Preparação da aula — Google Chrome"), ["preparacao", "aula"]);
  assert.deepEqual(tokens("Norte norte NORTE"), ["norte"]);
});

test("relevância: palavra longa conta logo; prefixo de 5 letras apanha variações", () => {
  assert.equal(relevance(tokens("Benchmarking do Norte"), "NeuroBuddy Northmark Benchmarking - Google Chrome"), 1);
  assert.ok(relevance(tokens("Preparar aula do Core"), "Aulas Core — Keynote") >= THRESHOLD);
  assert.equal(relevance(tokens("Preparar aula do Core"), "Inbox (12) - Gmail"), 0);
});

test("o teu exemplo: separador 'NeuroBuddy Northmark Benchmarking' conta para a tarefa de benchmarking", () => {
  const ctx = makeContext({ task: GOALS[2], goals: GOALS });
  assert.deepEqual(classify(ctx, { appClass: "depends", title: "NeuroBuddy Northmark Benchmarking - Google Chrome" }), { kind: "task" });
});

test("noutro objetivo do dia: devolve qual", () => {
  const ctx = makeContext({ task: GOALS[0], goals: GOALS });
  assert.deepEqual(classify(ctx, { appClass: "work", title: "Aula Core semana 4 — Keynote" }), { kind: "goal", goal: 1 });
});

test("distração pelo título, mesmo numa app 'depende'", () => {
  const ctx = makeContext({ task: GOALS[0], goals: GOALS });
  assert.equal(classify(ctx, { appClass: "depends", title: "Lofi hip hop radio - YouTube" }).kind, "distraction");
  assert.equal(classify(ctx, { appClass: "depends", title: "Booking.com" }).kind, "unknown");
});

test("'Faz parte da tarefa' aprende palavras, mas nunca as de distração", () => {
  const ctx = makeContext({ task: "Rever case study", goals: [] });
  assert.equal(classify(ctx, { appClass: "depends", title: "Persona Ana — Dovetail" }).kind, "unknown");
  learn(ctx, "Persona Ana — Dovetail");
  learn(ctx, "YouTube");
  assert.equal(classify(ctx, { appClass: "depends", title: "Persona Ana — Dovetail" }).kind, "task");
  assert.ok(!ctx.anchors.has("youtube"));
});

test("tempo do dia: título da tarefa conta para o objetivo da tarefa", () => {
  const ctx = makeContext({ task: GOALS[0], goals: GOALS });
  assert.equal(goalFor(ctx, "Case study NeuroBuddy — v3"), 0);
  assert.equal(goalFor(ctx, "Booking.com"), null);
});
