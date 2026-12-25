// Every tuning number in the game lives here. After changing one, run
// `npm run balance` to see how several kinds of player get on with it.

/** One workday, 9:00 to 5:00, in real seconds. The farmer collects at 5:00. */
export const DAY_SECONDS = 120;
export const DAY_OPENS_AT = 9;
export const DAY_CLOSES_AT = 17;
/** Seconds still to go at noon. */
export const NOON = (DAY_SECONDS * (DAY_CLOSES_AT - 12)) / (DAY_CLOSES_AT - DAY_OPENS_AT);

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

/**
 * Bottom of the pecking order first. The first six are Downtown's, and each move
 * adds one more. Those cost 7.2 times the last and lay 3.6 times as much.
 */
export const RANKS: readonly RankDef[] = [
  { name: "Intern", plural: "Interns", rate: 0.4, price: 0 },
  { name: "Clerk", plural: "Clerks", rate: 1.6, price: 70 },
  { name: "Adjuster", plural: "Adjusters", rate: 6, price: 480 },
  { name: "Actuary", plural: "Actuaries", rate: 22, price: 3_400 },
  { name: "Director", plural: "Directors", rate: 80, price: 25_000 },
  { name: "Vice president", plural: "Vice presidents", rate: 290, price: 180_000 },
  { name: "Senior vice president", plural: "Senior vice presidents", rate: 1_040, price: 1_300_000 },
  { name: "Executive vice president", plural: "Executive vice presidents", rate: 3_750, price: 9_300_000 },
  { name: "President", plural: "Presidents", rate: 13_500, price: 67_000_000 },
  { name: "Chair", plural: "Chairs", rate: 48_600, price: 480_000_000 },
  { name: "Owner", plural: "Owners", rate: 175_000, price: 3_500_000_000 },
];
/** How many of them there are Downtown. */
export const OFFICE_RANKS = 6;

export const HIRE_PRICE = 12;
export const HIRE_GROWTH = 1.17;
export const PROMOTE_GROWTH = 1.11;
/** For the ranks that come with later offices. Slower, or the last few desks take longer than all the rest. */
export const PROMOTE_GROWTH_ABOVE = 1.09;

/** Seconds between eggs for one hen. Her egg is worth rate x this. */
export const LAY_SECONDS = 3;

export const DESKS_PER_POD = 8;
/** Price of each department. The first one comes with the lease. */
export const POD_PRICES: readonly number[] = [0, 320, 3_200, 26_000, 190_000, 1_300_000];
export const MAX_PODS = POD_PRICES.length;
/** What the departments are called, in the order they open. */
export const DEPARTMENTS = ["Claims", "Accounts", "Payroll", "Sales", "Filing", "Legal"] as const;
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

/** What he asks for on a day the manager runs. Any more and she is short within weeks, however hard she saves. */
export const QUOTA_CEILING_MANAGED = 0.95;

/** A hen handed to the farmer covers this many seconds of her own output. */
export const HEN_COVERS_SECONDS = 60;

/** How many days the office keeps on file. */
export const DAYS_KEPT = 14;

export const VISIT = {
  /** He was already in his chair when you came back. */
  wait: 4,
  arrive: 2.6,
  count: 2.4,
  /** He picks for you if you take longer than this. */
  choose: 30,
  loadBase: 4.5,
  loadPerHen: 0.45,
  loadMax: 10,
  leave: 3.4,
  /** 5:00, after the truck is yours. */
  nobody: 5,
  /** Moving day: a bigger truck, and nearly everybody on it. */
  move: 15,
} as const;

/** Away from the game: half pay, capped, and released after his next visit. */
export const AWAY_RATE = 0.5;
export const AWAY_CAP_SECONDS = 2 * 60 * 60;
export const AWAY_MIN_SECONDS = 5;
/** Past the overtime, a manager works real days for you, up to this long. */
export const MANAGER_CAP_SECONDS = 8 * 60 * 60;
/** Departments open before you can have one. */
export const MANAGER_PODS = 4;
/** She looks at the books this often, and keeps back what is due times this. */
export const MANAGER_LOOKS_EVERY = 30;
export const MANAGER_MARGIN = 1.2;

export const GOLDEN_EVERY = 45;
export const GOLDEN_LASTS = 12;
export const GOLDEN_SECONDS = 15;

export const PHONE_RINGS_FOR = 12;
export const PHONE_STALLS_FOR = 15;

/** Desk phones, where the office has them: how often one rings in each department,
 *  for how long, what answering is worth, and what it costs to leave it. */
export const CALL_EVERY = 60;
export const CALL_RINGS_FOR = 10;
export const CALL_SECONDS = 8;
export const CALL_SLOWS_FOR = 15;
export const CALL_SLOWS_TO = 0.5;

