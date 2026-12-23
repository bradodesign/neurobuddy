import core from "./core.js";
import { dayKey, needsMorning, seedGoals, isToday } from "./day.js";
import { isSnoozed } from "./drift.js";
import { dotNumber } from "./dots.js";

const $ = (id) => document.getElementById(id);
const send = (type, data = {}) => chrome.runtime.sendMessage({ type, ...data });
const VIEWS = ["morning", "idle", "running", "close"];
let wantClose = false;

function show(view) { VIEWS.forEach((v) => ($(v).hidden = v !== view)); }

async function render() {
  const { session, prefs = {}, plan, carry, focused, size } = await chrome.storage.local.get(["session", "prefs", "plan", "carry", "focused", "size"]);
  const { last, drift } = await chrome.storage.session.get(["last", "drift"]);
  const now = Date.now();
  if (session && now >= session.endsAt) { await send("check"); if (!(await chrome.storage.local.get(["session"])).session) return render(); }

  $("hello").textContent = prefs.name ? `Hi, ${prefs.name}` : core.appName;
  const fresh = last && now < last.until;
  $("msg").hidden = true;
  $("nudge").hidden = !fresh;
  if (fresh) {
    $("nudgeText").textContent = last.text;
    $("nudgeDrift").hidden = !(last.kind === "drift" && session);
    $("nudgeEnd").hidden = !(last.kind === "end" && !session);
    $("nudgeOther").hidden = !$("nudgeDrift").hidden || !$("nudgeEnd").hidden;
  }

  const today = isToday(plan);
  $("closeLink").hidden = !today || plan.closed || wantClose || !!session;

  // a versão curta é só para uma sessão a decorrer
  const short = size === "short" && !!session;
  document.body.classList.toggle("short", short);
  $("size").hidden = !session;
  $("size").setAttribute("aria-label", short ? "Show everything" : "Show less");
  $("size").title = short ? "Show everything" : "Show less";
  $("size").onclick = async () => { await chrome.storage.local.set({ size: short ? "large" : "short" }); render(); };
  if (session) { renderDay(session, plan, focused, now); return renderRunning(session, drift, now); }
  if (wantClose) return renderClose(plan);
  if (needsMorning(plan)) return renderMorning(plan, carry);
  renderIdle(plan, carry);
}

function renderRunning(session, drift, now) {
  show("running");
  $("curTask").textContent = session.task;
  const left = Math.max(0, Math.round((session.endsAt - now) / 60000));
  $("left").replaceChildren(dotNumber(String(left)));
  $("info").textContent = session.minutes ? `${session.minutes} min session` : "";
  drawWaves();
  drawDots(session.minutes ? 1 - left / session.minutes : 0);
  $("snoozeText").textContent = drift && isSnoozed(drift, now) ? `Unmute (${Math.ceil((drift.snoozeUntil - now) / 60000)} min)` : "Mute 15 min";
}

/** Hoje, em números simples: tempo dado, sessões acabadas, objetivos feitos. Sem percentagens nem comparação. */
function renderDay(session, plan, focused, now) {
  const before = focused?.date === dayKey(new Date(now)) ? focused : { minutes: 0, sessions: 0 }, goals = isToday(plan) ? plan.goals : [];
  const here = Math.max(0, Math.round((now - (session.endsAt - session.minutes * 60000)) / 60000));
  const all = [[before.minutes + here, "min of focus today"], [before.sessions, before.sessions === 1 ? "session finished" : "sessions finished"]];
  if (goals.length) all.push([goals.filter((g) => g.done).length, `of ${goals.length} ${goals.length === 1 ? "goal" : "goals"} done`]);
  $("day").replaceChildren(...all.map(([n, words]) => {
    const d = document.createElement("div"); d.append(dotNumber(String(n)), words); return d;
  }));
}

/** Círculos de pontos à volta, muito leves, só no foco. Parados. */
function drawWaves() {
  if ($("waves").childElementCount) return;
  [[98, 1.4, 0.3], [126, 1.8, 0.24], [158, 2.2, 0.18]].forEach(([R, r, o]) => {
    const n = Math.round((2 * Math.PI * R) / 11);
    for (let i = 0; i < n; i++) {
      const a = (i / n) * 2 * Math.PI, c = document.createElementNS("http://www.w3.org/2000/svg", "circle");
      c.setAttribute("cx", R * Math.sin(a)); c.setAttribute("cy", -R * Math.cos(a)); c.setAttribute("r", r); c.setAttribute("opacity", o);
      $("waves").append(c);
    }
  });
}

