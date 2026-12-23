// Modos do dia: Arranque → Foco → Fecho. Lógica pura, testável em Node.
// O Fecho de hoje alimenta o Arranque de amanhã (carry.nextStep).
// Espelha mac-app/Sources/Norte/Core/Day.swift.
import core from "./core.js";

const MAX = core.day.maxGoals;
const pad = (n) => String(n).padStart(2, "0");

/**
 * Data local AAAA-MM-DD (não UTC: o dia é o teu). O dia só vira às 5h da manhã:
 * quem trabalha depois da meia-noite ainda está no mesmo dia e pode fechá-lo.
 */
export const dayKey = (now = new Date()) => {
  const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - (now.getHours() < core.day.startHour ? 1 : 0));
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
};

const clean = (list) => list.map((x) => String(x ?? "").trim()).filter(Boolean).slice(0, MAX);

/** Arranque: 0 a 3 objetivos. Saltar = plano vazio (não volta a perguntar hoje). */
export function newPlan(goals, now = new Date()) {
  return { date: dayKey(now), goals: clean(goals).map((text) => ({ text, done: false })), closed: false };
}

export const isToday = (plan, now = new Date()) => !!plan && plan.date === dayKey(now);
export const needsMorning = (plan, now = new Date()) => !isToday(plan, now);

/** Sugestões para o Arranque: o primeiro passo deixado no Fecho; se não fechaste, o que ficou por fazer. */
export function seedGoals(prevPlan, carry) {
  if (carry?.nextStep) return clean([carry.nextStep]);
  if (prevPlan && !prevPlan.closed) return clean(prevPlan.goals.filter((g) => !g.done).map((g) => g.text));
  return [];
}

export function shouldPromptClose(plan, now = new Date(), closeHour = core.day.closeHour) {
  return isToday(plan, now) && !plan.closed && (now.getHours() >= closeHour || now.getHours() < core.day.startHour);
}

/** Fecho: marca o que ficou feito e guarda o primeiro passo de amanhã. */
export function closeDay(plan, { done = [], open = "", nextStep = "" } = {}, now = new Date()) {
  const base = plan ?? newPlan([], now);
  const goals = base.goals.map((g, i) => ({ ...g, done: g.done || done.includes(i) }));
  return {
    plan: { ...base, goals, closed: true },
    carry: { from: base.date, nextStep: nextStep.trim(), open: open.trim() },
  };
}
