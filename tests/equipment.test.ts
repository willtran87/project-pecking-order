// What each office sells, and what each piece of it does.

import assert from "node:assert/strict";
import { test } from "node:test";
import { wayTo } from "../src/scene/polisher.ts";
import { TILE_W, podCenter } from "../src/scene/layout.ts";
import * as B from "../src/sim/balance.ts";
import { LAST_OFFICE, OFFICES, catalogueIn, newIn } from "../src/sim/company.ts";
import { Game, podOf } from "../src/sim/game.ts";
import { dueAt, offers, where } from "../src/sim/offers.ts";
import { readState } from "../src/sim/saved.ts";
import { traitOf } from "../src/sim/traits.ts";

const copy = (g: Game) => new Game(structuredClone(g.state));
const close = (a: number, b: number, why?: string) => assert.ok(Math.abs(a / b - 1) < 1e-9, `${why ?? ""} ${a} is not ${b}`);

/** An office with every desk taken, nobody with a trait, and some shares. */
function office(index: number, rank = 3): Game {
  const crew = new Game(undefined, 9);
  crew.state.pods = B.MAX_PODS;
  crew.state.eggs = 1e15;
  while (crew.hire());
  const g = new Game(Game.fresh(9, { office: index, shares: 20, policies: [], origin: 9, past: [] }));
  Object.assign(g.state, { pods: B.MAX_PODS, hens: structuredClone(crew.state.hens), nextHen: crew.state.nextHen, next: crew.state.next, eggs: 1e15, quota: 1000 });
  for (const h of g.state.hens) Object.assign(h, { rank, trait: null });
  return copy(g);
}

/** The same office with and without it. */
function pair(index: number, id: B.AssetId, change: (g: Game) => void = () => {}): [Game, Game] {
  const without = office(index);
  change(without);
  const having = copy(without);
  assert.ok(having.buy(id), `${OFFICES[index]!.name} sells the ${id}`);
  return [copy(without), copy(having)];
}

test("Every office after the first sells something no office before it did", () => {
  assert.deepEqual(OFFICES.map((_, i) => newIn(i).length), [10, 2, 2, 2, 2, 3]);
  for (const [i, place] of OFFICES.entries()) {
    const sold = catalogueIn(i);
    assert.deepEqual(sold.map((a) => a.price), sold.map((a) => a.price).sort((a, b) => a - b), `${place.name} is in price order`);
    for (const a of sold) if (a.eases) assert.ok(place[a.eases], `${a.id} would do nothing in ${place.name}`);
  }
  assert.equal(catalogueIn(LAST_OFFICE).length, B.ASSETS.length);
});

test("What an office does not sell cannot be bought there, or turn up in a save", () => {
  const g = office(0);
  assert.equal(g.buy("statue"), false);
  assert.equal(g.state.eggs, 1e15);
  assert.ok(!offers(g).some((o) => o.key === "asset-statue"));
  g.state.assets = { coffee: true, statue: true };
  const read = readState(JSON.parse(JSON.stringify(g.state)));
  assert.ok(typeof read === "object");
  assert.deepEqual(read.assets, { coffee: true });
});

test("Working out what something would bring leaves everything as it was", () => {
  const g = office(LAST_OFFICE);
  const before = structuredClone(g.state);
  const { rate } = g;
  offers(g).forEach((o) => o.brings(100));
  assert.throws(() => g.with("statue", () => { throw new Error("half way"); }));
  assert.deepEqual(g.state, before);
  assert.equal(g.rate, rate);
});

test("Speakers: a rooster is worth twice as much", () => {
  const [a, b] = pair(1, "speakers", (g) => (g.state.roosters[2] = true));
  const near = a.state.hens.find((h) => podOf(h) === 2)!;
  const far = a.state.hens.find((h) => podOf(h) === 1)!;
  close(b.henRate(near) / a.henRate(near), (1 + B.SPEAKERS_BONUS) / (1 + B.ROOSTER_BONUS));
  close(b.henRate(far), a.henRate(far));
});

