import assert from "node:assert/strict";
import { test } from "node:test";
import { ASIDE, FULL, Frames, STILL } from "../src/scene/frames.ts";

/** Frames drawn a second on a screen like this, and every gap between them in refreshes. */
function watch(hz: number, rate: number): { fps: number; gaps: Set<number>; time: number } {
  const frames = new Frames();
  const gaps = new Set<number>();
  let drawn = 0;
  let time = 0;
  for (let i = 0; i <= hz * 10; i++) {
    // Screens are not perfectly regular.
    const gap = frames.next((i * 1000) / hz + (i % 3) * 0.05, rate);
    if (gap === null) continue;
    if (drawn++) gaps.add(Math.round(gap * hz));
    time += gap;
  }
  return { fps: (drawn - 1) / 10, gaps, time };
}

test("fast screens are held to about 60, and always evenly", () => {
  for (const [hz, fps] of [[60, 60], [75, 75], [90, 45], [120, 60], [144, 72], [165, 55], [240, 60]] as const) {
    const seen = watch(hz, FULL);
    assert.ok(Math.abs(seen.fps - fps) < 0.2, `${hz} Hz gave ${seen.fps}`);
    assert.equal(seen.gaps.size, 1, `${hz} Hz was uneven`);
  }
});

test("no time is lost by leaving frames out", () => {
  for (const rate of [FULL, ASIDE, STILL]) assert.ok(Math.abs(watch(144, rate).time - 10) < 0.25);
});

test("a window nobody is using is drawn half as often, and a paused one hardly at all", () => {
  assert.ok(Math.abs(watch(60, ASIDE).fps - 30) < 0.2);
  assert.ok(watch(60, STILL).fps < 7);
});

test("a clock that runs backwards does not turn time back", () => {
  const frames = new Frames();
  frames.next(1000, FULL);
  assert.equal(frames.next(900, Infinity), 0);
});
