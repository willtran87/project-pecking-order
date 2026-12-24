// The office manager at her books. She hires and promotes, and nothing else: the
// interesting purchases, the golden eggs and the phone all wait for the player.

import * as B from "./balance.ts";
import type { Game } from "./game.ts";

interface Choice {
  price: number;
  /** Extra eggs per second. */
  gain: number;
  go: () => boolean;
}

function choices(g: Game): Choice[] {
  const list: Choice[] = [];
  if (g.state.hens.length < g.desks) {
    // She hires whoever is next, like you do.
    list.push({ price: g.hirePrice, gain: B.RANKS[0]!.rate * g.multiplier * 0.8, go: () => g.hire() });
  }
  for (let r = 1; r <= g.topRank; r++) {
    const hen = g.candidate(r);
    if (hen) list.push({ price: g.promotePrice(r, hen), gain: (g.henRate(hen, r) - g.henRate(hen)) * g.uptime(hen), go: () => g.promote(r, hen.id) });
  }
  return list.sort((a, b) => a.price / a.gain - b.price / b.gain);
}

/** What has to be in the tank at 5:00 besides his: enough to have half ready again by noon. */
function forTomorrow(g: Game): number {
  if (!g.place.twice || g.due.noon) return 0;
  const byNoon = g.rate * (B.DAY_SECONDS - B.NOON);
  return Math.max(0, (g.state.quota / 2) * B.QUOTA_MIN_GROWTH * B.MANAGER_MARGIN - byNoon);
}

export function doTheBooks(g: Game): void {
  const { amount, left } = g.due;
  const keep = amount * B.MANAGER_MARGIN + forTomorrow(g);
  for (let guard = 0; guard < 40; guard++) {
    const spare = g.projected - keep;
    const next = choices(g).find((c) => c.price <= g.state.eggs && spare + c.gain * left >= c.price);
    if (!next?.go()) return;
  }
}