/** O tempo que falta, em pontos: começa cheio e apagam-se um a um, a partir do norte. São sempre 30, seja qual for a sessão. */
function drawDots(gone) {
  const N = 30;
  $("dots").replaceChildren(...Array.from({ length: N }, (_, i) => {
    const a = (i / N) * 2 * Math.PI, c = document.createElementNS("http://www.w3.org/2000/svg", "circle");
    c.setAttribute("cx", 78 + 74 * Math.sin(a)); c.setAttribute("cy", 78 - 74 * Math.cos(a)); c.setAttribute("r", 3.6);
    if (i >= Math.floor(gone * N)) c.classList.add("on");
    return c;
  }));
}

function renderMorning(prevPlan, carry) {
  show("morning");
  $("carry").hidden = !carry?.nextStep;
  if (carry?.nextStep) $("carry").textContent = `Yesterday you left: ${carry.nextStep}`;
  const seeds = seedGoals(prevPlan, carry);
  document.querySelectorAll("#morning .g").forEach((el, i) => { if (!el.value) el.value = seeds[i] ?? ""; });
  document.querySelector("#morning .g").focus();
}

function renderIdle(plan, carry) {
  show("idle");
  const goals = isToday(plan) ? plan.goals : [];
  $("today").hidden = !goals.length && !plan?.closed;
  $("todayLabel").textContent = plan?.closed
    ? `Day closed${carry?.nextStep ? ` · Tomorrow: ${carry.nextStep}` : ""}`
    : "Today";
  $("chips").replaceChildren(...goals.map((g) => {
    const b = document.createElement("button");
    b.className = "chip ghost" + (g.done ? " done" : "");
    b.textContent = g.text;
    b.onclick = () => { $("task").value = g.text; $("task").focus(); };
    return b;
  }));
  if (!$("mins").options.length) {
    for (const m of core.session.minutes) $("mins").add(new Option(`${m} min`, m, false, m === core.session.defaultMinutes));
  }
  $("task").focus();
}

function renderClose(plan) {
  show("close");
  const goals = isToday(plan) ? plan.goals : [];
  $("closeGoals").replaceChildren(...(goals.length ? goals.map((g, i) => {
    const row = document.createElement("label");
    row.className = "goal";
    row.innerHTML = `<input type="checkbox" data-i="${i}" ${g.done ? "checked" : ""}><span></span>`;
    row.querySelector("span").textContent = g.text;
    return row;
  }) : [Object.assign(document.createElement("p"), { className: "mut", textContent: "No goals today." })]));
  $("next").focus();
}

// ── ações ──
$("planGo").onclick = async () => {
  await send("plan", { goals: [...document.querySelectorAll("#morning .g")].map((el) => el.value) });
  render();
};
document.querySelectorAll("#morning .g").forEach((el) => { el.onkeydown = (e) => { if (e.key === "Enter") $("planGo").click(); }; });
$("planSkip").onclick = async () => { await send("plan", { goals: [] }); render(); };

$("start").onclick = async () => {
  const task = $("task").value.trim();
  if (!task) { $("msg").hidden = false; $("msg").textContent = "Write what you are going to do first."; return $("task").focus(); }
  await send("start", { task, minutes: Number($("mins").value) });
  render();
};
$("task").onkeydown = (e) => { if (e.key === "Enter") $("start").click(); };
$("stop").onclick = async () => { await send("stop"); render(); };
$("snooze").onclick = async () => { await send("snooze"); render(); };

// ── respostas ao aviso ──
for (const id of ["nudgeBack", "nudgeBelongs", "nudgeSwitched", "nudgeOk", "nudgeDone", "nudgeNotYet"]) $(id).onclick = async () => { await send(id); render(); };

$("closeLink").onclick = (e) => { e.preventDefault(); wantClose = true; render(); };
$("closeCancel").onclick = () => { wantClose = false; render(); };
$("closeGo").onclick = async () => {
  const done = [...document.querySelectorAll("#closeGoals input:checked")].map((el) => Number(el.dataset.i));
  await send("close", { done, open: $("open").value, nextStep: $("next").value });
  wantClose = false;
  render();
};
$("report").onclick = (e) => { e.preventDefault(); send("report"); };
$("opts").onclick = (e) => { e.preventDefault(); chrome.runtime.openOptionsPage(); };

render();
// Com a janela aberta, o tempo continua a passar, e o fim chega sozinho.
setInterval(() => { if (!$("running").hidden) render(); }, 10000);
