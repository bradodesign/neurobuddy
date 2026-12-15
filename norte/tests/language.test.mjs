// Language check: what Norte says must stay literal and non-clinical (see ETHICS.md).
// Scans every phrase in shared/core.json, every voice line and the extension's HTML.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";

const BANNED = [
  // clinical / pathologising
  "disorder", "symptom", "diagnos", "treatment", "therapy", "patient", "suffer",
  // hype and pressure
  "superpower", "crush it", "day is won", "hustle", "lazy", "no excuses", "you failed",
];

const strings = (v) => (typeof v === "string" ? [v] : Array.isArray(v) ? v.flatMap(strings)
  : v && typeof v === "object" ? Object.values(v).flatMap(strings) : []);

const sources = {
  "shared/core.json phrases": strings(JSON.parse(readFileSync("shared/core.json", "utf8")).phrases),
  "shared/voice-lines.json": strings(JSON.parse(readFileSync("shared/voice-lines.json", "utf8")).kinds),
  ...Object.fromEntries(readdirSync("extension").filter((f) => f.endsWith(".html"))
    .map((f) => [`extension/${f}`, [readFileSync(`extension/${f}`, "utf8").replace(/<[^>]+>/g, " ")]])),
};

for (const [name, list] of Object.entries(sources)) {
  test(`literal, non-clinical language: ${name}`, () => {
    for (const s of list) {
      const hit = BANNED.find((w) => s.toLowerCase().includes(w));
      assert.equal(hit, undefined, `"${s.trim().slice(0, 80)}" uses "${hit}"`);
    }
  });
}
