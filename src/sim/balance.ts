// Every tuning number in the game lives here. After changing one, run
// `npm run balance` to see how several kinds of player get on with it.

/** One workday, 9:00 to 5:00, in real seconds. The farmer collects at 5:00. */
export const DAY_SECONDS = 120;
export const DAY_OPENS_AT = 9;
export const DAY_CLOSES_AT = 17;

export const START_HENS = 3;
export const START_EGGS = 20;
export const FIRST_QUOTA = 60;

export interface RankDef {
  name: string;
  plural: string;
  /** Eggs per second before multipliers. */
  rate: number;
  /** Price of the first promotion into this rank. */
  price: number;
}

/** Bottom of the pecking order first. */
export const RANKS: readonly RankDef[] = [
  { name: "Intern", plural: "Interns", rate: 0.4, price: 0 },
  { name: "Clerk", plural: "Clerks", rate: 1.6, price: 70 },
  { name: "Adjuster", plural: "Adjusters", rate: 6, price: 480 },
  { name: "Actuary", plural: "Actuaries", rate: 22, price: 3_400 },
  { name: "Director", plural: "Directors", rate: 80, price: 25_000 },
  { name: "Vice president", plural: "Vice presidents", rate: 290, price: 180_000 },
];
export const TOP_RANK = RANKS.length - 1;

export const HIRE_PRICE = 12;
export const HIRE_GROWTH = 1.17;
export const PROMOTE_GROWTH = 1.11;

/** Seconds between eggs for one hen. Her egg is worth rate x this. */
export const LAY_SECONDS = 3;

export const DESKS_PER_POD = 8;
/** Price of each department. The first one comes with the lease. */
export const POD_PRICES: readonly number[] = [0, 320, 3_200, 26_000, 190_000, 1_300_000];
export const MAX_PODS = POD_PRICES.length;
export const ROOSTER_PRICES: readonly number[] = [600, 4_500, 32_000, 220_000, 1_400_000, 8_000_000];
export const ROOSTER_BONUS = 0.15;

/** Hens doze off. Average seconds awake, and seconds asleep if nobody helps. */
export const NAP_EVERY = 70;
export const NAP_LASTS = 20;
export const ROOSTER_WAKES_AFTER = 3;

/** Tapping a hen lays this many seconds of her output on the spot. */
export const POKE_SECONDS = 2;
export const WAKE_SECONDS = 5;
export const POKE_COOLDOWN = 2;

export const STREAK_STEP = 0.03;
export const STREAK_CAP = 10;

/** Next target = this share of a projected day, creeping up as the farmer gets used to eggs. */
export const QUOTA_SHARE_START = 0.45;
export const QUOTA_SHARE_END = 0.8;
export const QUOTA_SHARE_DAYS = 20;
export const QUOTA_MIN_GROWTH = 1.12;
export const QUOTA_MAX_GROWTH = 4;
/** After a missed target the next one is re-based, and a little lower. */
export const QUOTA_AFTER_MISS = 0.8;
/** The most he asks for, as a share of what the office lays in a day. While there is something left to buy he can want more than that. */
export const QUOTA_CEILING = 1.15;
/** With nothing left to buy the office cannot grow, so the target must not outgrow it. */
export const QUOTA_CEILING_COMPLETE = 0.95;

/** A hen handed to the farmer covers this many seconds of her own output. */
export const HEN_COVERS_SECONDS = 60;

/** How many days the office keeps on file. */
export const DAYS_KEPT = 14;

export const VISIT = {
  arrive: 2.6,
  count: 2.4,
  /** He picks for you if you take longer than this. */
  choose: 30,
  loadBase: 4.5,
  loadPerHen: 0.45,
  loadMax: 10,
  leave: 3.4,
} as const;

/** Away from the game: half pay, capped, and released after his next visit. */
export const AWAY_RATE = 0.5;
export const AWAY_CAP_SECONDS = 2 * 60 * 60;
export const AWAY_MIN_SECONDS = 5;

export const GOLDEN_EVERY = 45;
export const GOLDEN_LASTS = 12;
export const GOLDEN_SECONDS = 15;

export const PHONE_RINGS_FOR = 12;
export const PHONE_STALLS_FOR = 15;

export type AssetId =
  | "coffee"
  | "cooler"
  | "poster"
  | "copier"
  | "phone"
  | "cabinet"
  | "table"
  | "nest"
  | "mainframe"
  | "wall";

export interface AssetDef {
  id: AssetId;
  name: string;
  effect: string;
  price: number;
}

export const ASSETS: readonly AssetDef[] = [
  { id: "coffee", name: "Drip coffee", effect: "Every hen lays 30% more", price: 160 },
  { id: "cooler", name: "Water cooler", effect: "Hens doze off half as often", price: 550 },
  { id: "poster", name: "Motivational poster", effect: "Tapping a hen lays 3 times as much", price: 1_100 },
  { id: "copier", name: "Photocopier", effect: "Each day opens with 8% of the target already copied", price: 3_000 },
  { id: "phone", name: "Front desk phone", effect: "Pick up when it rings to stall the farmer for 15 seconds", price: 7_000 },
  { id: "cabinet", name: "Creative accounting", effect: "Targets are 10% lower", price: 18_000 },
  { id: "table", name: "Negotiating table", effect: "Each hen the farmer takes covers 50% more", price: 45_000 },
  { id: "nest", name: "Golden nest", effect: "Golden eggs turn up. Tap one for 15 seconds of output", price: 110_000 },
  { id: "mainframe", name: "Mainframe", effect: "Every hen lays 75% more", price: 380_000 },
  { id: "wall", name: "Employee of the month", effect: "Your streak bonus counts double", price: 1_200_000 },
];

export const COFFEE_BONUS = 1.3;
export const MAINFRAME_BONUS = 1.75;
export const COOLER_NAP_FACTOR = 2;
export const POSTER_POKE_FACTOR = 3;
export const COPIER_SHARE = 0.08;
export const CABINET_FACTOR = 0.9;
export const TABLE_FACTOR = 1.5;
