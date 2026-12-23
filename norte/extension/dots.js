export const GLYPHS = {
  "0": "01110 10001 10011 10101 11001 10001 01110",
  "1": "00100 01100 00100 00100 00100 00100 01110",
  "2": "01110 10001 00001 00110 01000 10000 11111",
  "3": "11110 00001 00001 01110 00001 00001 11110",
  "4": "00010 00110 01010 10010 11111 00010 00010",
  "5": "11111 10000 11110 00001 00001 10001 01110",
  "6": "00110 01000 10000 11110 10001 10001 01110",
  "7": "11111 00001 00010 00100 01000 01000 01000",
  "8": "01110 10001 10001 01110 10001 10001 01110",
  "9": "01110 10001 10001 01111 00001 00010 01100",
  "%": "11000 11001 00010 00100 01000 10011 00011",
};
/** Um número escrito em pontos, cinco por sete, como nos Cases do uxmessy.com. O texto fica para leitores de ecrã. */
export function dotNumber(text) {
  const NS = "http://www.w3.org/2000/svg", svg = document.createElementNS(NS, "svg");
  svg.setAttribute("viewBox", `0 0 ${text.length * 24 - 4} 28`);
  svg.setAttribute("role", "img"); svg.setAttribute("aria-label", text); svg.setAttribute("class", "num");
  svg.style.aspectRatio = `${text.length * 24 - 4} / 28`;
  [...text].forEach((ch, k) => GLYPHS[ch].split(" ").forEach((row, y) => [...row].forEach((on, x) => {
    if (on === "0") return;
    const c = document.createElementNS(NS, "circle");
    c.setAttribute("cx", k * 24 + x * 4 + 2); c.setAttribute("cy", y * 4 + 2); c.setAttribute("r", 1.65);
    svg.append(c);
  })));
  return svg;
}
