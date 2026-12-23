// Norte — service worker. Liga os sinais do Chrome ao motor (drift.js) e aos modos do dia (day.js).
//
// Em disco (storage.local): prefs, plano de hoje, carry (primeiro passo de amanhã), sessão ativa.
// Só em memória (storage.session): estado de deriva e avisos. Sem registo do que visitas.
import core from "./core.js";
import { classify, hostOf, isSnoozed, newState, noteFocus, observeIdle, snooze, tick, activeMinutes } from "./drift.js";
import { dayKey, needsMorning, shouldPromptClose, newPlan, closeDay } from "./day.js";
import { say } from "./say.js";
import { nextClip, VOICE_READY } from "./voice.js";
import { leftOff } from "./left.js";
import { record, reportDue } from "./stats.js";
import { autoShare } from "./share.js";

const T = core.timing;
const DEFAULT_PREFS = { name: "", voiceOn: false, volume: 0.6, sensitivity: 2, closeHour: core.day.closeHour };

const store = (area) => ({
  get: async (k) => (await area.get(k))[k],
  set: (k, v) => area.set({ [k]: v }),
  del: (k) => area.remove(k),
});
const disk = store(chrome.storage.local);
const mem = store(chrome.storage.session);

const getPrefs = async () => ({ ...DEFAULT_PREFS, ...((await disk.get("prefs")) ?? {}) });
// Contadores do mês (só números, só no dispositivo).
async function track(event, data) {
  const stats = (await disk.get("stats")) ?? {};
  await disk.set("stats", record(stats, event, data));
}

/** Tempo dado hoje, para a janela grande. Só o dia de hoje: amanhã recomeça. */
async function addFocus(minutes, finished) {
  const today = dayKey(new Date()), was = await disk.get("focused"), f = was?.date === today ? was : { date: today, minutes: 0, sessions: 0 };
  await disk.set("focused", { date: today, minutes: f.minutes + Math.max(0, minutes), sessions: f.sessions + (finished ? 1 : 0) });
}

const getDrift = async () => (await mem.get("drift")) ?? newState(Date.now());

// ── Saída: ambiente primeiro (ícone + frase), voz só se ligares ──────────────

async function ambient(text, badge, kind = null) {
  await chrome.action.setBadgeBackgroundColor({ color: "#B9B2F7" });
  chrome.action.setBadgeTextColor?.({ color: "#0B2227" });
  await chrome.action.setBadgeText({ text: badge });
  await chrome.action.setTitle({ title: text });
  // O fim da sessão espera por resposta: não desaparece enquanto lês.
  const until = Date.now() + (kind === "end" ? 600 : T.ambient) * 1000;
  await mem.set("last", { text, kind, until });
  chrome.alarms.create("ambient", { when: until });
}

/** Com a janela fechada, o ícone fica na barra com os minutos que faltam. */
async function showTime() {
  const session = await disk.get("session"), left = session ? Math.max(0, Math.round((session.endsAt - Date.now()) / 60000)) : 0;
  await chrome.action.setBadgeBackgroundColor({ color: "#0B2227" });
  chrome.action.setBadgeTextColor?.({ color: "#FFFFFF" });
  await chrome.action.setBadgeText({ text: session ? String(left) : "" });
  await chrome.action.setTitle({ title: session ? `${session.task}: ${left} min left` : core.appName });
}

async function clearAmbient() {
  await mem.del("last");
  await showTime();
}

// Vozes gravadas (VoiceStudio): extension/voice/manifest.json. Sem clips → voz do sistema.
let voiceManifest = null;
async function getVoiceManifest() {
  if (!voiceManifest) {
    try { voiceManifest = await (await fetch(chrome.runtime.getURL("voice/manifest.json"))).json(); }
    catch { voiceManifest = { kinds: {} }; }
  }
  return voiceManifest;
}

