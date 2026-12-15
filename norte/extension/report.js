import core from "./core.js";
import { buildReport, prevMonthKey } from "./stats.js";

const $ = (id) => document.getElementById(id);
const { stats = {}, prefs = {} } = await chrome.storage.local.get(["stats", "prefs"]);
const months = Object.keys(stats).sort().reverse();
const preferred = months.includes(prevMonthKey()) ? prevMonthKey() : months[0];
for (const m of months) $("month").add(new Option(m, m, false, m === preferred));
if (!months.length) $("month").add(new Option("Ainda sem dados", ""));

let current = null;
function render() {
  const settings = { sensibilidade: prefs.sensitivity ?? 2, voz: prefs.voiceOn ? "on" : "off", fechoAs: prefs.closeHour ?? core.day.closeHour };
  const answers = { score: $("score").value || undefined, helped: $("helped").value.trim(), annoyed: $("annoyed").value.trim() };
  current = buildReport(stats, $("month").value, { settings, answers });
  $("preview").textContent = current.text;
}
["month", "score", "helped", "annoyed"].forEach((id) => $(id).addEventListener("input", render));
render();

const done = (t) => { $("ok").textContent = t; };
$("copy").onclick = async () => { await navigator.clipboard.writeText(current.text); done("Copiado."); };
$("download").onclick = () => {
  const blob = new Blob([JSON.stringify(current.data, null, 2)], { type: "application/json" });
  const a = Object.assign(document.createElement("a"), { href: URL.createObjectURL(blob), download: `norte-relatorio-${current.data.month}.json` });
  a.click();
  done("Descarregado.");
};
$("email").onclick = () => {
  const to = core.report?.feedbackEmail ?? "";
  const subject = encodeURIComponent(`Norte — relatório ${current.data.month}`);
  location.href = `mailto:${to}?subject=${subject}&body=${encodeURIComponent(current.text)}`;
  done("Abri o teu email. Só é enviado se carregares em Enviar.");
};
