// Moving office: who comes, what you leave with, and what each new place changes.

import assert from "node:assert/strict";
import { test } from "node:test";
import { Worker } from "node:worker_threads";
import { CAREFUL, Playing, type Leaving } from "../scripts/players.ts";
import { CALL_RINGS_FOR, CALL_SLOWS_TO, DAY_SECONDS, NOON, TRUCK_PRICE } from "../src/sim/balance.ts";
import { LAST_OFFICE, OFFICES, POLICIES, SHARE_BONUS, sharesFor, topRankIn, type PolicyId } from "../src/sim/company.ts";
import { Game, podOf } from "../src/sim/game.ts";
import { offers } from "../src/sim/offers.ts";
import { readState } from "../src/sim/saved.ts";

/** An office with every desk taken by somebody at the top, `office` moves in. */
function ready(office = 0, policies: PolicyId[] = []): Game {
  const g = new Game(Game.fresh(9, { office, shares: 0, policies, origin: 9, past: [] }));
  g.state.pods = 6;
  // A new office has nobody in it until moveIn, so seat them here.
  const crew = new Game(undefined, 9);
  crew.state.pods = 6;
  crew.state.eggs = 1e15;
  while (crew.hire());
  g.state.hens = structuredClone(crew.state.hens);
  g.state.nextHen = crew.state.nextHen;
  g.state.next = crew.state.next;
  for (const h of g.state.hens) Object.assign(h, { rank: g.topRank, dawnRank: g.topRank, days: 9, laid: 1e6 });
  g.state.totals.laid = 27e6;
  g.state.quota = 1000;
  return new Game(structuredClone(g.state));
}

function until(g: Game, stage: string): void {
  while (g.state.visit?.stage !== stage) g.step(0.25);
}

function move(g: Game, keep = g.state.hens.slice(0, g.brings).map((h) => h.id)): void {
  assert.ok(g.moveOut(keep, g.policiesOffered[0]!.id));
  while (g.state.visit?.stage !== "gone") g.step(0.5);
}

test("Shares are the cube root of the eggs laid, in millions, rounded down", () => {
  assert.deepEqual([0, 999_999, 1e6, 8e6 - 1, 8e6, 27e6, 1e12].map(sharesFor), [0, 0, 1, 1, 2, 3, 100]);
});

test("Moving takes the ones you chose and leaves the rest to him", () => {
  const g = ready();
  assert.equal(g.canMove, true);
  const keep = [5, 17, 40].map((i) => g.state.hens[i]!);
  assert.equal(g.moveOut(keep.slice(0, 2).map((h) => h.id), g.policiesOffered[0]!.id), false);
  assert.equal(g.moveOut(keep.map((h) => h.id), POLICIES.find((p) => !g.policiesOffered.includes(p))!.id), false);
  const policy = g.policiesOffered[1]!.id;
  assert.ok(g.moveOut(keep.map((h) => h.id), policy));
  assert.equal(g.moveIn(), false);
  while (g.state.visit?.stage !== "gone") {
    g.step(0.5);
    assert.ok(typeof readState(JSON.parse(JSON.stringify(g.state))) === "object", g.state.visit?.stage);
  }
  assert.equal(g.state.visit.taken.length, 45);
  const was = structuredClone(g.state.hens);
  assert.ok(g.moveIn());
  const s = g.state;
  assert.deepEqual(s.hens.map((h) => [h.name, h.trait, h.laid, h.days, h.from]), was.map((h) => [h.name, h.trait, h.laid, h.days, h.from]));
  assert.deepEqual(s.hens.map((h) => [h.id, h.desk, h.rank, h.dawnRank]), [[0, 0, 0, 0], [1, 1, 0, 0], [2, 2, 0, 0]]);
  assert.equal(s.company.office, 1);
  assert.equal(s.company.shares, 3);
  assert.deepEqual(s.company.policies, [policy]);
  assert.equal(s.company.past[0]!.lost, 45);
  assert.equal(s.day, 1);
  assert.equal(s.clock, DAY_SECONDS);
  assert.equal(g.topRank, 6);
  assert.ok(Math.abs(g.multiplier - (1 + 3 * SHARE_BONUS)) < 1e-9);
  assert.deepEqual(readState(JSON.parse(JSON.stringify(s))), s);
});

test("The manager can come too, or be left", () => {
  const g = ready();
  const her = g.state.hens[7]!;
  assert.ok(g.appoint(her.id));
  move(g, [her.id, g.state.hens[0]!.id, g.state.hens[1]!.id]);
  assert.ok(g.moveIn());
  assert.equal(g.state.manager, null);
  assert.ok(g.state.hens.some((h) => h.name === her.name));
});

test("You need enough hens at the top and every department", () => {
  const g = ready();
  g.state.hens.slice(0, 37).forEach((h) => (h.rank = 4));
  assert.equal(g.atTheTop, 11);
  assert.equal(g.canMove, false);
  assert.match(offers(g).find((o) => o.key === "move")!.blocked!, /12 vice presidents\. You have 11/);
  g.state.hens[0]!.rank = 5;
  assert.equal(g.canMove, true);
  g.state.pods = 5;
  assert.equal(g.canMove, false);
});

