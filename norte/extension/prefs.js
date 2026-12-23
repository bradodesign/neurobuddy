// Mudar uma preferência sem apagar as outras. Uma de cada vez, por ordem.
let queue = Promise.resolve();
export const getPrefs = async () => (await chrome.storage.local.get("prefs")).prefs ?? {};
export function changePrefs(edit) {
  queue = queue.catch(() => {}).then(async () => {
    const prefs = await getPrefs();
    edit(prefs);
    await chrome.storage.local.set({ prefs });
    return prefs;
  });
  return queue;
}
/** "https://www.YouTube.com/watch" e "youtube.com" são o mesmo sítio. Devolve "" se não for um sítio. */
export function siteOf(text) {
  const t = String(text ?? "").trim().toLowerCase();
  if (!t) return "";
  try {
    const h = new URL(/^[a-z]+:\/\//.test(t) ? t : `https://${t}`).hostname.replace(/^www\./, "");
    return /^[^\s.]+(\.[^\s.]+)+$/.test(h) ? h : "";
  } catch { return ""; }
}
