// The cold open tells its story with the real rules. If a balance change breaks
// the story, this fails before a new player sees the farmer take the wrong hens.

import assert from "node:assert/strict";
import { test } from "node:test";
import { Game } from "../src/sim/game.ts";
import { MABEL, NEWCOMERS, SHORT_BY, farmerChooses, strikeFive, yesterday } from "../src/sim/yesterday.ts";

test("yesterday comes up short at 5:00 by exactly what the sign says", () => {
  const g = yesterday();
  strikeFive(g);
  assert.equal(Math.round(g.state.visit!.shortfall), SHORT_BY);
});

test("Mabel, hired that morning, covers nothing, and the farmer takes everyone else", () => {
  const g = yesterday();
  strikeFive(g);
  const mabel = g.hen(MABEL)!;
  assert.equal(g.covers(mabel), 0);
  const others = g.state.hens.filter((h) => h.id !== MABEL).map((h) => h.id);
  farmerChooses(g);
  assert.equal(g.state.visit!.stage, "load");
  assert.deepEqual([...g.state.visit!.taken.map((h) => h.id)].sort(), others.sort());
});

test("Day 1 opens with Mabel and the newcomers", () => {
  const g = new Game();
  assert.equal(g.hen(MABEL)!.name, "Mabel");
  assert.deepEqual(g.state.hens.map((h) => h.id), [MABEL, ...NEWCOMERS]);
});
