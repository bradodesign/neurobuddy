// Motor de deriva: lógica pura (sem APIs do Chrome), testável em Node.
// Espelha mac-app/Sources/Norte/Core/DriftEngine.swift. Limiares em core.json (segundos).
import core from "./core.js";

const T = core.timing;
const S = 1000;

export const levelOf = (n) => core.levels[String(n)] ?? core.levels["2"];

export const DEFAULT_DISTRACTION = [
  "youtube.com", "reddit.com", "x.com", "twitter.com", "instagram.com",
  "facebook.com", "tiktok.com", "netflix.com", "twitch.tv", "9gag.com",
];
export const DEFAULT_WORK = [
  "figma.com", "github.com", "notion.so", "docs.google.com", "claude.ai", "linear.app",
];

export function hostOf(url) {
  try { return new URL(url).hostname.replace(/^www\./, ""); } catch { return ""; }
}
const inList = (h, list) => list.some((d) => h === d || h.endsWith("." + d));

/** 'work' | 'distraction' | 'depends' */
export function classify(url, prefs = {}) {
  const h = hostOf(url);
  if (!h) return "depends";
  if (inList(h, prefs.workHosts ?? DEFAULT_WORK)) return "work";
  if (inList(h, prefs.distractionHosts ?? DEFAULT_DISTRACTION)) return "distraction";
  return "depends";
}

export const newState = (now = null) => ({
  switches: [], distractSince: null, front: "depends", onTask: false,
  lastNudge: 0, streak: 0, nudges: 0,
  idleSince: null, stuckFired: false,
  activeSince: now, lastBreak: 0,
  snoozeUntil: 0,
});

/** Mudaste de separador, de site ou de janela. onTask = o título tem a ver com a tarefa (motor de contexto). */
export function noteFocus(s, cls, now, onTask = false) {
  s.onTask = onTask;
  if (cls !== "work") s.switches.push(now);
  s.switches = s.switches.filter((t) => now - t < T.switchMemory * S);
  s.distractSince = cls === "distraction" ? (s.distractSince ?? now) : null;
  s.front = cls;
  s.idleSince = null; // mexeste: não estás parado
}

/** Converte o estado do chrome.idle em segundos parado. */
export function observeIdle(s, isIdle, now) {
  if (!isIdle) { s.idleSince = null; return 0; }
  s.idleSince ??= now - T.activeIdle * S;
  return (now - s.idleSince) / S;
}

export const snooze = (s, now) => { s.snoozeUntil = now + T.snooze * S; };
export const isSnoozed = (s, now) => (s.snoozeUntil || 0) > now;

/**
 * Decide se há aviso. idle = segundos parado.
 * Devolve 'stuck' | 'pause' | 'switches' | 'distraction' | null.
 * Silenciado não gasta avisos (não mexe no recuo).
 */
export function tick(s, idle, now, level = 2) {
  const t = levelOf(level);

  if (idle < T.activeIdle) { s.stuckFired = false; s.activeSince ??= now; }
  if (idle >= T.pauseIdle) s.activeSince = null; // parar 3+ min conta como pausa
  if (s.lastNudge && now - s.lastNudge > T.streakReset * S) s.streak = 0;

  if (isSnoozed(s, now)) return null;

  // Preso: parado (não ausente), e não a olhar para uma distração.
  // A ler algo da própria tarefa, espera mais (ler não é estar preso).
  const stuckAfter = s.onTask ? Math.max(t.stuck, T.readingStuck ?? 480) : t.stuck;
  if (idle >= stuckAfter && idle < T.away && !s.stuckFired && s.front !== "distraction") {
    s.stuckFired = true;
    return "stuck";
  }

  // Hiperfoco sem pausa.
  if (s.activeSince && now - s.activeSince >= T.breakAfter * S && now - (s.lastBreak || 0) >= T.breakAfter * S) {
    s.lastBreak = now;
    return "pause";
  }

  // Deriva, com recuo: cada aviso seguido duplica a espera (até 2^maxBackoffSteps).
  const cooldown = t.cooldown * S * 2 ** Math.min(s.streak, T.maxBackoffSteps);
  if (s.lastNudge && now - s.lastNudge < cooldown) return null;

  let kind = null;
  const recent = s.switches.filter((x) => now - x <= T.switchWindow * S);
  if (recent.length >= t.switches) kind = "switches";
  else if (s.distractSince != null && now - s.distractSince >= t.distraction * S) kind = "distraction";

  if (kind) { s.lastNudge = now; s.streak += 1; s.switches = []; s.nudges += 1; }
  return kind;
}

export const activeMinutes = (s, now) => (s.activeSince ? Math.round((now - s.activeSince) / 60000) : 0);
