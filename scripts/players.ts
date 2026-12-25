// Simulated players, for balance.ts and the tests. They play the real rules, and
// decide things roughly the way people do.

import * as B from "../src/sim/balance.ts";
import { sharesFor } from "../src/sim/company.ts";
import type { Game, Hen, PayStyle } from "../src/sim/game.ts";

export interface Player {
  name: string;
  /** Seconds between looks at the shop. */
  every: number;
  /** What they expect to hold must stay above what is due, times this, after a purchase. null = ignores the target. */
  margin: number | null;
  wakes: boolean;
  /** Taps per second on hens who are awake. */
  taps: number;
  /** Share of ringing desk phones they get to. */
  answers: number;
  pays?: PayStyle;
  /** Has a manager as soon as they may, and lets her run the days. */
  hands?: true;
  /** What they say to a memo, or null to leave it. Without this, whatever seems fair enough. */
  reply?: (g: Game) => boolean | null;
}

export const CAREFUL: Player = { name: "careful", every: 1, margin: 1.05, wakes: true, taps: 1, answers: 0.8 };
export const CASUAL: Player = { name: "casual", every: 12, margin: 1.2, wakes: false, taps: 0, answers: 0.2 };
export const DELEGATES: Player = { ...CASUAL, name: "casual, with a manager", hands: true };
export const PLAYERS: readonly Player[] = [
  CAREFUL,
  CASUAL,
  DELEGATES,
  { name: "greedy, pays in juniors", every: 1, margin: null, wakes: true, taps: 1, answers: 0.8 },
  { name: "greedy, pays in seniors", every: 1, margin: null, wakes: true, taps: 1, answers: 0.8, pays: "seniors" },
  { name: "never buys", every: 9999, margin: 1, wakes: false, taps: 0, answers: 0 },
];

interface Option {
  price: number;
  gain: number;
  go: () => boolean;
}

/** A guess at what these are worth, as a share of what the flock lays. For the rest it is
 *  what they add to the flock as it stands, which is what the shop goes by too. */
const WORTH: Partial<Record<B.AssetId, number>> = {
  coffee: 0.3, cooler: 0.1, poster: 0.06, copier: 0.05, phone: 0.06, cabinet: 0.07, table: 0.03, nest: 0.25, mainframe: 0.75, wall: 0.2,
  parking: 0.05, switchboard: 0.05, polisher: 0.05, green: 0.3,
};

export function options(g: Game): Option[] {
  const list: Option[] = [];
  const base = g.rate;
  const avg = base / Math.max(1, g.state.hens.length);
  if (g.state.hens.length < g.desks) {
    list.push({ price: g.hirePrice, gain: B.RANKS[0]!.rate * g.multiplier * 0.8, go: () => g.hire() });
  }
  for (let r = 1; r <= g.topRank; r++) {
    const hen = g.candidate(r);
    if (!hen) continue;
    list.push({ price: g.promotePrice(r, hen), gain: g.lifts(hen, r), go: () => g.promote(r, hen.id) });
  }
  if (g.podPrice !== null && g.state.hens.length >= g.desks - 1) {
    list.push({ price: g.podPrice, gain: avg * 4, go: () => g.lease() });
  }
  if (g.roosterPrice !== null) {
    list.push({ price: g.roosterPrice, gain: (base / g.state.pods) * 0.35, go: () => g.hireRooster() });
  }
  for (const a of g.catalogue) {
    if (g.has(a.id)) continue;
    const guess = WORTH[a.id];
    const gain = guess === undefined ? g.with(a.id, () => g.rate) - base : base * guess;
    list.push({ price: g.assetPrice(a.id), gain, go: () => g.buy(a.id) });
  }
  return list.sort((a, b) => a.price / a.gain - b.price / b.gain);
}

/**
 * Yes to whatever the page does not warn them about, and no to the fox. It says what
 * they are on pace for, so nobody promises what they will not have. Somebody without
 * a desk waits for one.
 */
const sensible = (g: Game): boolean | null => {
  if (g.memoBlocked) return g.memoBlocked === "desks" ? null : false;
  const { id, eggs } = g.state.memo!;
  if (id === "fox") return false;
  if (id === "bet") return g.projected > eggs * 0.85;
  return g.projected - g.memoPrice > g.due.amount * (id === "sooner" ? B.SOONER.today : 1) * 1.1;
};