async function ensureOffscreen() {
  if (await chrome.offscreen.hasDocument?.()) return;
  try {
    await chrome.offscreen.createDocument({ url: "offscreen.html", reasons: ["AUDIO_PLAYBACK"], justification: "Speak nudges aloud" });
  } catch { /* já existe */ }
}

let playing = null;
async function speak(text, voiceKind, prefs) {
  const bags = (await mem.get("voiceBags")) ?? {};
  const file = voiceKind ? nextClip(bags, await getVoiceManifest(), voiceKind) : null;
  if (file && !chrome.offscreen) {   // Firefox: o fundo é uma página e toca o som ele próprio
    await mem.set("voiceBags", bags);
    playing?.pause();
    playing = Object.assign(new Audio(chrome.runtime.getURL(`voice/${file}`)), { volume: prefs.volume });
    playing.play().catch(() => {});
  } else if (file) {
    await mem.set("voiceBags", bags);
    await ensureOffscreen();
    chrome.runtime.sendMessage({ target: "offscreen", type: "play", url: chrome.runtime.getURL(`voice/${file}`), volume: prefs.volume });
  } else if (chrome.tts) {
    chrome.tts.speak(text, { lang: "en-GB", volume: prefs.volume, rate: 0.95 });
  } else {
    speechSynthesis.speak(Object.assign(new SpeechSynthesisUtterance(text), { lang: "en-GB", volume: prefs.volume, rate: 0.95 }));
  }
}

async function deliver(text, badge, prefs, voiceKind = null) {
  await ambient(text, badge, voiceKind);
  if (VOICE_READY && prefs.voiceOn) await speak(text, voiceKind, prefs);
}

const BADGE = { switches: "?", distraction: "?", stuck: "…", pause: "⏸" };
const PHRASE = { switches: "drift", distraction: "drift", stuck: "stuck", pause: "pause" };
const VOICE = PHRASE; // mesmos nomes de tipo em voice-lines.json

async function run(ev, session, prefs, s, now) {
  if (!ev) return;
  await track("nudge", { kind: PHRASE[ev] });
  const minutes = Math.max(Math.round(T.breakAfter / 60), activeMinutes(s, now));
  await deliver(say(PHRASE[ev], { name: prefs.name, task: session.task, minutes }), BADGE[ev], prefs, VOICE[ev]);
}

// ── Modo Foco: sinais ────────────────────────────────────────────────────────

async function onFocus(url) {
  if (url.startsWith(chrome.runtime.getURL(""))) return;   // as páginas do Norte não contam
  const session = await disk.get("session");
  if (!session) return;
  const [prefs, s] = await Promise.all([getPrefs(), getDrift()]);
  const now = Date.now();
  // Só em memória: o site à frente e os que disseste que fazem parte desta tarefa.
  const host = hostOf(url), mine = (await mem.get("mine")) ?? [];
  if (host) await mem.set("site", host);
  noteFocus(s, mine.includes(host) ? "work" : classify(url, prefs), now);
  const ev = tick(s, 0, now, prefs.sensitivity);
  await mem.set("drift", s);
  await run(ev, session, prefs, s, now);
}

chrome.tabs.onActivated.addListener(async ({ tabId }) => {
  try { onFocus((await chrome.tabs.get(tabId)).url || ""); } catch { /* separador fechado */ }
});
// Navegar para outro site no mesmo separador também conta (antes não contava).
chrome.tabs.onUpdated.addListener((_id, info, tab) => {
  if (info.url && tab.active) onFocus(info.url);
});

const GONE = 5 * 60000;

