import assert from "node:assert/strict";
import { beforeEach, test } from "node:test";
import { ASSETS, DESKS_PER_POD, MAX_PODS, RANKS } from "../src/sim/balance.ts";
import { LAST_OFFICE, OFFICES } from "../src/sim/company.ts";
import { AWARDS, won } from "../src/sim/awards.ts";
import { Game, type GameState } from "../src/sim/game.ts";
import { goals } from "../src/sim/goals.ts";
import { TRAITS } from "../src/sim/traits.ts";

const kept = new Map<string, string>();
Object.defineProperty(globalThis, "localStorage", {
  value: {
    getItem: (key: string) => kept.get(key) ?? null,
    setItem: (key: string, value: string) => void kept.set(key, value),
    removeItem: (key: string) => void kept.delete(key),
  },
  configurable: true,
});
const { clear, keepAwards, load, loadAwards, read, save, write } = await import("../src/save.ts");
beforeEach(() => kept.clear());

const ids = (g: Game, heard?: Parameters<typeof won>[1]) => won(g, heard).map((a) => a.id);

test("A new office has earned nothing", () => {
  assert.deepEqual(ids(new Game(undefined, 1)), []);
});

test("Awards are told apart, and the ones about goals are about real ones", () => {
  assert.equal(new Set(AWARDS.map((a) => a.id)).size, AWARDS.length);
  assert.equal(new Set(AWARDS.map((a) => a.name)).size, AWARDS.length);
  const known = goals(new Game(undefined, 1)).map((goal) => goal.id);
  for (const a of AWARDS) {
    assert.match(a.id, /^[a-z]{1,20}$/, "save.ts throws anything else away");
    assert.equal([a.goal, a.is, a.on].filter((x) => x !== undefined).length, 1, a.id);
    if (a.goal) assert.ok(known.includes(a.goal), a.id);
  }
});

/** For each award, the least that has to be true. */
const EARNED: Record<string, (s: GameState, g: Game) => void> = {
  delivery: (s) => (s.totals.met = 1),
  restructuring: (s) => (s.totals.lost = 1),
  fine: (s) => s.days.push({ day: 1, quota: 1000, held: 1009, taken: 0 }),
  skeleton: (s) => {
    s.totals.lost = 2;
    s.hens.splice(1);
  },
  farewell: (s) => (s.visit = { stage: "load", left: 1, quota: 60, paid: 0, shortfall: 60, picked: [], taken: [{ ...s.hens[0]!, trait: "favourite" }], nextQuota: 0 }),
  delegation: (s) => (s.manager = { ...s.hens[0]!, id: 99, desk: -1 }),
  fortnight: (s) => (s.totals.bestStreak = 10),
  staffed: (s) => {
    s.pods = MAX_PODS;
    s.hens = Array.from({ length: MAX_PODS * DESKS_PER_POD }, (_, i) => ({ ...s.hens[0]!, id: i, desk: i }));
  },
  catalogue: (s) => ASSETS.forEach((a) => (s.assets[a.id] = true)),
  sorts: (s) => (s.hens = TRAITS.map((t, i) => ({ ...s.hens[0]!, id: i, desk: i, trait: t.id }))),
  flat: (s, g) => {
    s.pods = MAX_PODS;
    s.hens = Array.from({ length: MAX_PODS * DESKS_PER_POD }, (_, i) => ({ ...s.hens[0]!, id: i, desk: i, rank: g.topRank }));
  },
  clean: (s) => (s.moving = { keep: [], policy: "faith" }),
  address: (s) => (s.company.office = 1),
  zeros: (s) => (s.company.past = [{ office: 0, days: 9, laid: 6e8, lost: 0, shares: 8, brought: [] }, { office: 1, days: 9, laid: 4e8, lost: 0, shares: 7, brought: [] }]),
  incident: (s) => (s.totals.bestStreak = 50),
  night: (s) => (s.company.office = OFFICES.findIndex((o) => o.night)),
  head: (s) => (s.company.office = LAST_OFFICE),
  service: (s) => (s.company.office = LAST_OFFICE),
  owner: (s) => (s.hens[0]!.rank = RANKS.length - 1),
  nobody: (s) => (s.truck = true),
};

test("Every award can be earned, and not before", () => {
  for (const a of AWARDS) {
    const g = new Game(undefined, 1);
    if (a.on) {
      assert.ok(!ids(g).includes(a.id));
      assert.ok(ids(g, new Set([a.on])).includes(a.id), a.id);
      continue;
    }
    const earn = EARNED[a.id];
    assert.ok(earn, `${a.id} needs a line in this test`);
    earn(g.state, g);
    assert.ok(ids(g).includes(a.id), a.id);
  }
});

test("Close calls that do not count", () => {
  const g = new Game(undefined, 1);
  const s = g.state;
  s.days.push({ day: 1, quota: 1000, held: 1011, taken: 0 }, { day: 2, quota: 1000, held: 999, taken: 1 });
  EARNED.farewell!(s, g);
  EARNED.clean!(s, g);
  s.totals.missed = 1;
  s.company.office = LAST_OFFICE;
  for (const h of s.hens) h.from = 2;
  const got = ids(g);
  assert.ok(!got.includes("fine"), "too much to spare, then too little");
  assert.ok(!got.includes("farewell"), "on moving day he gets nearly everybody");
  assert.ok(!got.includes("clean"), "one was missed");
  assert.ok(!got.includes("service"), "nobody is from Downtown");
});

test("Awards outlive the office, and the first date stands", () => {
  let awards = keepAwards(loadAwards(), new Map([["delivery", { office: 0, day: 1 }]]));
  save(new Game(undefined, 1));
  clear();
  assert.equal(load(), null, "the office is gone");
  assert.deepEqual([...loadAwards()], [["delivery", { office: 0, day: 1 }]]);
  awards = keepAwards(awards, new Map([["delivery", { office: 2, day: 30 }], ["address", null]]));
  assert.deepEqual(awards.get("delivery"), { office: 0, day: 1 });
  assert.equal(awards.get("address"), null);
});

test("Two tabs do not take each other's awards away", () => {
  const here = loadAwards();
  const there = loadAwards();
  keepAwards(here, new Map([["found", { office: 1, day: 4 }]]));
  const all = keepAwards(there, new Map([["hold", { office: 1, day: 5 }]]));
  assert.deepEqual([...all.keys()].sort(), ["found", "hold"]);
});

test("A file carries the awards, and an old file without them still opens", () => {
  const g = new Game(undefined, 1);
  const awards = new Map([["found", { office: 1, day: 4 }], ["zeros", null]]);
  const back = read(write(g, 1000, awards));
  assert.ok(typeof back !== "string");
  assert.deepEqual([...back.awards], [...awards]);
  const old = read(JSON.stringify({ at: 1000, state: g.state }));
  assert.ok(typeof old !== "string");
  assert.equal(old.awards.size, 0);
});

test("Damaged awards are left out one at a time", () => {
  kept.set("pecking-order.awards", JSON.stringify({ found: { office: 40, day: 2 }, hold: { office: 1, day: "x" }, "<b>": null, fromlater: { office: 0, day: 3 } }));
  assert.deepEqual([...loadAwards()], [["found", null], ["hold", null], ["fromlater", { office: 0, day: 3 }]]);
  for (const text of ["not json", "[]", "null", "7"]) {
    kept.set("pecking-order.awards", text);
    assert.equal(loadAwards().size, 0, text);
  }
});