/** One person at one office, half a second at a time. */
export class Playing {
  /** Seconds played. */
  seconds = 0;
  readonly g: Game;
  readonly p: Player;
  /** Nothing slower to pay for itself than this gets bought, once there is something to save for. */
  patience = Infinity;
  private wait = 0;
  private tap = 0;
  private dice = 1;

  constructor(g: Game, p: Player) {
    this.g = g;
    this.p = p;
  }

  step(dt = 0.5): void {
    const { g, p } = this;
    const s = g.state;
    g.step(dt);
    this.seconds += dt;
    if (s.visit?.stage === "choose") g.handOver(g.suggestPayment(p.pays));
    if (s.visit) return;
    if (p.hands && !s.handed && g.canAppoint) {
      // Whoever lays least will be missed least.
      const least = s.hens.reduce((a, b) => (g.henRate(b) < g.henRate(a) ? b : a));
      if (g.appoint(least.id)) g.handOverDays(true);
    }
    if (p.wakes) {
      for (const h of s.hens) if (h.nap > 0 && h.nap < B.NAP_LASTS - 4) g.poke(h.id);
      if (s.golden > 0) g.catchGolden();
      if (s.phone > 0) g.answerPhone();
    }
    for (const c of s.calls) {
      // One look at each, half way through its ringing.
      if (Math.abs(c.left - B.CALL_RINGS_FOR / 2) >= dt / 2 || !this.roll(p.answers)) continue;
      g.takeCall(c.hen);
      break;
    }
    this.tap += p.taps * dt;
    if (this.tap >= 1) {
      this.tap -= 1;
      let best: Hen | undefined;
      for (const h of s.hens) if (h.pokeWait === 0 && (!best || h.rank > best.rank)) best = h;
      if (best) g.poke(best.id);
    }
    const said = s.memo ? (p.reply ?? sensible)(g) : null;
    if (said !== null) g.answerMemo(said);
    if ((this.wait -= dt) <= 0) {
      this.wait = p.every;
      this.shop();
    }
  }

  private roll(chance: number): boolean {
    this.dice = (this.dice * 16807) % 2147483647;
    return this.dice / 2147483647 < chance;
  }

  private shop(): void {
    const { g, p } = this;
    for (let guard = 0; guard < 40; guard++) {
      const { amount, left } = g.due;
      const pick = options(g).find((o) => {
        if (o.price > g.state.eggs || o.price / o.gain > this.patience) return false;
        return p.margin === null || g.projected - o.price + o.gain * left >= amount * p.margin;
      });
      if (!pick || !pick.go()) return;
    }
  }
}

/** When a player leaves an office: as soon as they may, when the shares slow down, or when it is all bought. */
export type Leaving = "early" | "peak" | "late";

export interface Stay {
  office: string;
  hours: number;
  days: number;
  missed: number;
  lost: number;
  shares: number;
}

/** From the first morning Downtown until the truck is bought, or `hours` have passed in one office. */
export function wholeCompany(g: Game, p: Player, leaving: Leaving, hours = 15): Stay[] {
  const stays: Stay[] = [];
  for (;;) {
    const play = new Playing(g, p);
    let best = 0;
    let look = 0;
    const last = g.state.company.office === 5;
    while (play.seconds < hours * 3600) {
      play.step();
      g.events.length = 0;
      if (g.state.truck) break;
      if (play.seconds < look) continue;
      look = play.seconds + 10;
      if (last) {
        // Is it still worth buying things, or is it quicker to save?
        play.patience = Math.max(0, B.TRUCK_PRICE - g.state.eggs) / g.rate;
        if (g.buyTruck()) break;
      } else if (g.canMove) {
        const s = Math.cbrt(g.state.totals.laid / 1e6) / (play.seconds + 600);
        best = Math.max(best, s);
        if (leaving === "early" || (leaving === "peak" && s < best * 0.995) || (leaving === "late" && g.complete)) break;
      }
    }
    const s = g.state;
    stays.push({ office: g.place.name, hours: play.seconds / 3600, days: s.day, missed: s.totals.missed, lost: s.totals.lost, shares: sharesFor(s.totals.laid) });
    if (last || !g.canMove) return stays;
    const keep = [...s.hens].sort((a, b) => b.laid - a.laid).slice(0, g.brings).map((h) => h.id);
    if (!g.moveOut(keep, g.policiesOffered[0]!.id)) return stays;
    while (g.state.visit?.stage !== "gone") g.step(0.5);
    g.moveIn();
  }
}
