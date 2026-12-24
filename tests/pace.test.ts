import { test } from "node:test";
import assert from "node:assert/strict";
import { Pace, type Quality } from "../src/scene/pace.ts";

/** Runs a machine for a while. `cost` is its frame time at each quality. */
function run(pace: Pace, seconds: number, cost: (q: Quality) => number, from = 0): number {
  let now = from;
  while (now < from + seconds) {
    const gap = cost(pace.quality);
    now += gap;
    pace.frame(gap, now);
  }
  return now;
}

test("a machine that keeps up keeps the full picture", () => {
  const pace = new Pace();
  run(pace, 120, () => 1 / 60);
  assert.equal(pace.quality, 2);
});

test("a short busy spell changes nothing", () => {
  const pace = new Pace();
  let now = run(pace, 20, () => 1 / 60);
  now = run(pace, 5, () => 0.05, now);
  run(pace, 20, () => 1 / 60, now);
  assert.equal(pace.quality, 2);
});

test("a slow graphics card gets only as simple a picture as it needs", () => {
  const some = new Pace();
  run(some, 120, (q) => [0.012, 0.02, 0.045][q]!);
  assert.equal(some.quality, 1);
  const lots = new Pace();
  run(lots, 120, (q) => [0.03, 0.05, 0.08][q]!);
  assert.equal(lots.quality, 0);
});

test("the slowest machines are helped as soon as the merely slow ones", () => {
  for (const fps of [30, 10, 5]) {
    const pace = new Pace();
    run(pace, 9, () => 1 / fps);
    assert.equal(pace.quality, 1, `${fps} a second`);
    run(pace, 9, () => 1 / fps, 9);
    assert.equal(pace.quality, 0, `${fps} a second`);
  }
});

test("a machine starts where it left off, and is not talked out of it", () => {
  const first = new Pace();
  const cost = (q: Quality) => [0.03, 0.05, 0.08][q]!;
  run(first, 60, cost);
  const next = new Pace(first.habit);
  assert.equal(next.quality, 0);
  run(next, 120, cost);
  assert.equal(next.quality, 0);
});

test("when a simpler picture does not help, the full one comes back", () => {
  const pace = new Pace();
  let now = 0;
  const seen = new Set<Quality>();
  while (now < 75) {
    now = run(pace, 1, () => 0.05, now);
    seen.add(pace.quality);
  }
  // Tried both, then left it alone.
  assert.deepEqual([...seen], [2, 1, 0]);
  assert.equal(pace.quality, 2);
});
