// About one hen in three has something about her, and keeps it for good. Each of
// these has to change a decision: who goes up, where she sits, or who goes.
// None may depend on the time of day, or "pays for itself today" stops being true.

export type TraitId = "learner" | "stubborn" | "company" | "loud" | "light" | "favourite" | "hard" | "liked";

/** What it depends on, where she sits. */
export interface Where {
  /** Who is near her: her department, or the whole floor without partitions. */
  around: string;
  /** What the middle of the day is called. On the night shift it is midnight. */
  noon: string;
  /** What good company is worth, as a share. */
  company: number;
  /** A loud voice gets no further than the next desk. */
  hushed: boolean;
}

export interface TraitDef {
  id: TraitId;
  name: string;
  effect: (where: Where) => string;
  /** Eggs, against an ordinary hen. */
  lays?: number;
  /** What a promotion costs, against an ordinary hen. */
  promotes?: number;
  /** What the farmer lets her stand in for, against what she lays. */
  covers?: number;
}

/** How much more everyone near good company lays. */
export const COMPANY_BONUS = 0.04;
/** How much more often everyone near a loud hen dozes off. */
export const LOUD_NAPS = 2;
export const TRAIT_SHARE = 1 / 3;

export const TRAITS: readonly TraitDef[] = [
  { id: "learner", name: "Fast learner", effect: () => "Promotions cost 25% less", promotes: 0.75 },
  { id: "stubborn", name: "Set in her ways", effect: () => "Lays 50% more, but costs twice as much to promote", lays: 1.5, promotes: 2 },
  { id: "company", name: "Good company", effect: ({ around, company }) => `The rest of ${around} lays ${Math.round(company * 100)}% more` },
  { id: "loud", name: "Loud", effect: ({ around, hushed }) => `Lays 40% more, but ${hushed ? "the hens beside her doze" : `${around} dozes`} off twice as often`, lays: 1.4 },
  { id: "light", name: "Light sleeper", effect: ({ around }) => (around === "the floor" ? "Never dozes off, and wakes everybody who does" : "Never dozes off, and wakes the hens beside her") },
  { id: "favourite", name: "His favourite", effect: () => "Covers double when the farmer is short", covers: 2 },
  { id: "hard", name: "Hard to place", effect: () => "Lays 20% more, but covers half when the farmer is short", lays: 1.2, covers: 0.5 },
  { id: "liked", name: "Well liked", effect: ({ around, noon }) => `If she goes, ${around} lays nothing until ${noon}` },
];

const BY_ID = new Map(TRAITS.map((t) => [t.id, t]));

export function traitOf(hen: { trait: TraitId | null }): TraitDef | null {
  return hen.trait === null ? null : BY_ID.get(hen.trait)!;
}
