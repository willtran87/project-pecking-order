// What the shop can sell right now, and what buying it would do to today.

import * as B from "./balance.ts";
import type { AssetId } from "./balance.ts";
import * as C from "./company.ts";
import { podOf, type Game, type Hen } from "./game.ts";
import { traitOf, type Where } from "./traits.ts";

/** Something the player has to think about first, on a page of its own. */
export type Question = "manager" | "move";

export interface Offer {
  key: string;
  group: "flock" | "office";
  title: string;
  detail: string;
  /** null = sold out. */
  price: number | null;
  /** Why it cannot be bought even with the eggs. */
  blocked: string | null;
  /** Extra eggs we expect from it in the next `seconds` of today. */
  brings: (seconds: number) => number;
  owned: string;
  /** Not a purchase: it opens this page, and `word` is on the button. */
  asks?: Question;
  word?: string;
  asset?: AssetId;
  rank?: number;
  buy: () => boolean;
}

export type Outlook =
  | { kind: "pays" }
  | { kind: "fine" }
  /** Buying this means missing the target by about this much. If it was going to be
   *  missed anyway, `more` is how much of that is this. */
  | { kind: "short"; by: number; more: number | null };

export function offers(g: Game): Offer[] {
  const s = g.state;
  const list: Offer[] = [];
  const full = s.hens.length >= g.desks;
  const none = () => 0;

  // The desk she would get decides who is near her. What she is like is a surprise,
  // unless the company interviews.
  const known = g.agreed("interviews");
  const next: Hen = {
    id: -1, name: s.next!.name, rank: 0, dawnRank: -1, desk: full ? 0 : g.freeDesk, lay: 0, nap: 0, pokeWait: 0, laid: 0, days: 0,
    trait: known ? s.next!.trait : null, keeps: null, from: s.company.office,
  };
  const like = traitOf(next);

  list.push({
    key: "hire",
    group: "flock",
    title: known ? `Hire ${next.name}` : "Hire an intern",
    detail: known ? `${like ? `${like.name}. ` : ""}Lays ${rate(g.henRate(next))}` : `Lays ${rate(g.henRate(next))}`,
    price: g.hirePrice,
    blocked: full ? "Every desk is taken" : null,
    // Nobody says she is loud until she has started, so this allows for it.
    brings: (seconds) => Math.min(g.adds(next, seconds), known ? Infinity : g.adds({ ...next, trait: "loud" }, seconds)),
    owned: `${s.hens.length} of ${g.desks} desks`,
    rank: 0,
    buy: () => g.hire(),
  });
  if (g.passPrice !== null) {
    list.push({
      key: "pass",
      group: "flock",
      title: "See somebody else",
      detail: like ? `${next.name}: ${like.effect(where(g, "her department")).toLowerCase()}` : `${next.name} is ordinary`,
      price: g.passPrice,
      blocked: null,
      brings: none,
      owned: "",
      rank: 0,
      buy: () => g.passOver(),
    });
  }

  const highest = s.hens.reduce((top, h) => Math.max(top, h.rank), 0);
  for (let r = 1; r <= Math.min(g.topRank, highest + 1); r++) {
    const def = B.RANKS[r]!;
    const below = B.RANKS[r - 1]!;
    const hen = g.candidate(r);
    const count = s.hens.filter((h) => h.rank === r).length;
    list.push({
      key: `rank-${r}`,
      group: "flock",
      title: hen ? `Promote ${hen.name} to ${def.name.toLowerCase()}` : `Promote to ${def.name.toLowerCase()}`,
      detail: hen
        ? `Lays ${rate(g.henRate(hen, r))}, up from ${rate(g.henRate(hen))}`
        : `Lays ${rate(def.rate * g.multiplier)}, up from ${rate(below.rate * g.multiplier)}`,
      price: g.promotePrice(r, hen),
      blocked: hen ? null : `No ${below.plural.toLowerCase()} to promote`,
      brings: hen ? (seconds) => (g.henRate(hen, r) - g.henRate(hen)) * g.uptime(hen) * g.working(podOf(hen), seconds) + g.expected(seconds) * g.example(r) : none,
      owned: count > 0 ? `Have ${count}` : "",
      rank: r,
      buy: () => g.promote(r),
    });
  }

  if (g.canHaveManager) {
    const her = s.manager;
    list.push({
      key: "manager",
      group: "flock",
      title: her ? `${her.name}, office manager` : "Choose an office manager",
      detail: !her
        ? "She stops laying, and runs the office while you are away"
        : s.handed
          ? "She runs the days. The farmer asks for less on those"
          : "You run the days. She does while you are away",
      price: 0,
      blocked: null,
      brings: none,
      owned: "",
      asks: "manager",
      word: her ? "Ask her" : "Choose",
      buy: () => false,
    });
  }

  list.push({
    key: "lease",
    group: "office",
    title: "Open a department",
    detail: `Room for ${B.DESKS_PER_POD} more desks`,
    price: g.podPrice,
    blocked: null,
    brings: none,
    owned: `${s.pods} of ${B.MAX_PODS}`,
    buy: () => g.lease(),
  });

  const bossPod = g.roosterPod;
  /** What it does for each hen to lay more, and to be woken sooner. */
  const watched = bossPod === null ? 0 : s.hens.filter((h) => podOf(h) === bossPod).reduce((n, h) => {
    const { every } = g.naps(h);
    return n + g.henRate(h) * ((1 + g.roosterBonus) * (every === Infinity ? 1 : every / (every + B.ROOSTER_WAKES_AFTER)) - g.uptime(h));
  }, 0);
  const roosters = s.roosters.filter(Boolean).length;
  list.push({
    key: "rooster",
    group: "office",
    title: "Hire a rooster",
    detail: `Wakes one department and makes it lay ${Math.round(g.roosterBonus * 100)}% more. Lays nothing`,
    price: roosters === B.MAX_PODS ? null : (g.roosterPrice ?? B.ROOSTER_PRICES[roosters]!),
    blocked: bossPod === null && roosters < B.MAX_PODS ? "Every department has one" : null,
    brings: bossPod === null ? none : (seconds) => watched * g.working(bossPod, seconds),
    owned: `${roosters} of ${s.pods}`,
    buy: () => g.hireRooster(),
  });

  /** Eggs, at once, from having bought this. Whatever does something else brings nothing by itself. */
  const from = (id: AssetId) => (seconds: number) =>
    id === "nest" ? (g.expected(seconds) * B.GOLDEN_SECONDS) / (B.GOLDEN_EVERY + B.GOLDEN_LASTS / 2) : g.with(id, () => g.expected(seconds)) - g.expected(seconds);
  for (const a of g.catalogue) {
    const owned = g.has(a.id);
    list.push({
      key: a.id,
      group: "office",
      title: a.name,
      detail: a.effect,
      price: owned ? null : g.assetPrice(a.id),
      blocked: null,
      brings: owned ? none : from(a.id),
      owned: "",
      asset: a.id,
      buy: () => g.buy(a.id),
    });
  }

  if (s.company.office === C.LAST_OFFICE) {
    list.push({
      key: "truck",
      group: "office",
      title: "The farmer's truck",
      detail: s.truck ? "Yours. It is parked outside" : "He says it is not for sale. This is what it would cost",
      price: s.truck ? null : B.TRUCK_PRICE,
      blocked: null,
      brings: none,
      owned: "",
      buy: () => g.buyTruck(),
    });
  } else if (s.pods >= C.MOVE_PODS - 1) {
    const { plural } = B.RANKS[g.topRank]!;
    const lacking = s.pods < C.MOVE_PODS ? "Open every department first" : `Needs ${g.place.tops} ${plural.toLowerCase()}. You have ${g.atTheTop}`;
    list.push({
      key: "move",
      group: "office",
      title: "Move to a bigger office",
      detail: s.moving ? "Today" : `Next: ${C.OFFICES[s.company.office + 1]!.name}. You would leave with ${g.sharesHere === 1 ? "1 share" : `${g.sharesHere} shares`}`,
      price: 0,
      blocked: s.moving || (s.pods >= C.MOVE_PODS && g.atTheTop >= g.place.tops) ? null : lacking,
      brings: none,
      owned: "",
      asks: "move",
      word: "Look",
      buy: () => false,
    });
  }
  return list;
}

