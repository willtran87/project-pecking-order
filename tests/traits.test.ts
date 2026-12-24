// Each trait has to change a decision: who goes up, where she sits, or who goes.

import assert from "node:assert/strict";
import { test } from "node:test";
import { CASUAL, Playing } from "../scripts/players.ts";
import { DAY_SECONDS, NOON } from "../src/sim/balance.ts";
import { beside, Game, podOf, type Hen } from "../src/sim/game.ts";
import { offers, outlook } from "../src/sim/offers.ts";
import { TRAITS, type TraitId } from "../src/sim/traits.ts";

/** Eight ordinary officers in two departments, on a fresh morning. */
function office(traits: Partial<Record<number, TraitId>> = {}): Game {
  const g = new Game(undefined, 3);
  g.state.pods = 2;
  g.state.eggs = 1e9;
  while (g.state.hens.length < 16) assert.ok(g.hire());
  for (const h of g.state.hens) {
    h.trait = traits[h.desk] ?? null;
    h.rank = h.dawnRank = 1;
    h.days = 5;
  }
  g.events.length = 0;
  return new Game(structuredClone(g.state));
}
const at = (g: Game, desk: number): Hen => g.state.hens.find((h) => h.desk === desk)!;

test("About one hen in three has a trait, all eight turn up, and nobody who starts with you does", () => {
  const seen = new Map<string, number>();
  let hired = 0;
  for (let seed = 1; seed <= 60; seed++) {
    const g = new Game(undefined, seed);
    assert.ok(g.state.hens.every((h) => h.trait === null));
    g.state.pods = 6;
    g.state.eggs = 1e15;
    while (g.hire()) hired++;
    for (const h of g.state.hens) if (h.trait) seen.set(h.trait, (seen.get(h.trait) ?? 0) + 1);
    assert.equal(new Set(g.state.hens.map((h) => h.name)).size, g.state.hens.length);
  }
  const share = [...seen.values()].reduce((a, b) => a + b, 0) / hired;
  assert.ok(share > 0.3 && share < 0.37, `${share}`);
  assert.equal(seen.size, TRAITS.length);
  for (const [trait, n] of seen) assert.ok(n > hired / 24 / 1.6 && n < (hired / 24) * 1.6, `${trait}: ${n} of ${hired}`);
});

test("Who goes up: a fast learner costs less, one set in her ways costs double", () => {
  const g = office({ 3: "learner", 5: "stubborn" });
  const plain = g.promotePrice(2, at(g, 0));
  assert.equal(g.promotePrice(2, at(g, 3)), Math.round(plain * 0.75));
  assert.equal(g.promotePrice(2, at(g, 5)), plain * 2);
  assert.equal(g.candidate(2), at(g, 3));
  assert.ok(Math.abs(g.henRate(at(g, 5)) / g.henRate(at(g, 0)) - 1.5) < 1e-9);
  const eggs = g.state.eggs;
  assert.ok(g.promote(2, at(g, 5).id));
  assert.equal(at(g, 5).rank, 2);
  assert.equal(g.state.eggs, eggs - plain * 2);
  assert.equal(g.promote(2, at(g, 5).id), false);
});

test("Where she sits: good company, a loud voice and a light sleeper reach only those near them", () => {
  const plain = office();
  const near = office({ 0: "company" });
  assert.equal(near.henRate(at(near, 0)), plain.henRate(at(plain, 0)));
  assert.ok(Math.abs(near.henRate(at(near, 7)) / plain.henRate(at(plain, 7)) - 1.04) < 1e-9);
  assert.equal(near.henRate(at(near, 8)), plain.henRate(at(plain, 8)));

  const loud = office({ 0: "loud", 1: "loud" });
  assert.equal(loud.naps(at(loud, 7)).every, plain.naps(at(plain, 7)).every / 2);
  assert.equal(loud.naps(at(loud, 8)).every, plain.naps(at(plain, 8)).every);

  const light = office({ 1: "light" });
  assert.equal(light.uptime(at(light, 1)), 1);
  assert.ok(light.naps(at(light, 0)).lasts < light.naps(at(light, 3)).lasts);
  assert.deepEqual(beside(1), [0, 2]);
  assert.deepEqual(beside(4), [5]);
});

test("Desks change hands in the morning, and what she does goes with her", () => {
  const g = office({ 0: "company" });
  const her = at(g, 0);
  const other = at(g, 8);
  const before = g.henRate(at(g, 7));
  assert.ok(g.reseat(her.id, 8));
  assert.equal(other.desk, 0);
  assert.equal(podOf(her), 1);
  assert.ok(g.henRate(at(g, 7)) < before);
  assert.ok(!g.reseat(her.id, 99));
  g.state.clock = NOON - 1;
  assert.equal(g.reseat(her.id, 0), false);
  g.state.company.policies.push("door");
  assert.ok(g.reseat(her.id, 0));
});

test("Who goes: his favourite covers double, one who is hard to place covers half", () => {
  const g = office({ 1: "favourite", 2: "hard" });
  const plain = g.covers(at(g, 0));
  assert.ok(Math.abs(g.covers(at(g, 1)) - plain * 2) <= 1);
  assert.ok(Math.abs(g.covers(at(g, 2)) - plain * 0.6) <= 1);
});

