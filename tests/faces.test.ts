import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { Face, MOODS, type MoodName } from "../src/scene/faces.ts";

const at = (path: string) => new URL(`../${path}`, import.meta.url);
const names = Object.keys(MOODS) as MoodName[];

/** What Blender called everything, and where it put it. */
function kit(): Map<string, number[]> {
  const glb = readFileSync(at("public/models/kit.glb"));
  const { nodes } = JSON.parse(glb.subarray(20, 20 + glb.readUInt32LE(12)).toString("utf8")) as { nodes: { name: string; translation?: number[] }[] };
  return new Map(nodes.map((n) => [n.name, n.translation ?? [0, 0, 0]]));
}

test("a face can do every mood", () => {
  for (const name of names) {
    const { lid, low, beak, wide } = MOODS[name];
    for (const part of [lid, low, beak]) assert.ok(part >= 0 && part <= 1, `${name} goes too far`);
    assert.ok(wide > 0.8 && wide < 1.25, `${name} has eyes the wrong size`);
  }
});

test("a face gets to its mood in under a second, and holds it", () => {
  for (const name of names) {
    const face = new Face();
    for (let i = 0; i < 60; i++) face.update(1 / 60, name, 0);
    for (const part of ["lid", "low", "slant", "beak", "neck"] as const) {
      assert.ok(Math.abs(face.now[part] - MOODS[name][part]) < 0.02, `${name}: ${part} is ${face.now[part]}`);
    }
  }
});

test("a slow machine does not send a face past its mood", () => {
  const face = new Face();
  for (const dt of [0.5, 2, 0.1, 5]) {
    face.update(dt, "worried", 0);
    assert.ok(face.now.lid < MOODS.worried.lid + 1e-6 && face.now.slant > MOODS.worried.slant - 1e-6);
  }
});

test("her eyes go where her head is about to", () => {
  const [left, right] = [new Face(), new Face()];
  for (let i = 0; i < 20; i++) {
    left.update(1 / 60, "calm", 0.8);
    right.update(1 / 60, "calm", -0.8);
  }
  assert.ok(left.now.aside > 0.15 && right.now.aside < -0.15);
});

test("the models have the parts a face is made of", () => {
  const parts = kit();
  for (const name of ["hen_head", "hen_face", "hen_jaw", "hen_eye", "hen_lid", "rooster_cape", "farmer_eye", "farmer_lid", "farmer_brow_l", "farmer_brow_r", "farmer_tache"]) {
    assert.ok(parts.has(name), `kit.glb has no ${name}. Run: npm run models`);
  }
  // One eye is modelled, for the left. The right is set out from it.
  for (const name of ["hen_eye", "farmer_eye"]) assert.ok(parts.get(name)![0]! > 0.05, `${name} is not on the left`);
  assert.deepEqual(parts.get("hen_lid"), parts.get("hen_eye"));
  assert.match(readFileSync(at("blender/hens.py"), "utf8"), /^EYE_OUT = 20\b/m, "faces.ts sets the eyes out at 20 degrees too");
});
