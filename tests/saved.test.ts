import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { beforeEach, test } from "node:test";
import { DAY_SECONDS } from "../src/sim/balance.ts";
import type { PolicyId } from "../src/sim/company.ts";
import { Game, SAVE_VERSION, type GameState, type Hen } from "../src/sim/game.ts";
import { readState, UPGRADES } from "../src/sim/saved.ts";

const KEY = "pecking-order.idle";
const kept = new Map<string, string>();
/** Keys there is no room for. */
const full = new Set<string>();
Object.defineProperty(globalThis, "localStorage", {
  configurable: true,
  value: {
    getItem: (key: string) => kept.get(key) ?? null,
    setItem: (key: string, value: string) => {
      if (full.has(key)) throw new Error("QuotaExceededError");
      kept.set(key, value);
    },
    removeItem: (key: string) => void kept.delete(key),
  },
});

type Store = typeof import("../src/save.ts");
let tabs = 0;
/** Each tab has its own copy of the page and shares the storage. */
const openTab = (): Promise<Store> => import(`../src/save.ts?tab=${++tabs}`) as Promise<Store>;
let store = await openTab();

beforeEach(async () => {
  kept.clear();
  full.clear();
  store = await openTab();
});

// Real offices, written by the versions they are named after.
const folder = new URL("saves/", import.meta.url);
const saves = readdirSync(folder).map((name) => ({ name, text: readFileSync(new URL(name, folder), "utf8") }));

function opened(found: ReturnType<Store["load"]>): { game: Game; at: number; fromBackup: boolean } {
  assert.ok(found && typeof found === "object", `did not open: ${String(found)}`);
  return { ...found.office, fromBackup: found.fromBackup };
}

function playOn(g: Game, seconds: number): void {
  for (let t = 0; t < seconds; t += 0.5) {
    g.step(0.5);
    g.events.length = 0;
    if (g.state.visit?.stage === "choose") g.handOver(g.suggestPayment());
  }
}

/** An office a few days in. */
function played(days: number): Game {
  const g = new Game(undefined, 5);
  while (g.state.day <= days) {
    playOn(g, 10);
    while (g.hire() || g.promote(1) || g.buy("coffee") || g.lease());
  }
  return g;
}

for (const { name, text } of saves) {
  test(`${name} still opens, with everything in it`, () => {
    const before = (JSON.parse(text) as { at: number; state: GameState }).state;
    const office = store.read(text);
    assert.ok(typeof office === "object", String(office));
    const after = office.game.state;
    assert.equal(after.version, SAVE_VERSION);
    for (const key of ["day", "clock", "eggs", "pods", "streak", "overtime", "roosters", "assets", "totals", "departed"] as const) {
      assert.deepEqual(after[key], before[key], key);
    }
    // Hens have learned to have more about them since. What they had, they still have.
    const plain = (hens: readonly Hen[]) => hens.map((h) => Object.assign({ trait: null, keeps: null, from: 0 }, h));
    assert.deepEqual(after.hens, plain(before.hens));
    assert.deepEqual(after.visit, before.visit && { ...before.visit, taken: plain(before.visit.taken) });
    assert.deepEqual(after.days, before.days ?? []);
    playOn(office.game, DAY_SECONDS * 3);
    assert.ok(office.game.state.day >= before.day + 2 && Number.isFinite(office.game.state.eggs));
  });
}

test("Every older version has a way up and a real save to prove it", () => {
  for (let v = 1; v < SAVE_VERSION; v++) {
    assert.ok(UPGRADES[v], `no step from version ${v}`);
    assert.ok(saves.some((s) => s.name.startsWith(`v${v}-`)), `no save from version ${v}`);
  }
});

