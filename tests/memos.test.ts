// A memo is a question with two fair answers. No never changes anything, yes does
// what the paper says, and what was agreed about today is over tomorrow.

import assert from "node:assert/strict";
import { test } from "node:test";
import * as B from "../src/sim/balance.ts";
import { Game, NAME_LENGTH, type GameEvent, type Hen } from "../src/sim/game.ts";
import { readState } from "../src/sim/saved.ts";
import { COURSES, MEMOS, type Memo, type MemoId } from "../src/sim/memos.ts";
import { CASUAL, Playing } from "../scripts/players.ts";

const PLAIN = { hen: null, name: null, eggs: 0, trait: null, rank: 0 } as const;

/** Sixteen officers with no traits, early on a day when nothing else will happen. */
function office(memo?: Partial<Memo> & { id: MemoId }, change?: (g: Game) => void): Game {
  const g = new Game(undefined, 3);
  g.state.pods = 2;
  g.state.eggs = 1e9;
  while (g.state.hens.length < 16) assert.ok(g.hire());
  for (const h of g.state.hens) Object.assign(h, { trait: null, rank: 1, dawnRank: 1, days: 5, nap: 0 });
  Object.assign(g.state, { eggs: 5000, quota: 2000, day: 6, clock: 100, memoDue: -1 });
  if (memo) g.state.memo = { ...PLAIN, ...memo };
  change?.(g);
  g.events.length = 0;
  return new Game(structuredClone(g.state));
}
const at = (g: Game, desk: number): Hen => g.state.hens.find((h) => h.desk === desk)!;
const said = (g: Game, type: GameEvent["type"]) => g.events.filter((e) => e.type === type);

/** Plays on, with eggs for the farmer, until this day has started. */
function until(g: Game, day: number, eggs = 1e7): void {
  for (let i = 0; i < 20000 && (g.state.day < day || g.state.visit); i++) {
    if (g.state.visit) g.state.eggs = Math.max(g.state.eggs, eggs);
    g.step(0.5);
  }
  assert.equal(g.state.day, day);
  assert.equal(g.state.visit, null);
}

test("No changes nothing but the paper being gone, whatever it was about", () => {
  for (const { id } of MEMOS) {
    const g = office({ id, hen: at(office(), 3).id, name: "Nobody", eggs: 100, trait: "loud", rank: 1 });
    const before = structuredClone(g.state);
    assert.ok(g.answerMemo(false));
    assert.deepEqual(g.state, { ...before, memo: null }, id);
    assert.equal(g.answerMemo(false), false, "only once");
  }
});

test("The fox pays, and she is gone at once, without the farmer having taken anybody", () => {
  const g = office({ id: "fox", eggs: 700 }, (g) => (g.state.memo!.hen = at(g, 3).id));
  const { name, id } = at(g, 3);
  assert.equal(g.memoPrice, 0);
  assert.ok(g.answerMemo(true));
  assert.equal(g.state.eggs, 5700);
  assert.equal(g.hen(id), undefined);
  assert.equal(g.state.hens.length, 15);
  assert.equal(g.state.totals.lost, 0);
  assert.deepEqual(g.state.departed[0], { name, rank: 1, day: 6, to: "fox" });
  assert.deepEqual(said(g, "left"), [{ type: "left", hen: id, desk: 3, name, to: "fox" }]);
});

test("Somebody well liked is missed, wherever she has gone", () => {
  const g = office({ id: "fox", eggs: 700 }, (g) => {
    at(g, 3).trait = "liked";
    g.state.memo!.hen = at(g, 3).id;
  });
  g.answerMemo(true);
  assert.deepEqual(g.state.quiet, [0]);
});

test("The agency's hen comes with her rank and her catch, to a free desk or to somebody's", () => {
  const free = office({ id: "agency", name: "Philippa", eggs: 900, trait: "loud", rank: 2 }, (g) => (g.state.pods = 3));
  assert.ok(free.answerMemo(true));
  assert.equal(free.state.hens.length, 17);
  const her = free.state.hens.at(-1)!;
  assert.deepEqual([her.name, her.trait, her.rank, free.state.eggs], ["Philippa", "loud", 2, 4100]);

  const full = office({ id: "agency", name: "Philippa", eggs: 900, trait: "loud", rank: 2 }, (g) => (g.state.memo!.hen = at(g, 5).id));
  const out = at(full, 5).name;
  assert.ok(full.answerMemo(true));
  assert.equal(full.state.hens.length, 16);
  assert.equal(at(full, 5).name, "Philippa");
  assert.deepEqual(full.state.departed[0], { name: out, rank: 1, day: 6, to: "agency" });
});