async function focusTick() {
  const session = await disk.get("session");
  if (!session) { chrome.alarms.clear("tick"); return; }
  const [prefs, s] = await Promise.all([getPrefs(), getDrift()]);
  const now = Date.now();

  if (now >= session.endsAt) {
    await disk.del("session");
    chrome.alarms.clear("tick");
    // Acabou com o Chrome fechado: não sabemos como correu, por isso não conta para lado nenhum.
    if (now - session.endsAt > GONE) {
      await disk.set("left", leftOff(session, session.endsAt));
      await ambient(`“${session.task}” ran out of time while Chrome was closed.`, "");
      return;
    }
    await track("sessionEnd");
    await addFocus(session.minutes, true);
    await mem.set("ended", session.task);
    await disk.set("left", leftOff(session, session.endsAt));
    await deliver(say("end", { name: prefs.name, task: session.task }), "✓", prefs, "end");
    return;
  }

  const idle = observeIdle(s, (await chrome.idle.queryState(T.activeIdle)) !== "active", now);
  const ev = tick(s, idle, now, prefs.sensitivity);
  await mem.set("drift", s);
  await run(ev, session, prefs, s, now);
  if (!(await mem.get("last"))) await showTime();
}

// ── Modos Arranque e Fecho: só ambiente, nunca modal ─────────────────────────

async function dayTick() {
  const [prefs, plan, carry, session] = await Promise.all([getPrefs(), disk.get("plan"), disk.get("carry"), disk.get("session")]);
  const now = new Date();
  const today = dayKey(now);
  const shown = (await mem.get("shown")) ?? {};
  const left = await disk.get("left");
  if (left && left.date !== today) await disk.del("left");   // só serve no próprio dia

  if (needsMorning(plan, now)) {
    if (shown.morning !== today) {
      const text = carry?.nextStep
        ? say("morningCarry", { name: prefs.name, task: carry.nextStep })
        : say("morning", { name: prefs.name });
      await deliver(text, "☀", prefs, "morning");
      await track("promptMorning");
      shown.morning = today;
    }
  } else if (!session && shown.close !== today && shouldPromptClose(plan, now, prefs.closeHour)) {
    await deliver(say("closePrompt", { name: prefs.name }), "☾", prefs, "closePrompt");
    await track("promptClose");
    shown.close = today;
  }
  await mem.set("shown", shown);

  // Só se a pessoa ligou "Share every month automatically". Diz sempre que enviou.
  const sent = await autoShare(now);
  if (sent) {
    await disk.set("reportPrompted", sent);
    await ambient("Last month was shared with UX Messy, as you chose. See it or delete it in Your month.", "✉");
    return;
  }

  // Relatório do mês anterior: aviso discreto, uma vez.
  const due = reportDue((await disk.get("stats")) ?? {}, now, await disk.get("reportPrompted"));
  if (due && !session && !needsMorning(plan, now)) {
    await ambient("The monthly report is ready. Look at it, and share it if you want.", "✉");
    await disk.set("reportPrompted", due);
  }
}

// ── Alarmes ──────────────────────────────────────────────────────────────────

const ensureDayAlarm = () => chrome.alarms.create("day", { delayInMinutes: 0.1, periodInMinutes: 5 });
chrome.runtime.onInstalled.addListener(ensureDayAlarm);
// Primeira instalação: três perguntas, e dicas no sítio onde se mexe. Numa atualização não abre nada.
chrome.runtime.onInstalled.addListener(({ reason }) => { if (reason !== "install") return; disk.set("tips", { on: true, seen: [] }); chrome.tabs.create({ url: chrome.runtime.getURL("welcome.html") }); });
chrome.runtime.onStartup.addListener(ensureDayAlarm);

// O Chrome pode perder os alarmes ao reiniciar: se há uma sessão a meio, volta a ligá-la.
async function resumeSession() {
  if (!(await disk.get("session"))) return;
  if (!(await chrome.alarms.get("tick"))) chrome.alarms.create("tick", { periodInMinutes: 0.5 });
}
chrome.runtime.onInstalled.addListener(resumeSession);
chrome.runtime.onStartup.addListener(resumeSession);
resumeSession();

