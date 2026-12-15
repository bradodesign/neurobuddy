// Frases: vêm do core.json (partilhado com a app Mac). Curtas e variadas.
import core from "./core.js";

const pick = (list, rnd = Math.random) => list[Math.floor(rnd() * list.length)];

export function fill(tpl, { name = "", task = "", minutes = 0 } = {}) {
  let s = tpl;
  if (!name) s = s.replaceAll(", {n}", "").replaceAll("{n}, ", "").replaceAll("{n}", "");
  s = s.replaceAll("{n}", name).replaceAll("{t}", task).replaceAll("{m}", String(minutes));
  return s.charAt(0).toUpperCase() + s.slice(1);
}

export function say(kind, vars = {}, rnd) {
  const list = core.phrases[kind];
  if (!list?.length) throw new Error(`Frase desconhecida: ${kind}`);
  return fill(pick(list, rnd), vars);
}