/** Run to 5:00 with nothing in the tank, and hand over exactly these. */
function handOver(g: Game, hens: Hen[]): void {
  g.state.eggs = 0;
  g.state.clock = 0.1;
  g.state.quota = Math.floor(hens.reduce((n, h) => n + g.covers(h), 0) * 0.99);
  while (g.state.visit?.stage !== "choose") g.step(0.1);
  assert.ok(g.handOver(hens.map((h) => h.id)));
  while (g.state.visit) g.step(0.1);
}

test("If somebody well liked goes, her department lays nothing until noon", () => {
  const g = office({ 3: "liked" });
  handOver(g, [at(g, 3)]);
  assert.deepEqual(g.state.quiet, [0]);
  const laid = at(g, 0).laid;
  const busy = at(g, 8).laid;
  const expected = g.projected;
  while (g.state.clock > NOON + 1) g.step(0.25);
  assert.equal(at(g, 0).laid, laid);
  assert.ok(at(g, 8).laid > busy);
  while (g.state.clock > 1) g.step(0.25);
  assert.deepEqual(g.state.quiet, []);
  assert.ok(at(g, 0).laid > laid);
  // The sign knew about it all along.
  assert.ok(Math.abs(g.state.eggs / expected - 1) < 0.1, `${g.state.eggs} of ${expected}`);
});

test("The hen beside her keeps something", () => {
  const g = office();
  const gone = at(g, 5);
  handOver(g, [gone]);
  assert.equal(at(g, 4).keeps, gone.name);
  assert.equal(at(g, 0).keeps, null);
});

test("The best hens to hand over often differ from the lowest ranked", () => {
  /** Share of days on which going by rank costs the office more than it had to. */
  function differs(office: Game[]): number {
    let n = 0;
    for (const g of office) {
      // Short by a day's work of a few hens. Whose going costs the office least from here?
      const short = g.covers([...g.state.hens].sort((a, b) => g.covers(b) - g.covers(a))[2]!) * 2;
      const costs = new Map(g.state.hens.map((h) => {
        const left = new Game({ ...g.state, hens: g.state.hens.filter((x) => x !== h) });
        const quiet = h.trait === "liked" ? left.state.hens.filter((x) => podOf(x) === podOf(h)).reduce((n, x) => n + left.henRate(x), 0) * (DAY_SECONDS - NOON) : 0;
        return [h, (g.rate - left.rate) * DAY_SECONDS * 10 + quiet];
      }));
      const cost = (h: Hen) => costs.get(h)!;
      const pay = (order: Hen[]) => {
        const chosen: number[] = [];
        let owed = short;
        for (const h of order) if (owed > 0 && g.covers(h) > 0) chosen.push(h.id), (owed -= g.covers(h));
        return new Set(chosen);
      };
      const lowest = pay([...g.state.hens].sort((a, b) => a.rank - b.rank));
      const best = pay([...g.state.hens].sort((a, b) => cost(a) / (g.covers(a) || 1e-9) - cost(b) / (g.covers(b) || 1e-9)));
      const sum = (ids: Set<number>) => g.state.hens.filter((h) => ids.has(h.id)).reduce((n, h) => n + cost(h), 0);
      if (sum(best) < sum(lowest) * 0.95) n++;
    }
    return n / office.length;
  }
  const mornings: Game[] = [];
  for (let seed = 1; seed <= 8; seed++) {
    const play = new Playing(new Game(undefined, seed), CASUAL);
    while (play.g.state.day < 45) {
      const { day } = play.g.state;
      play.step();
      play.g.events.length = 0;
      if (play.g.state.day !== day && day >= 15 && day % 4 === 0) mornings.push(new Game(structuredClone(play.g.state)));
    }
  }
  const ordinary = mornings.map((g) => new Game({ ...structuredClone(g.state), hens: g.state.hens.map((h) => ({ ...h, trait: null })) }));
  assert.ok(mornings.length > 50);
  const [withTraits, without] = [differs(mornings), differs(ordinary)];
  assert.ok(withTraits > 0.5 && withTraits > without * 1.5, `${withTraits} with traits, ${without} without`);
});

test("Pays for itself today is still true, whoever is sitting where", () => {
  let said = 0;
  for (let seed = 1; seed <= 6; seed++) {
    const play = new Playing(new Game(undefined, seed), CASUAL);
    const { g } = play;
    while (g.state.day < 12) {
      play.step();
      g.events.length = 0;
      if (g.state.visit) continue;
      for (const o of offers(g)) {
        if (o.price === null || o.blocked || o.asks || outlook(g, o).kind !== "pays" || o.price > g.state.eggs) continue;
        // What it does to the books, not to the dice.
        if (o.key === "nest" || o.key === "wall") continue;
        const then = new Game(structuredClone(g.state));
        assert.ok(offers(then).find((x) => x.key === o.key)!.buy(), o.key);
        assert.ok(then.projected >= g.projected * 0.995 - 1, `${o.key} on day ${g.state.day}: ${g.projected} then ${then.projected}`);
        said++;
      }
    }
  }
  assert.ok(said > 100, `${said}`);
});
