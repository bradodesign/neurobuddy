/**
 * O fim de "Your month": um número com uma frase, e duas ou três ajudas para quem quiser.
 * Dizem o que aconteceu, sem elogio nem culpa. As ajudas saem dos números do mês e só falam do que o Norte faz.
 * Mudam com o mês e não ao recarregar: dois meses seguidos nunca têm o mesmo texto.
 */

/** Quantas vezes voltou depois de um ou mais dias sem Norte. */
export function returns(days) {
  const d = [...days].sort((a, b) => a - b);
  return d.filter((x, i) => i > 0 && x - d[i - 1] > 1).length;
}

const s = (n, one, many = `${one}s`) => (n === 1 ? one : many);

/** O número aparece antes, em pontos: cada frase continua a partir dele. */
export const HERE = {
  back: [
    (n) => `${s(n, "time")} you stopped and came back`,
    (n) => `${s(n, "return")} after days without Norte`,
    (n) => `${s(n, "time")} you started again. Starting again counts`,
    (n) => `${s(n, "break")} that ended with you coming back`,
    (n) => `${s(n, "time")} you picked this up after time away`,
    (n) => `${s(n, "gap")} in the month, and you came back after ${n === 1 ? "it" : "each one"}`,
    (n) => `fresh ${s(n, "start")} after a pause`,
    (n) => `${s(n, "time")} you were away, then here again`,
  ],
  starts: [
    (n) => `${s(n, "session")} you began, long or short`,
    (n) => `${s(n, "time")} you pressed Start`,
    (n) => `${s(n, "time")} you chose one thing and began`,
    (n) => `${s(n, "beginning")}, finished or not`,
    (n) => `${s(n, "time")} you gave one thing your attention`,
    (n) => `${s(n, "start")}. Getting started can be the hard part`,
    (n) => `${s(n, "time")} you made room for one task`,
    (n) => `${s(n, "time")} you went from thinking to doing`,
  ],
  days: [
    (n) => `${s(n, "day")} here. You can start again from any day`,
    (n) => `${s(n, "day")} this month. There is nothing to catch up on`,
    (n) => `${s(n, "day")} with Norte. Your place is still here`,
    (n) => `${s(n, "day")} here. Next month can start small`,
    (n) => `${s(n, "day")} you came by. Days away are fine too`,
  ],
};

/** Ajudas pequenas. Cada grupo só entra se o mês mostrar que pode fazer sentido. */
export const HELPS = {
  sessions: [
    "Try the shortest session. You can always start another one.",
    "Stopping early? Pick a smaller piece of the task.",
    "Choose the time you have, not the time the task needs.",
    "Name one small thing to do, instead of the whole project.",
  ],
  goals: [
    "Plan one or two goals a day. Three is the limit, not the target.",
    "Let go of a goal that stayed open for many days.",
    "Write goals you can finish in one sitting.",
    "Put the goal you care about first. The others are optional.",
  ],
  drift: [
    "Add the sites you need to “Work” in Settings, so Norte stays quiet.",
    "Before you press Start, close the tabs you don’t need.",
    "Add the site that pulls you away to “Distraction” in Settings.",
    "When you drift, read your task again. That is all you need to do.",
  ],
  stuck: [
    "When you are stuck, write down only the next small step.",
    "Stuck for a while? Switch to an easier part of the task.",
    "Tell someone what you are stuck on, in one sentence.",
    "Leave a note where you stopped, then take a short break.",
  ],
  step: [
    "Before you close the day, leave one first step for tomorrow.",
    "Write tomorrow’s first step while you still remember it.",
    "Make tomorrow’s first step tiny, like opening one file.",
    "End the day with one line: where will you start?",
  ],
  muted: [
    "If Norte speaks too much, choose “Rarely” in Settings.",
    "Muting is fine. You can also make nudges rarer in Settings.",
    "Nudges at a bad time? Mute Norte for 15 minutes.",
    "Want more quiet? In Settings, choose “Rarely”.",
  ],
  plain: [
    "Keep the one thing that helped. Skip the rest.",
    "You do not need to do more next month.",
    "Change one thing at a time, so you can tell what helps.",
    "Use Norte only on the days it is useful.",
  ],
};

/** O fecho de um mês ("2026-11"): { n, line, helps }. */
export function monthNotes(key, m) {
  const [y, mo] = key.split("-").map(Number), i = y * 12 + mo;
  const back = returns(m.activeDays);
  const [kind, n] = back ? ["back", back] : m.sessions.started ? ["starts", m.sessions.started] : ["days", m.activeDays.length];
  const can = [
    m.sessions.stoppedEarly > 0 && "sessions",
    m.plans.goals > m.closes.goalsDone && "goals",
    m.nudges.drift >= 5 && "drift",
    m.nudges.stuck >= 3 && "stuck",
    m.closes.count > m.closes.withNextStep && "step",
    m.snoozes >= 3 && "muted",
  ].filter(Boolean);
  // começa num sítio diferente cada mês; no fim há sempre a hipótese de não mudar nada
  const picked = can.map((_, k) => can[(i + k) % can.length]).slice(0, 2);
  if (!picked.length) picked.push(["step", "sessions"][i % 2]);
  return { n, line: HERE[kind][i % HERE[kind].length](n), helps: [...picked, "plain"].map((k) => HELPS[k][i % 4]) };
}