chrome.alarms.onAlarm.addListener(async (a) => {
  if (a.name === "tick") return focusTick();
  if (a.name === "day") return dayTick();
  if (a.name === "ambient") {
    const last = await mem.get("last");
    if (!last || Date.now() >= last.until - 500) await clearAmbient();
  }
});

// ── Mensagens do popup ───────────────────────────────────────────────────────

async function endSession() {
  await disk.del("session");
  chrome.alarms.clear("tick");
  await clearAmbient();
}

const handlers = {
  async start({ task, minutes }) {
    const now = Date.now();
    await track("sessionStart", { minutes });
    await disk.set("session", { task, minutes, endsAt: now + minutes * 60000 });
    await mem.set("drift", newState(now));
    await mem.del("mine");
    await disk.del("left");
    await clearAmbient();
    chrome.alarms.create("tick", { periodInMinutes: 0.5 });
  },
  // A janela abriu depois da hora: fecha já a sessão, sem esperar pelo próximo sinal.
  async check() { await focusTick(); },
  async stop() {
    const session = await disk.get("session");
    if (session) {
      await track("sessionStop");
      await disk.set("left", leftOff(session));
      await addFocus(Math.round((Date.now() - (session.endsAt - session.minutes * 60000)) / 60000), false);
    }
    await endSession();
  },
  async snooze() {
    const s = await getDrift();
    const now = Date.now(), undo = isSnoozed(s, now);
    if (undo) s.snoozeUntil = 0; else snooze(s, now);
    await mem.set("drift", s);
    if (!undo) await track("snooze");
  },
  // As respostas ao aviso, iguais às da app Mac.
  async nudgeBack() { await clearAmbient(); },
  async nudgeOk() { await clearAmbient(); },
  async nudgeNotYet() { await clearAmbient(); },
  // "It's done": se a tarefa era um objetivo de hoje, fica feito.
  async nudgeDone() {
    const [task, plan] = [await mem.get("ended"), await disk.get("plan")];
    const goal = plan?.goals?.find((g) => g.text === task);
    await disk.del("left");
    if (goal) { goal.done = true; await disk.set("plan", plan); }
    await clearAmbient();
  },
  async nudgeBelongs() {
    const [site, mine, s] = [await mem.get("site"), (await mem.get("mine")) ?? [], await getDrift()];
    if (site && !mine.includes(site)) await mem.set("mine", [...mine, site]);
    Object.assign(s, { switches: [], distractSince: null, front: "work", streak: 0 });
    await mem.set("drift", s);
    await clearAmbient();
  },
  async nudgeSwitched() { await handlers.stop(); },
  async plan({ goals }) {
    const plan = newPlan(goals);
    await disk.set("plan", plan);
    await track("plan", { goals: plan.goals.length });
    await clearAmbient();
  },
  async close(answers) {
    const prefs = await getPrefs();
    const { plan, carry } = closeDay(await disk.get("plan"), answers);
    await Promise.all([disk.set("plan", plan), disk.set("carry", carry)]);
    await endSession();
    await disk.del("left");
    await track("close", { goalsDone: plan.goals.filter((g) => g.done).length, nextStep: !!carry.nextStep });
    const text = carry.nextStep
      ? say("closed", { name: prefs.name, task: carry.nextStep })
      : say("closedEmpty", { name: prefs.name });
    await deliver(text, "✓", prefs, "closed");
    return { text };
  },
  async testVoice() {
    if (!VOICE_READY) return;
    const p = await getPrefs();
    await speak(say("stuck", { name: p.name }), "stuck", p);
  },
  async report() {
    chrome.tabs.create({ url: chrome.runtime.getURL("report.html") });
  },
};

chrome.runtime.onMessage.addListener((msg, _sender, reply) => {
  const h = handlers[msg.type];
  if (!h) return false;
  h(msg).then((r) => reply({ ok: true, ...(r ?? {}) }), (e) => reply({ ok: false, error: String(e) }));
  return true;
});
