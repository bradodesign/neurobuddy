// Claro, escuro ou como o computador, e o tamanho da janela pequena. Corre antes de a página se desenhar,
// com uma cópia da escolha em localStorage, para nunca piscar na cor errada.
(() => {
  const root = document.documentElement, computer = matchMedia("(prefers-color-scheme: dark)");
  const read = (k) => { try { return localStorage.getItem(k); } catch { return null; } };
  const write = (k, v) => { try { localStorage.setItem(k, v); } catch { /* sem cópia: segue o computador */ } };
  const paint = () => {
    const look = read("norte.look");
    root.dataset.theme = look === "light" || look === "dark" ? look : computer.matches ? "dark" : "light";
    root.dataset.size = read("norte.size") || "2";
    dispatchEvent(new Event("norte:look"));
  };
  const keep = (prefs) => { write("norte.look", prefs?.look ?? ""); write("norte.size", String(prefs?.textSize ?? 2)); paint(); };
  paint();
  computer.addEventListener("change", paint);
  globalThis.chrome?.storage?.local.get("prefs").then(({ prefs }) => keep(prefs));
  globalThis.chrome?.storage?.onChanged?.addListener((c, area) => { if (area === "local" && c.prefs) keep(c.prefs.newValue); });
})();
