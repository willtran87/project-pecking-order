// The manager: she runs days, works while you are away, and never loses a hen.

import assert from "node:assert/strict";
import { test } from "node:test";
import { CAREFUL, Playing } from "../scripts/players.ts";
import { AWAY_CAP_SECONDS, AWAY_RATE, DAY_SECONDS, MANAGER_PODS } from "../src/sim/balance.ts";
import { Game, MANAGER_DESK } from "../src/sim/game.ts";
import { readState } from "../src/sim/saved.ts";

const HOUR = 3600;

/** An office on the morning of `day`, played carefully. */
function officeOn(day: number, seed: number): Game {
  const play = new Playing(new Game(undefined, seed), CAREFUL);
  while (play.g.state.day < day || play.g.state.visit) {
    play.step();
    play.g.events.length = 0;
  }
  return play.g;
}

function withManager(day: number, seed: number): Game {
  const g = officeOn(day, seed);
  assert.ok(g.state.pods >= MANAGER_PODS, `only ${g.state.pods} departments`);
  assert.ok(g.appoint(g.state.hens.at(-1)!.id));
  return g;
}

const copy = (g: Game) => new Game(structuredClone(g.state));

test("Eight hours away never costs a hen, in 20 seeds", () => {
  let waited = 0;
  for (let seed = 1; seed <= 20; seed++) {
    const g = withManager(15 + (seed % 3) * 12, seed);
    const before = g.state.hens.map((h) => h.id);
    const { report } = g.absent(8 * HOUR);
    assert.ok(report);
    if (report.waiting) waited++;
    else assert.ok(report.days > 200, `${report.days} days`);
    assert.equal(g.state.totals.lost, 0);
    for (const id of before) assert.ok(g.hen(id), `seed ${seed}: hen ${id} is gone`);
    assert.equal(report.hired.length, g.state.hens.length - before.length);
  }
  assert.ok(waited <= 2, `short in ${waited} of 20`);
});

test("If she is short, the clock stops and he waits until you are back", () => {
  const g = withManager(20, 4);
  // Nothing she could do about this one.
  g.state.eggs = 0;
  g.state.clock = 2;
  const { report } = g.absent(5 * HOUR);
  assert.equal(report?.waiting, true);
  assert.equal(g.state.visit?.stage, "wait");
  const hens = g.state.hens.length;
  // Even if the page is closed on him and opened again.
  const again = new Game(readState(JSON.parse(JSON.stringify(g.state))) as Game["state"]);
  assert.equal(again.absent(9 * HOUR).report, null);
  assert.equal(again.state.visit?.stage, "wait");
  for (let i = 0; i < 40; i++) again.step(0.5);
  assert.equal(again.state.visit?.stage, "choose");
  assert.equal(again.state.hens.length, hens);
});

test("Up to two hours away is overtime, manager or not", () => {
  const g = withManager(15, 3);
  const alone = copy(g);
  const rate = g.rate;
  const { overtime, report } = g.absent(HOUR);
  assert.equal(report, null);
  assert.ok(Math.abs(overtime - rate * AWAY_RATE * HOUR) < 1);
  assert.equal(g.state.day, alone.state.day);

  const none = officeOn(15, 3);
  const day = none.state.day;
  assert.equal(none.absent(8 * HOUR).report, null);
  assert.equal(none.state.day, day);
  assert.ok(Math.abs(none.state.overtime - none.rate * AWAY_RATE * AWAY_CAP_SECONDS) < 1);
});

test("Staying away longer never pays less", () => {
  /** What there is to show for it: eggs in hand and on the way, and what was spent on the flock. */
  const worth = (day: number, seconds: number) => {
    const g = withManager(day, 6);
    const start = g.state.totals.laid;
    g.absent(seconds);
    return { got: g.state.overtime + (g.state.totals.laid - start), rate: g.rate };
  };
  for (const day of [15, 60, 85]) {
    const under = worth(day, AWAY_CAP_SECONDS - 60);
    const over = worth(day, AWAY_CAP_SECONDS + 60);
    assert.ok(over.got >= under.got * 0.99, `day ${day}: ${over.got} after ${under.got}`);
    assert.ok(over.rate >= under.rate * 0.99);
  }
});

test("She does not lay, cannot be taken, and comes back to a desk", () => {
  const g = withManager(15, 2);
  const her = g.state.manager!;
  assert.equal(her.desk, MANAGER_DESK);
  assert.ok(!g.state.hens.includes(her));
  const laid = her.laid;
  g.state.eggs = 0;
  g.state.quota = 2 * g.covers(g.state.hens[0]!);
  while (g.state.visit?.stage !== "choose") g.step(0.5);
  assert.equal(her.laid, laid);
  assert.equal(g.handOver([her.id, ...g.suggestPayment()]), false);
  assert.ok(!g.suggestPayment().includes(her.id));
  assert.ok(g.handOver(g.suggestPayment()));
  while (g.state.visit) g.step(0.5);
  const other = g.state.hens[0]!;
  const desk = other.desk;
  assert.ok(g.appoint(other.id));
  assert.equal(g.state.manager!.id, other.id);
  assert.equal(g.hen(her.id)!.desk, desk);
  assert.equal(new Set(g.state.hens.map((h) => h.desk)).size, g.state.hens.length);
});

test("The days change hands in the morning, and only then", () => {
  const g = withManager(40, 5);
  const asked = g.state.quota;
  g.handOverDays(true);
  assert.equal(g.state.managed, false);
  assert.equal(g.state.quota, asked);
  while (g.state.day === 40) g.step(0.5);
  assert.equal(g.state.managed, true);
  const hers = g.state.quota;
  assert.ok(hers <= g.rate * DAY_SECONDS * 0.95 + 1);
  // Taking over at 4:59 does not turn her day into one of yours.
  g.handOverDays(false);
  assert.equal(g.state.managed, true);
  while (g.state.day === 41) g.step(0.5);
  assert.equal(g.state.managed, false);
});

test("She never touches the equipment, the departments or the roosters", () => {
  const g = withManager(20, 8);
  const { pods } = g.state;
  const had = JSON.stringify([g.state.assets, g.state.roosters]);
  g.absent(8 * HOUR);
  assert.equal(g.state.pods, pods);
  assert.equal(JSON.stringify([g.state.assets, g.state.roosters]), had);
});