/** Will we still have what he comes for next if we buy this now? */
export function outlook(g: Game, offer: Offer): Outlook {
  if (offer.price === null || offer.asks) return { kind: "fine" };
  const { amount, left } = g.due;
  const change = offer.brings(left) - offer.price;
  if (change >= 0) return { kind: "pays" };
  const by = amount - (g.projected + change);
  if (by > 0) return { kind: "short", by, more: amount > g.projected ? -change : null };
  // Where he comes twice, the afternoon can still pay for the morning.
  return offer.brings(g.state.clock) >= offer.price ? { kind: "pays" } : { kind: "fine" };
}

/**
 * What holding a button in the shop down buys next. It never goes past what there is in
 * the tank, or cuts it too fine for his next visit ("tight"). That has to be somebody's
 * own idea, each time.
 */
export function holdOn(g: Game, key: string): Offer | "tight" | null {
  // Nobody can read about somebody else that fast.
  const offer = key === "pass" ? undefined : offers(g).find((o) => o.key === key);
  if (!offer || offer.asks || offer.price === null || offer.blocked || g.state.visit || g.state.eggs < offer.price) return null;
  const { amount, left } = g.due;
  const change = offer.brings(left) - offer.price;
  return change < 0 && g.projected + change < amount * B.HOLD_MARGIN ? "tight" : offer;
}

