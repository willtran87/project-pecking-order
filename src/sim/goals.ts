// Things worth having done in an office before you leave it. Nothing depends on
// them, nothing is saved for them, and every new office starts the list again.

import * as B from "./balance.ts";
import type { Game } from "./game.ts";
import { TRAITS } from "./traits.ts";

export interface Goal {
  id: string;
  name: string;
  at: number;
  of: number;
  /** What is said on the day it happens. */
  said: string;
}

export const STREAK_GOAL = 10;

export function goals(g: Game): Goal[] {
  const { hens, manager, roosters, totals } = g.state;
  const everybody = manager ? [...hens, manager] : hens;
  const desks = B.MAX_PODS * B.DESKS_PER_POD;
  const kinds = new Set(everybody.map((h) => h.trait).filter((t) => t !== null));
  return [
    { id: "streak", name: "Targets met in a row", at: totals.bestStreak, of: STREAK_GOAL, said: "Ten targets met in a row." },
    { id: "desks", name: "A hen at every desk", at: hens.length, of: desks, said: "There is a hen at every desk." },
    { id: "roosters", name: "A rooster in every department", at: roosters.filter(Boolean).length, of: B.MAX_PODS, said: "Every department has a rooster." },
    { id: "catalogue", name: "Everything in the catalogue", at: g.catalogue.filter((a) => g.has(a.id)).length, of: g.catalogue.length, said: "You have everything in the catalogue." },
    { id: "kinds", name: "One of every kind of hen", at: kinds.size, of: TRAITS.length, said: "You have one of every kind of hen." },
    { id: "top", name: "Everybody at the top rank", at: g.atTheTop, of: desks, said: "Everybody here is at the top." },
  ].map((goal) => ({ ...goal, at: Math.min(goal.at, goal.of) }));
}
