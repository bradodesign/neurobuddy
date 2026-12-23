// Onde a pessoa ia: a última tarefa que parou a meio, hoje. Só o nome que ela escreveu e quanto faltava.
import { dayKey } from "./day.js";

export function leftOff(session, now = Date.now()) {
  if (!session?.task) return null;
  return { task: session.task, at: now, left: Math.max(0, Math.round((session.endsAt - now) / 60000)), date: dayKey(new Date(now)) };
}
/** Só serve no próprio dia, e se o objetivo ainda não ficou feito. */
export function stillOpen(left, plan, now = new Date()) {
  if (!left || left.date !== dayKey(now) || plan?.closed) return null;
  return plan?.goals?.some((g) => g.text === left.task && g.done) ? null : left;
}
