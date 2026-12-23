// Primeira vez: uma visita curta, com um ecrã a fingir onde se pode carregar. Nada disto é uma sessão a sério
// até ao último passo. Só guarda o nome e quantas vezes o Norte deve falar.
import core from "./core.js";
import { isToday } from "./day.js";
import { dotNumber } from "./dots.js";
import { say as phrase } from "./say.js";

const $ = (id) => document.getElementById(id);
const el = (tag, props = {}, ...kids) => { const e = Object.assign(document.createElement(tag), props); e.append(...kids); return e; };
const send = (type, data = {}) => chrome.runtime.sendMessage({ type, ...data });
const NS = "http://www.w3.org/2000/svg";
const firefox = !!chrome.runtime.getManifest?.().browser_specific_settings;
const dark = matchMedia("(prefers-color-scheme: dark)").matches;
const mark = () => $("mark").content.firstElementChild.cloneNode(true);

const you = { name: "", goal: "", often: 2, minutes: core.session.defaultMinutes };
const goal = () => you.goal.trim() || "Write the brief";
let at = 0, left = 25, pin = 0; // pin: 0 escondido, 1 menu aberto, 2 à vista

// ── peças do ecrã a fingir ──
const cut = (text, path) => { const b = el("div", { className: "cutlike" }); b.innerHTML = `<button class="cut" type="button" tabindex="-1" aria-hidden="true"><span></span><svg viewBox="0 0 24 24"><path d="${path}"/></svg></button>`; b.querySelector("span").textContent = text; return b.firstElementChild; };
const ARROW = "M5 12h14M12 5l7 7-7 7";
const PUZZLE = '<svg viewBox="0 0 24 24"><path d="M20 11h-1.5V7a2 2 0 0 0-2-2h-4V3.500a2.500 2.500 0 0 0-5 0V5h-4a2 2 0 0 0-2 2v3.800H3A2.700 2.700 0 0 1 3 16.200H1.500V20a2 2 0 0 0 2 2h3.800v-1.500a2.700 2.700 0 0 1 5.400 0V22h3.800a2 2 0 0 0 2-2v-4H20a2.500 2.500 0 0 0 0-5z"/></svg>';

function browser({ tab = goal(), video = false, badge = "", look = false, hide = false, onPuzzle, pop }) {
  const me = el("span", { className: "ico me" + (look ? " look" : "") }, mark());
  if (badge) me.append(el("em", { textContent: badge }));
  const puzzle = onPuzzle ? el("button", { className: "ico" + (look ? "" : " look"), type: "button", title: "Extensions", ariaLabel: "Extensions", innerHTML: PUZZLE, onclick: onPuzzle }) : el("span", { className: "ico dim", innerHTML: PUZZLE });
  const win = el("div", { className: "win" },
    el("div", { className: "tab" }, el("i"), video ? "Videos" : tab),
    el("div", { className: "bar" }, el("span"), puzzle, ...(hide ? [] : [me])),
    el("div", { className: "page" + (video ? " vid" : "") }, ...Array.from({ length: video ? 6 : 9 }, () => el("i"))));
  if (pop) win.append(pop);
  return win;
}
const popup = (...kids) => el("div", { className: "pop" }, el("div", {}, ...kids));

function ring() {
  const N = 30, s = document.createElementNS(NS, "svg"), gone = Math.floor((1 - left / 25) * N);
  s.setAttribute("viewBox", "0 0 156 156");
  for (let i = 0; i < N; i++) {
    const a = (i / N) * 2 * Math.PI, c = document.createElementNS(NS, "circle");
    c.setAttribute("cx", 78 + 72 * Math.sin(a)); c.setAttribute("cy", 78 - 72 * Math.cos(a)); c.setAttribute("r", 3.6);
    if (i >= gone) c.setAttribute("class", "on");
    s.append(c);
  }
  return el("div", { className: "ring" }, s, dotNumber(String(left)), el("span", { textContent: "min left" }));
}

const field = (text, hint) => { const f = el("div", { className: "f", textContent: text }); f.dataset.ph = hint; return f; };
const peek = (text, ...kids) => el("div", { className: "peek" }, el("p", { textContent: text }), ...kids);
const answer = (text, onclick) => el("button", { className: "soft", type: "button", textContent: text, onclick });

function halo() {
  let s = "";
  for (let R = 120, k = 0; R < 560; R += 26, k++) { const n = Math.round((2 * Math.PI * R) / 24); for (let i = 0; i < n; i++) { const a = ((i + (k % 2) / 2) / n) * 2 * Math.PI; s += `<circle cx="${(R * Math.sin(a)).toFixed(1)}" cy="${(-R * Math.cos(a)).toFixed(1)}" r="${(2 + k * 0.16).toFixed(1)}" opacity="${Math.max(0.08, 0.6 - k * 0.035).toFixed(2)}"/>`; } }
  return `<svg viewBox="-550 -550 1100 1100" aria-hidden="true">${s}</svg>`;
}

