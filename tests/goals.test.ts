import assert from "node:assert/strict";
import { test } from "node:test";
import { ASSETS, DAY_SECONDS, DESKS_PER_POD, MAX_PODS, TRUCK_PRICE } from "../src/sim/balance.ts";
import { Game } from "../src/sim/game.ts";
import { goals } from "../src/sim/goals.ts";
import { daysUntil, offers, outlook } from "../src/sim/offers.ts";
import { TRAITS } from "../src/sim/traits.ts";

const met = (g: Game): string[] => goals(g).filter((goal) => goal.at >= goal.of).map((goal) => goal.id);

test("A new office has every goal still to reach", () => {
  assert.deepEqual(met(new Game(undefined, 1)), []);
});

test("Every goal can be reached, and never reads as more than all of it", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.pods = MAX_PODS;
  s.eggs = 1e12;
  while (s.hens.length < MAX_PODS * DESKS_PER_POD) {
    assert.ok(g.hire());
    s.eggs = 1e12;
  }
  assert.deepEqual(met(g), ["desks"]);
  while (g.roosterPrice !== null) {
    assert.ok(g.hireRooster());
    s.eggs = 1e12;
  }
  for (const a of ASSETS) {
    g.buy(a.id);
    s.eggs = 1e12;
  }
  s.hens.forEach((h, i) => {
    h.trait = TRAITS[i % TRAITS.length]!.id;
    h.rank = g.topRank;
  });
  s.totals.bestStreak = 40;
  assert.deepEqual(met(g), ["streak", "desks", "roosters", "catalogue", "kinds", "top"]);
  for (const goal of goals(g)) assert.equal(goal.at, goal.of);
});

test("A hen is first only while nobody else has got that far", () => {
  const g = new Game(undefined, 1);
  g.state.eggs = 1e9;
  g.hire();
  g.hire();
  const [a, b] = g.state.hens as [typeof g.state.hens[0], typeof g.state.hens[0]];
  assert.equal(g.isFirst(a!), false, "everybody starts as an intern");
  g.promote(1, a!.id);
  assert.equal(g.isFirst(a!), true);
  g.promote(1, b!.id);
  assert.equal(g.isFirst(a!), false);
  assert.equal(g.isFirst(b!), false);
});

test("Short already: the warning is about what this adds, not about all of it", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.eggs = 500;
  s.clock = 5;
  s.quota = 400;
  const hire = () => outlook(g, offers(g).find((o) => o.key === "lease")!);
  const first = hire();
  assert.equal(first.kind, "short");
  assert.equal(first.kind === "short" && first.more, null);
  s.quota = 100_000;
  const second = hire();
  assert.ok(second.kind === "short" && second.more !== null);
  assert.ok(second.more < second.by / 10);
  assert.ok(Math.abs(second.more - g.podPrice!) < 1);
});

test("The truck says how far off it is, unless it never comes", () => {
  const g = new Game(undefined, 1);
  g.state.quota = Math.ceil(g.rate * DAY_SECONDS) + 1;
  assert.equal(daysUntil(g, TRUCK_PRICE), null, "he takes everything there is");
  g.state.quota = 0;
  g.state.eggs = 0;
  assert.equal(daysUntil(g, g.rate * DAY_SECONDS * 2.5), 3);
});
