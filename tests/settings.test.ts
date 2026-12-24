import assert from "node:assert/strict";
import { test } from "node:test";

/** Just enough of a browser store. */
function store(): Storage {
  const kept = new Map<string, string>();
  return {
    getItem: (key: string) => kept.get(key) ?? null,
    setItem: (key: string, value: string) => void kept.set(key, value),
    removeItem: (key: string) => void kept.delete(key),
  } as Storage;
}
Object.defineProperty(globalThis, "localStorage", { value: store(), configurable: true });
Object.defineProperty(globalThis, "sessionStorage", { value: store(), configurable: true });
const { loadSettings, saveSettings, resumeNext, resuming } = await import("../src/save.ts");

test("Settings come back as they were left", () => {
  assert.deepEqual(loadSettings(), { music: 1, effects: 1, picture: "auto" });
  saveSettings({ music: 0, effects: 0.4, picture: "fast" });
  assert.deepEqual(loadSettings(), { music: 0, effects: 0.4, picture: "fast" });
});

test("Broken settings fall back one at a time", () => {
  localStorage.setItem("pecking-order.settings", JSON.stringify({ music: 12, effects: 0.2, picture: "blurry" }));
  assert.deepEqual(loadSettings(), { music: 1, effects: 0.2, picture: "auto" });
  localStorage.setItem("pecking-order.settings", "not json");
  assert.deepEqual(loadSettings(), { music: 1, effects: 1, picture: "auto" });
});

test("The title screen is skipped only once after a reload", () => {
  assert.equal(resuming(), false);
  resumeNext();
  assert.equal(resuming(), true);
  assert.equal(resuming(), false);
});
