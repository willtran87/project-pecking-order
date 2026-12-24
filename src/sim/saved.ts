// Reads an office that was written down earlier, by this version or an older one.
// It may be damaged, or not an office at all, so nothing is taken on trust.

import * as B from "./balance.ts";
import { SAVE_VERSION, type GameState, type Hen, type Visit, type VisitStage } from "./game.ts";

type Loose = Record<string, unknown>;

/**
 * UPGRADES[n] turns a save from version n into version n + 1. When a change to
 * GameState would stop older saves opening, raise SAVE_VERSION, add a step here
 * and keep a real save from before the change in tests/saves. Never edit a step
 * that has gone live.
 */
export const UPGRADES: Readonly<Record<number, (s: Loose) => void>> = {
  // Offices from before the days were written down.
  1: (s) => {
    s.days ??= [];
  },
};

export type Problem = "unreadable" | "newer";

export function readState(raw: unknown): GameState | Problem {
  try {
    const s = structuredClone(record(raw));
    const version = whole(s.version, 1);
    if (version > SAVE_VERSION) return "newer";
    for (let v = version; v < SAVE_VERSION; v++) UPGRADES[v]!(s);
    return office(s);
  } catch {
    return "unreadable";
  }
}

const STAGES: readonly VisitStage[] = ["arrive", "count", "choose", "load", "leave"];

function office(s: Loose): GameState {
  const pods = whole(s.pods, 1, B.MAX_PODS);
  const hens = list(s.hens).map(hen);
  const desks = pods * B.DESKS_PER_POD;
  if (!hens.length || !different(hens.map((h) => h.id)) || !different(hens.map((h) => h.desk))) throw new Error("hens");
  if (hens.some((h) => h.desk >= desks)) throw new Error("desks");
  const roosters = list(s.roosters);
  const assets = record(s.assets);
  const totals = record(s.totals);
  return {
    version: SAVE_VERSION,
    day: whole(s.day, 1),
    clock: amount(s.clock, 0, B.DAY_SECONDS),
    eggs: amount(s.eggs),
    quota: amount(s.quota),
    streak: whole(s.streak),
    hens,
    pods,
    roosters: Array.from({ length: B.MAX_PODS }, (_, i) => roosters[i] === true),
    assets: Object.fromEntries(B.ASSETS.filter((a) => assets[a.id] === true).map((a) => [a.id, true])),
    overtime: amount(s.overtime),
    golden: amount(s.golden),
    phone: amount(s.phone),
    phoneDue: amount(s.phoneDue, -1),
    visit: s.visit === null ? null : visit(record(s.visit)),
    nextHen: Math.max(whole(s.nextHen), ...hens.map((h) => h.id + 1)),
    totals: {
      laid: amount(totals.laid),
      met: whole(totals.met),
      missed: whole(totals.missed),
      lost: whole(totals.lost),
      bestStreak: whole(totals.bestStreak),
    },
    departed: list(s.departed).map((x) => {
      const d = record(x);
      return { name: words(d.name), rank: whole(d.rank, 0, B.TOP_RANK), day: whole(d.day) };
    }),
    days: list(s.days).map((x) => {
      const d = record(x);
      return { day: whole(d.day), quota: amount(d.quota), held: amount(d.held), taken: whole(d.taken) };
    }),
    seed: whole(s.seed) >>> 0 || 1,
  };
}

function hen(x: unknown): Hen {
  const h = record(x);
  return {
    id: whole(h.id),
    name: words(h.name),
    rank: whole(h.rank, 0, B.TOP_RANK),
    dawnRank: whole(h.dawnRank, -1, B.TOP_RANK),
    desk: whole(h.desk),
    lay: amount(h.lay),
    nap: amount(h.nap),
    pokeWait: amount(h.pokeWait),
    laid: amount(h.laid),
    days: whole(h.days),
  };
}

function visit(v: Loose): Visit {
  const stage = STAGES.find((name) => name === v.stage);
  const shortfall = amount(v.shortfall);
  // He never asks anyone to choose when nothing is owed.
  if (!stage || (stage === "choose" && shortfall === 0)) throw new Error("stage");
  return {
    stage,
    left: amount(v.left),
    quota: amount(v.quota),
    paid: amount(v.paid),
    shortfall,
    picked: list(v.picked).map((id) => whole(id)),
    taken: list(v.taken).map(hen),
    nextQuota: amount(v.nextQuota),
  };
}

// ---- What a value has to be ----------------------------------------------

function record(x: unknown): Loose {
  if (typeof x !== "object" || x === null || Array.isArray(x)) throw new Error("not a record");
  return x as Loose;
}

function list(x: unknown): unknown[] {
  if (!Array.isArray(x)) throw new Error("not a list");
  return x;
}

function words(x: unknown): string {
  if (typeof x !== "string") throw new Error("not words");
  return x.slice(0, 40);
}

/** Something measured. A little out of range is put right. */
function amount(x: unknown, min = 0, max = Number.MAX_VALUE): number {
  if (typeof x !== "number" || !Number.isFinite(x)) throw new Error("not a number");
  return Math.min(max, Math.max(min, x));
}

/** Something counted, or a place in a list. Out of range means damage. */
function whole(x: unknown, min = 0, max = Number.MAX_SAFE_INTEGER): number {
  if (typeof x !== "number" || !Number.isSafeInteger(x) || x < min || x > max) throw new Error("not a whole number");
  return x;
}

function different(all: readonly number[]): boolean {
  return new Set(all).size === all.length;
}
