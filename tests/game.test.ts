import assert from "node:assert/strict";
import { test } from "node:test";
import * as B from "../src/sim/balance.ts";
import { Game } from "../src/sim/game.ts";

/** Runs until the visit reaches a stage, or the next day starts. */
function runTo(g: Game, stop: (g: Game) => boolean): void {
  for (let i = 0; i < 20_000; i++) {
    if (stop(g)) return;
    g.step(0.1);
  }
  assert.fail("never got there");
}

test("hens lay, and what they lay lands in the hopper", () => {
  const g = new Game();
  const before = g.state.eggs;
  g.step(10);
  const laid = g.events.reduce((n, e) => (e.type === "lay" ? n + e.amount : n), 0);
  assert.ok(laid > 0);
  assert.ok(Math.abs(g.state.eggs - before - laid) < 1e-9);
});

test("buying is refused without the eggs, and never goes negative", () => {
  const g = new Game();
  g.state.eggs = g.hirePrice - 1;
  assert.equal(g.hire(), false);
  g.state.eggs = g.hirePrice;
  assert.equal(g.hire(), true);
  assert.equal(g.state.eggs, 0);
});

test("a hen needs a desk", () => {
  const g = new Game();
  g.state.eggs = 1e9;
  while (g.hire());
  assert.equal(g.state.hens.length, B.DESKS_PER_POD);
  assert.equal(g.lease(), true);
  assert.equal(g.hire(), true);
  assert.equal(new Set(g.state.hens.map((h) => h.desk)).size, g.state.hens.length);
});

test("ready at 5:00: pays the target, keeps the change, streak grows", () => {
  const g = new Game();
  g.state.eggs = 1000;
  g.state.clock = 0.05;
  runTo(g, () => g.state.visit?.stage === "leave");
  assert.ok(g.state.eggs >= 1000 - B.FIRST_QUOTA && g.state.eggs < 1000);
  assert.equal(g.state.streak, 1);
  assert.equal(g.state.hens.length, B.START_HENS);
  runTo(g, () => g.state.day === 2);
  assert.ok(g.state.quota > B.FIRST_QUOTA);
});

test("short at 5:00: takes the eggs, then takes chickens", () => {
  const g = new Game();
  g.state.eggs = 0;
  g.state.streak = 4;
  g.state.clock = 0.05;
  runTo(g, () => g.state.visit?.stage === "choose");
  assert.equal(g.settles([]), false);
  const ids = g.suggestPayment();
  assert.ok(ids.length > 0);
  assert.equal(g.handOver(ids), true);
  assert.equal(g.state.hens.length, B.START_HENS - ids.length);
  assert.equal(g.state.departed.length, ids.length);
  runTo(g, () => g.state.day === 2);
  assert.equal(g.state.streak, 0);
});

test("he always leaves one hen, however short you are", () => {
  const g = new Game();
  g.state.quota = 1e9;
  g.state.clock = 0.05;
  runTo(g, () => g.state.day === 2);
  assert.equal(g.state.hens.length, 1);
  assert.ok(g.state.quota < 1e9);
});

test("the last hen is safe, and nobody is asked to choose", () => {
  const g = new Game();
  g.state.hens.length = 1;
  g.state.eggs = 0;
  g.state.clock = 0.05;
  runTo(g, () => {
    assert.notEqual(g.state.visit?.stage, "choose");
    return g.state.day === 2;
  });
  assert.equal(g.state.hens.length, 1);
  assert.equal(g.state.totals.missed, 1);
});

test("he picks for you if you stall", () => {
  const g = new Game();
  g.state.eggs = 0;
  g.state.clock = 0.05;
  runTo(g, () => g.state.visit?.stage === "choose");
  g.step(B.VISIT.choose + 0.5);
  assert.notEqual(g.state.visit?.stage, "choose");
  assert.ok(g.state.totals.lost > 0);
});

