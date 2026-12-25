// Is either answer to a memo plainly right? Every time one arrives, this plays the
// next days twice, once for each answer, and compares where the office has got to.
//   npm run memos              every office, about a minute
//   npm run memos -- 0 3       only these offices
//
// What good looks like: over all of them, yes comes out ahead in a third to two
// thirds of cases, and for no memo is it nearly always one of the two.

import { fork } from "node:child_process";
import { fileURLToPath } from "node:url";
import * as B from "../src/sim/balance.ts";
import { Game } from "../src/sim/game.ts";
import { MEMOS, type MemoId } from "../src/sim/memos.ts";
import { CAREFUL, CASUAL, Playing, type Player } from "./players.ts";

interface Result {
  id: MemoId;
  office: number;
  day: number;
  /** How much further yes got than no, as a share. */
  ahead: number;
  /** Hens taken with yes, less those taken with no. */
  lost: number;
}

const AFTER = 4;

/** What the office lays, and what the tank would add to that if it were spent. */
const standing = (g: Game): number => g.rate + g.state.eggs / Math.max(1, g.fair(1000) / 1000);

function open(office: number, seed: number): Game {
  if (office === 0) return new Game(undefined, seed);
  const g = new Game(Game.fresh(seed, { office, shares: [0, 3, 9, 20, 40, 75][office]!, policies: [], origin: seed, past: [] }), seed);
  g.state.eggs = 1e9;
  for (let i = 0; i < 3; i++) g.hire();
  Object.assign(g.state, { eggs: B.START_EGGS, quota: B.FIRST_QUOTA });
  for (const h of g.state.hens) Object.assign(h, { dawnRank: 0 });
  return g;
}

function answered(from: Game, p: Player, yes: boolean): { at: number; lost: number } {
  // Yes, as soon as the paper does not say that it leaves them short.
  const reply = (g: Game) => (yes && g.memoPrice > 0 && g.projected - g.memoPrice < g.due.amount * (p.margin ?? 1) ? null : yes);
  const play = new Playing(new Game(structuredClone(from.state)), { ...p, reply });
  const { g } = play;
  while (g.state.day < from.state.day + AFTER || g.state.visit) {
    play.step();
    // Only this one. Whatever comes after it would blur the answer.
    g.state.memoDue = -1;
    g.events.length = 0;
  }
  return { at: standing(g), lost: g.state.totals.lost };
}

function study(office: number, seconds: number): Result[] {
  const results: Result[] = [];
  const until = Date.now() + seconds * 1000;
  for (let seed = 1; Date.now() < until; seed++) {
    for (const p of [CAREFUL, CASUAL]) {
      const play = new Playing(open(office, seed), { ...p, reply: () => null });
      const { g } = play;
      while (g.state.day < 40 && Date.now() < until) {
        play.step();
        const came = g.events.some((e) => e.type === "memo");
        g.events.length = 0;
        if (!came || !g.state.memo) continue;
        const [yes, no] = [answered(g, p, true), answered(g, p, false)];
        results.push({ id: g.state.memo.id, office, day: g.state.day, ahead: yes.at / no.at - 1, lost: yes.lost - no.lost });
      }
    }
  }
  return results;
}

const median = (all: number[]): number => [...all].sort((a, b) => a - b)[Math.floor(all.length / 2)] ?? 0;
const percent = (n: number): string => `${n > 0 ? "+" : ""}${(n * 100).toFixed(1)}%`;

if (process.send) {
  process.send(study(Number(process.argv[2]), Number(process.argv[3])));
} else {
  const offices = process.argv.length > 2 ? process.argv.slice(2).map(Number) : [0, 1, 3, 5];
  // One process for each office, side by side.
  const all = (await Promise.all(offices.map((office) => new Promise<Result[]>((done, fail) => {
    const child = fork(fileURLToPath(import.meta.url), [String(office), "50"]);
    child.on("message", (m) => done(m as Result[]));
    child.on("error", fail);
    child.on("exit", (code) => code && fail(new Error(`office ${office}`)));
  })))).flat();
  const row = (these: Result[]) => ({
    seen: these.length,
    "yes ahead": `${Math.round((these.filter((r) => r.ahead > 0).length / Math.max(1, these.length)) * 100)}%`,
    typical: percent(median(these.map((r) => r.ahead))),
    "when better": percent(median(these.filter((r) => r.ahead > 0).map((r) => r.ahead))),
    "when worse": percent(median(these.filter((r) => r.ahead <= 0).map((r) => r.ahead))),
    "hens lost": these.reduce((n, r) => n + r.lost, 0),
    ...Object.fromEntries(offices.map((o) => {
      const here = these.filter((r) => r.office === o);
      return [`office ${o + 1}`, here.length ? `${Math.round((here.filter((r) => r.ahead > 0).length / here.length) * 100)}% of ${here.length}` : ""];
    })),
  });
  console.table(Object.fromEntries([...MEMOS.map(({ id }) => [id, row(all.filter((r) => r.id === id))]), ["all", row(all)]]));
}