test("Three policies are offered each time, always the same three, and never one you have", () => {
  const seen = new Set<string>();
  for (let origin = 1; origin < 40; origin++) {
    const g = new Game(undefined, origin);
    for (let office = 0; office < LAST_OFFICE; office++) {
      g.state.company.office = office;
      const offered = g.policiesOffered.map((p) => p.id);
      assert.deepEqual(g.policiesOffered.map((p) => p.id), offered);
      assert.equal(new Set(offered).size, 3);
      assert.ok(offered.every((id) => !g.state.company.policies.includes(id)));
      offered.forEach((id) => seen.add(id));
      g.state.company.policies.push(offered[origin % 3]!);
    }
  }
  assert.equal(seen.size, POLICIES.length);
});

test("Each policy does what it says", () => {
  assert.equal(ready(1, ["relocation"]).brings, 5);
  const plain = ready(1);
  assert.equal(plain.brings, 3);

  const kitchen = ready();
  while (!kitchen.policiesOffered.some((p) => p.id === "kitchen")) kitchen.state.company.origin++;
  assert.ok(kitchen.moveOut([0, 1, 2], "kitchen"));
  while (kitchen.state.visit?.stage !== "gone") kitchen.step(0.5);
  assert.ok(kitchen.moveIn());
  assert.deepEqual(kitchen.state.assets, { coffee: true, cooler: true });

  const early = ready(1, ["standing"]);
  early.state.pods = 1;
  early.state.hens.length = 4;
  assert.ok(early.appoint(early.state.hens[3]!.id));

  assert.ok(Math.abs(plain.assetPrice("mainframe") * 2 - ready(1, ["bulk"]).assetPrice("mainframe") * 3) <= 2);

  const training = ready(1, ["training"]);
  training.state.eggs = 1e12;
  for (const g of [plain, training]) g.state.hens.slice(0, 5).forEach((h) => (h.rank = 2));
  const full = plain.promotePrice(3);
  assert.ok(Math.abs(training.promotePrice(3) - full / 2) <= 1);
  assert.ok(training.promote(3));
  assert.ok(training.promotePrice(3) >= full);

  const interviews = ready(1, ["interviews"]);
  interviews.state.hens.length = 20;
  interviews.state.eggs = 1e9;
  assert.equal(ready(1).passPrice, null);
  const { name } = interviews.state.next!;
  assert.ok(offers(interviews).find((o) => o.key === "hire")!.title.includes(name));
  assert.ok(interviews.passOver());
  assert.notEqual(interviews.state.next!.name, name);
  const { name: second, trait } = interviews.state.next!;
  assert.ok(interviews.hire());
  assert.deepEqual([interviews.state.hens.at(-1)!.name, interviews.state.hens.at(-1)!.trait], [second, trait]);

  const faith = ready(3, ["faith"]);
  faith.state.quota = 1e14;
  faith.state.clock = 0.1;
  until(faith, "choose");
  assert.ok(faith.askHimToLetGo());
  assert.equal(faith.state.hens.length, 48);
  while (faith.state.visit) faith.step(0.5);
  faith.state.quota = 1e14;
  faith.state.eggs = 0;
  faith.state.clock = 0.1;
  until(faith, "choose");
  assert.equal(faith.canLetGo, false);
});

test("Business park: he comes at noon and at 5:00, for half each time", () => {
  const g = ready(1);
  g.state.quota = 1001;
  g.state.eggs = 5000;
  assert.deepEqual(g.due, { amount: 501, left: DAY_SECONDS - NOON, noon: true });
  while (!g.state.visit) g.step(0.25);
  assert.equal(g.state.clock, NOON);
  while (g.state.visit) g.step(0.25);
  assert.equal(g.state.day, 1);
  assert.equal(g.state.streak, 0);
  assert.equal(g.due.amount, 500);
  // Answering the phone cannot make it morning again.
  g.state.phone = 3;
  g.answerPhone();
  assert.equal(g.state.clock, NOON);
  while (g.state.day === 1) g.step(0.25);
  assert.equal(g.state.streak, 1);
  assert.equal(g.state.days.at(-1)!.quota, 1001);
  assert.ok(Math.abs(g.state.eggs - (5000 + g.state.totals.laid - 27e6 - 1001)) < 1);
});

test("Business park: missing one half misses the day", () => {
  const g = ready(1);
  g.state.quota = 1e13;
  until(g, "choose");
  assert.ok(g.handOver(g.suggestPayment()));
  while (g.state.visit) g.step(0.25);
  g.state.quota = 10;
  while (g.state.day === 1) g.step(0.25);
  assert.deepEqual([g.state.streak, g.state.totals.missed, g.state.totals.met], [0, 1, 0]);
  assert.ok(g.state.days.at(-1)!.taken > 0);
});

