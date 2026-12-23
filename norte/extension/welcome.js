// Primeira vez: três perguntas, e uma dica a apontar para o ícone a sério. O resto explica-se no próprio Norte (tips.js).
import { DEFAULT_DISTRACTION } from "./drift.js";
import { getPrefs, changePrefs } from "./prefs.js";

const $ = (id) => document.getElementById(id);
const SITES = [["YouTube", "youtube.com"], ["Instagram", "instagram.com"], ["TikTok", "tiktok.com"], ["Reddit", "reddit.com"], ["X", "x.com", "twitter.com"],
  ["Facebook", "facebook.com"], ["Netflix", "netflix.com"], ["Twitch", "twitch.tv"], ["LinkedIn", "linkedin.com"], ["WhatsApp", "web.whatsapp.com"]];
const PUZZLE = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 11h-1.500V7a2 2 0 0 0-2-2h-4V3.500a2.500 2.500 0 0 0-5 0V5h-4a2 2 0 0 0-2 2v3.800H3A2.700 2.700 0 0 1 3 16.200H1.500V20a2 2 0 0 0 2 2h3.800v-1.500a2.700 2.700 0 0 1 5.400 0V22h3.800a2 2 0 0 0 2-2v-4H20a2.500 2.500 0 0 0 0-5z"/></svg>';

// ── a senhora ──
const woman = () => { $("woman").src = `woman-${document.documentElement.dataset.theme}.webp`; };
addEventListener("norte:look", woman);
woman();
let dots = "";
for (let R = 120, k = 0; R < 560; R += 26, k++) {
  const n = Math.round((2 * Math.PI * R) / 24);
  for (let i = 0; i < n; i++) { const a = ((i + (k % 2) / 2) / n) * 2 * Math.PI; dots += `<circle cx="${(R * Math.sin(a)).toFixed(1)}" cy="${(-R * Math.cos(a)).toFixed(1)}" r="${(2 + k * 0.16).toFixed(1)}" opacity="${Math.max(0.08, 0.6 - k * 0.035).toFixed(2)}"/>`; }
}
$("lady").insertAdjacentHTML("afterbegin", `<svg viewBox="-550 -550 1100 1100">${dots}</svg>`);

// ── as três perguntas ──
const prefs = await getPrefs(), pulls = prefs.distractionHosts ?? DEFAULT_DISTRACTION;
$("name").value = prefs.name ?? "";
$("sites").innerHTML = SITES.map(([name, host], i) => `<label><input type="checkbox" data-i="${i}"${pulls.includes(host) ? " checked" : ""}><span>${name}</span></label>`).join("");
for (const r of document.getElementsByName("sens")) r.checked = r.value === String(prefs.sensitivity ?? 2);

$("done").onclick = async () => {
  await changePrefs((p) => {
    p.name = $("name").value.trim();
    p.sensitivity = Number(document.querySelector("[name=sens]:checked").value);
    const shown = SITES.flatMap(([, ...h]) => h);
    const on = [...document.querySelectorAll("#sites input:checked")].flatMap((c) => SITES[c.dataset.i].slice(1));
    p.distractionHosts = [...on, ...pulls.filter((h) => !shown.includes(h))];
    if (p.workHosts) p.workHosts = p.workHosts.filter((h) => !on.includes(h));
  });
  document.body.classList.add("ready");
  $("setup").hidden = true; $("ready").hidden = false; $("readyT").focus();
  point();
};

// ── onde estou ──
const mark = $("mark").innerHTML, firefox = !!chrome.runtime.getManifest().browser_specific_settings;
let pinned = null, opened = false;
async function point() {
  if (opened) return;
  const now = await chrome.action.getUserSettings?.().then((s) => s.isOnToolbar, () => false) ?? false;
  if (now !== pinned) {
    pinned = now;
    $("corner").hidden = false;
    $("corner").innerHTML = pinned ? `<b>I’m up here</b><p>Press the compass ${mark} to start.</p>`
      : `<b>I’m up here, inside the puzzle piece</b><ol><li>Press the puzzle piece ${PUZZLE}</li><li>${firefox ? "Press the wheel beside Norte, then <strong>Pin to Toolbar</strong>" : "Press the pin beside Norte"}</li><li>Press the compass ${mark}</li></ol>`;
  }
  setTimeout(point, 1000);
}
chrome.runtime.onMessage.addListener((m) => {
  if (m.type !== "opened" || $("ready").hidden) return;
  opened = true;
  $("corner").hidden = true;
  document.body.classList.remove("ready");
  $("readyT").textContent = "That’s it.";
  $("readyP").textContent = "I show you the rest as you go. You can close this page.";
});
