import assert from "node:assert/strict";
import { test } from "node:test";
import { AWAY_CAP_SECONDS, DAY_SECONDS, HOLD_MARGIN, MANAGER_CAP_SECONDS, MAX_PODS } from "../src/sim/balance.ts";
import { Game } from "../src/sim/game.ts";
import { holdOn } from "../src/sim/offers.ts";
import { awayHeading, heading } from "../src/ui/heading.ts";

/** Holds a button down until it stops by itself, and says what stopped it. */
function hold(g: Game, key: string): { bought: number; why: "tight" | null } {
  for (let bought = 0; ; bought++) {
    const next = holdOn(g, key);
    if (next === null || next === "tight") return { bought, why: next };
    assert.ok(next.buy());
    assert.ok(bought < 500, "it never stops");
  }
}

test("Holding a button stops while there is still a little to spare", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.pods = MAX_PODS;
  s.eggs = 5_000;
  s.quota = 4_500;
  s.clock = 10;
  const { bought, why } = hold(g, "hire");
  assert.ok(bought > 3, "it buys more than one");
  assert.equal(why, "tight");
  assert.ok(g.projected >= s.quota * HOLD_MARGIN);
  assert.ok(s.eggs >= g.hirePrice, "there were eggs for another");
});

test("Holding a button stops when the eggs or the desks run out", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.quota = 0;
  s.eggs = 100;
  assert.equal(hold(g, "hire").why, null);
  assert.ok(s.eggs < g.hirePrice);
  s.eggs = 1e6;
  assert.equal(hold(g, "hire").why, null);
  assert.equal(s.hens.length, g.desks);
});

test("What pays for itself in time can be held even when things look bad", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.eggs = 40;
  s.quota = 1_000_000;
  assert.ok(typeof holdOn(g, "hire") === "object" && holdOn(g, "hire") !== null, "an intern earns her price back by 5:00");
  s.clock = 2;
  assert.equal(holdOn(g, "hire"), "tight");
});

test("Holding a button never opens a question, passes anybody over or buys during a visit", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.pods = MAX_PODS;
  s.eggs = 1e12;
  s.quota = 0;
  s.company.policies = ["interviews"];
  assert.ok(g.passPrice !== null);
  assert.equal(holdOn(g, "pass"), null);
  assert.equal(holdOn(g, "manager"), null);
  assert.equal(holdOn(g, "move"), null);
  assert.equal(holdOn(g, "nothing like it"), null);
  assert.ok(typeof holdOn(g, "hire") === "object");
  s.clock = 0.1;
  g.step(0.2);
  assert.ok(s.visit);
  assert.equal(holdOn(g, "hire"), null);
});

test("The tab says how the day is going", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.clock = DAY_SECONDS / 2;
  s.quota = 100;
  s.eggs = 100;
  assert.equal(heading(g), "1:00, ready");
  s.eggs = 99;
  assert.equal(heading(g), "1:00, on pace");
  s.quota = 100_000;
  assert.match(heading(g), /^1:00, 100,000 short$|^1:00, 100K short$/);
  s.clock = 0.1;
  g.step(0.2);
  assert.equal(heading(g), "The farmer is here");
  while (s.visit?.stage !== "choose") g.step(0.5);
  assert.match(heading(g), /short\. Who goes\?$/);
  s.visit = null;
  s.clock = DAY_SECONDS;
  s.truck = true;
  assert.equal(heading(g), "9:00, nothing due");
});

test("The tab says what has become of the office while nobody is looking", () => {
  const g = new Game(undefined, 1);
  assert.equal(awayHeading(g, 1), "");
  const said = awayHeading(g, 3600);
  assert.match(said, /^[\d,]+ overtime eggs$/);
  g.away(3600);
  assert.equal(parseInt(said.replaceAll(",", ""), 10), Math.floor(g.state.overtime), "and it is what they get");
  assert.equal(awayHeading(g, AWAY_CAP_SECONDS + 1), "Overtime is full");
  const boss = { ...g.state.hens[2]!, name: "Peggy", desk: -1 };
  g.state.hens.splice(2, 1);
  g.state.manager = boss;
  assert.match(awayHeading(g, AWAY_CAP_SECONDS), /overtime eggs$/);
  assert.equal(awayHeading(g, AWAY_CAP_SECONDS + 1), "Peggy is running things");
  assert.equal(awayHeading(g, MANAGER_CAP_SECONDS + 1), "Peggy has gone home");
});
