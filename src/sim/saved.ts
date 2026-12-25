// Reads an office that was written down earlier, by this version or an older one.
// It may be damaged, or not an office at all, so nothing is taken on trust.

import * as B from "./balance.ts";
import { LAST_OFFICE, POLICIES, catalogueIn, topRankIn } from "./company.ts";
import { MANAGER_DESK, SAVE_VERSION, usual, type Company, type GameState, type Hen, type Terms, type Visit, type VisitStage } from "./game.ts";
import { MEMOS, type Memo } from "./memos.ts";
import { TRAITS } from "./traits.ts";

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
  // Offices from before the manager, the traits and moving. Everyone in them is
  // ordinary, and the company has never been anywhere else.
  2: (s) => {
    const plain = (x: unknown) => Object.assign(record(x), { trait: null, keeps: null, from: 0 });
    list(s.hens).forEach(plain);
    if (s.visit) list(record(s.visit).taken).forEach(plain);
    Object.assign(s, {
      company: { office: 0, shares: 0, policies: [], origin: s.seed, past: [] },
      manager: null,
      managed: false,
      handed: false,
      next: null,
      names: s.nextHen,
      quiet: [],
      noon: null,
      calls: [],
      slow: [0, 0, 0, 0, 0, 0],
      trained: false,
      letGo: false,
      moving: null,
      truck: false,
    });
  },
  // Offices from before the later ones had equipment of their own. Nothing in them
  // changes, but an older version would throw the new things away without a word.
  3: () => {},
  // Offices from before the memos.
  4: (s) => {
    Object.assign(s, { memo: null, memoDue: -1, memoDay: 0, filed: [], today: usual(), tomorrow: usual() });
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

/** Whether there is somebody here for it to be about, and everything the paper says. */
function stands({ id, hen, name, trait }: Memo, hens: readonly Hen[]): boolean {
  const her = hens.find((h) => h.id === hen);
  if (hen !== null && !her) return false;
  switch (id) {
    case "fox": return her !== undefined;
    case "agency": return name !== null && trait !== null;
    case "course": return her !== undefined && trait !== null;
    case "cake": return her !== undefined && name !== null;
    case "noise": return her?.trait === "loud" && name !== null;
    default: return true;
  }
}

const STAGES: readonly VisitStage[] = ["wait", "arrive", "count", "choose", "load", "leave", "gone", "nobody"];

function office(s: Loose): GameState {
  const pods = whole(s.pods, 1, B.MAX_PODS);
  const firm = company(record(s.company));
  const top = topRankIn(firm.office);
  const hens = list(s.hens).map((x) => hen(x, top));
  const manager = s.manager === null ? null : hen(s.manager, top);
  const moving = s.moving === null ? null : agreement(record(s.moving));
  const now = s.visit === null ? null : visit(record(s.visit), top, moving !== null);
  const desks = pods * B.DESKS_PER_POD;
  const everyone = manager ? [...hens, manager] : hens;
  const asked = s.memo === null ? null : memo(record(s.memo), top);
  if (!hens.length || !different(everyone.map((h) => h.id)) || !different(everyone.map((h) => h.desk))) throw new Error("hens");
  // On moving day the ones who are coming have already got up, whatever desk they had.
  if (now?.stage !== "gone" && now?.stage !== "load" && hens.some((h) => h.desk < 0 || h.desk >= desks)) throw new Error("desks");
  if (manager && manager.desk !== MANAGER_DESK) throw new Error("manager");
  if (moving && (!now || moving.keep.some((id) => !everyone.some((h) => h.id === id)))) throw new Error("moving");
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
    assets: Object.fromEntries(catalogueIn(firm.office).filter((a) => assets[a.id] === true).map((a) => [a.id, true])),
    overtime: amount(s.overtime),
    golden: amount(s.golden),
    phone: amount(s.phone),
    phoneDue: amount(s.phoneDue, -1),
    visit: now,
    nextHen: Math.max(whole(s.nextHen), ...everyone.map((h) => h.id + 1)),
    totals: {
      laid: amount(totals.laid),
      met: whole(totals.met),
      missed: whole(totals.missed),
      lost: whole(totals.lost),
      bestStreak: whole(totals.bestStreak),
    },
    departed: list(s.departed).map((x) => {
      const d = record(x);
      return { name: words(d.name), rank: whole(d.rank, 0, top), day: whole(d.day), ...(d.to === "fox" || d.to === "agency" ? { to: d.to } : {}) };
    }),
    days: list(s.days).map((x) => {
      const d = record(x);
      return { day: whole(d.day), quota: amount(d.quota), held: amount(d.held), taken: whole(d.taken) };
    }),
    seed: whole(s.seed) >>> 0 || 1,
    company: firm,
    manager,
    managed: manager !== null && s.managed === true,
    handed: manager !== null && s.handed === true,
    next: s.next === null ? null : { name: words(record(s.next).name), trait: oneOf(TRAITS, record(s.next).trait) },
    names: whole(s.names),
    quiet: list(s.quiet).map((pod) => whole(pod, 0, B.MAX_PODS - 1)),
    noon: s.noon === null ? null : { held: amount(record(s.noon).held), taken: whole(record(s.noon).taken), met: record(s.noon).met === true },
    calls: list(s.calls).map((x) => ({ hen: whole(record(x).hen), left: amount(record(x).left) })),
    slow: Array.from({ length: B.MAX_PODS }, (_, pod) => amount(list(s.slow)[pod] ?? 0)),
    trained: s.trained === true,
    letGo: s.letGo === true,
    moving,
    truck: s.truck === true,
    // One that makes no sense is no reason to turn the office away. It would have lapsed by itself.
    memo: asked && stands(asked, hens) ? asked : null,
    memoDue: amount(s.memoDue, -1),
    memoDay: whole(s.memoDay),
    filed: list(s.filed).map((id) => oneOf(MEMOS, id)!),
    today: terms(record(s.today)),
    tomorrow: terms(record(s.tomorrow)),
  };
}

