// What the shop can sell right now, and what buying it would do to today.

import * as B from "./balance.ts";
import type { AssetId } from "./balance.ts";
import { podOf, type Game } from "./game.ts";

export interface Offer {
  key: string;
  group: "flock" | "office";
  title: string;
  detail: string;
  /** null = sold out. */
  price: number | null;
  /** Why it cannot be bought even with the eggs. */
  blocked: string | null;
  /** Extra eggs per second we expect from it. */
  gain: number;
  owned: string;
  asset?: AssetId;
  rank?: number;
  buy: () => boolean;
}

export type Outlook =
  | { kind: "pays" }
  | { kind: "fine" }
  /** Buying this means missing the target by about this much. */
  | { kind: "short"; by: number };

export function offers(g: Game): Offer[] {
  const s = g.state;
  const list: Offer[] = [];
  const full = s.hens.length >= g.desks;
  const intern = B.RANKS[0]!;

  // The desk she would get decides whether a rooster is watching.
  const taken = new Set(s.hens.map((h) => h.desk));
  let desk = 0;
  while (taken.has(desk)) desk++;
  const pod = Math.floor(desk / B.DESKS_PER_POD);
  const boss = s.roosters[pod] ? 1 + B.ROOSTER_BONUS : 1;

  list.push({
    key: "hire",
    group: "flock",
    title: "Hire an intern",
    detail: `Lays ${rate(intern.rate * g.multiplier * boss)}`,
    price: g.hirePrice,
    blocked: full ? "Every desk is taken" : null,
    gain: intern.rate * g.multiplier * boss * g.uptime(pod),
    owned: `${s.hens.length} of ${g.desks} desks`,
    rank: 0,
    buy: () => g.hire(),
  });

  const highest = s.hens.reduce((top, h) => Math.max(top, h.rank), 0);
  for (let r = 1; r <= Math.min(B.TOP_RANK, highest + 1); r++) {
    const def = B.RANKS[r]!;
    const below = B.RANKS[r - 1]!;
    const hen = g.candidate(r);
    const count = s.hens.filter((h) => h.rank === r).length;
    list.push({
      key: `rank-${r}`,
      group: "flock",
      title: hen ? `Promote ${hen.name} to ${def.name.toLowerCase()}` : `Promote to ${def.name.toLowerCase()}`,
      detail: `Lays ${rate(def.rate * g.multiplier)}, up from ${rate(below.rate * g.multiplier)}`,
      price: g.promotePrice(r),
      blocked: hen ? null : `No ${below.plural.toLowerCase()} to promote`,
      gain: hen ? (g.henRate(hen, r) - g.henRate(hen)) * g.uptime(podOf(hen)) : 0,
      owned: count > 0 ? `Have ${count}` : "",
      rank: r,
      buy: () => g.promote(r),
    });
  }

  list.push({
    key: "lease",
    group: "office",
    title: "Open a department",
    detail: `Room for ${B.DESKS_PER_POD} more desks`,
    price: g.podPrice,
    blocked: null,
    gain: 0,
    owned: `${s.pods} of ${B.MAX_PODS}`,
    buy: () => g.lease(),
  });

  const bossPod = g.roosterPod;
  const podRate = bossPod === null ? 0 : s.hens.filter((h) => podOf(h) === bossPod).reduce((n, h) => n + g.henRate(h), 0);
  const watched = B.NAP_EVERY * (g.has("cooler") ? B.COOLER_NAP_FACTOR : 1);
  const upAfter = watched / (watched + B.ROOSTER_WAKES_AFTER);
  const roosters = s.roosters.filter(Boolean).length;
  list.push({
    key: "rooster",
    group: "office",
    title: "Hire a rooster",
    detail: "Wakes one department and makes it lay 15% more. Lays nothing",
    price: roosters === B.MAX_PODS ? null : (g.roosterPrice ?? B.ROOSTER_PRICES[roosters]!),
    blocked: bossPod === null && roosters < B.MAX_PODS ? "Every department has one" : null,
    gain: bossPod === null ? 0 : podRate * ((1 + B.ROOSTER_BONUS) * upAfter - g.uptime(bossPod)),
    owned: `${roosters} of ${s.pods}`,
    buy: () => g.hireRooster(),
  });

  for (const a of B.ASSETS) {
    const owned = g.has(a.id);
    let gain = 0;
    if (a.id === "coffee") gain = g.rate * (B.COFFEE_BONUS - 1);
    if (a.id === "mainframe") gain = g.rate * (B.MAINFRAME_BONUS - 1);
    if (a.id === "wall") gain = g.rate * (g.streakBonus / (1 + g.streakBonus));
    if (a.id === "nest") gain = (g.rate * B.GOLDEN_SECONDS) / (B.GOLDEN_EVERY + B.GOLDEN_LASTS / 2);
    if (a.id === "cooler") {
      for (const h of s.hens) {
        const now = g.uptime(podOf(h));
        const asleep = B.NAP_EVERY * (1 / now - 1);
        const then = (B.NAP_EVERY * B.COOLER_NAP_FACTOR) / (B.NAP_EVERY * B.COOLER_NAP_FACTOR + asleep);
        gain += g.henRate(h) * (then - now);
      }
    }
    list.push({
      key: a.id,
      group: "office",
      title: a.name,
      detail: a.effect,
      price: owned ? null : a.price,
      blocked: null,
      gain: owned ? 0 : gain,
      owned: "",
      asset: a.id,
      buy: () => g.buy(a.id),
    });
  }
  return list;
}

/** Will we still make the target if we buy this now? */
export function outlook(g: Game, offer: Offer): Outlook {
  if (offer.price === null) return { kind: "fine" };
  const change = offer.gain * g.state.clock - offer.price;
  if (change >= 0) return { kind: "pays" };
  const by = g.state.quota - (g.projected + change);
  return by > 0 ? { kind: "short", by } : { kind: "fine" };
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
