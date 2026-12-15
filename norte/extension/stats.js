// Contadores do mês, só no dispositivo. Nada é enviado: o relatório é exportado pela pessoa, se quiser.
// Só números: nunca nomes de sites, apps, tarefas ou horas exatas. Lógica pura, testável em Node.
import core from "./core.js";

const pad = (n) => String(n).padStart(2, "0");
export const monthKey = (d = new Date()) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}`;
export const prevMonthKey = (d = new Date()) => monthKey(new Date(d.getFullYear(), d.getMonth() - 1, 1));

export const emptyMonth = () => ({
  activeDays: [],                                   // dias do mês (1..31) com uso, sem horas
  sessions: { started: 0, completed: 0, stoppedEarly: 0, plannedMin: 0 },
  nudges: { drift: 0, stuck: 0, pause: 0 },
  snoozes: 0,
  plans: { made: 0, skipped: 0, goals: 0 },
  closes: { count: 0, goalsDone: 0, withNextStep: 0 },
  prompts: { morning: 0, close: 0 },
});

/** Aplica um evento ao objeto de estatísticas (mutado) e devolve-o. */
export function record(stats, event, data = {}, now = new Date()) {
  const key = monthKey(now);
  const m = (stats[key] ??= emptyMonth());
  const day = now.getDate();
  if (!m.activeDays.includes(day)) m.activeDays.push(day);
  switch (event) {
    case "sessionStart": m.sessions.started++; m.sessions.plannedMin += data.minutes ?? 0; break;
    case "sessionEnd": m.sessions.completed++; break;
    case "sessionStop": m.sessions.stoppedEarly++; break;
    case "nudge": if (data.kind in m.nudges) m.nudges[data.kind]++; break;
    case "snooze": m.snoozes++; break;
    case "plan": data.goals ? (m.plans.made++, (m.plans.goals += data.goals)) : m.plans.skipped++; break;
    case "close": m.closes.count++; m.closes.goalsDone += data.goalsDone ?? 0; if (data.nextStep) m.closes.withNextStep++; break;
    case "promptMorning": m.prompts.morning++; break;
    case "promptClose": m.prompts.close++; break;
  }
  // guarda só os últimos N meses
  const keep = core.report?.keepMonths ?? 3;
  Object.keys(stats).sort().slice(0, -keep).forEach((k) => delete stats[k]);
  return stats;
}

const pct = (a, b) => (b ? Math.round((100 * a) / b) : 0);

/** Relatório legível + dados, para a pessoa rever antes de enviar. */
export function buildReport(stats, key, { platform = "chrome", version = core.version, settings = {}, answers = {} } = {}) {
  const m = stats[key] ?? emptyMonth();
  const s = m.sessions, n = m.nudges, p = m.plans, c = m.closes;
  const data = {
    norte: version, platform, month: key,
    activeDays: m.activeDays.length,
    sessions: s, nudges: n, snoozes: m.snoozes, plans: p, closes: c, prompts: m.prompts,
    rates: {
      completedPct: pct(s.completed, s.started),
      nudgesPerSession: s.started ? +((n.drift + n.stuck + n.pause) / s.started).toFixed(1) : 0,
      goalsDonePct: pct(c.goalsDone, p.goals),
      daysClosedPct: pct(c.count, m.activeDays.length),
    },
    settings, answers,
  };
  const r = data.rates;
  const text = [
    `# Norte — relatório de ${key}`,
    ``,
    `Só números. Sem sites, apps, tarefas ou horas.`,
    ``,
    `- Dias com uso: ${data.activeDays}`,
    `- Sessões: ${s.started} começadas, ${s.completed} até ao fim (${r.completedPct}%), ${s.stoppedEarly} terminadas antes`,
    `- Avisos: ${n.drift} de dispersão, ${n.stuck} de parado, ${n.pause} de pausa (${r.nudgesPerSession} por sessão)`,
    `- Silenciar usado: ${m.snoozes} vezes`,
    `- Arranque: ${p.made} dias com objetivos, ${p.skipped} saltados, ${p.goals} objetivos`,
    `- Fecho: ${c.count} dias fechados (${r.daysClosedPct}%), ${c.goalsDone} objetivos feitos (${r.goalsDonePct}%), ${c.withNextStep} com primeiro passo para amanhã`,
    `- Definições: ${Object.entries(settings).map(([k, v]) => `${k}=${v}`).join(", ") || "—"}`,
    ...(answers.helped || answers.annoyed || answers.score
      ? [``, `## Respostas`, `- Nota: ${answers.score ?? "—"}/5`, `- O que ajudou: ${answers.helped || "—"}`, `- O que irritou: ${answers.annoyed || "—"}`]
      : []),
  ].join("\n");
  return { data, text };
}

/** No 1.º dia útil do mês (ou depois), o relatório do mês anterior está pronto, uma vez. */
export const reportDue = (stats, now, lastPrompted) => {
  const key = prevMonthKey(now);
  return !!stats[key] && lastPrompted !== key ? key : null;
};
