// Motor de contexto: "o que está à frente tem a ver com o que disseste que ias fazer?"
// Compara o título da janela (ex: "NeuroBuddy Norte Benchmarking – Claude") com a tarefa e os objetivos.
// Lógica pura, testável em Node. Espelha mac-app/Sources/Norte/Core/ContextEngine.swift linha a linha.

const STOP = new Set(`
a o as os um uma uns umas de do da dos das em no na nos nas por para com sem que e ou se ao aos
the and for with from this that into your you are not new tab untitled sem titulo novo separador
google chrome safari arc firefox edge brave opera figma claude chatgpt notion slack docs sheets slides
microsoft word excel powerpoint keynote pages numbers finder preview pre visualizacao mail gmail
home inicio pagina page app web www com http https html pdf png jpg file ficheiro arquivo
`.split(/\s+/).filter(Boolean));

export const DISTRACTION_WORDS = new Set([
  "youtube", "netflix", "instagram", "tiktok", "reddit", "twitch", "facebook", "twitter",
  "primevideo", "hbo", "disney", "9gag",
]);

export const THRESHOLD = 0.3;
const STEM = 5;

export function normalize(s) {
  return String(s ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase()
    .replace(/[^a-z0-9]+/g, " ").trim();
}

export function tokens(s) {
  const out = [];
  for (const w of normalize(s).split(" ")) {
    if (w.length >= 3 && !STOP.has(w) && !out.includes(w)) out.push(w);
  }
  return out;
}

const stem = (w) => w.slice(0, STEM);

/** 0..1. Uma palavra longa (≥ 6 letras) que coincida conta logo. */
export function relevance(theme, title) {
  if (!theme.length || !title) return 0;
  const t = new Set(tokens(title).map(stem));
  const hits = theme.filter((w) => t.has(stem(w)));
  if (!hits.length) return 0;
  const strong = hits.some((w) => w.length >= 6);
  return Math.max(hits.length / Math.min(theme.length, 3), strong ? 1 : 0);
}

export function makeContext({ task = "", goals = [], anchors = [] } = {}) {
  return {
    task,
    taskTokens: tokens(task),
    goals: goals.map((text) => ({ text, tokens: tokens(text) })),
    anchors: new Set(anchors),
  };
}

const theme = (ctx) => [...new Set([...ctx.taskTokens, ...ctx.anchors])];
const isTask = (ctx, text) => normalize(text) === normalize(ctx.task);

/** "Faz parte da tarefa": junta as palavras deste título (máx. 40, nunca de distração). */
export function learn(ctx, title) {
  for (const w of tokens(title)) {
    if (ctx.anchors.size >= 40) break;
    if (!DISTRACTION_WORDS.has(w)) ctx.anchors.add(w);
  }
}

/** cur: { appClass: 'work'|'distraction'|'depends', title } → { kind, goal? } */
export function classify(ctx, cur) {
  const title = cur.title ?? "";
  const score = ctx.task ? relevance(theme(ctx), title) : 0;
  if (score >= THRESHOLD) return { kind: "task" };

  let best = -1, bestScore = 0;
  ctx.goals.forEach((g, i) => {
    if (isTask(ctx, g.text)) return;
    const s = relevance(g.tokens, title);
    if (s > bestScore) { best = i; bestScore = s; }
  });
  if (bestScore >= THRESHOLD) return { kind: "goal", goal: best };

  if (cur.appClass === "distraction" || tokens(title).some((w) => DISTRACTION_WORDS.has(w))) return { kind: "distraction" };
  return { kind: cur.appClass === "work" ? "work" : "unknown" };
}

export const engineClass = (m) => (m.kind === "distraction" ? "distraction" : m.kind === "unknown" ? "depends" : "work");

/** Índice do objetivo a que este título pertence (para o tempo do dia), ou null. */
export function goalFor(ctx, title) {
  let best = -1, bestScore = 0;
  ctx.goals.forEach((g, i) => {
    const s = relevance(isTask(ctx, g.text) ? theme(ctx) : g.tokens, title);
    if (s > bestScore) { best = i; bestScore = s; }
  });
  return bestScore >= THRESHOLD ? best : null;
}

/** Quanto tempo seguido no mesmo objetivo; dispara uma vez por objetivo. */
export const newWatcher = () => ({ goal: null, since: 0, fired: new Set() });

export function watch(w, m, now, afterSeconds) {
  const g = m.kind === "goal" ? m.goal : null;
  if (g !== w.goal) { w.goal = g; w.since = now; return null; }
  if (g == null || w.fired.has(g)) return null;
  if (now - w.since >= afterSeconds * 1000) { w.fired.add(g); return g; }
  return null;
}

/** Tempo do dia por objetivo e "outros" por app. Só segundos, nunca títulos. */
export const newLedger = () => ({ goals: {}, other: {} });

export function attribute(ledger, ctx, cur, seconds) {
  const g = goalFor(ctx, cur.title ?? "");
  if (g != null) ledger.goals[g] = (ledger.goals[g] ?? 0) + seconds;
  else ledger.other[cur.app] = (ledger.other[cur.app] ?? 0) + seconds;
}

export function summary(ledger, goals) {
  const mins = (s) => Math.round((s ?? 0) / 60);
  const g = Object.values(ledger.goals).reduce((a, b) => a + b, 0);
  const o = Object.values(ledger.other).reduce((a, b) => a + b, 0);
  return {
    perGoal: goals.map((text, i) => ({ text, minutes: mins(ledger.goals[i]) })),
    others: Object.entries(ledger.other).map(([app, s]) => ({ app, minutes: mins(s) }))
      .filter((x) => x.minutes > 0).sort((a, b) => b.minutes - a.minutes).slice(0, 3),
    onGoalsPct: g + o > 0 ? Math.round((100 * g) / (g + o)) : 0,
  };
}