test("Yes takes a desk and the eggs, and until there are both it says which is missing", () => {
  const full = office({ id: "agency", name: "Philippa", eggs: 900, trait: "loud", rank: 2 });
  assert.equal(full.memoBlocked, "desks");
  const poor = office({ id: "course", eggs: 6000, trait: "loud" }, (g) => (g.state.memo!.hen = at(g, 3).id));
  assert.equal(poor.memoBlocked, "eggs");
  for (const g of [full, poor]) {
    const before = structuredClone(g.state);
    assert.equal(g.answerMemo(true), false);
    assert.deepEqual(g.state, before);
    assert.ok(g.answerMemo(false));
  }
});

test("A course makes something of her for good, and a word makes her stop", () => {
  for (const trait of Object.keys(COURSES) as (keyof typeof COURSES)[]) {
    const g = office({ id: "course", eggs: 400, trait }, (g) => (g.state.memo!.hen = at(g, 3).id));
    const lays = g.henRate(at(g, 3));
    g.answerMemo(true);
    assert.equal(at(g, 3).trait, trait);
    assert.equal(g.state.eggs, 4600);
    assert.ok(g.henRate(at(g, 3)) >= lays, trait);
    until(g, 8);
    assert.equal(at(g, 3).trait, trait);
  }
  const g = office({ id: "noise", name: "Dot" }, (g) => {
    at(g, 3).trait = "loud";
    g.state.memo!.hen = at(g, 3).id;
  });
  const [lays, near] = [g.henRate(at(g, 3)), g.uptime(at(g, 2))];
  g.answerMemo(true);
  assert.equal(at(g, 3).trait, null);
  assert.ok(g.henRate(at(g, 3)) < lays);
  assert.ok(g.uptime(at(g, 2)) > near);
});

test("Cake stops everybody for a moment, and keeps them awake for the day", () => {
  const g = office({ id: "cake", name: "Dot" }, (g) => {
    g.state.memo!.hen = at(g, 3).id;
    at(g, 4).nap = 5;
  });
  const { projected } = g;
  g.answerMemo(true);
  assert.equal(at(g, 4).nap, 0);
  assert.ok(g.projected < projected + g.rate * B.DAY_SECONDS);
  g.step(1);
  assert.equal(said(g, "lay").length, 0);
  const { eggs } = g.state;
  for (let t = 1; t < B.CAKE_STOPS - 1; t++) g.step(1);
  assert.equal(g.state.eggs, eggs);
  let naps = 0;
  while (!g.state.visit) {
    g.step(0.5);
    naps += said(g, "nap").length;
    g.events.length = 0;
  }
  assert.ok(g.state.eggs > eggs);
  assert.equal(naps, 0);
  until(g, 7);
  assert.equal(g.state.today.awake, false);
});

test("Staying late is paid tomorrow, and slept off tomorrow, and that is the end of it", () => {
  const g = office({ id: "late", eggs: 800 });
  const usual = g.uptime(at(g, 3));
  g.answerMemo(true);
  assert.equal(g.state.eggs, 5000);
  assert.equal(g.uptime(at(g, 3)), usual);
  until(g, 7);
  assert.ok(g.state.today.tired);
  assert.ok(g.uptime(at(g, 3)) < usual);
  until(g, 8);
  assert.equal(g.state.today.tired, false);
  assert.equal(g.uptime(at(g, 3)), usual);
});

/** What he asks for tomorrow and the day after, if today goes like this. */
function asked(change?: (g: Game) => void): { today: number; tomorrow: number; after: number } {
  const g = office(undefined, change);
  if (g.state.memo) assert.ok(g.answerMemo(true));
  const today = g.due.amount;
  until(g, 7);
  const tomorrow = g.state.quota;
  // The same the day after, whatever was laid in the meantime.
  until(g, 8);
  return { today, tomorrow, after: g.state.quota };
}

test("More today is less tomorrow, and the other way round, and then he is back to normal", () => {
  const plain = asked();
  for (const [id, terms] of [["sooner", B.SOONER], ["later", B.LATER]] as const) {
    const now = asked((g) => (g.state.memo = { ...PLAIN, id, eggs: g.tidy(2000 * terms.today) }));
    assert.equal(now.today, 2000 * terms.today);
    assert.ok(Math.abs(now.tomorrow / plain.tomorrow - terms.tomorrow) < 0.06, `${id}: ${plain.tomorrow}, ${now.tomorrow}`);
    assert.ok(Math.abs(now.after / plain.after - 1) < 0.06, `${id}: ${plain.after}, ${now.after}`);
  }
});

