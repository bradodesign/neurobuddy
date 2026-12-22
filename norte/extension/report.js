import core from "./core.js";
import { buildReport, emptyMonth, prevMonthKey } from "./stats.js";

const $ = (id) => document.getElementById(id);
const { stats = {}, prefs = {} } = await chrome.storage.local.get(["stats", "prefs"]);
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
function tile(cls, big, line, ...rest) {
  const t = el("div", `tile ${cls}`);
  t.append(el("b", "", String(big)), el("p", "", line), ...rest);
  return t;
}
/** Um cartão com a percentagem em grande, a conta por extenso e os pontos. */
function share(part, total, line, what) {
  if (!total) return tile("", "0", `${what} this month`);
  const t = tile("", `${Math.min(100, Math.round((100 * part) / total))}%`, line, dots(total, (i) => i < part));
  t.append(el("p", "count", `${part} of ${total} ${what}`));
  return t;
}
function drawTiles(key) {
  const m = stats[key] ?? emptyMonth(), n = m.nudges, days = m.activeDays.length;
  if (!key || !days) {
    const t = el("div", "tile wide");
    t.append(el("h2", "", "Nothing here yet"), el("p", "", "Norte starts counting when you plan a day or start a session."));
    return $("tiles").replaceChildren(t);
  }
  const [y, mo] = key.split("-").map(Number), inMonth = new Date(y, mo, 0).getDate();
  const nudges = el("div", "tile wide"), nums = el("div", "nums");
  for (const [v, l] of [[n.drift, "when you drifted"], [n.stuck, "when you were stuck"], [n.pause, "to take a break"], [m.snoozes, plural(m.snoozes, "time muted", "times muted")]]) {
    const d = el("div"); d.append(el("b", "", String(v)), el("p", "", l)); nums.append(d);
  }
  nudges.append(el("h2", "", "When Norte spoke"), nums);
  $("tiles").replaceChildren(
    tile("wide", days, plural(days, "day with Norte", "days with Norte"), dots(inMonth, (i) => m.activeDays.includes(i + 1), "dots cal", (i) => i + 1)),
    share(m.sessions.completed, m.sessions.started, "of your focus sessions went to the end", "sessions"),
    share(m.closes.goalsDone, m.plans.goals, "of your goals got done", "goals"),
    tile("wide", m.closes.withNextStep, plural(m.closes.withNextStep, "day closed with tomorrow’s first step ready", "days closed with tomorrow’s first step ready"), dots(m.closes.withNextStep, () => true)),
    nudges);
}

let current = null;
function render() {
  const settings = { sensitivity: prefs.sensitivity ?? 2, voice: prefs.voiceOn ? "on" : "off", closeAt: prefs.closeHour ?? core.day.closeHour };
  const answers = { score: $("score").value || undefined, helped: $("helped").value.trim(), annoyed: $("annoyed").value.trim() };
  current = buildReport(stats, $("month").value, { settings, answers });
  $("preview").textContent = current.text;
  drawTiles($("month").value);
}
["month", "score", "helped", "annoyed"].forEach((id) => $(id).addEventListener("input", render));
render();

const done = (t) => { $("ok").textContent = t; };
$("copy").onclick = async () => { await navigator.clipboard.writeText(current.text); done("Copied."); };
$("download").onclick = () => {
  const blob = new Blob([JSON.stringify(current.data, null, 2)], { type: "application/json" });
  const a = Object.assign(document.createElement("a"), { href: URL.createObjectURL(blob), download: `norte-report-${current.data.month}.json` });
  a.click();
  done("Downloaded.");
};
$("email").onclick = () => {
  const to = core.report?.feedbackEmail ?? "";
  const subject = encodeURIComponent(`Norte — report ${current.data.month}`);
  location.href = `mailto:${to}?subject=${subject}&body=${encodeURIComponent(current.text)}`;
  done("I opened your email. It's only sent if you press Send.");
};