test("Call centre: a call taken is worth eggs, and one left slows her department", () => {
  const g = ready(2);
  let taken = 0;
  let missed = 0;
  for (let t = 0; t < DAY_SECONDS * 3; t += 0.25) {
    g.step(0.25);
    if (g.state.visit) assert.equal(g.state.calls.length, 0);
    for (const e of g.events) {
      if (e.type === "callMissed") {
        missed++;
        const pod = podOf(g.hen(e.hen)!);
        assert.ok(g.state.slow[pod]! > 0);
        assert.ok(g.working(pod, 10) >= 10 * CALL_SLOWS_TO && g.working(pod, 10) < 10);
      }
    }
    g.events.length = 0;
    const call = g.state.calls.find((c) => c.left < CALL_RINGS_FOR / 2);
    if (call && missed > 3) {
      const eggs = g.state.eggs;
      assert.ok(g.poke(call.hen));
      assert.ok(g.state.eggs > eggs);
      taken++;
    }
  }
  assert.ok(taken > 5 && missed > 3, `${taken} taken, ${missed} missed`);
  g.appoint(g.state.hens[0]!.id);
  g.handOverDays(true);
  const { day } = g.state;
  while (g.state.day === day) g.step(0.25);
  g.events.length = 0;
  while (!g.state.visit) g.step(0.25);
  assert.ok(!g.events.some((e) => e.type === "call"));
});

test("Open plan: what reaches a department reaches everybody", () => {
  const g = ready(3);
  g.state.hens.forEach((h) => (h.trait = null));
  g.state.hens[0]!.trait = "company";
  const open = new Game(structuredClone(g.state));
  const walls = new Game({ ...structuredClone(g.state), company: { ...g.state.company, office: 0 } });
  const last = open.state.hens.at(-1)!;
  assert.ok(Math.abs(open.henRate(last) / walls.henRate(last) - 1.04) < 1e-9);
});

test("Night shift: hens doze off twice as often", () => {
  const day = ready(0);
  const night = ready(4);
  const plain = (g: Game) => g.naps({ ...g.state.hens[0]!, trait: null }).every;
  for (const g of [day, night]) g.state.hens.forEach((h) => (h.trait = null));
  assert.equal(plain(new Game(structuredClone(night.state))) * 2, plain(new Game(structuredClone(day.state))));
});

test("Head office: once the truck is yours nobody comes, and the office stays open", () => {
  const g = ready(LAST_OFFICE);
  assert.equal(offers(g).some((o) => o.key === "move"), false);
  assert.equal(offers(ready(1)).some((o) => o.key === "truck"), false);
  assert.equal(g.buyTruck(), false);
  g.state.eggs = TRUCK_PRICE;
  assert.ok(g.buyTruck());
  assert.equal(g.buyTruck(), false);
  assert.ok(Math.abs(g.state.eggs) < 1);
  const stages = new Set<string>();
  const { missed } = g.state.totals;
  for (let t = 0; t < DAY_SECONDS * 4; t += 0.5) {
    g.step(0.5);
    if (g.state.visit) stages.add(g.state.visit.stage);
    assert.equal(g.state.phone, 0, "he has no reason to ring");
  }
  assert.deepEqual([...stages], ["nobody"]);
  assert.ok(g.state.day >= 4);
  assert.deepEqual([g.state.quota, g.state.totals.missed, g.state.hens.length], [0, missed, 48]);
  assert.deepEqual(readState(JSON.parse(JSON.stringify(g.state))), g.state);
});

test("Every office adds one rank, and the last has a truck to save for", () => {
  assert.equal(OFFICES.length, 6);
  assert.deepEqual(OFFICES.map((_, i) => topRankIn(i)), [5, 6, 7, 8, 9, 10]);
});

test("Leaving early and leaving late finish six offices within a fifth of each other", async () => {
  // One office can go an hour either way by luck, so this is about the middle of a few.
  const seeds = [1, 2, 3, 4, 5, 6];
  const play = (seed: number, leaving: Leaving) => new Promise<number>((done, fail) => {
    const worker = new Worker(new URL("./six-offices.ts", import.meta.url), { workerData: { seed, leaving } });
    worker.on("error", fail);
    worker.on("message", ({ offices, truck, hours }: { offices: number; truck: boolean; hours: number }) => {
      assert.equal(offices, 6, `${leaving}, ${seed}: stopped in office ${offices}`);
      assert.ok(truck, `${leaving}, ${seed}: never bought the truck`);
      done(hours);
    });
  });
  // npm run balance looks at the one in between, and at slower players.
  const [early, late] = await Promise.all((["early", "late"] as const).map(async (leaving) => {
    const hours = await Promise.all(seeds.map((seed) => play(seed, leaving)));
    return hours.reduce((a, b) => a + b) / hours.length;
  }));
  const said = `${early!.toFixed(1)} and ${late!.toFixed(1)} hours`;
  assert.ok(Math.max(early!, late!) / Math.min(early!, late!) < 1.2, said);
  assert.ok(Math.min(early!, late!) > 9 && Math.max(early!, late!) < 20, said);
});

test("A player who only ever plays Downtown sees nothing new until there is something to see", () => {
  const play = new Playing(new Game(undefined, 1), CAREFUL);
  const keys = () => offers(play.g).map((o) => o.key);
  assert.ok(!keys().some((k) => ["manager", "move", "truck", "pass"].includes(k)));
});