test("A bet is settled when he looks in the tank, either way", () => {
  const plain = asked();
  const bet = (stake: number) => asked((g) => (g.state.memo = { ...PLAIN, id: "bet", eggs: stake }));
  assert.ok(Math.abs(bet(2400).tomorrow / plain.tomorrow - B.BET.won) < 0.06);
  assert.ok(Math.abs(bet(1e12).tomorrow / plain.tomorrow - B.BET.lost) < 0.06);

  for (const [stake, type] of [[2400, "betWon"], [1e12, "betLost"]] as const) {
    const g = office({ id: "bet", eggs: stake });
    g.answerMemo(true);
    while (!g.state.visit) g.step(0.5);
    assert.equal(said(g, type).length, 1);
    assert.equal(g.state.today.bet, 0);
  }
});

test("What was agreed survives closing the game", () => {
  for (const id of ["sooner", "later", "bet", "cake", "late"] as const) {
    const g = office({ id, eggs: 2400, name: "Dot" }, (g) => (g.state.memo!.hen = id === "cake" ? at(g, 3).id : null));
    g.answerMemo(true);
    g.step(1);
    const read = readState(JSON.parse(JSON.stringify(g.state)));
    assert.ok(typeof read !== "string");
    assert.deepEqual(new Game(read).state, g.state, id);
  }
});

test("It lapses when he comes, and nobody is worse off", () => {
  const g = office({ id: "sooner", eggs: 2500 });
  while (!g.state.visit) g.step(0.5);
  assert.equal(g.state.memo, null);
  assert.equal(said(g, "memoGone").length, 1);
  assert.equal(g.state.quota, 2000);
  assert.equal(g.answerMemo(true), false);
});

test("Memos come every few days, about different things, and never before the third", () => {
  const seen = new Map<MemoId, number>();
  let days = 0;
  for (let seed = 1; seed <= 6; seed++) {
    const play = new Playing(new Game(undefined, seed), { ...CASUAL, reply: () => false });
    const { g } = play;
    const last: MemoId[] = [];
    while (g.state.day < 45) {
      play.step();
      for (const e of g.events) {
        if (e.type !== "memo") continue;
        assert.ok(g.state.day >= B.MEMO_FROM);
        assert.ok(g.state.clock > B.NOON, "before noon");
        assert.ok(!last.slice(-B.MEMOS_KEPT).includes(e.id), "not again so soon");
        last.push(e.id);
        seen.set(e.id, (seen.get(e.id) ?? 0) + 1);
      }
      g.events.length = 0;
    }
    days += 45;
  }
  const all = [...seen.values()].reduce((a, b) => a + b, 0);
  assert.ok(all / days > 0.25 && all / days < 0.42, `${all} in ${days} days`);
  assert.equal(seen.size, MEMOS.length, [...seen.keys()].join(", "));
});

test("Whoever runs the days deals with hers, and nobody writes to an empty office", () => {
  const g = office(undefined, (g) => Object.assign(g.state, { eggs: 1e12, pods: B.MANAGER_PODS }));
  assert.ok(g.appoint(at(g, 3).id));
  g.handOverDays(true);
  until(g, 7);
  assert.ok(g.state.managed);
  g.events.length = 0;
  until(g, 25);
  assert.equal(said(g, "memo").length, 0);
});

test("A hen can be called something else, but not nothing, and not the same as another", () => {
  const g = office();
  const [one, two] = [at(g, 3), at(g, 4)];
  assert.ok(g.rename(one.id, "  Big   Bertha "));
  assert.equal(one.name, "Big Bertha");
  assert.deepEqual(said(g, "name"), [{ type: "name", hen: one.id }]);
  assert.equal(g.rename(two.id, "big bertha"), false);
  assert.equal(g.rename(two.id, "   "), false);
  assert.equal(g.rename(one.id, "Big Bertha"), false, "that is her name already");
  assert.ok(g.rename(one.id, "big bertha"), "but it can be spelt differently");
  assert.ok(g.rename(two.id, "x".repeat(50)));
  assert.equal(two.name.length, NAME_LENGTH);
  const read = readState(JSON.parse(JSON.stringify(g.state)));
  assert.ok(typeof read !== "string");
  assert.equal(read.hens.find((h) => h.id === one.id)!.name, "big bertha");
});