test("running out of time uses the hens the player picked", () => {
  const g = new Game();
  g.state.quota = 21;
  g.state.eggs = 0;
  g.state.clock = 0.05;
  runTo(g, () => g.state.visit?.stage === "choose");
  const mine = g.state.hens[0]!;
  assert.ok(!g.suggestPayment().includes(mine.id));
  g.pick([mine.id]);
  g.step(B.VISIT.choose + 0.5);
  assert.equal(g.hen(mine.id), undefined);
  assert.equal(g.state.hens.length, B.START_HENS - 1);
});

test("same-day hires and promotions earn no credit with the farmer", () => {
  const g = new Game();
  g.state.eggs = 1e6;
  g.hire();
  const fresh = g.state.hens.at(-1)!;
  assert.equal(g.covers(fresh), 0);
  const first = g.state.hens[0]!;
  const before = g.covers(first);
  g.promote(1);
  assert.equal(first.rank, 1);
  assert.equal(g.covers(first), before);
});

test("the suggested payment settles and has no passengers", () => {
  const g = new Game();
  g.state.pods = 3;
  g.state.eggs = 1e9;
  while (g.hire());
  for (const [i, h] of g.state.hens.entries()) h.rank = h.dawnRank = i % 5;
  for (const short of [1, 50, 700, 4_000, 20_000]) {
    g.state.eggs = 0;
    g.state.quota = short;
    g.state.visit = { stage: "choose", left: 30, quota: short, paid: 0, shortfall: short, picked: [], taken: [], nextQuota: 0 };
    const count = { juniors: 0, seniors: 0 };
    for (const style of ["juniors", "seniors"] as const) {
      const ids = g.suggestPayment(style);
      count[style] = ids.length;
      assert.equal(new Set(ids).size, ids.length);
      assert.equal(g.settles(ids), true, `${style}, short by ${short}`);
      for (const id of ids) assert.equal(g.settles(ids.filter((x) => x !== id)), false, `${style}, short by ${short}, extra hen ${id}`);
    }
    assert.ok(count.seniors <= count.juniors);
  }
});

test("missing on purpose does not pin the target low", () => {
  const g = new Game();
  g.state.quota = 100;
  g.state.eggs = 1e9;
  while (g.hire());
  for (const h of g.state.hens) h.rank = 3;
  g.state.eggs = 0;
  assert.ok(g.nextQuota(false) > 100);
});

/** Every desk, rank, rooster and asset there is. */
function completeOffice(): Game {
  const g = new Game();
  while (!g.complete) {
    g.state.eggs = Number.MAX_VALUE;
    const bought = [g.hire(), g.lease(), g.hireRooster(), ...B.ASSETS.map((a) => g.buy(a.id)), ...B.RANKS.map((_, r) => r > 0 && g.promote(r))];
    assert.ok(bought.some(Boolean), "stuck with something left to buy");
  }
  return g;
}

test("an office with nothing left to buy can always lay what he wants", () => {
  const g = completeOffice();
  g.state.eggs = 0;
  for (let day = 1; day < 60; day++) {
    runTo(g, () => g.state.day === day + 1);
    assert.ok(g.state.quota <= g.rate * B.DAY_SECONDS * B.QUOTA_CEILING_COMPLETE, `day ${g.state.day}`);
  }
  assert.equal(g.state.totals.missed, 0);
});

test("an office saved with an impossible target is let off", () => {
  const full = completeOffice();
  full.state.quota = full.rate * B.DAY_SECONDS * 4;
  assert.ok(new Game(full.state).state.quota <= full.rate * B.DAY_SECONDS);
  // An ordinary one is left as it was.
  const g = new Game();
  assert.equal(new Game(structuredClone(g.state)).state.quota, B.FIRST_QUOTA);
});

test("nothing can be bought while the farmer is here", () => {
  const g = new Game();
  g.state.eggs = 1e6;
  g.state.clock = 0.05;
  runTo(g, () => g.state.visit !== null);
  assert.equal(g.hire(), false);
  assert.equal(g.poke(0), false);
});

