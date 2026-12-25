// Service awards: things done once, in any office, and kept for good. The goals start
// again with every office. These outlive it, so `save.ts` keeps them apart from it.
// They pay nothing either.

import { RANKS } from "./balance.ts";
import { LAST_OFFICE, OFFICES } from "./company.ts";
import type { Game, GameEvent } from "./game.ts";
import { goals } from "./goals.ts";

export interface AwardDef {
  id: string;
  name: string;
  /** What it is for. */
  what: string;
  /** This says too much about what is coming, so it is only listed once it is yours. */
  sealed?: true;
  // One of these three. The first is reaching a goal, the second can be seen from
  // the office as it stands, and the last has to be noticed when it happens.
  goal?: string;
  is?: (g: Game) => boolean;
  on?: GameEvent["type"];
}

const NIGHT = OFFICES.findIndex((o) => o.night);

export const AWARDS: readonly AwardDef[] = [
  { id: "delivery", name: "First delivery", what: "A target met", is: ({ state: s }) => s.totals.met > 0 || s.company.past.length > 0 },
  { id: "restructuring", name: "Restructuring", what: "A hen gone with the farmer", is: ({ state: s }) => s.totals.lost > 0 },
  { id: "fine", name: "Cutting it fine", what: "A target met with under 1% to spare", is: ({ state: s }) => s.days.some((d) => d.held >= d.quota && d.held < d.quota * 1.01) },
  { id: "skeleton", name: "Skeleton staff", what: "Down to one hen", is: ({ state: s }) => s.hens.length === 1 && s.totals.lost > 0 },
  { id: "hold", name: "Please hold", what: "The farmer kept talking on the phone", on: "phoneAnswered" },
  { id: "found", name: "Found property", what: "A golden egg picked up", on: "goldenCaught" },
  // Moving day does not count. He gets nearly everybody.
  { id: "farewell", name: "Fond farewell", what: "The farmer given his favourite", is: ({ state: s }) => !s.moving && s.visit?.taken.some((h) => h.trait === "favourite") === true },
  { id: "wager", name: "Shook on it", what: "A bet won from the farmer", on: "betWon" },
  { id: "reference", name: "A good reference", what: "A hen gone to work for somebody else", on: "left" },
  { id: "delegation", name: "Delegation", what: "An office manager at the desk by the door", is: ({ state: s }) => s.manager !== null },
  { id: "fortnight", name: "A good fortnight", what: "Ten targets met in a row", goal: "streak" },
  { id: "staffed", name: "Fully staffed", what: "A hen at every desk", goal: "desks" },
  { id: "catalogue", name: "One of each", what: "Everything in the catalogue", goal: "catalogue" },
  { id: "sorts", name: "All sorts", what: "One of every kind of hen", goal: "kinds" },
  { id: "flat", name: "Flat structure", what: "Everybody at the top rank", goal: "top" },
  { id: "clean", name: "Nothing to report", what: "An office finished without a target missed", is: ({ state: s }) => (s.moving !== null || s.truck) && s.totals.missed === 0 },
  { id: "address", name: "Change of address", what: "A bigger office", is: ({ state: s }) => s.company.office > 0 },
  { id: "zeros", name: "Nine zeros", what: "A billion eggs laid in all", is: ({ state: s }) => s.company.past.reduce((n, p) => n + p.laid, s.totals.laid) >= 1e9 },
  { id: "incident", name: "Without incident", what: "50 targets met in a row", is: ({ state: s }) => s.totals.bestStreak >= 50 },
  { id: "night", name: "Night owls", what: "An office that opens at 9:00 at night", sealed: true, is: ({ state: s }) => s.company.office >= NIGHT },
  { id: "head", name: "Head office", what: "The last office there is", sealed: true, is: ({ state: s }) => s.company.office === LAST_OFFICE },
  { id: "service", name: "Long service", what: "A hen from Downtown at head office", sealed: true, is: ({ state: s }) => s.company.office === LAST_OFFICE && [...s.hens, s.manager].some((h) => h?.from === 0) },
  { id: "owner", name: "Under new management", what: "A hen in the straw hat", sealed: true, is: ({ state: s }) => [...s.hens, s.manager].some((h) => h?.rank === RANKS.length - 1) },
  { id: "nobody", name: "Nobody came", what: "The farmer's truck", sealed: true, is: ({ state: s }) => s.truck },
];

/** Every award this office has earned, going by how it stands and what has just happened in it. */
export function won(g: Game, heard: ReadonlySet<GameEvent["type"]> = new Set()): AwardDef[] {
  const reached = new Set(goals(g).filter((goal) => goal.at >= goal.of).map((goal) => goal.id));
  return AWARDS.filter((a) => (a.goal !== undefined ? reached.has(a.goal) : a.on !== undefined ? heard.has(a.on) : a.is!(g)));
}
