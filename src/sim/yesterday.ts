// The day before the player takes over, for the cold open. It is an ordinary
// Game on purpose: the farmer's sums, and who he leaves behind, are the real rules.

import { START_HENS } from "./balance.ts";
import { Game } from "./game.ts";

/** The one he leaves. She is also the player's first hen. */
export const MABEL = 0;

const QUOTA = 12_000;
export const LAID = 4_386;
export const SHORT_BY = QUOTA - LAID;

/** Everyone who had a desk, and her rank. Mabel started this morning. */
const STAFF: readonly (readonly [string, number])[] = [
  ["Mabel", 0], ["Henrietta", 3], ["Agnes", 2], ["Beatrice", 1],
  ["Clover", 1], ["Lottie", 2], ["Marigold", 4], ["Tilly", 1],
];

export function yesterday(): Game {
  const g = new Game();
  const s = g.state;
  s.quota = QUOTA;
  s.eggs = 3_050;
  s.clock = 40;
  s.hens = STAFF.map(([name, rank], desk) => ({
    id: desk,
    name,
    rank,
    dawnRank: desk === MABEL ? -1 : rank,
    desk,
    lay: 0,
    nap: 0,
    pokeWait: 0,
    laid: 0,
    days: desk === MABEL ? 0 : 40,
    trait: null,
    keeps: null,
    from: 0,
  }));
  return g;
}

/** 5:00, with the hopper as empty as the story needs it. */
export function strikeFive(g: Game): void {
  g.state.eggs = LAID;
  g.state.clock = 0.001;
  g.step(0.01);
}

/** Nobody chooses. The farmer takes whoever the rules say he would. */
export function farmerChooses(g: Game): void {
  const v = g.state.visit!;
  v.stage = "choose";
  g.handOver(g.suggestPayment());
}

/** The names that follow Mabel on Day 1, in the order they walk in. */
export const NEWCOMERS = Array.from({ length: START_HENS - 1 }, (_, i) => MABEL + 1 + i);
