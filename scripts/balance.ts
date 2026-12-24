// Plays the game with several kinds of player and prints how each one fares.
//   npm run balance            60 days each
//   npm run balance -- 120     longer
//
// What good balance looks like: careful players rarely lose a hen, greedy ones
// lose hens often but keep playing, and someone who never spends is safe early
// and squeezed later.

import * as B from "../src/sim/balance.ts";
import { Game, podOf, type PayStyle } from "../src/sim/game.ts";

interface Player {
  name: string;
  /** Seconds between looks at the shop. */
  every: number;
  /** Projected eggs must stay above target x this after a purchase. null = ignores the target. */
  margin: number | null;
  wakes: boolean;
  /** Taps per second on hens who are awake. */
  taps: number;
  pays?: PayStyle;
}

const PLAYERS: Player[] = [
  { name: "careful", every: 1, margin: 1.05, wakes: true, taps: 1 },
  { name: "casual", every: 12, margin: 1.2, wakes: false, taps: 0 },
  { name: "greedy, pays in juniors", every: 1, margin: null, wakes: true, taps: 1 },
  { name: "greedy, pays in seniors", every: 1, margin: null, wakes: true, taps: 1, pays: "seniors" },
  { name: "never buys", every: 9999, margin: 1, wakes: false, taps: 0 },
];

interface Option {
  price: number;
  gain: number;
  go: () => boolean;
}

function options(g: Game): Option[] {
  const list: Option[] = [];
  const base = g.rate;
  const m = g.multiplier;
  const avg = base / Math.max(1, g.state.hens.length);
  if (g.state.hens.length < g.desks) {
    list.push({ price: g.hirePrice, gain: B.RANKS[0]!.rate * m * 0.8, go: () => g.hire() });
  }
  for (let r = 1; r < B.RANKS.length; r++) {
    const hen = g.candidate(r);
    if (!hen) continue;
    const gain = (g.henRate(hen, r) - g.henRate(hen)) * g.uptime(podOf(hen));
    list.push({ price: g.promotePrice(r), gain, go: () => g.promote(r) });
  }
  if (g.podPrice !== null && g.state.hens.length >= g.desks - 1) {
    list.push({ price: g.podPrice, gain: avg * 4, go: () => g.lease() });
  }
  if (g.roosterPrice !== null) {
    list.push({ price: g.roosterPrice, gain: (base / g.state.pods) * 0.35, go: () => g.hireRooster() });
  }
  const worth: Record<string, number> = {
    coffee: 0.3, cooler: 0.1, poster: 0.06, copier: 0.05, phone: 0.06, cabinet: 0.07, table: 0.03, nest: 0.25, mainframe: 0.75, wall: 0.2,
  };
  for (const a of B.ASSETS) {
    if (!g.has(a.id)) list.push({ price: a.price, gain: base * worth[a.id]!, go: () => g.buy(a.id) });
  }
  return list.sort((a, b) => a.price / a.gain - b.price / b.gain);
}

function shop(g: Game, p: Player): void {
  for (let guard = 0; guard < 40; guard++) {
    const pick = options(g).find((o) => {
      if (o.price > g.state.eggs) return false;
      if (p.margin === null) return true;
      const after = g.projected - o.price + o.gain * g.state.clock;
      return after >= g.state.quota * p.margin;
    });
    if (!pick || !pick.go()) return;
  }
}

const days = Number(process.argv[2] ?? 60);
const checkpoints = [2, 5, 10, 15, 20, 30, 40, 50, 60, 80, 100, 120].filter((d) => d <= days);

for (const p of PLAYERS) {
  const g = new Game(undefined, 7);
  const rows: Record<string, string | number>[] = [];
  let wait = 0;
  let tap = 0;
  let closest = Infinity;
  let lastDay = 0;
  while (g.state.day <= days) {
    g.step(0.5);
    for (const e of g.events) {
      if (e.type === "visit" && e.stage === "arrive" && g.state.visit) {
        const v = g.state.visit;
        if (v.shortfall === 0 && g.state.day > 3) closest = Math.min(closest, g.state.eggs / v.quota);
      }
    }
    g.events.length = 0;
    if (g.state.visit?.stage === "choose") g.handOver(g.suggestPayment(p.pays));
    if (g.state.visit) continue;
    if (p.wakes) for (const h of g.state.hens) if (h.nap > 0 && h.nap < B.NAP_LASTS - 4) g.poke(h.id);
    if (p.wakes) {
      if (g.state.golden > 0) g.catchGolden();
      if (g.state.phone > 0) g.answerPhone();
    }
    tap += p.taps * 0.5;
    if (tap >= 1) {
      tap -= 1;
      const best = g.state.hens.filter((h) => h.pokeWait === 0).sort((a, b) => b.rank - a.rank)[0];
      if (best) g.poke(best.id);
    }
    if ((wait -= 0.5) <= 0) {
      wait = p.every;
      shop(g, p);
    }
    if (g.state.day !== lastDay) {
      lastDay = g.state.day;
      if (checkpoints.includes(lastDay)) {
        const s = g.state;
        rows.push({
          day: s.day,
          "eggs/s": Math.round(g.rate * 10) / 10,
          target: s.quota,
          hens: s.hens.length,
          ranks: B.RANKS.map((_, r) => s.hens.filter((h) => h.rank === r).length).join("/"),
          depts: s.pods,
          roosters: s.roosters.filter(Boolean).length,
          assets: Object.keys(s.assets).length,
          missed: s.totals.missed,
          "hens lost": s.totals.lost,
        });
      }
    }
  }
  const note = closest === Infinity ? "" : `, closest pass ${closest.toFixed(2)}x the target`;
  console.log(`\n${p.name}: ${g.state.totals.met} met, ${g.state.totals.missed} missed${note}`);
  console.table(rows);
}
