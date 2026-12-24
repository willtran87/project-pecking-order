// Plays the game with several kinds of player and prints how each one fares.
//   npm run balance            everything below, 60 days each
//   npm run balance -- 120     longer
//
// What good balance looks like: careful players rarely lose a hen, greedy ones
// lose hens often but keep playing, and someone who never spends is safe early
// and squeezed later. A manager is never short. Leaving an office early, late or
// in between finishes all six within a fifth of each other.

import * as B from "../src/sim/balance.ts";
import { Game } from "../src/sim/game.ts";
import { CAREFUL, DELEGATES, Playing, PLAYERS, wholeCompany } from "./players.ts";

const days = Number(process.argv[2] ?? 60);
const checkpoints = [2, 5, 10, 15, 20, 30, 40, 50, 60, 80, 100, 120].filter((d) => d <= days);

console.log("\nOne office, day by day");
for (const p of PLAYERS) {
  const play = new Playing(new Game(undefined, 7), p);
  const { g } = play;
  const rows: Record<string, string | number>[] = [];
  let closest = Infinity;
  let lastDay = 0;
  while (g.state.day <= days) {
    play.step();
    for (const e of g.events) {
      if (e.type !== "visit" || e.stage !== "arrive" || !g.state.visit) continue;
      const v = g.state.visit;
      if (v.shortfall === 0 && g.state.day > 3) closest = Math.min(closest, g.state.eggs / v.quota);
    }
    g.events.length = 0;
    if (g.state.day === lastDay) continue;
    lastDay = g.state.day;
    if (!checkpoints.includes(lastDay)) continue;
    const s = g.state;
    rows.push({
      day: s.day,
      "eggs/s": Math.round(g.rate * 10) / 10,
      target: s.quota,
      hens: s.hens.length,
      ranks: B.RANKS.slice(0, g.topRank + 1).map((_, r) => s.hens.filter((h) => h.rank === r).length).join("/"),
      depts: s.pods,
      roosters: s.roosters.filter(Boolean).length,
      assets: Object.keys(s.assets).length,
      missed: s.totals.missed,
      "hens lost": s.totals.lost,
    });
  }
  const note = closest === Infinity ? "" : `, closest pass ${closest.toFixed(2)}x the target`;
  console.log(`\n${p.name}: ${g.state.totals.met} met, ${g.state.totals.missed} missed${note}`);
  console.table(rows);
}

console.log("\nEight hours away with a manager. Minutes of careful play it would have taken, by eggs per second");
const nights: Record<string, string | number>[] = [];
for (const day of [15, 25, 45]) {
  for (const seed of [1, 2, 3]) {
    const play = new Playing(new Game(undefined, seed), CAREFUL);
    const { g } = play;
    while (g.state.day < day || g.state.visit) {
      play.step();
      g.events.length = 0;
    }
    const night = new Game(structuredClone(g.state));
    night.appoint(night.state.hens.at(-1)!.id);
    const from = night.rate;
    const { report } = night.absent(8 * 3600);
    const start = play.seconds;
    while (g.rate < night.rate && play.seconds - start < 4 * 3600) {
      play.step();
      g.events.length = 0;
    }
    nights.push({
      "from day": day, seed, "eggs/s before": Math.round(from), after: Math.round(night.rate), "days worked": report!.days,
      hired: report!.hired.length, promoted: report!.promoted.length, "worth, minutes": g.rate < night.rate ? "over 240" : Math.round((play.seconds - start) / 60), short: report!.waiting ? "yes" : "no",
    });
  }
}
console.table(nights);

console.log("\nSix offices. Hours in each, then the total");
const firms: Record<string, string | number>[] = [];
for (const [p, seeds] of [[CAREFUL, [1, 2, 3]], [DELEGATES, [1]]] as const) {
  for (const leaving of ["early", "peak", "late"] as const) {
    for (const seed of seeds) {
      const stays = wholeCompany(new Game(undefined, seed), p, leaving);
      firms.push({
        player: p.name, leaves: leaving, seed,
        ...Object.fromEntries(stays.map((s) => [s.office, Number(s.hours.toFixed(1))])),
        "all six": Number(stays.reduce((n, s) => n + s.hours, 0).toFixed(1)),
        "hens lost": stays.reduce((n, s) => n + s.lost, 0),
      });
    }
  }
}
console.table(firms);