test("Reserved parking: he comes at 1:00, once, and again at 5:00", () => {
  const [a, b] = pair(1, "parking");
  const visits = (g: Game) => {
    const at: number[] = [];
    while (g.state.day === 1) {
      const came = g.state.visit;
      g.step(0.25);
      if (g.state.visit && !came) at.push(g.state.clock);
    }
    return at;
  };
  assert.equal(dueAt(a), "noon");
  assert.equal(dueAt(b), "1:00");
  assert.ok(b.due.left > a.due.left);
  const late = copy(a);
  assert.deepEqual(visits(a), [B.NOON, 0]);
  assert.deepEqual(visits(b), [B.LATE_LUNCH, 0]);
  assert.equal((B.DAY_SECONDS - B.LATE_LUNCH) * (B.DAY_CLOSES_AT - B.DAY_OPENS_AT), 4 * B.DAY_SECONDS, "1:00 is four hours after 9:00");
  // Bought just after he has been, it does not bring him back.
  while (!late.state.visit) late.step(0.25);
  while (late.state.visit) late.step(0.25);
  assert.ok(late.buy("parking"));
  assert.equal(dueAt(late), "5:00");
  assert.deepEqual(visits(late), [0]);
});

test("Wallboard: everybody lays more for each hen at the top, and the next one to get there says so", () => {
  const [a, b] = pair(2, "wallboard", (g) => g.state.hens.slice(0, 10).forEach((h) => (h.rank = g.topRank)));
  close(b.rate / a.rate, 1 + 10 * B.WALLBOARD_BONUS);
  // What the shop says about the next promotion counts what it does for everybody else.
  const her = b.state.hens[20]!;
  her.rank = b.topRank - 1;
  const g = copy(b);
  const [ordinary, said, before] = [g.example(g.topRank - 1), g.lifts(g.state.hens[20]!, g.topRank), g.expected(1)];
  assert.equal(ordinary, 0);
  assert.ok(g.promote(g.topRank, her.id));
  const got = g.expected(1) - before;
  assert.ok(Math.abs(said / got - 1) < 0.02, `said ${said}, got ${got}`);
  assert.ok(g.example(g.topRank) > 0);
});

test("Switchboard: a call nobody takes pays half, and slows nobody down", () => {
  const played = pair(2, "switchboard").map((g) => {
    let missed = 0;
    let passed = 0;
    for (let t = 0; t < B.DAY_SECONDS * 2; t += 0.25) {
      g.step(0.25);
      for (const e of g.events) {
        if (e.type === "callMissed") missed++;
        if (e.type === "callPassed") passed++;
      }
      g.events.length = 0;
      if (passed) assert.ok(g.state.slow.every((s) => s === 0));
    }
    return { missed, passed, laid: g.state.totals.laid };
  });
  assert.ok(played[0]!.missed > 3 && played[0]!.passed === 0);
  assert.ok(played[1]!.passed > 3 && played[1]!.missed === 0);
  assert.ok(played[1]!.laid > played[0]!.laid);
});

test("Table tennis: good company is worth three times as much", () => {
  const [a, b] = pair(3, "tennis", (g) => (g.state.hens[0]!.trait = "company"));
  const last = a.state.hens.at(-1)!;
  close(b.henRate(last) / a.henRate(last), 1.12 / 1.04);
  assert.equal(b.henRate(b.state.hens[0]!), a.henRate(a.state.hens[0]!), "she is no company to herself");
});

test("White noise: a loud hen reaches the desks beside her and no further", () => {
  const [a, b] = pair(3, "noise", (g) => (g.state.hens[1]!.trait = "loud"));
  const often = (g: Game) => g.state.hens.filter((h) => g.naps(h).every < g.naps(g.state.hens.at(-1)!).every).map((h) => h.desk);
  assert.equal(new Set(a.state.hens.map((h) => a.naps(h).every)).size, 1, "everybody, without it");
  assert.deepEqual(often(b), [0, 2]);
  assert.equal(b.naps(b.state.hens.at(-1)!).every, 2 * a.naps(a.state.hens.at(-1)!).every);
});

test("What a hen's card says about her follows the equipment", () => {
  const g = office(3);
  const says = (trait: "loud" | "company") => traitOf({ ...g.state.hens[0]!, trait })!.effect(where(g, "her department"));
  assert.deepEqual([says("company"), says("loud")], ["The rest of the floor lays 4% more", "Lays 40% more, but the floor dozes off twice as often"]);
  g.buy("tennis");
  g.buy("noise");
  assert.deepEqual([says("company"), says("loud")], ["The rest of the floor lays 12% more", "Lays 40% more, but the hens beside her doze off twice as often"]);
});

