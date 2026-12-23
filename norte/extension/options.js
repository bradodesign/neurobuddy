// Definições. Cada mudança fica guardada logo, sem botão de guardar, e sem apagar o que esta página não mostra.
import core from "./core.js";
import { DEFAULT_WORK, DEFAULT_DISTRACTION } from "./drift.js";
import { getPrefs, changePrefs, siteOf } from "./prefs.js";

const $ = (id) => document.getElementById(id);
const LISTS = { work: ["workHosts", DEFAULT_WORK], dist: ["distractionHosts", DEFAULT_DISTRACTION] };
const X = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>';
let prefs = await getPrefs(), timer;

async function change(edit, said = "Saved.") {
  edit(prefs);
  try { prefs = await changePrefs(edit); } catch { said = "That was not saved. Try again."; }
  $("saved").textContent = said;
  clearTimeout(timer);
  timer = setTimeout(() => ($("saved").textContent = "Changes are saved as you make them."), 4000);
}

// ── tu ──
$("name").value = prefs.name ?? "";
$("name").oninput = () => { const name = $("name").value.trim(); change((p) => { p.name = name; }); };
const hour = () => prefs.closeHour ?? core.day.closeHour;
const drawHour = () => { $("hour").textContent = `${hour()}:00`; $("earlier").disabled = hour() <= 12; $("later").disabled = hour() >= 22; };
const move = (d) => { const h = Math.min(22, Math.max(12, hour() + d)); change((p) => { p.closeHour = h; }); drawHour(); };
$("earlier").onclick = () => move(-1);
$("later").onclick = () => move(1);
drawHour();

// ── escolhas ──
for (const [name, first, read] of [["look", "", String], ["textSize", 2, Number], ["sensitivity", 2, Number]]) {
  for (const r of document.getElementsByName(name === "sensitivity" ? "sens" : name)) {
    r.checked = r.value === String(prefs[name] ?? first);
    r.onchange = () => change((p) => { p[name] = read(r.value); });
  }
}

// ── sítios ──
const listOf = (p, id) => p[LISTS[id][0]] ?? LISTS[id][1];
function drawSites() {
  for (const id of ["work", "dist"]) $(id).replaceChildren(...listOf(prefs, id).map((h) => {
    const li = document.createElement("li"), b = document.createElement("button");
    b.type = "button"; b.append(h); b.insertAdjacentHTML("beforeend", X); b.setAttribute("aria-label", `Remove ${h}`);
    b.onclick = async () => {
      change((p) => { p[LISTS[id][0]] = listOf(p, id).filter((x) => x !== h); }, `${h} removed.`);
      drawSites();
      document.querySelector(`[data-list=${id}] input`).focus();
    };
    li.append(b); return li;
  }));
}
for (const f of document.querySelectorAll("form.add")) f.onsubmit = (e) => {
  e.preventDefault();
  const input = f.querySelector("input"), h = siteOf(input.value), id = f.dataset.list, other = id === "work" ? "dist" : "work";
  if (!h) { $("saved").textContent = "Write the address of the site, for example pinterest.com."; return input.focus(); }
  change((p) => {   // um sítio só está numa das listas
    p[LISTS[id][0]] = [...listOf(p, id).filter((x) => x !== h), h];
    p[LISTS[other][0]] = listOf(p, other).filter((x) => x !== h);
  }, `${h} added.`);
  input.value = "";
  drawSites();
};
drawSites();

$("tips").onclick = async () => {
  await chrome.storage.local.set({ tips: { on: true, seen: [] } });
  $("tips").textContent = "Press the Norte icon, at the top, to see them";
};
