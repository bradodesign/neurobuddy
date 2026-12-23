// Escolha de clips de voz sem repetir: "saco baralhado" por tipo.
// Toca todas as variações por ordem aleatória antes de repetir alguma,
// e nunca a mesma duas vezes seguidas na passagem de um saco para o outro.
// Lógica pura, testável em Node. Espelha mac-app/.../Output/VoiceBank.swift.

/** As vozes do sistema soam mal. Até haver vozes gravadas boas, o Norte não fala nem mostra estas opções. */
export const VOICE_READY = false;

function shuffle(list, rnd) {
  const a = [...list];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(rnd() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

/** bags: { [kind]: { bag: number[], last: number|null } } (mutado). Devolve o índice ou null. */
export function nextIndex(bags, kind, count, rnd = Math.random) {
  if (!count) return null;
  const st = (bags[kind] ??= { bag: [], last: null });
  st.bag = st.bag.filter((i) => i < count);
  if (!st.bag.length) {
    st.bag = shuffle([...Array(count).keys()], rnd);
    if (count > 1 && st.bag[0] === st.last) st.bag.push(st.bag.shift());
  }
  const i = st.bag.shift();
  st.last = i;
  return i;
}

/** manifest: { kinds: { [kind]: [{ file }] } } → caminho do próximo clip ou null. */
export function nextClip(bags, manifest, kind, rnd) {
  const clips = manifest?.kinds?.[kind] ?? [];
  const i = nextIndex(bags, kind, clips.length, rnd);
  return i == null ? null : clips[i].file;
}