test("Vending machine: hens doze off half as often, on top of the water cooler", () => {
  const [a, b] = pair(4, "vending", (g) => (g.state.assets.cooler = true));
  assert.equal(b.naps(b.state.hens[0]!).every, 2 * a.naps(a.state.hens[0]!).every);
});

test("Floor polisher: a golden egg nobody picks up still comes in", () => {
  for (const g of pair(4, "polisher", (g) => (g.state.assets.nest = true))) {
    let came = 0;
    let swept = 0;
    let gone = 0;
    for (let t = 0; t < B.DAY_SECONDS * 6; t += 0.25) {
      g.step(0.25);
      for (const e of g.events) {
        if (e.type === "golden") came++;
        if (e.type === "goldenGone") gone++;
        if (e.type === "goldenSwept") {
          swept++;
          assert.ok(e.amount > g.rate * B.GOLDEN_SECONDS * 0.5);
        }
      }
      g.events.length = 0;
    }
    assert.ok(came > 2);
    assert.equal(g.has("polisher") ? gone : swept, 0);
    // One still lying there when the farmer arrives goes back in the nest.
    assert.ok((g.has("polisher") ? swept : gone) >= 2, `${came} came, ${swept} swept, ${gone} gone`);
  }
});

test("Floor polisher: it can reach every aisle, and goes past no rooster", () => {
  for (let pod = 0; pod < B.MAX_PODS; pod++) {
    const c = podCenter(pod);
    for (const along of c.z < 0 ? [-2.2, -1.2, 1.2, 2.2] : [-2.2, -1.2]) {
      const egg = { x: c.x + TILE_W / 2 - 0.1, z: c.z + along };
      const way = wayTo(egg.x, egg.z);
      assert.deepEqual([way.at(-1)!.x, way.at(-1)!.z], [egg.x, egg.z]);
      for (let i = 1; i < way.length; i++) {
        for (let t = 0; t <= 1; t += 0.02) {
          const at = way[i - 1]!.clone().lerp(way[i]!, t);
          for (let r = 0; r < B.MAX_PODS; r++) {
            const rooster = podCenter(r);
            assert.ok(Math.hypot(at.x - (rooster.x - TILE_W / 2), at.z - rooster.z) > 0.9, `department ${pod}, rooster ${r}`);
          }
        }
      }
    }
  }
});

test("Putting green: he asks for a quarter less, early on and at the most he ever asks", () => {
  for (const quota of [1, 1e15]) {
    const [plain, green] = pair(LAST_OFFICE, "green").map((g) => {
      g.state.quota = quota === 1 ? (g.rate * B.DAY_SECONDS) / 10 : quota;
      return g.nextQuota(true);
    }) as [number, number];
    assert.ok(Math.abs(green / plain / B.GREEN_FACTOR - 1) < 0.03, `${green} of ${plain}`);
  }
});

test("Stock ticker and bronze hen: shares count for more, and everybody lays twice as much", () => {
  const [a, b] = pair(LAST_OFFICE, "ticker");
  close(b.rate / a.rate, (1 + 20 * B.TICKER_BONUS) / (1 + 20 * 0.08));
  const [c, d] = pair(LAST_OFFICE, "statue");
  close(d.rate / c.rate, B.STATUE_BONUS);
});

test("The shop says what each piece brings, or that it brings nothing by itself", () => {
  const g = office(LAST_OFFICE, 4);
  g.state.hens.forEach((h, i) => {
    if (i % 6 === 0) h.trait = "company";
    if (i === 7) h.trait = "loud";
    if (i < 5) h.rank = g.topRank;
  });
  g.state.roosters[0] = true;
  const there = copy(g);
  const brings = Object.fromEntries(offers(there).filter((o) => catalogueIn(LAST_OFFICE).some((a) => o.key === `asset-${a.id}` || o.key === a.id)).map((o) => [o.key.replace("asset-", ""), o.brings(100)]));
  assert.equal(Object.keys(brings).length, B.ASSETS.length);
  for (const id of ["speakers", "wallboard", "tennis", "noise", "vending", "ticker", "statue", "mainframe", "coffee"]) assert.ok(brings[id]! > 0, id);
  for (const id of ["parking", "switchboard", "polisher", "green", "copier", "phone"]) assert.equal(brings[id], 0, id);
  close(brings.statue!, there.expected(100));
});