function memo(m: Loose, top: number): Memo {
  const id = oneOf(MEMOS, m.id);
  if (!id) throw new Error("memo");
  return {
    id,
    hen: m.hen === null ? null : whole(m.hen),
    name: m.name === null ? null : words(m.name),
    eggs: amount(m.eggs),
    trait: oneOf(TRAITS, m.trait),
    rank: whole(m.rank, 0, top),
  };
}

function terms(t: Loose): Terms {
  // Nothing is ever agreed that comes near these.
  return { asks: amount(t.asks, 0.25, 4), stop: amount(t.stop, 0, B.DAY_SECONDS), awake: t.awake === true, tired: t.tired === true, bet: amount(t.bet) };
}

function company(c: Loose): Company {
  return {
    office: whole(c.office, 0, LAST_OFFICE),
    shares: whole(c.shares),
    policies: policies(c.policies),
    origin: whole(c.origin),
    past: list(c.past).map((x) => {
      const p = record(x);
      return {
        office: whole(p.office, 0, LAST_OFFICE), days: whole(p.days), laid: amount(p.laid), lost: whole(p.lost), shares: whole(p.shares), brought: list(p.brought).map(words),
      };
    }),
  };
}

function policies(x: unknown): Company["policies"] {
  const all = list(x).map((id) => oneOf(POLICIES, id)!);
  if (new Set(all).size !== all.length) throw new Error("policies");
  return all;
}

function agreement(m: Loose): NonNullable<GameState["moving"]> {
  return { keep: list(m.keep).map((id) => whole(id)), policy: oneOf(POLICIES, m.policy)! };
}

function hen(x: unknown, top: number): Hen {
  const h = record(x);
  return {
    id: whole(h.id),
    name: words(h.name),
    rank: whole(h.rank, 0, top),
    dawnRank: whole(h.dawnRank, -1, top),
    desk: whole(h.desk, MANAGER_DESK),
    lay: amount(h.lay),
    nap: amount(h.nap),
    pokeWait: amount(h.pokeWait),
    laid: amount(h.laid),
    days: whole(h.days),
    trait: oneOf(TRAITS, h.trait),
    keeps: h.keeps === null ? null : words(h.keeps),
    from: whole(h.from, 0, LAST_OFFICE),
  };
}

function visit(v: Loose, top: number, moving: boolean): Visit {
  const stage = STAGES.find((name) => name === v.stage);
  const shortfall = amount(v.shortfall);
  // He never asks anyone to choose when nothing is owed.
  if (!stage || (stage === "choose" && shortfall === 0)) throw new Error("stage");
  // Nobody would ever come for an empty office that was not moving.
  if (stage === "gone" && !moving) throw new Error("gone");
  return {
    stage,
    left: amount(v.left),
    quota: amount(v.quota),
    paid: amount(v.paid),
    shortfall,
    picked: list(v.picked).map((id) => whole(id)),
    taken: list(v.taken).map((x) => hen(x, top)),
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

/** Null, or the name of something there really is. */
function oneOf<T extends string>(all: readonly { id: T }[], x: unknown): T | null {
  if (x === null) return null;
  const found = all.find((a) => a.id === x);
  if (!found) throw new Error("no such thing");
  return found.id;
}

function different(all: readonly number[]): boolean {
  return new Set(all).size === all.length;
}