/** Memos. None before this day in an office, never two days running, and this likely on any other. */
export const MEMO_FROM = 3;
export const MEMO_CHANCE = 0.5;
/** They arrive between these, as shares of the day still to go: always before noon. */
export const MEMO_ARRIVES = [0.72, 0.9] as const;
/** The last few are not asked again. */
export const MEMOS_KEPT = 4;
/** What an egg a second is worth is how long the best promotion takes to pay for itself, within reason. */
export const FAIR_SECONDS = [60, 900] as const;
/** What the fox pays and Training asks, against what is fair. */
export const FOX_PAYS = 1.4;
export const COURSE_FACTOR = 0.9;
/** These two bring no eggs by themselves: a share of her next promotion, and seconds of her laying. */
export const LEARNER_COURSE = 0.25;
export const FAVOURITE_COURSE = 30;
/** What somebody with experience and a catch costs, against bringing up your own. */
export const AGENCY_FACTOR = 0.5;
/** Everybody stops this long for cake. It is only offered while hens are awake for this much of the day. */
export const CAKE_STOPS = 10;
export const CAKE_BETWEEN = [0.7, 0.95] as const;
/** Staying late brings this many seconds of laying, and tomorrow hens doze off this many times as often. */
export const LATE_SECONDS = 13;
export const TIRED_NAPS = 2;
/** What he asks for today and tomorrow, against what he would have. */
export const SOONER = { today: 1.25, tomorrow: 0.65 } as const;
/** He only asks for more if the office is on pace for this many times what he would get. */
export const SOONER_SPARE = 1.05;
export const LATER = { today: 0.75, tomorrow: 1.3 } as const;
/** The bet is for this much over what is due, or this much over what you would have anyway. */
export const BET = { over: 1.2, reach: 1.12, won: 0.5, lost: 1.2 } as const;

/** His truck, for sale at head office. The last thing you buy. */
export const TRUCK_PRICE = 8_000_000_000_000;

/** Holding a button in the shop leaves enough for him times this. Hens doze, and phones get missed. */
export const HOLD_MARGIN = 1.05;

/** Asking for somebody else costs this much of hiring her. */
export const PASS_FACTOR = 0.25;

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
  | "wall"
  | "speakers"
  | "parking"
  | "wallboard"
  | "switchboard"
  | "tennis"
  | "noise"
  | "vending"
  | "polisher"
  | "green"
  | "ticker"
  | "statue";

export interface AssetDef {
  id: AssetId;
  name: string;
  effect: string;
  price: number;
  /** The first office that sells it. Every one after that does too. */
  from?: number;
  /** Sold only where the office has this rule, because it does nothing anywhere else. */
  eases?: "twice" | "calls" | "drowsy";
}

/** Cheapest first. Each office after the first sells two things nobody has seen before,
 *  and one of the two eases whatever is different about it. Head office has three. */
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
  { id: "speakers", name: "Public address system", effect: "Roosters make a department lay 30% more, not 15%", price: 10_000_000, from: 1 },
  { id: "parking", name: "Reserved parking", effect: "The farmer comes at 1:00 instead of noon", price: 30_000_000, eases: "twice" },
  { id: "wallboard", name: "Wallboard", effect: "Every hen lays 1% more for each hen at the top rank", price: 100_000_000, from: 2 },
  { id: "switchboard", name: "Switchboard", effect: "Takes the calls you miss, for half the eggs", price: 250_000_000, eases: "calls" },
  { id: "tennis", name: "Table tennis table", effect: "Good company is worth three times as much", price: 700_000_000, from: 3 },
  { id: "noise", name: "White noise machine", effect: "Loud hens only disturb the hens beside them", price: 2_000_000_000, from: 3 },
  { id: "vending", name: "Vending machine", effect: "Hens doze off half as often", price: 7_000_000_000, eases: "drowsy" },
  { id: "polisher", name: "Floor polisher", effect: "Brings in the golden eggs you miss", price: 25_000_000_000, from: 4 },
  { id: "green", name: "Putting green", effect: "The farmer asks for a quarter less", price: 100_000_000_000, from: 5 },
  { id: "ticker", name: "Stock ticker", effect: "Each share makes hens lay 10% more, not 8%", price: 600_000_000_000, from: 5 },
  { id: "statue", name: "Bronze hen", effect: "Every hen lays twice as much", price: 3_500_000_000_000, from: 5 },
];

export const COFFEE_BONUS = 1.3;
export const MAINFRAME_BONUS = 1.75;
export const COOLER_NAP_FACTOR = 2;
export const POSTER_POKE_FACTOR = 3;
export const COPIER_SHARE = 0.08;
export const CABINET_FACTOR = 0.9;
export const TABLE_FACTOR = 1.5;
/** What a rooster is worth over the loudspeakers. */
export const SPEAKERS_BONUS = 0.3;
/** Seconds still to go at 1:00, when he comes instead if he has somewhere to park. */
export const LATE_LUNCH = NOON - DAY_SECONDS / (DAY_CLOSES_AT - DAY_OPENS_AT);
/** For each hen at the top. */
export const WALLBOARD_BONUS = 0.01;
/** Of what a call is worth to somebody who takes it herself. */
export const SWITCHBOARD_SHARE = 0.5;
export const TENNIS_FACTOR = 3;
export const VENDING_NAP_FACTOR = 2;
export const TICKER_BONUS = 0.1;
export const GREEN_FACTOR = 0.75;
export const STATUE_BONUS = 2;
