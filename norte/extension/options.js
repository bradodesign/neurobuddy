import core from "./core.js";
import { DEFAULT_WORK, DEFAULT_DISTRACTION } from "./drift.js";

const $ = (id) => document.getElementById(id);
const lines = (t) => t.split("\n").map((x) => x.trim().toLowerCase()).filter(Boolean);

async function load() {
  const { prefs = {} } = await chrome.storage.local.get("prefs");
  $("name").value = prefs.name ?? "";
  $("sens").value = String(prefs.sensitivity ?? 2);
  $("voiceOn").checked = !!prefs.voiceOn;
  $("volume").value = String(prefs.volume ?? 0.6);
  $("work").value = (prefs.workHosts ?? DEFAULT_WORK).join("\n");
  $("dist").value = (prefs.distractionHosts ?? DEFAULT_DISTRACTION).join("\n");
  for (let h = 12; h <= 22; h++) $("closeHour").add(new Option(`${h}h`, h));
  $("closeHour").value = String(prefs.closeHour ?? core.day.closeHour);
}

$("save").addEventListener("click", async () => {
  const prefs = {
    name: $("name").value.trim(),
    sensitivity: Number($("sens").value),
    voiceOn: $("voiceOn").checked,
    volume: Number($("volume").value),
    workHosts: lines($("work").value),
    distractionHosts: lines($("dist").value),
    closeHour: Number($("closeHour").value),
  };
  await chrome.storage.local.set({ prefs });
  $("saved").textContent = "Guardado";
  setTimeout(() => ($("saved").textContent = ""), 2000);
});

$("test").addEventListener("click", async () => {
  // guarda primeiro para o teste usar o nome e volume atuais
  $("save").click();
  setTimeout(() => chrome.runtime.sendMessage({ type: "testVoice" }), 150);
});

load();
