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
const { loadHabit, loadSettings, resumeNext, resuming, saveHabit, saveSettings } = await import("../src/save.ts");

test("Settings come back as they were left", () => {
  assert.deepEqual(loadSettings(), { music: 1, effects: 1, picture: "auto", text: "normal", motion: "auto" });
  saveSettings({ music: 0, effects: 0.4, picture: "fast", text: "largest", motion: "less" });
  assert.deepEqual(loadSettings(), { music: 0, effects: 0.4, picture: "fast", text: "largest", motion: "less" });
});

test("Broken settings fall back one at a time", () => {
  localStorage.setItem("pecking-order.settings", JSON.stringify({ music: 12, effects: 0.2, picture: "blurry", text: 40, motion: true }));
  assert.deepEqual(loadSettings(), { music: 1, effects: 0.2, picture: "auto", text: "normal", motion: "auto" });
  localStorage.setItem("pecking-order.settings", "not json");
  assert.deepEqual(loadSettings(), { music: 1, effects: 1, picture: "auto", text: "normal", motion: "auto" });
});

test("A slow machine is remembered for a week, a fast one not at all", (t) => {
  t.mock.timers.enable({ apis: ["Date"], now: 1e12 });
  assert.equal(loadHabit(), undefined);
  saveHabit({ quality: 1, before: 0.05 });
  assert.deepEqual(loadHabit(), { quality: 1, before: 0.05 });
  t.mock.timers.tick(8 * 24 * 60 * 60 * 1000);
  assert.equal(loadHabit(), undefined);
  saveHabit({ quality: 0, before: 0.05 });
  saveHabit({ quality: 2, before: 0.05 });
  assert.equal(loadHabit(), undefined);
  saveHabit({ quality: 0, before: 0.05 });
  saveHabit(null);
  assert.equal(loadHabit(), undefined);
  localStorage.setItem("pecking-order.pace", JSON.stringify({ quality: 0 }));
  assert.equal(loadHabit(), undefined);
  localStorage.setItem("pecking-order.pace", "null");
  assert.equal(loadHabit(), undefined);
});

test("The title screen is skipped only once after a reload", () => {
  assert.equal(resuming(), false);
  resumeNext();
  assert.equal(resuming(), true);
  assert.equal(resuming(), false);
});
