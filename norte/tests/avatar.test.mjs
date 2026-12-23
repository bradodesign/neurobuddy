import test from "node:test";
import assert from "node:assert/strict";
import { AVATAR_API, missing } from "../extension/avatar.js";
import { newCode } from "../extension/code.js";

const all = { photo: {}, email: "ana@example.com", self: true, consent: true };

test("a photo only leaves with a photo, an email and both ticks", () => {
  assert.equal(missing(all), null);
  for (const gap of [{ photo: null }, { email: "" }, { email: "ana" }, { self: false }, { consent: false }]) assert.ok(missing({ ...all, ...gap }));
});

test("the photo can only go to uxmessy.com, encrypted", () => {
  assert.equal(new URL(AVATAR_API).origin, "https://uxmessy.com");
});

test("each request gets its own random code, easy to read out", () => {
  const all = new Set(Array.from({ length: 2000 }, newCode));
  assert.equal(all.size, 2000);
  for (const c of all) assert.match(c, /^[A-HJKMNP-TV-Z2-9]{4}(-[A-HJKMNP-TV-Z2-9]{4}){2}$/);
});