// ── os passos: nome, texto e ecrã ──
const p = (t) => el("p", { textContent: t });
const list = (...t) => el("ul", {}, ...t.map((x) => el("li", { textContent: x })));

const STEPS = [
  { tab: "Hello", title: "Hi. I’m Norte.",
    say: () => {
      const input = el("input", { id: "name", type: "text", maxLength: 40, placeholder: "e.g. Sam", value: you.name, autocomplete: "given-name", oninput: () => { you.name = input.value; } });
      return [p("You tell me what you sat down to do. If you drift, I ask one short question. That’s all."), el("label", { htmlFor: "name", textContent: "What should I call you? (optional)" }), input];
    },
    show: () => el("div", { className: "lady", innerHTML: halo() }, el("img", { src: `woman-${dark ? "dark" : "light"}.webp`, alt: "" })) },

  { tab: "Your goal", title: "Start with one thing.",
    say: () => {
      const input = el("input", { id: "goal", type: "text", maxLength: 80, placeholder: "e.g. Write the brief", value: you.goal, oninput: () => { you.goal = input.value; stage(); } });
      return [p("In the morning you write one to three goals. One is enough."), p("Try it. We’ll use yours in the rest of the tour."), el("label", { htmlFor: "goal", textContent: "What is one thing you want to do today?" }), input];
    },
    show: () => browser({ tab: "New tab", pop: popup(el("h2", { textContent: you.name.trim() ? `Hi, ${you.name.trim()}` : "Norte" }), el("label", { textContent: "What would make today a good day?" }),
      field(you.goal, "Goal 1"), field("", "Goal 2 (optional)"), cut("Start the day", ARROW)) }) },

  { tab: "Time", title: "The dots are the time you have left.",
    enter: () => { left = 25; },
    say: () => [p("They start full and go out one by one. Nothing moves while you work."), p("When they’re all out, I ask if it’s done."),
      el("button", { className: "soft", type: "button", id: "pass", textContent: left ? "Let 5 minutes go by" : "Start again", onclick: () => { left = left ? left - 5 : 25; $("pass").textContent = left ? "Let 5 minutes go by" : "Start again"; $("note").textContent = left ? `${left} minutes left` : "The session is over"; stage(); } }),
      el("p", { className: "note", id: "note", role: "status" })],
    show: () => {
      const pop = popup(ring(), el("div", { className: "task", textContent: goal() }));
      if (!left) pop.append(peek(phrase("end", { name: you.name.trim(), task: goal() }), el("div", { className: "pair" }, answer("It’s done", () => note("Then the goal gets a tick.")), answer("Not yet", () => note("Fine. It stays on your list.")))));
      return browser({ badge: left ? String(left) : "✓", pop });
    } },

  { tab: "If you drift", title: "One short question. Then I wait.",
    say: () => {
      const set = el("fieldset", { className: "opts" }, el("legend", { textContent: "How often should I speak?" }));
      [[1, "Rarely"], [2, "In between"], [3, "Early"]].forEach(([v, t]) => { const i = el("input", { type: "radio", name: "often", value: v, checked: you.often === v, onchange: () => { you.often = v; } }); set.append(el("label", {}, i, el("span", { textContent: t }))); });
      return [p("Say you end up watching videos. A mark shows on my icon, and the question waits inside. Try an answer."), el("p", { className: "note", id: "note", role: "status" }), set];
    },
    show: () => browser({ video: true, badge: "?", pop: el("div", { className: "pop" }, el("div", {}, el("div", { className: "task", textContent: goal() })),
      peek(phrase("drift", { name: you.name.trim(), task: goal() }), el("div", { className: "pair" }, answer("Going back", () => note("Good. The time never stopped."))),
        el("div", { className: "pair" }, answer("It’s part of it", () => note("Then I won’t ask about that site again in this session.")), answer("I switched task", () => note("Then this session ends, and you start another.")))) ) }) },

  { tab: "Find me", title: "I live up here, next to the address.",
    say: () => [p("Browsers hide new extensions. Bring me out once:"),
      firefox ? list("Press the puzzle piece, at the top right.", "Press the wheel next to Norte.", "Choose Pin to Toolbar.") : list("Press the puzzle piece, at the top right.", "Press the pin next to Norte."),
      p("The number on the icon is the minutes left. Press it to open me. The small arrow makes my window short or tall."), el("p", { className: "note", id: "note", role: "status", textContent: "Try it on the example screen." })],
    enter: () => { pin = 0; },
    show: () => {
      const set = (v, t) => () => { pin = v; stage(); note(t); $("stage").querySelector(v === 1 ? ".pin" : ".ico").focus(); };
      if (pin === 2) return browser({ badge: "24", look: true, onPuzzle: set(1, "") });
      const row = el("div", { className: "row" }, el("span", { className: "ico me" }, mark()), el("b", { textContent: "Norte" }), el("button", { className: "soft pin", type: "button", textContent: firefox ? "Pin to Toolbar" : "Pin", onclick: set(2, "There I am. Now do the same in your browser.") }));
      return browser({ hide: true, onPuzzle: set(1, ""), pop: pin ? popup(el("h2", { textContent: "Extensions" }), row) : undefined });
    } },

  { tab: "Start", title: "Ready when you are.",
    say: () => {
      const out = [list("Your goals and sites stay in this browser.", "No account, no score, no streak.", "You can change everything in Settings, and see this tour again there.")];
      if (!you.goal.trim()) return [...out, p("Press Done, and open me from the icon when you know what you want to do.")];
      const set = el("fieldset", { className: "opts" }, el("legend", { textContent: `${goal()}. For how long?` }));
      core.session.minutes.forEach((v) => { const i = el("input", { type: "radio", name: "mins", value: v, checked: you.minutes === v, onchange: () => { you.minutes = v; stage(); } }); set.append(el("label", {}, i, el("span", { textContent: `${v} min` }))); });
      return [...out, set, el("button", { className: "soft", type: "button", textContent: "Not now", onclick: () => finish(false) })];
    },
    show: () => browser({ look: true, badge: you.goal.trim() ? String(you.minutes) : "", pop: popup(el("div", { className: "task", style: "text-align:left", textContent: you.goal.trim() || "What are you going to do?" }), cut("Start", ARROW)) }) },
];

