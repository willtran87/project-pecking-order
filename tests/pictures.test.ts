import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { test } from "node:test";
import { ASSETS, RANKS } from "../src/sim/balance.ts";

const at = (path: string) => new URL(`../${path}`, import.meta.url);

test("everything in the shop has its picture", () => {
  const names = [...RANKS.map((_, r) => `rank-${r}`), ...ASSETS.map((a) => a.id), "rooster", "lease", "farmer", "golden", "pass", "manager", "move", "truck"];
  for (const name of names) assert.ok(existsSync(at(`src/ui/pictures/${name}.webp`)), `no picture of ${name}. Run: npm run pictures`);
});

test("the pictures are of the models we have now", () => {
  const models = createHash("sha256").update(readFileSync(at("public/models/kit.glb"))).digest("hex");
  assert.equal(readFileSync(at("src/ui/pictures/models.sha256"), "utf8").trim(), models, "the models have changed. Run: npm run pictures");
});