/** Whole days until there is enough for this, at today's pace. Null if that day is not coming. */
export function daysUntil(g: Game, price: number): number | null {
  const s = g.state;
  const spare = g.rate * B.DAY_SECONDS - s.quota;
  return spare > 0 ? Math.max(1, Math.ceil((price - s.eggs) / spare)) : null;
}

/** When he comes for the first half, where he comes twice. */
export const firstAt = (g: Game): string => (g.has("parking") ? "1:00" : "noon");
/** When he comes next. */
export const dueAt = (g: Game): string => (g.due.noon ? firstAt(g) : "5:00");
/** The middle of the working day, which on the night shift is midnight. */
export const halfway = (g: Game): string => (g.place.night ? "midnight" : "noon");

/** What a trait depends on here. `pod` is what to call a department. */
export function where(g: Game, pod: string): Where {
  return { around: g.place.open ? "the floor" : pod, noon: halfway(g), company: g.companyBonus, hushed: g.has("noise") };
}

/** The time, with this many seconds of the day to go. */
export function clockTime(left: number): string {
  const hours = B.DAY_CLOSES_AT - (left / B.DAY_SECONDS) * (B.DAY_CLOSES_AT - B.DAY_OPENS_AT);
  const minutes = Math.floor((hours * 60) / 5) * 5;
  const h = Math.floor(minutes / 60);
  return `${((h + 11) % 12) + 1}:${String(minutes % 60).padStart(2, "0")}`;
}

export function eggs(n: number): string {
  const v = Math.floor(n);
  if (v < 100_000) return v.toLocaleString("en-US");
  for (const [size, unit] of [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]] as const) {
    if (v >= size) return `${(Math.floor((v / size) * 100) / 100).toFixed(v / size >= 100 ? 0 : v / size >= 10 ? 1 : 2)}${unit}`;
  }
  return String(v);
}

export function rate(n: number): string {
  return `${n < 100 ? (Math.round(n * 10) / 10).toString() : eggs(n)}/s`;
}