/** Head office with one of everything there is to write down. */
function busy(): Game {
  const g = played(8);
  g.state.pods = 4;
  g.state.eggs = 1e12;
  while (g.hire());
  const s = structuredClone(g.state);
  s.company = {
    office: 5, shares: 60, policies: ["door", "faith"] satisfies PolicyId[], origin: 5,
    past: [{ office: 0, days: 40, laid: 2e7, lost: 45, shares: 2, brought: ["Mabel", "Dot", "Pip"] }],
  };
  s.hens[1]!.trait = "liked";
  s.hens[2]!.keeps = "Dot";
  s.hens[3]!.rank = 9;
  s.quiet = [1];
  s.slow[2] = 7;
  s.calls = [{ hen: s.hens[5]!.id, left: 4 }];
  s.noon = { held: 100, taken: 1, met: false };
  s.memo = { id: "course", hen: s.hens[4]!.id, name: null, eggs: 900, trait: "learner", rank: 0 };
  s.filed = ["bet", "cake"];
  s.today = { asks: 1.25, stop: 3, awake: true, tired: true, bet: 5000 };
  s.tomorrow = { ...s.today, asks: 0.65, stop: 0, bet: 0 };
  s.departed.unshift({ name: "Una", rank: 2, day: 3, to: "fox" }, { name: "Joan", rank: 0, day: 2, to: "agency" });
  const office = new Game(s);
  office.appoint(office.state.hens[7]!.id);
  office.handOverDays(true);
  office.state.managed = true;
  return office;
}

test("Everything about a late office is written down", () => {
  const { state } = busy();
  assert.deepEqual(readState(JSON.parse(JSON.stringify(state))), state);
});

test("Writing an office down and reading it back changes nothing", () => {
  const g = played(6);
  let visits = 0;
  for (let i = 0; i < 400; i++) {
    g.step(1.3);
    if (g.state.visit) visits++;
    assert.deepEqual(readState(JSON.parse(JSON.stringify(g.state))), g.state);
  }
  assert.ok(visits > 10);
});

test("A memo that makes no sense is dropped, and the office opens all the same", () => {
  const { state } = busy();
  const plain = { hen: null, name: null, eggs: 5, trait: null, rank: 0 };
  const quiet = state.hens.find((h) => h.trait !== "loud")!.id;
  const kinds = ["fox", "course", "cake", "noise", "agency"] as const;
  for (const memo of [...kinds.map((id) => ({ ...plain, id })), { ...plain, id: "fox" as const, hen: 99999 }, { ...plain, id: "noise" as const, hen: quiet, name: "Dot" }]) {
    const read = readState({ ...structuredClone(state), memo });
    assert.deepEqual(read, { ...state, memo: null }, memo.id);
  }
});

test("A damaged save is refused or still works, and never breaks the game", () => {
  for (const good of [JSON.parse(saves.find((s) => s.name === "v1-choosing.json")!.text).state as GameState, busy().state]) spoilAll(good);
  for (const text of ["", "not json", "null", "5", '"x"', "[]", "{}", '{"state":null}']) assert.equal(store.read(text), "unreadable", text);
});

function spoilAll(good: GameState): void {
  const junk = [undefined, null, "x", -7, 1e300, 0.5, true, [], {}];
  let refused = 0;
  let mended = 0;
  // Every value in the office, but only the first of each list.
  function spoil(path: (string | number)[], value: unknown): void {
    for (const bad of junk) {
      const state = structuredClone(good) as unknown;
      let at = state as Record<string | number, unknown>;
      for (const step of path.slice(0, -1)) at = at[step] as typeof at;
      at[path.at(-1)!] = bad;
      const read = readState(state);
      if (typeof read === "string") {
        refused++;
        continue;
      }
      mended++;
      const g = new Game(read);
      playOn(g, DAY_SECONDS + 60);
      assert.ok(Number.isFinite(g.state.eggs) && Number.isFinite(g.state.quota) && g.state.hens.length > 0, `${path.join(".")} = ${JSON.stringify(bad)}`);
    }
    if (typeof value !== "object" || value === null) return;
    for (const key of Array.isArray(value) ? [0] : Object.keys(value)) {
      if (key in value) spoil([...path, key], (value as Record<string | number, unknown>)[key]);
    }
  }
  for (const key of Object.keys(good)) spoil([key], good[key as keyof GameState]);
  assert.ok(refused > 200 && mended > 20, `${refused} refused, ${mended} mended`);

  const twins = structuredClone(good);
  twins.hens[1]!.desk = twins.hens[0]!.desk;
  assert.equal(readState(twins), "unreadable");
}

test("An office is kept from one visit to the next", (t) => {
  t.mock.timers.enable({ apis: ["Date"], now: 1e12 });
  assert.equal(store.load(), null);
  const g = played(3);
  assert.equal(store.save(g), "saved");
  t.mock.timers.tick(90_000);
  const again = opened(store.load());
  assert.deepEqual(again.game.state, g.state);
  assert.equal(again.at, 1e12);
  assert.equal(again.fromBackup, false);
});