const note = (t) => { $("note").textContent = t; };
function stage() { $("stage").replaceChildren(STEPS[at].show()); }

function go(i, focus = true) {
  at = i;
  const s = STEPS[i], h = el("h1", { textContent: s.title, tabIndex: -1 });
  s.enter?.();
  $("say").replaceChildren(el("section", {}, h, ...s.say()));
  stage();
  $("steps").querySelectorAll("button").forEach((b, k) => (k === i ? b.setAttribute("aria-current", "step") : b.removeAttribute("aria-current")));
  $("steps").querySelector(".pl").style.left = `${(i * 100) / STEPS.length}%`;
  $("back").disabled = i === 0;
  const last = i === STEPS.length - 1;
  $("next").querySelector("span").textContent = !last ? "Next" : you.goal.trim() ? "Start my first session" : "Done";
  $("skip").hidden = last;
  if (focus) h.focus();
}

/** Guarda o que a pessoa escolheu. Só no último passo, e só se quiser, começa uma sessão a sério. */
async function finish(start) {
  const { prefs = {}, plan } = await chrome.storage.local.get(["prefs", "plan"]);
  await chrome.storage.local.set({ prefs: { ...prefs, ...(you.name.trim() ? { name: you.name.trim() } : {}), sensitivity: you.often }, toured: true });
  const g = you.goal.trim();
  if (g && !(isToday(plan) && plan.goals.length)) await send("plan", { goals: [g] });
  if (g && start) await send("start", { task: g, minutes: you.minutes });
  document.querySelector(".steps").hidden = true; $("skip").hidden = true;
  $("say").replaceChildren(el("section", {}, el("h1", { id: "end", tabIndex: -1, textContent: g && start ? "I’m counting. Go." : "All set." }), p(g && start ? "You can close this tab. Look for the minutes on my icon." : "You can close this tab. Press my icon when you’re ready.")));
  $("stage").replaceChildren(browser({ look: true, badge: g && start ? String(you.minutes) : "" }));
  document.querySelector(".nav").hidden = true;
  $("end").focus();
}

$("steps").append(...STEPS.map((s, i) => el("li", {}, el("button", { type: "button", textContent: s.tab, onclick: () => go(i) }))), el("li", { className: "pl", ariaHidden: "true" }));
$("back").onclick = () => at && go(at - 1);
$("next").onclick = () => (at < STEPS.length - 1 ? go(at + 1) : finish(!!you.goal.trim()));
$("skip").onclick = () => finish(false);
document.addEventListener("keydown", (e) => { if (e.key === "Enter" && e.target.matches?.("#name, #goal")) $("next").click(); });

chrome.storage.local.get("prefs").then(({ prefs = {} }) => { you.name = prefs.name ?? ""; you.often = prefs.sensitivity ?? 2; go(0, false); });
