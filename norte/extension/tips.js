// Dicas pequenas, encostadas ao sítio onde se mexe. Uma de cada vez, só enquanto a pessoa faz a coisa a sério.
// tips = { on, seen: [] }: liga-se na primeira instalação, ou em Settings → Show me the tips again.
export const TIPS = [
  { id: "goals", view: "morning", title: "Start here", text: "Write one thing you want to do today. One is enough.", example: "Write the brief" },
  { id: "task", view: "idle", title: "Say what you are doing now", text: "Press one of today’s goals, or write something else.", example: "Write the brief" },
  { id: "minutes", view: "idle", title: "Choose how long", text: "Then press Start. If you are not sure, take the shortest one." },
  { id: "dots", view: "running", title: "These dots are your time", text: "They go out one by one. When they are all out, I ask if it’s done." },
  { id: "hide", view: "running", title: "You can close this window", text: "Press anywhere outside it. The minutes stay on my icon, at the top. Press the icon to see me again." },
];
export const nextTip = (tips, view) => (tips?.on ? TIPS.find((t) => t.view === view && !tips.seen?.includes(t.id)) ?? null : null);
export function seeTip(tips, id) {
  if (!tips?.on || tips.seen?.includes(id)) return tips;
  const seen = [...(tips.seen ?? []), id];
  return { on: seen.length < TIPS.length, seen };
}