test("If the save is damaged, the copy from the day before opens", async () => {
  const g = played(3);
  store.save(g);
  while (g.state.day < 6) playOn(g, 5);
  store.save(g);
  kept.set(KEY, kept.get(KEY)!.slice(0, 500));
  const damaged = kept.get(KEY);

  const found = opened((store = await openTab()).load());
  assert.equal(found.fromBackup, true);
  assert.equal(found.game.state.day, 4);
  assert.equal(kept.get(`${KEY}.damaged`), damaged);
  // From here on it is an ordinary office again.
  assert.equal(store.save(found.game), "saved");
  assert.equal(opened((await openTab()).load()).fromBackup, false);
});

test("An office that keeps breaking the game can be put aside for yesterday's copy", async () => {
  store.clear();
  const g = played(3);
  store.save(g);
  while (g.state.day < 6) playOn(g, 5);
  store.save(g);
  // Coming back in and saving again must not write over the copy with the office that is broken.
  const tab = await openTab();
  const again = opened(tab.load());
  playOn(again.game, 1);
  assert.equal(tab.save(again.game), "saved");
  const spare = tab.spareDay();
  assert.ok(spare !== null && spare < 6, `the copy is from day ${spare}`);
  const bad = kept.get(KEY);
  tab.replaceBroken("spare");
  assert.equal(kept.get(`${KEY}.damaged`), bad);
  // The tab that broke cannot put its office back on the way out.
  assert.equal(tab.save(again.game), "elsewhere");
  const next = await openTab();
  assert.equal(opened(next.load()).game.state.day, spare);
  // It has a copy of its own now, but one from the same day is no way out.
  next.save(new Game(JSON.parse(kept.get(KEY)!).state));
  assert.ok(kept.has(`${KEY}.backup`));
  assert.equal(next.spareDay(), null);
  next.replaceBroken("nothing");
  assert.equal((await openTab()).load(), null);
});

test("With no good copy the player is told, and what is there is not thrown away", () => {
  kept.set(KEY, "{");
  assert.equal(store.load(), "unreadable");
  assert.equal(kept.get(KEY), "{");
  store.clear();
  assert.equal(store.save(new Game()), "saved");
  assert.equal(kept.get(`${KEY}.damaged`), "{");
});

test("An older office is upgraded, and the original is put aside", () => {
  const { text } = saves.find((s) => s.name === "v1-before-records.json")!;
  kept.set(KEY, text);
  const { game } = opened(store.load());
  assert.equal(store.save(game), "saved");
  assert.equal((JSON.parse(kept.get(KEY)!) as { state: GameState }).state.version, SAVE_VERSION);
  assert.equal(kept.get(`${KEY}.before`), text);
});

test("An office from a newer version is left exactly as it is", () => {
  const text = JSON.stringify({ at: 1, state: { version: SAVE_VERSION + 1, something: "new" } });
  kept.set(KEY, text);
  assert.equal(store.load(), "newer");
  assert.deepEqual([...kept], [[KEY, text]]);
});

test("A forgotten tab cannot save over a newer office", async () => {
  store.save(played(2));
  const old = await openTab();
  const stale = opened(old.load()).game;
  const current = await openTab();
  const g = opened(current.load()).game;
  while (g.state.day < 9) playOn(g, 5);
  assert.equal(current.save(g), "saved");

  assert.equal(old.isOurs(), false);
  assert.equal(old.save(stale), "elsewhere");
  assert.equal(opened((await openTab()).load()).game.state.day, 9);
  assert.equal(current.save(g), "saved");
});

test("No room for the spare copy does not stop the save", () => {
  const g = played(2);
  store.save(g);
  full.add(`${KEY}.backup`);
  while (g.state.day < 5) playOn(g, 5);
  assert.equal(store.save(g), "saved");
  assert.equal(opened(store.load()).game.state.day, 5);
  full.add(KEY);
  assert.equal(store.save(g), "failed");
});

test("A closed office is gone, copy and all", () => {
  const g = played(2);
  store.save(g);
  while (g.state.day < 5) playOn(g, 5);
  store.save(g);
  store.clear();
  assert.equal(store.load(), null);
  assert.equal(kept.size, 0);
});
