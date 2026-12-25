// What lasts longer than one office: where the company moves to next, the shares
// you leave with, and the policies you have talked it into.

import { ASSETS, MAX_PODS, OFFICE_RANKS, type AssetDef } from "./balance.ts";

export interface OfficeDef {
  name: string;
  /** What is different here, for the day you move in. */
  rule: string;
  /** He comes at noon as well, for half each time. */
  twice?: true;
  /** Phones ring at the desks. */
  calls?: true;
  /** No partitions: whatever reaches a department reaches the whole floor. */
  open?: true;
  /** How many times as often hens doze off. */
  drowsy?: number;
  /** 9:00 at night to 5:00 in the morning. */
  night?: true;
  /**
   * His ceiling here, against Downtown. Each of these rules takes something out of a
   * day, and every new rank takes twice as long to pay for itself as the last.
   */
  asks: number;
  /** Hens at the top before the company offers you the next one. */
  tops: number;
}

export const OFFICES: readonly OfficeDef[] = [
  { name: "Downtown", rule: "", asks: 1, tops: 12 },
  {
    name: "Business park",
    rule: "The farmer lives closer to this one. He comes twice a day, at noon and at 5:00, for half his eggs each time.",
    twice: true,
    // Half is due after three hours of an eight hour day.
    asks: 0.72,
    tops: 24,
  },
  {
    name: "Call centre",
    rule: "Phones ring at the desks all day. Tap a hen to take the call for a few eggs. Leave it, and her department slows down for a while.",
    calls: true,
    asks: 0.78,
    tops: 32,
  },
  {
    name: "Open plan",
    rule: "There are no partitions here. Good company, a loud voice or an empty chair reaches the whole floor, not just one department.",
    open: true,
    asks: 0.85,
    tops: 40,
  },
  {
    name: "Night shift",
    rule: "You open at 9:00 at night and close at 5:00 in the morning. Hens doze off twice as often. The farmer does not mind the hour.",
    drowsy: 2,
    night: true,
    asks: 0.8,
    tops: 46,
  },
  {
    name: "Head office",
    rule: "Everything at once: two visits a day, phones on every desk, no partitions, and tired hens. There is also something in the shop that is not for sale.",
    twice: true,
    calls: true,
    open: true,
    drowsy: 2,
    asks: 0.55,
    tops: Infinity,
  },
];
export const LAST_OFFICE = OFFICES.length - 1;

/** The equipment an office sells, cheapest first. */
export function catalogueIn(office: number): AssetDef[] {
  const place = OFFICES[office]!;
  return ASSETS.filter((a) => (a.eases ? Boolean(place[a.eases]) : office >= (a.from ?? 0)));
}

/** The part of it that no office before this one had. */
export function newIn(office: number): AssetDef[] {
  const seen = new Set(OFFICES.slice(0, office).flatMap((_, i) => catalogueIn(i)));
  return catalogueIn(office).filter((a) => !seen.has(a));
}

/** Shares grow with the cube root, or each office would go by faster than the last. */
export const EGGS_PER_SHARE = 1_000_000;
export const SHARE_BONUS = 0.08;
export function sharesFor(laid: number): number {
  // A hair over, so that a perfect cube is not lost to rounding.
  return Math.floor(Math.cbrt(Math.max(0, laid) / EGGS_PER_SHARE) + 1e-9);
}

export const MOVE_PODS = MAX_PODS;
export const BRINGS = 3;
export const BRINGS_MORE = 5;

export type PolicyId = "relocation" | "kitchen" | "standing" | "interviews" | "faith" | "door" | "bulk" | "training";

export interface PolicyDef {
  id: PolicyId;
  name: string;
  effect: string;
}

export const POLICIES: readonly PolicyDef[] = [
  { id: "relocation", name: "Relocation allowance", effect: "Bring five hens to a new office instead of three" },
  { id: "kitchen", name: "Fitted kitchen", effect: "New offices open with the coffee and the water cooler" },
  { id: "standing", name: "Standing arrangement", effect: "You can have an office manager from the first day" },
  { id: "interviews", name: "Interviews", effect: "See what a hen is like before you hire her, and ask for somebody else" },
  { id: "faith", name: "Good faith", effect: "Once in each office, the farmer lets a shortfall go" },
  { id: "door", name: "Open door", effect: "Hens can change desks at any time, not only in the morning" },
  { id: "bulk", name: "Bulk order", effect: "Equipment costs a third less" },
  { id: "training", name: "Training budget", effect: "The first promotion each day is half price" },
];
export const POLICIES_OFFERED = 3;
export const BULK_FACTOR = 2 / 3;
export const TRAINING_FACTOR = 0.5;

/** The rank at the top of the pecking order in this office. Each office adds one. */
export function topRankIn(office: number): number {
  return OFFICE_RANKS - 1 + office;
}
