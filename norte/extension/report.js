import { dotNumber } from "./dots.js";
import { monthNotes } from "./notes.js";
import { setupAvatar } from "./avatar.js";
import { mayGather, NUMBERS } from "./consent.js";
import { settingsOf, shareMonth, unshareMonth } from "./share.js";
import { buildReport, emptyMonth, monthKey, prevMonthKey } from "./stats.js";

const $ = (id) => document.getElementById(id);
const store = await chrome.storage.local.get(["stats", "prefs", "avatar", "shared", "auto"]), { stats = {}, prefs = {} } = store;
let avatar = store.avatar ?? null;
const panel = setupAvatar((url) => { avatar = url; drawPerson(document.querySelector(".fig")); });
const months = Object.keys(stats).sort().reverse();
const preferred = months.includes(prevMonthKey()) ? prevMonthKey() : months[0];
const monthName = (k) => new Date(`${k}-15T12:00`).toLocaleDateString("en-GB", { month: "long", year: "numeric" });
for (const m of months) $("month").add(new Option(monthName(m), m, false, m === preferred));
if (!months.length) $("month").add(new Option("No data yet", ""));

/** Os números do mês em pontos. Só para a pessoa ver: mostra o que houve, nunca o que faltou. */
const el = (tag, cls, text) => Object.assign(document.createElement(tag), { className: cls ?? "", textContent: text ?? "" });
const plural = (n, one, many) => (n === 1 ? one : many);
function dots(total, on, cls = "dots", label = () => "") {
  const box = el("div", cls);
  box.setAttribute("aria-hidden", "true");
  for (let i = 0; i < Math.min(total, 93); i++) box.append(el("i", on(i) ? "on" : "", label(i)));
  return box;
}
/** Pontos à volta dela, em anéis que se apagam para fora. Só decoração, não se mexem. */
function halo() {
  const NS = "http://www.w3.org/2000/svg", svg = document.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", "-140 -140 280 280"); svg.setAttribute("aria-hidden", "true"); svg.setAttribute("class", "halo");
  for (let k = 0; k < 13; k++) {
    const R = 72 + k * 15, n = Math.round(R * 2 * Math.PI / 14);
    for (let i = 0; i < n; i++) {
      const a = ((i + (k % 2) / 2) / n) * 2 * Math.PI, c = document.createElementNS(NS, "circle");
      c.setAttribute("cx", R * Math.sin(a)); c.setAttribute("cy", -R * Math.cos(a));
      c.setAttribute("r", 3.4 - k * 0.17); c.setAttribute("opacity", 1 - k * 0.07);
      svg.append(c);
    }
  }
  return svg;
}
/** Botão redondo com balão, para trocar a pessoa do desenho. O balão abre com rato ou teclado; Escape fecha-o. */
function who() {
  const box = el("div", "who"), b = el("button"), tip = el("span", "", "Personalise your avatar");
  b.type = "button"; b.setAttribute("aria-label", tip.textContent); b.setAttribute("aria-haspopup", "dialog"); tip.setAttribute("aria-hidden", "true");
  b.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="8" r="3.6"/><path d="M4.8 20c.6-4 3.4-6 7.2-6s6.6 2 7.2 6"/></svg>';
  b.addEventListener("click", () => panel.open(!!avatar));
  b.addEventListener("keydown", (e) => { if (e.key === "Escape") box.classList.add("shut"); });
  for (const t of ["blur", "pointerenter"]) b.addEventListener(t, () => box.classList.remove("shut"));
  box.append(b, tip);
  return box;
}
addEventListener("norte:look", () => { const i = document.querySelector(".fig picture img"); if (i) i.src = `woman-${document.documentElement.dataset.theme}.webp`; });
/** A senhora da bússola, ou o desenho que a pessoa juntou. */
function drawPerson(fig) {
  fig.querySelector("picture, .mine")?.remove();
  if (avatar) fig.append(Object.assign(el("img", "mine"), { src: avatar, alt: "" }));
  else fig.insertAdjacentHTML("beforeend", `<picture><img src="woman-${document.documentElement.dataset.theme === "dark" ? "dark" : "light"}.webp" alt="" width="618" height="511"></picture>`);
}
function tile(cls, big, line, ...rest) {
  const t = el("div", `tile ${cls}`), words = el("div", "words");
  words.append(el("p", "", line), ...rest);
  t.append(dotNumber(String(big)), words);
  return t;
}
/** A percentagem em pontos e a conta por extenso. */
function share(cls, part, total, line, what) {
  if (!total) return tile(cls, "0", `${what} this month`);
  return tile(cls, `${Math.min(100, Math.round((100 * part) / total))}%`, line, el("p", "count", `${part} of ${total} ${what}`));
}
function drawTiles(key) {
  const m = stats[key] ?? emptyMonth(), n = m.nudges, days = m.activeDays.length;
  const fig = el("div", "tile fig");
  drawPerson(fig);
  fig.prepend(halo());
  fig.append(who());
  document.querySelector(".send").hidden = !days; // sem números não há nada para partilhar
  if (!key || !days) {
    const t = el("div", "tile main empty");
    t.append(el("h2", "", "Nothing here yet"), el("p", "", "Norte starts counting when you plan a day or start a session."));
    return $("tiles").replaceChildren(fig, t);
  }
  const [y, mo] = key.split("-").map(Number), inMonth = new Date(y, mo, 0).getDate();
  const spoke = el("div", "tile spoke"), nums = el("div", "nums");
  for (const [v, l] of [[n.drift, "when you drifted"], [n.stuck, "when you were stuck"], [n.pause, "to take a break"], [m.snoozes, plural(m.snoozes, "time muted", "times muted")]]) {
    const d = el("div"); d.append(dotNumber(String(v)), el("p", "", l)); nums.append(d);
  }
  spoke.append(el("h2", "", "When Norte spoke"), nums);
  // o número e a frase são o título; as ajudas completam-no
  const end = monthNotes(key, m), title = el("h2", "tile end"), helps = el("div", "tile helps"), list = el("ul");
  title.append(dotNumber(String(end.n)), el("span", "", end.line));
  list.append(...end.helps.map((t) => el("li", "", t)));
  helps.append(el("p", "", "If you want to try something"), list);
  $("tiles").replaceChildren(fig,
    tile("main", days, plural(days, "day with Norte", "days with Norte"), dots(inMonth, (i) => m.activeDays.includes(i + 1), "dots cal", (i) => i + 1)),
    share("s1", m.sessions.completed, m.sessions.started, "of your focus sessions went to the end", "sessions"),
    share("s2", m.closes.goalsDone, m.plans.goals, "of your goals got done", "goals"),
    tile("step", m.closes.withNextStep, plural(m.closes.withNextStep, "day closed with tomorrow’s first step ready", "days closed with tomorrow’s first step ready")),
    spoke, title, helps);
}

