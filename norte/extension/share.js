/**
 * Partilhar os números de um mês com a UX Messy. Só há dois caminhos, e ambos partem da pessoa:
 * o botão "Share this month", ou a opção "Share every month automatically", que começa desligada.
 */
import core from "./core.js";
import { buildReport, monthKey } from "./stats.js";
import { newCode } from "./code.js";

export const REPORT_API = "https://uxmessy.com/api/report";
const HOURS = 6; // se falhar, volta a tentar só daqui a este tempo

export const settingsOf = (prefs = {}, auto = false) =>
  ({ sensitivity: prefs.sensitivity ?? 2, voice: prefs.voiceOn ? "on" : "off", closeAt: prefs.closeHour ?? core.day.closeHour, automatic: auto ? "yes" : "no" });

async function post(body) {
  // text/plain: o browser envia direto, sem pedir licença antes ao servidor
  const r = await fetch(REPORT_API, { method: "POST", body: JSON.stringify(body), headers: { "Content-Type": "text/plain" }, credentials: "omit", referrerPolicy: "no-referrer" });
  if (!r.ok) throw new Error(r.status);
}
const read = async (k) => (await chrome.storage.local.get([k]))[k] ?? {};

/** Guarda o código antes de enviar: mesmo que a resposta se perca, a pessoa pode apagar o que chegou. */
export async function shareMonth(report) {
  const key = report.month, codes = await read("codes"), code = codes[key] ?? newCode();
  await chrome.storage.local.set({ codes: { ...codes, [key]: code } });
  await post({ code, report });
  await chrome.storage.local.set({ shared: { ...(await read("shared")), [key]: code } });
  return code;
}

/** Apaga no servidor. O mês fica marcado, para a partilha automática não o voltar a enviar. */
export async function unshareMonth(key) {
  const shared = await read("shared");
  await post({ code: shared[key], remove: true });
  delete shared[key];
  const codes = await read("codes"); delete codes[key];
  await chrome.storage.local.set({ shared, codes, kept: { ...(await read("kept")), [key]: true } });
}

/** O mês a enviar sozinho, ou null. Só meses já acabados, e nunca anteriores ao dia em que a pessoa aceitou. */
export function autoDue(stats, { auto, shared = {}, kept = {} }, now = new Date()) {
  if (!auto?.since) return null;
  return Object.keys(stats).sort().find((k) => k >= auto.since && k < monthKey(now) && stats[k].activeDays.length && !shared[k] && !kept[k]) ?? null;
}

/** Corre de tempos a tempos. Devolve o mês enviado, ou null. Nunca leva respostas escritas. */
export async function autoShare(now = new Date()) {
  const s = await chrome.storage.local.get(["stats", "prefs", "auto", "shared", "kept", "autoTry"]);
  const key = autoDue(s.stats ?? {}, s, now);
  if (!key || (s.autoTry && now.getTime() - s.autoTry < HOURS * 3600e3)) return null;
  await chrome.storage.local.set({ autoTry: now.getTime() });
  try { await shareMonth(buildReport(s.stats, key, { settings: settingsOf(s.prefs, true) }).data); } catch { return null; }
  await chrome.storage.local.remove("autoTry");
  return key;
}
