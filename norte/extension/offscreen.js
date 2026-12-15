// Documento invisível só para tocar áudio (o service worker do MV3 não consegue).
let current = null;
chrome.runtime.onMessage.addListener((msg) => {
  if (msg?.target !== "offscreen" || msg.type !== "play") return;
  if (current) current.pause();
  current = new Audio(msg.url);
  current.volume = Math.max(0, Math.min(1, msg.volume ?? 0.6));
  current.play().catch(() => {});
});
