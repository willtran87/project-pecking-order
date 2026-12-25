// Memos: somebody wants an answer. One comes on about one morning in three, about
// something in the office as it stands, and lapses when the farmer next comes.
// Saying no never changes anything, so a memo nobody reads costs nobody a hen.
//
// Neither answer may be plainly right. Every sum is worked out from what a promotion
// costs here and now, or an offer that is fair on day 5 is a gift on day 50.
// `npm run memos` plays both answers out, hundreds of times, and compares them.
//
// What an answer does is in `game.ts`, and what is written on the paper in `ui/memo.ts`.

import * as B from "./balance.ts";
import { beside, podOf, type Game, type Hen } from "./game.ts";
import type { TraitId } from "./traits.ts";

export type MemoId = "fox" | "agency" | "course" | "cake" | "noise" | "late" | "sooner" | "later" | "bet";

export interface Memo {
  id: MemoId;
  /** The hen it is about, if she works here. For the agency, the one whose desk it wants. */
  hen: number | null;
  /** The name of the one who wrote it, or of the stranger it is about. */
  name: string | null;
  /** What it pays, costs or asks for. */
  eggs: number;
  /** What she would be like, and the rank a stranger comes in at. */
  trait: TraitId | null;
  rank: number;
}

/** What a course can make of somebody, and what it is called. */
export const COURSES: Partial<Record<TraitId, string>> = {
  learner: "Reading Faster",
  stubborn: "Standing Your Ground",
  company: "Working Together",
  loud: "Speaking Up",
  light: "Staying Awake",
  favourite: "Making an Impression",
};

/** Why somebody with experience is still looking. */
const CATCHES: readonly TraitId[] = ["loud", "hard", "liked", "stubborn"];

/** The ones the farmer writes himself. */
export const HIS: ReadonlySet<MemoId> = new Set(["sooner", "later", "bet"]);

type Random = () => number;

const pick = <T>(all: readonly T[], random: Random): T | undefined => all[Math.floor(random() * all.length)];

const plain = { hen: null, name: null, eggs: 0, trait: null, rank: 0 };

/** Each says what it would be about today, or null if there is nothing to ask. */
const KINDS: Record<MemoId, (g: Game, random: Random) => Omit<Memo, "id"> | null> = {
  // Somebody the player has had time to get used to, from the better half.
  fox: (g, random) => {
    const known = g.state.hens.filter((h) => h.days >= 4 && h.rank > 0).sort((a, b) => g.henRate(b) - g.henRate(a));
    const hen = pick(known.slice(0, Math.ceil(known.length / 2)), random);
    if (!hen || g.state.hens.length < 5) return null;
    return { ...plain, hen: hen.id, eggs: g.fair(g.henRate(hen) * g.uptime(hen) * B.FOX_PAYS) };
  },

  agency: (g, random) => {
    const { hens } = g.state;
    const ranks = hens.map((h) => h.rank);
    const rank = Math.min(Math.max(1, Math.max(...ranks) - 1), g.topRank - 1);
    // Every desk is taken nearly always, so somebody would have to get up from hers.
    const lowest = Math.min(...ranks);
    const out = hens.length < g.desks ? null : pick(hens.filter((h) => h.rank === lowest), random)!;
    if (out && out.rank >= rank) return null;
    const worth = g.raising(rank) - (out ? g.raising(out.rank) : 0);
    return { ...plain, hen: out?.id ?? null, name: g.stranger(), rank, trait: pick(CATCHES, random)!, eggs: g.tidy(worth * B.AGENCY_FACTOR) };
  },

  course: (g, random) => {
    const hen = pick(g.state.hens.filter((h) => h.trait === null && h.rank > 0), random);
    const trait = pick(Object.keys(COURSES) as TraitId[], random)!;
    if (!hen) return null;
    let eggs: number;
    if (trait === "learner") {
      // It has paid for itself after one promotion, so there has to be a second to come.
      if (hen.rank > g.topRank - 2) return null;
      eggs = g.tidy(g.promotePrice(hen.rank + 1, hen) * B.LEARNER_COURSE);
    } else if (trait === "favourite") {
      if (g.state.truck) return null;
      eggs = g.tidy(g.henRate(hen) * B.FAVOURITE_COURSE);
    } else {
      const gain = g.rateIf(hen, trait) - g.rate;
      if (gain <= 0) return null;
      eggs = g.fair(gain * B.COURSE_FACTOR);
    }
    return { ...plain, hen: hen.id, trait, eggs };
  },

  // Where nobody dozes off for long, there is nothing to be had from a cake.
  cake: (g, random) => {
    const awake = g.awake;
    if (awake < B.CAKE_BETWEEN[0] || awake > B.CAKE_BETWEEN[1]) return null;
    const hen = pick(g.state.hens, random)!;
    const other = pick(g.state.hens.filter((h) => h !== hen), random);
    return other ? { ...plain, hen: hen.id, name: other.name } : null;
  },

  noise: (g, random) => {
    const hen = pick(g.state.hens.filter((h) => h.trait === "loud"), random);
    if (!hen) return null;
    const near = beside(hen.desk);
    const hears = (h: Hen) => h !== hen && (near.includes(h.desk) || (!g.has("noise") && podOf(h) === podOf(hen)));
    const other = pick(g.state.hens.filter(hears), random);
    return other ? { ...plain, hen: hen.id, name: other.name } : null;
  },

  late: (g) => ({ ...plain, eggs: g.tidy(g.rate * B.LATE_SECONDS) }),

  // Nobody asks for more from somebody who does not have it. Offered to anyone who could
  // only just pay, this one alone made casual players short twice as often.
  sooner: (g) => (g.state.truck || g.projected < g.due.amount * B.SOONER.today * B.SOONER_SPARE ? null : { ...plain, eggs: g.tidy(g.state.quota * B.SOONER.today) }),

  later: (g) => (g.state.truck ? null : { ...plain, eggs: g.tidy(g.state.quota * B.LATER.today) }),

  bet: (g) => {
    const { amount } = g.due;
    if (g.state.truck || g.projected < amount) return null;
    return { ...plain, eggs: g.tidy(Math.max(amount * B.BET.over, g.projected * B.BET.reach)) };
  },
};

export const MEMOS = Object.keys(KINDS).map((id) => ({ id: id as MemoId }));

/** Today's, or null if nobody has anything to ask. Never one of the last few. */
export function draw(g: Game, random: Random): Memo | null {
  const { filed } = g.state;
  const left = MEMOS.map((m) => m.id).filter((id) => !filed.includes(id));
  // The first one ever is a cake, if it can be: it asks for nothing but a moment.
  if (!filed.length) left.sort((a, b) => Number(b === "cake") - Number(a === "cake"));
  let first = !filed.length;
  while (left.length) {
    const id = left.splice(first ? 0 : Math.floor(random() * left.length), 1)[0]!;
    first = false;
    const about = KINDS[id](g, random);
    if (about) return { id, ...about };
  }
  return null;
}