/** A nota, de 1 a 5, em pontos. Carregar outra vez na mesma tira-a: é opcional. */
for (let n = 1; n <= 5; n++) {
  const l = el("label"), i = Object.assign(document.createElement("input"), { type: "radio", name: "score", value: n });
  let was = false;
  l.addEventListener("pointerdown", () => { was = i.checked; });
  i.addEventListener("click", () => { if (was) { i.checked = false; was = false; render(); } });
  i.setAttribute("aria-label", `${n} of 5`);
  const d = dotNumber(String(n)); d.setAttribute("aria-hidden", "true");
  l.append(i, d); $("rate").append(l);
}
let current = null;
function render() {
  const settings = settingsOf(prefs);
  const answers = { score: document.querySelector("#rate :checked")?.value, helped: $("helped").value.trim(), annoyed: $("annoyed").value.trim() };
  current = buildReport(stats, $("month").value, { settings, answers });
  $("preview").textContent = current.text;
  drawTiles($("month").value);
}
["month", "rate", "helped", "annoyed"].forEach((id) => $(id).addEventListener("input", render));
render();

const done = (t) => { $("ok").textContent = t; };
$("copy").onclick = async () => { await navigator.clipboard.writeText(current.text); done("Copied."); };
$("download").onclick = () => {
  const blob = new Blob([JSON.stringify(current.data, null, 2)], { type: "application/json" });
  const a = Object.assign(document.createElement("a"), { href: URL.createObjectURL(blob), download: `norte-report-${current.data.month}.json` });
  a.click();
  done("Downloaded.");
};

/** Partilhar: ver share.js. O código permite mudar ou apagar depois. */
let shared = store.shared ?? {}, auto = store.auto ?? null;
function drawShare() {
  const key = $("month").value, has = !!shared[key], name = key ? monthName(key) : "";
  $("shareText").textContent = has ? `${name} is shared` : "Share this month";
  $("shareSub").textContent = has ? "Change it or delete it" : "Add feedback if you like";
  $("openShare").classList.toggle("sent", has);
  $("openShare").disabled = !stats[key]?.activeDays.length;
  $("attached").textContent = name;
  $("sendText").textContent = has ? "Send again" : "Send";
  $("unshare").hidden = !has;
  $("shareState").textContent = has ? `You shared this month. Your code is ${shared[key]}.` : "We keep it for up to 12 months. You can delete it before.";
  $("auto").checked = !!auto; $("autoState").textContent = auto ? "On" : "Off";
  $("autoFrom").textContent = `, starting with ${monthName(auto?.since ?? monthKey())}`;
}
$("month").addEventListener("input", () => {
  document.querySelectorAll("#rate :checked").forEach((i) => { i.checked = false; });
  $("helped").value = $("annoyed").value = ""; render(); drawShare(); done("");
});
drawShare();
$("openShare").onclick = () => { done(""); $("shareBox").showModal(); };
$("shareClose").onclick = () => $("shareBox").close();
$("shareBox").addEventListener("click", (e) => { if (e.target === $("shareBox")) $("shareBox").close(); });
const busy = async (work, fail) => {
  $("share").disabled = $("unshare").disabled = true;
  try { await work(); } catch { done(fail); }
  shared = (await chrome.storage.local.get(["shared"])).shared ?? {};
  $("share").disabled = $("unshare").disabled = false; drawShare();
};
$("share").onclick = () => { const may = mayGather(NUMBERS); return busy(async () => {
  if (!(await may)) return done("Nothing was sent. Firefox needs your permission first.");
  done("Sending…");
  await shareMonth(current.data);
  done("Sent. Thank you, this helps us choose what to fix.");
}, "It did not go through. Your answers are still here, so you can try again."); };
$("unshare").onclick = () => busy(async () => {
  await unshareMonth($("month").value);
  done("Deleted. We no longer have this month.");
}, "It was not deleted. Try again later.");
// O consentimento fica com a data. Desligar apaga-o e para logo.
$("auto").addEventListener("change", async () => {
  const on = $("auto").checked && (await mayGather(NUMBERS));
  auto = on ? { since: monthKey(), at: new Date().toISOString() } : null;
  await (on ? chrome.storage.local.set({ auto }) : chrome.storage.local.remove(["auto", "autoTry"]));
  drawShare();
  $("autoOk").textContent = (on ? `On. Norte sends ${monthName(auto.since)} when the month ends.` : "Off. Norte sends nothing by itself.");
});