test("time away stops the clock and pays only after the next visit", () => {
  const g = new Game();
  const { eggs, clock, day } = g.state;
  const amount = g.away(3600);
  assert.ok(amount > 0);
  assert.deepEqual([g.state.eggs, g.state.clock, g.state.day], [eggs, clock, day]);
  g.state.eggs = 500;
  g.state.clock = 0.05;
  runTo(g, () => g.state.day === 2);
  assert.equal(g.state.overtime, 0);
  assert.ok(g.state.eggs >= 500 - B.FIRST_QUOTA + amount - 1);
  assert.equal(g.away(1e9), g.away(B.AWAY_CAP_SECONDS), "capped");
});

test("tapping wakes a sleeper and has a cooldown", () => {
  const g = new Game();
  g.state.hens[0]!.nap = 10;
  assert.equal(g.poke(0), true);
  assert.equal(g.state.hens[0]!.nap, 0);
  assert.equal(g.poke(0), false);
  g.step(B.POKE_COOLDOWN + 0.1);
  g.state.hens[0]!.nap = 0;
  assert.equal(g.poke(0), true);
});

test("every asset changes a number", () => {
  const measure = (g: Game) => {
    const h = g.state.hens[0]!;
    h.pokeWait = 0;
    g.events.length = 0;
    g.poke(h.id);
    const poke = g.events.find((e) => e.type === "lay")!;
    return JSON.stringify([g.rate, g.covers(h), g.nextQuota(true), poke.type === "lay" && poke.amount]);
  };
  // The other three act over time: day start, phone calls, golden eggs.
  for (const id of ["coffee", "cooler", "poster", "cabinet", "table", "mainframe", "wall"] as const) {
    const g = new Game();
    g.state.streak = 5;
    g.state.hens[0]!.rank = g.state.hens[0]!.dawnRank = 3;
    const before = measure(g);
    g.state.assets[id] = true;
    assert.notEqual(measure(g), before, id);
  }
});

test("the phone stalls the farmer, the copier seeds the day, the nest pays out", () => {
  const g = new Game();
  g.state.assets = { phone: true, copier: true, nest: true };
  g.state.clock = 50;
  g.state.phoneDue = 49;
  runTo(g, () => g.state.phone > 0);
  const clock = g.state.clock;
  assert.equal(g.answerPhone(), true);
  assert.equal(g.state.clock, clock + B.PHONE_STALLS_FOR);
  g.state.golden = 5;
  const eggs = g.state.eggs;
  assert.equal(g.catchGolden(), true);
  assert.ok(g.state.eggs > eggs);
  g.state.eggs = g.state.quota;
  g.state.clock = 0.01;
  runTo(g, () => g.state.day === 2);
  assert.ok(g.state.eggs >= g.state.quota * B.COPIER_SHARE);
});

test("each day is written down as it stood at 5:00, and old ones make room", () => {
  const g = new Game();
  g.state.eggs = 1000;
  g.state.clock = 0.1;
  runTo(g, () => g.state.day === 2);
  const [first] = g.state.days;
  assert.equal(first!.quota, B.FIRST_QUOTA);
  assert.ok(first!.held >= 1000);
  assert.equal(first!.taken, 0);

  g.state.eggs = 0;
  g.state.clock = 0.1;
  runTo(g, () => g.state.day === 3);
  const short = g.state.days[1]!;
  assert.ok(short.held < short.quota);
  assert.ok(short.taken > 0);

  for (let day = 3; day < 20; day++) {
    g.state.eggs = 1e9;
    g.state.clock = 0.1;
    runTo(g, () => g.state.day === day + 1);
  }
  assert.equal(g.state.days.length, B.DAYS_KEPT);
  assert.equal(g.state.days.at(-1)!.day, 19);
});

test("an office saved before the days were written down still opens", () => {
  const { days: _, ...old } = Game.fresh(1);
  const g = new Game(old as ReturnType<typeof Game.fresh>);
  assert.deepEqual(g.state.days, []);
});
