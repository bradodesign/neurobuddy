/**
 * As duas frases no fim de "Your month". Dizem o que aconteceu, sem elogio nem culpa.
 * A primeira é sobre voltar; a segunda é sobre o que ficou por acabar, ou sobre o mês que vem.
 * Mudam com o mês e não ao recarregar: dois meses seguidos nunca têm a mesma frase.
 */
const times = (n) => (n === 1 ? "once" : n === 2 ? "twice" : `${n} times`);
const count = (n, one, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;

/** Quantas vezes voltou depois de um ou mais dias sem Norte. */
export function returns(days) {
  const d = [...days].sort((a, b) => a - b);
  return d.filter((x, i) => i > 0 && x - d[i - 1] > 1).length;
}

export const HERE = {
  back: [
    (n) => `You stopped and came back ${times(n)}.`,
    (n) => `Some days had no Norte. You returned ${times(n)}.`,
    (n) => `You started again ${times(n)}. Starting again counts.`,
    (n) => `Breaks happened. So did coming back, ${times(n)}.`,
    (n) => `You picked this up again ${times(n)} after time away.`,
    (n) => `Being away did not end it. You came back ${times(n)}.`,
    (n) => `You left and returned ${times(n)}. Both are part of a month.`,
    (n) => `After a gap, you opened Norte again. That happened ${times(n)}.`,
  ],
  few: [
    (n) => `You were here ${count(n, "day")}. You can start again from any of them.`,
    (n) => `A quiet month: ${count(n, "day")}. The next one can start small.`,
    (n) => `Norte saw you on ${count(n, "day")}. There is nothing to catch up on.`,
    (n) => `${count(n, "day")} this month. Come back when it is useful.`,
    (n) => `You used Norte on ${count(n, "day")}. Your place is still here.`,
    (n) => `Most days went by without Norte. That is fine.`,
    (n) => `You tried it on ${count(n, "day")}. Nothing you did is lost.`,
    (n) => `${count(n, "day")} here, the rest somewhere else. That is a month too.`,
  ],
  steady: [
    (n) => `You made room for your own plan on ${count(n, "day")}.`,
    (n) => `Norte was part of ${count(n, "day")}. Days off are fine too.`,
    (n) => `On ${count(n, "day")}, you decided what came first.`,
    (n) => `You came by on ${count(n, "day")}. You can skip some next month.`,
    (n) => `${count(n, "day")} had a plan or a session in them.`,
    (n) => `You gave your attention a direction on ${count(n, "day")}.`,
    (n) => `You showed up on ${count(n, "day")}. No need to match it.`,
    (n) => `For ${count(n, "day")}, your goals had a place to live.`,
  ],
};

export const NEXT = {
  sessions: [
    (n) => `${count(n, "session")} ended early. You still began ${n === 1 ? "it" : "them"}.`,
    (n) => `You stopped ${count(n, "session")} before the end. Stopping is allowed.`,
    (n) => `${count(n, "session")} did not reach the end. A shorter time might fit better.`,
    (n) => `Not every session finished: ${n} stopped sooner. The start was real.`,
    (n) => `${count(n, "session")} got cut short. Life does that.`,
    (n) => `If ${count(n, "session")} felt too long, try 10 minutes next time.`,
    (n) => `You left ${count(n, "session")} halfway. The work you did there stays done.`,
  ],
  goals: [
    (n) => `${count(n, "goal")} stayed open. Keep the ones you still want.`,
    (n) => `${count(n, "goal")} did not happen. You can let ${n === 1 ? "it" : "some"} go.`,
    (n) => `You planned more than the days could hold, by ${count(n, "goal")}. Fewer is fine.`,
    (n) => `Still open: ${count(n, "goal")}. Pick one, or none.`,
    (n) => `${count(n, "goal")} ${n === 1 ? "is" : "are"} waiting. Waiting is not failing.`,
    (n) => `An open goal is only a note. You have ${n}.`,
    (n) => `${count(n, "goal")} moved past the day you planned. Plans change.`,
  ],
  plain: [
    () => "Next month starts empty. You decide what goes in it.",
    () => "One goal is a full plan, if it is the right one.",
    () => "These numbers describe a month. They do not describe you.",
    () => "If one thing here helped, keep that one and skip the rest.",
    () => "You do not need to do more next month.",
    () => "The next step can be the smallest one you can think of.",
    () => "Some work never shows up in numbers. It still happened.",
  ],
};

/** As duas frases de um mês ("2026-11"). */
export function monthNotes(key, m) {
  const [y, mo] = key.split("-").map(Number), i = y * 12 + mo;
  const days = m.activeDays.length, back = returns(m.activeDays);
  const here = days <= 4 ? HERE.few[i % 8](days) : back ? HERE.back[i % 8](back) : HERE.steady[i % 8](days);
  const early = m.sessions.started - m.sessions.completed, open = m.plans.goals - m.closes.goalsDone;
  const can = [early > 0 && ["sessions", early], open > 0 && ["goals", open], ["plain", 0]].filter(Boolean);
  const [kind, n] = can[i % can.length];
  return [here, NEXT[kind][i % 7](n)];
}
