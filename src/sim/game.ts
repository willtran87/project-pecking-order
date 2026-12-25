// The whole game, with no rendering in it. The scene and the HUD read `state`
// and drain `events`; they never change anything except through these methods.

import * as B from "./balance.ts";
import type { AssetId } from "./balance.ts";
import * as C from "./company.ts";
import type { PolicyId } from "./company.ts";
import { doTheBooks } from "./manager.ts";
import { HIS, draw, type Memo, type MemoId } from "./memos.ts";
import { nextName } from "./names.ts";
import { COMPANY_BONUS, LOUD_NAPS, TRAITS, TRAIT_SHARE, traitOf, type TraitId } from "./traits.ts";

export interface Hen {
  id: number;
  name: string;
  rank: number;
  /** Rank at the start of today. The farmer gives no credit for same-day changes; -1 = hired today. */
  dawnRank: number;
  /** Desk index. Desk / DESKS_PER_POD is her department. The manager is at MANAGER_DESK. */
  desk: number;
  /** Progress towards her next egg, 0..1. */
  lay: number;
  /** Seconds of sleep left. 0 = awake. */
  nap: number;
  pokeWait: number;
  laid: number;
  days: number;
  /** What there is about her, if anything. */
  trait: TraitId | null;
  /** Whose things she has on her desk besides her own: a hen who sat beside her and went. */
  keeps: string | null;
  /** The office she was hired in. */
  from: number;
}

/** By the door, in no department. */
export const MANAGER_DESK = -1;

export type PayStyle = "juniors" | "seniors";

/**
 * "wait": he was in his chair when you came back. "gone": everyone who is leaving
 * has left, and the new office can open. "nobody": 5:00, once the truck is yours.
 */
export type VisitStage = "wait" | "arrive" | "count" | "choose" | "load" | "leave" | "gone" | "nobody";

export interface Visit {
  stage: VisitStage;
  /** Seconds left in this stage. */
  left: number;
  quota: number;
  /** Eggs handed over. */
  paid: number;
  shortfall: number;
  /** The player's current selection. */
  picked: number[];
  taken: Hen[];
  nextQuota: number;
}

/** How one day stood when the farmer pulled up. */
export interface DayRecord {
  day: number;
  quota: number;
  /** Eggs in the tank at 5:00. */
  held: number;
  /** Hens he left with. */
  taken: number;
}

/** What has been agreed to about one day. */
export interface Terms {
  /** What he asks for, against what he would have asked. */
  asks: number;
  /** Seconds that nobody will be at her desk. There is cake. */
  stop: number;
  /** Nobody dozes off, or everybody does so more often. */
  awake: boolean;
  tired: boolean;
  /** Eggs that have to be there when he next comes, or 0 without a bet. */
  bet: number;
}

export const usual = (): Terms => ({ asks: 1, stop: 0, awake: false, tired: false, bet: 0 });

/** What goes with you from one office to the next. */
export interface Company {
  /** Which office this is. 0 is Downtown. */
  office: number;
  /** Every share you have left an office with. */
  shares: number;
  policies: PolicyId[];
  /** Where the company started, so that the same one is always offered the same policies. */
  origin: number;
  /** The offices before this one, oldest first. */
  past: { office: number; days: number; laid: number; lost: number; shares: number; brought: string[] }[];
}

export interface GameState {
  version: number;
  day: number;
  /** Seconds until 5:00. */
  clock: number;
  eggs: number;
  quota: number;
  streak: number;
  hens: Hen[];
  pods: number;
  roosters: boolean[];
  assets: Partial<Record<AssetId, true>>;
  /** Laid while the player was away; released after the next collection. */
  overtime: number;
  golden: number;
  phone: number;
  phoneDue: number;
  visit: Visit | null;
  nextHen: number;
  totals: { laid: number; met: number; missed: number; lost: number; bestStreak: number };
  /** The last birds to go, newest first. With the farmer, unless it says otherwise. */
  departed: { name: string; rank: number; day: number; to?: "fox" | "agency" }[];
  /** The last DAYS_KEPT days, oldest first. */
  days: DayRecord[];
  seed: number;
  company: Company;
  /** She has no desk on the floor, lays nothing, and the farmer cannot take her. */
  manager: Hen | null;
  /** The manager runs today, and she runs tomorrow. The second is up to the player. */
  managed: boolean;
  handed: boolean;
  /** Who comes through the door next. */
  next: { name: string; trait: TraitId | null } | null;
  /** Where to look for the name after that. */
  names: number;
  /** Departments that lay nothing until noon, because somebody well liked went. */
  quiet: number[];
  /** How noon went, where he comes twice. Null until it has been. */
  noon: { held: number; taken: number; met: boolean } | null;
  /** Desk phones ringing now, by hen, and the seconds each department still works slowly. */
  calls: { hen: number; left: number }[];
  slow: number[];
  /** The day's first promotion has been had at half price. */
  trained: boolean;
  /** He has let a shortfall go in this office. */
  letGo: boolean;
  /** It is moving day: who comes, and what was agreed. */
  moving: { keep: number[]; policy: PolicyId } | null;
  /** You own the truck. */
  truck: boolean;
  /** On your desk, waiting for an answer. */
  memo: Memo | null;
  /** When today's comes, in seconds before 5:00, or -1. */
  memoDue: number;
  /** The day of the last one, and what the last few were about. */
  memoDay: number;
  filed: MemoId[];
  today: Terms;
  tomorrow: Terms;
}

/** What the manager has to say when you come back. */
export interface Report {
  days: number;
  hired: string[];
  promoted: { name: string; rank: number }[];
  /** She was short, so the farmer is waiting for you. */
  waiting: boolean;
}

export type GameEvent =
  | { type: "lay"; hen: number; amount: number; poked: boolean }
  | { type: "hire" | "promote" | "nap" | "wake"; hen: number }
  | { type: "call" | "callTaken" | "callMissed" | "callPassed"; hen: number }
  | { type: "seat"; hens: number[] }
  /** There is something else about her now, or nothing any more. */
  | { type: "trait" | "name"; hen: number }
  | { type: "memo"; id: MemoId }
  | { type: "memoAnswered"; memo: Memo; yes: boolean }
  | { type: "memoGone" | "betWon" | "betLost" }
  /** She has gone to work for somebody else. */
  | { type: "left"; hen: number; desk: number; name: string; to: "fox" | "agency" }
  | { type: "manager"; hen: number; before: number | null }
  | { type: "truck" }
  | { type: "lease"; pod: number }
  | { type: "rooster"; pod: number }
  | { type: "asset"; id: AssetId }
  | { type: "golden" | "goldenGone" | "phone" | "phoneGone" | "phoneAnswered" }
  /** By the player, or by the polisher after it had lain there long enough. */
  | { type: "goldenCaught" | "goldenSwept"; amount: number }
  | { type: "visit"; stage: VisitStage }
  | { type: "afternoon" }
  | { type: "newDay"; overtime: number };

/** Raising this needs a step in saved.ts, or older offices will not open. */
export const SAVE_VERSION = 5;

/** What reaches a hen from the ones around her. */
interface Floor {
  hens: Hen[];
  count: number;
  /** By department: how much good company there is. */
  company: number[];
  /** By desk: somebody near her is loud, and somebody near her wakes her. */
  loud: boolean[];
  woken: boolean[];
  /** How many are at the top rank, over the whole office. */
  top: number;
}

export class Game {
  state: GameState;
  events: GameEvent[] = [];
  private floor: Floor | null = null;
  /** The player is not here, so nobody may be taken. */
  private alone = false;

  constructor(state?: GameState, seed = 1) {
    this.state = state ?? Game.fresh(seed);
    this.state.next ??= this.whoIsNext();
    // Offices saved before the target had a ceiling can owe several days' work.
    if (state) this.state.quota = Math.min(this.state.quota, this.mostHeAsks(false) * Math.max(1, this.state.today.asks));
  }

  static fresh(seed: number, company?: Company): GameState {
    const state: GameState = {
      version: SAVE_VERSION,
      day: 1,
      clock: B.DAY_SECONDS,
      eggs: B.START_EGGS,
      quota: B.FIRST_QUOTA,
      streak: 0,
      hens: [],
      pods: 1,
      roosters: Array.from({ length: B.MAX_PODS }, () => false),
      assets: {},
      overtime: 0,
      golden: 0,
      phone: 0,
      phoneDue: -1,
      visit: null,
      nextHen: 0,
      totals: { laid: 0, met: 0, missed: 0, lost: 0, bestStreak: 0 },
      departed: [],
      days: [],
      seed: seed >>> 0 || 1,
      company: company ?? { office: 0, shares: 0, policies: [], origin: seed >>> 0 || 1, past: [] },
      manager: null,
      managed: false,
      handed: false,
      next: null,
      names: 0,
      quiet: [],
      noon: null,
      calls: [],
      slow: Array.from({ length: B.MAX_PODS }, () => 0),
      trained: false,
      letGo: false,
      moving: null,
      truck: false,
      memo: null,
      memoDue: -1,
      memoDay: 0,
      filed: [],
      today: usual(),
      tomorrow: usual(),
    };
    // Everyone who starts with you is ordinary. What there is to learn walks in later.
    while (!company && state.hens.length < B.START_HENS) {
      const { name, next } = nextName(state.names, new Set());
      const i = state.nextHen++;
      state.names = next;
      // The starters already count as staff, so day one is survivable.
      state.hens.push({ ...newHen(i, name, null, i, 0), dawnRank: 0, lay: i / B.START_HENS });
    }
    return state;
  }

  // ---- Reading the office -------------------------------------------------

  has(id: AssetId): boolean {
    return this.state.assets[id] === true;
  }

  get desks(): number {
    return this.state.pods * B.DESKS_PER_POD;
  }

  hen(id: number): Hen | undefined {
    const { hens, manager } = this.state;
    return manager?.id === id ? manager : hens.find((h) => h.id === id);
  }

  /** The office you are in, and what is different about it. */
  get place(): C.OfficeDef {
    return C.OFFICES[this.state.company.office]!;
  }

  /** The highest rank there is here. */
  get topRank(): number {
    return C.topRankIn(this.state.company.office);
  }

  agreed(policy: PolicyId): boolean {
    return this.state.company.policies.includes(policy);
  }

  /** Every desk filled, everyone at the top, and nothing left in the shop. */
  get complete(): boolean {
    const { pods, hens, roosters } = this.state;
    return pods === B.MAX_PODS
      && hens.length === this.desks
      && hens.every((h) => h.rank === this.topRank)
      && roosters.every(Boolean)
      && this.catalogue.every((a) => this.has(a.id));
  }

  /** The equipment this office sells. */
  get catalogue(): B.AssetDef[] {
    return C.catalogueIn(this.state.company.office);
  }

  /** What `read` would come to if this had been bought. */
  with<T>(id: AssetId, read: () => T): T {
    const { state, floor } = this;
    const { assets } = state;
    state.assets = { ...assets, [id]: true };
    this.floor = null;
    try {
      return read();
    } finally {
      state.assets = assets;
      this.floor = floor;
    }
  }

  get streakBonus(): number {
    const step = B.STREAK_STEP * (this.has("wall") ? 2 : 1);
    return Math.min(this.state.streak, B.STREAK_CAP) * step;
  }

  get multiplier(): number {
    let m = (1 + this.streakBonus) * (1 + this.shareBonus * this.state.company.shares);
    if (this.has("coffee")) m *= B.COFFEE_BONUS;
    if (this.has("mainframe")) m *= B.MAINFRAME_BONUS;
    if (this.has("wallboard")) m *= 1 + B.WALLBOARD_BONUS * this.around.top;
    if (this.has("statue")) m *= B.STATUE_BONUS;
    return m;
  }

  /** What each share is worth. */
  get shareBonus(): number {
    return this.has("ticker") ? B.TICKER_BONUS : C.SHARE_BONUS;
  }

  /** How much more a department with a rooster lays. */
  get roosterBonus(): number {
    return this.has("speakers") ? B.SPEAKERS_BONUS : B.ROOSTER_BONUS;
  }

  /** What good company is worth to everybody near it. */
  get companyBonus(): number {
    return COMPANY_BONUS * (this.has("tennis") ? B.TENNIS_FACTOR : 1);
  }

  /** Extra eggs per second, all told, from having her at this rank. */
  lifts(hen: Hen, rank: number): number {
    const hers = (this.henRate(hen, rank) - this.henRate(hen)) * this.uptime(hen);
    return hers + this.rate * this.example(rank);
  }

  /** How much more everybody lays when one more hen gets to this rank. */
  example(rank: number): number {
    if (rank !== this.topRank || !this.has("wallboard")) return 0;
    return B.WALLBOARD_BONUS / (1 + B.WALLBOARD_BONUS * this.around.top);
  }

  /** Who is near whom. Worked out again only when somebody has come, gone or moved. */
  private get around(): Floor {
    const { hens } = this.state;
    if (this.floor?.hens === hens && this.floor.count === hens.length) return this.floor;
    const company = Array.from({ length: B.MAX_PODS }, () => 0);
    const loud: boolean[] = [];
    const woken: boolean[] = [];
    const all = this.place.open === true;
    const pods = [...company.keys()];
    const near = (hen: Hen) => (all ? hens : hens.filter((h) => podOf(h) === podOf(hen))).map((h) => h.desk);
    const hushed = this.has("noise");
    for (const hen of hens) {
      if (hen.trait === "company") for (const pod of all ? pods : [podOf(hen)]) company[pod]!++;
      if (hen.trait === "loud") for (const desk of hushed ? beside(hen.desk) : near(hen)) loud[desk] = true;
      if (hen.trait === "light") for (const desk of all ? near(hen) : beside(hen.desk)) woken[desk] = true;
    }
    return (this.floor = { hens, count: hens.length, company, loud, woken, top: this.atTheTop });
  }

  /** Eggs per second for one hen while she is awake. */
  henRate(hen: Hen, rank = hen.rank): number {
    const pod = podOf(hen);
    const boss = this.state.roosters[pod] ? 1 + this.roosterBonus : 1;
    // Nobody is good company for herself.
    const company = this.around.company[pod]! - (hen.trait === "company" ? 1 : 0);
    const near = 1 + this.companyBonus * Math.max(0, company);
    return B.RANKS[rank]!.rate * boss * near * (traitOf(hen)?.lays ?? 1) * this.multiplier;
  }

  /** Average seconds before she dozes off, and seconds until something wakes her. */
  naps(hen: Hen): { every: number; lasts: number } {
    const { today } = this.state;
    if (hen.trait === "light" || today.awake) return { every: Infinity, lasts: 0 };
    const pod = podOf(hen);
    const often = (this.place.drowsy ?? 1) * (this.around.loud[hen.desk] ? LOUD_NAPS : 1) * (today.tired ? B.TIRED_NAPS : 1);
    const rested = (this.has("cooler") ? B.COOLER_NAP_FACTOR : 1) * (this.has("vending") ? B.VENDING_NAP_FACTOR : 1);
    return {
      every: (B.NAP_EVERY * rested) / often,
      lasts: this.state.roosters[pod] || this.around.woken[hen.desk] ? B.ROOSTER_WAKES_AFTER : B.NAP_LASTS,
    };
  }

  /** Share of the day she is expected to be awake. */
  uptime(hen: Hen): number {
    const { every, lasts } = this.naps(hen);
    return every === Infinity ? 1 : every / (every + lasts);
  }

  /** Expected eggs per second across the flock, naps included. */
  get rate(): number {
    let sum = 0;
    for (const h of this.state.hens) sum += this.henRate(h) * this.uptime(h);
    return sum;
  }

  /** The share of what they could lay that they are awake for, all told. */
  get awake(): number {
    let all = 0;
    for (const h of this.state.hens) all += this.henRate(h);
    return this.rate / all;
  }

  /** Expected eggs per second if there were this about her instead. */
  rateIf(hen: Hen, trait: TraitId | null): number {
    const was = hen.trait;
    const { floor } = this;
    hen.trait = trait;
    this.floor = null;
    try {
      return this.rate;
    } finally {
      hen.trait = was;
      this.floor = floor;
    }
  }

  /** What this many more eggs a second are worth here and now, going by the best promotion there is. */
  fair(gain: number): number {
    let best = Infinity;
    for (let r = 1; r <= this.topRank; r++) {
      const hen = this.candidate(r);
      if (hen) best = Math.min(best, this.promotePrice(r, hen) / this.lifts(hen, r));
    }
    const [least, most] = B.FAIR_SECONDS;
    return tidy(gain * Math.min(most, Math.max(least, best)));
  }

  /** What it would cost to hire somebody ordinary and bring her up to this rank. */
  raising(rank: number): number {
    const ordinary = newHen(-1, "", null, 0, 0);
    let sum = this.hirePrice;
    for (let r = 1; r <= rank; r++) sum += this.promotePrice(r, ordinary);
    return sum;
  }

  tidy(n: number): number {
    return tidy(n);
  }

  /** Of the next `seconds`, how many this department will put in. */
  working(pod: number, seconds: number): number {
    const { clock, quiet, slow, today } = this.state;
    const still = quiet.includes(pod) ? Math.min(seconds, Math.max(0, clock - B.NOON)) : 0;
    return Math.max(0, seconds - still - Math.min(seconds, today.stop) - Math.min(seconds, slow[pod]!) * (1 - B.CALL_SLOWS_TO));
  }

  /** Eggs the flock should lay in the next `seconds` of today. */
  expected(seconds: number): number {
    let sum = 0;
    for (const h of this.state.hens) sum += this.henRate(h) * this.uptime(h) * this.working(podOf(h), seconds);
    return sum;
  }

  /** What one more hen would add to that, counting what she does to the ones around her. */
  adds(hen: Hen, seconds: number): number {
    const { hens } = this.state;
    const without = this.expected(seconds);
    this.state.hens = [...hens, hen];
    const more = this.expected(seconds) - without;
    this.state.hens = hens;
    return more;
  }

  /** What he comes for next, and in how many seconds. */
  get due(): { amount: number; left: number; noon: boolean } {
    const { quota, clock, noon, visit, truck } = this.state;
    if (visit) return { amount: visit.quota, left: 0, noon: clock > 0 };
    if (!this.place.twice || truck) return { amount: quota, left: clock, noon: false };
    const half = Math.ceil(quota / 2);
    if (noon) return { amount: quota - half, left: clock, noon: false };
    return { amount: half, left: Math.max(0, clock - this.firstVisit), noon: true };
  }

  /** Seconds still to go when he comes for the first half, where he comes twice. */
  get firstVisit(): number {
    return this.has("parking") ? B.LATE_LUNCH : B.NOON;
  }

  /** Eggs we expect to be holding when he comes, if nothing more is bought. */
  get projected(): number {
    return this.state.eggs + this.expected(this.due.left);
  }

  /** What the farmer lets one hen stand in for, in eggs. */
  covers(hen: Hen): number {
    if (hen.dawnRank < 0) return 0;
    const table = this.has("table") ? B.TABLE_FACTOR : 1;
    const his = traitOf(hen)?.covers ?? 1;
    return Math.ceil(this.henRate(hen, hen.dawnRank) * B.HEN_COVERS_SECONDS * table * his);
  }

  // ---- Prices -------------------------------------------------------------

  get hirePrice(): number {
    const extra = Math.max(0, this.state.hens.length - B.START_HENS);
    return Math.round(B.HIRE_PRICE * B.HIRE_GROWTH ** extra);
  }

  promotePrice(toRank: number, hen = this.candidate(toRank)): number {
    const above = this.state.hens.filter((h) => h.rank >= toRank).length;
    const hers = (hen && traitOf(hen)?.promotes) ?? 1;
    const training = this.agreed("training") && !this.state.trained ? C.TRAINING_FACTOR : 1;
    return Math.round(B.RANKS[toRank]!.price * (toRank < B.OFFICE_RANKS ? B.PROMOTE_GROWTH : B.PROMOTE_GROWTH_ABOVE) ** above * hers * training);
  }

  assetPrice(id: AssetId): number {
    const { price } = B.ASSETS.find((a) => a.id === id)!;
    return Math.round(price * (this.agreed("bulk") ? C.BULK_FACTOR : 1));
  }

  /** What it costs to ask for somebody else, or null where you do not get to. */
  get passPrice(): number | null {
    if (!this.agreed("interviews") || this.state.hens.length >= this.desks) return null;
    return Math.max(1, Math.round(this.hirePrice * B.PASS_FACTOR));
  }

  get podPrice(): number | null {
    return B.POD_PRICES[this.state.pods] ?? null;
  }

  /** The next department without a rooster, or null when all have one. */
  get roosterPod(): number | null {
    const pod = this.state.roosters.findIndex((has, i) => !has && i < this.state.pods);
    return pod === -1 ? null : pod;
  }

  get roosterPrice(): number | null {
    if (this.roosterPod === null) return null;
    return B.ROOSTER_PRICES[this.state.roosters.filter(Boolean).length] ?? null;
  }

  // ---- Buying -------------------------------------------------------------

  private get open(): boolean {
    return this.state.visit === null;
  }

  private spend(price: number | null): boolean {
    if (!this.open || price === null || this.state.eggs < price) return false;
    this.state.eggs -= price;
    return true;
  }

  hire(): boolean {
    const s = this.state;
    if (s.hens.length >= this.desks || !this.spend(this.hirePrice)) return false;
    const { name, trait } = s.next!;
    const hen = newHen(s.nextHen++, name, trait, this.freeDesk, s.company.office);
    s.hens.push(hen);
    s.next = this.whoIsNext();
    this.events.push({ type: "hire", hen: hen.id });
    return true;
  }

  /** The first desk with nobody at it. */
  get freeDesk(): number {
    const taken = new Set(this.state.hens.map((h) => h.desk));
    let desk = 0;
    while (taken.has(desk)) desk++;
    return desk;
  }

  /** Somebody nobody here has heard of. */
  stranger(): string {
    const s = this.state;
    const known = [...s.hens, ...s.departed, ...(s.manager ? [s.manager] : []), ...(s.next ? [s.next] : [])].map((h) => h.name);
    if (s.memo?.name) known.push(s.memo.name);
    const { name, next } = nextName(s.names, new Set(known));
    s.names = next;
    return name;
  }

  private whoIsNext(): NonNullable<GameState["next"]> {
    const name = this.stranger();
    const roll = this.random() / TRAIT_SHARE;
    return { name, trait: roll < 1 ? TRAITS[Math.floor(roll * TRAITS.length)]!.id : null };
  }

  /** Send the next one away, where the company interviews. */
  passOver(): boolean {
    if (!this.spend(this.passPrice)) return false;
    this.state.next = this.whoIsNext();
    return true;
  }

  /** Who goes up next unless you say otherwise: whoever costs least, then whoever has been here longest. */
  candidate(toRank: number): Hen | undefined {
    let best: Hen | undefined;
    for (const h of this.state.hens) {
      if (h.rank !== toRank - 1) continue;
      if (!best || (traitOf(h)?.promotes ?? 1) < (traitOf(best)?.promotes ?? 1)) best = h;
    }
    return best;
  }

  promote(toRank: number, id = this.candidate(toRank)?.id): boolean {
    const hen = this.state.hens.find((h) => h.id === id);
    if (!hen || hen.rank !== toRank - 1 || toRank > this.topRank || !this.spend(this.promotePrice(toRank, hen))) return false;
    this.state.trained = true;
    hen.rank = toRank;
    hen.nap = 0;
    this.floor = null;
    this.events.push({ type: "promote", hen: hen.id });
    return true;
  }

  lease(): boolean {
    if (!this.spend(this.podPrice)) return false;
    this.events.push({ type: "lease", pod: this.state.pods++ });
    return true;
  }

  hireRooster(): boolean {
    const pod = this.roosterPod;
    if (pod === null || !this.spend(this.roosterPrice)) return false;
    this.state.roosters[pod] = true;
    this.events.push({ type: "rooster", pod });
    return true;
  }

  buy(id: AssetId): boolean {
    if (this.has(id) || !this.catalogue.some((a) => a.id === id) || !this.spend(this.assetPrice(id))) return false;
    this.state.assets[id] = true;
    this.floor = null;
    this.events.push({ type: "asset", id });
    return true;
  }

  /** The last thing there is to buy. After this nobody comes at 5:00. */
  buyTruck(): boolean {
    const s = this.state;
    if (s.truck || s.company.office !== C.LAST_OFFICE || !this.spend(B.TRUCK_PRICE)) return false;
    s.truck = true;
    s.quota = 0;
    // He has no reason to ring any more.
    s.phone = 0;
    s.phoneDue = -1;
    // Nor does anything he had in mind still stand.
    if (s.memo && HIS.has(s.memo.id)) this.withdraw();
    s.today.bet = 0;
    s.tomorrow.asks = 1;
    this.events.push({ type: "truck" });
    return true;
  }

  // ---- Who sits where -----------------------------------------------------

  /** Desks change hands in the morning, unless the company has an open door. */
  get canReseat(): boolean {
    return this.open && (this.state.clock > B.NOON || this.agreed("door"));
  }

  /** Move a hen to another desk. Anyone already there takes hers. */
  reseat(id: number, desk: number): boolean {
    const { hens } = this.state;
    const hen = hens.find((h) => h.id === id);
    if (!hen || !this.canReseat || hen.desk === desk || desk < 0 || desk >= this.desks) return false;
    const other = hens.find((h) => h.desk === desk);
    if (other) other.desk = hen.desk;
    hen.desk = desk;
    this.floor = null;
    this.events.push({ type: "seat", hens: other ? [hen.id, other.id] : [hen.id] });
    return true;
  }

  /** The office is big enough to need a manager, or it was agreed. */
  get canHaveManager(): boolean {
    return this.state.pods >= B.MANAGER_PODS || this.agreed("standing");
  }

  /** The first one any time. After that they change over like everybody else, before noon. */
  get canAppoint(): boolean {
    const s = this.state;
    return this.open && this.canHaveManager && s.hens.length > 1 && (s.manager === null || this.canReseat);
  }

  /** She gets the desk by the door. If somebody had it, that hen takes hers. */
  appoint(id: number): boolean {
    const s = this.state;
    const hen = s.hens.find((h) => h.id === id);
    if (!hen || !this.canAppoint) return false;
    const last = s.manager;
    s.hens = s.hens.filter((h) => h !== hen);
    if (last) s.hens.push(Object.assign(last, { desk: hen.desk, dawnRank: last.rank }));
    s.manager = Object.assign(hen, { desk: MANAGER_DESK, nap: 0, lay: 0 });
    s.calls = s.calls.filter((c) => c.hen !== id);
    // Nobody can hire her away or send her on a course from there.
    if (s.memo?.hen === id) this.withdraw();
    this.events.push({ type: "manager", hen: id, before: last?.id ?? null });
    return true;
  }

  /** Whether she runs the days from tomorrow. It is settled in the morning, not at 4:59. */
  handOverDays(toHer: boolean): void {
    this.state.handed = toHer && this.state.manager !== null;
  }

  // ---- Memos --------------------------------------------------------------

  /** What it takes to say yes to this one. */
  get memoPrice(): number {
    const { memo } = this.state;
    return memo?.id === "course" || memo?.id === "agency" ? memo.eggs : 0;
  }

  /** Why the player cannot say yes right now. */
  get memoBlocked(): "eggs" | "desks" | null {
    const { memo, hens, eggs } = this.state;
    if (memo?.id === "agency" && memo.hen === null && hens.length >= this.desks) return "desks";
    return eggs < this.memoPrice ? "eggs" : null;
  }

  answerMemo(yes: boolean): boolean {
    const s = this.state;
    const { memo } = s;
    if (!memo || !this.open || (yes && (this.memoBlocked !== null || !this.spend(this.memoPrice)))) return false;
    s.memo = null;
    this.events.push({ type: "memoAnswered", memo, yes });
    if (yes) this.agree(memo);
    return true;
  }

  private agree(memo: Memo): void {
    const s = this.state;
    const hen = s.hens.find((h) => h.id === memo.hen);
    switch (memo.id) {
      case "fox":
        if (hen) this.release(hen, "fox");
        // He bought her. Nobody laid these.
        s.eggs += memo.eggs;
        return;
      case "agency": {
        if (hen) this.release(hen, "agency");
        const her = { ...newHen(s.nextHen++, memo.name!, memo.trait, this.freeDesk, s.company.office), rank: memo.rank };
        s.hens.push(her);
        this.events.push({ type: "hire", hen: her.id });
        return;
      }
      case "course":
      case "noise":
        if (!hen) return;
        hen.trait = memo.trait;
        this.floor = null;
        this.events.push({ type: "trait", hen: hen.id });
        return;
      case "cake":
        s.today.stop = B.CAKE_STOPS;
        s.today.awake = true;
        for (const h of s.hens) {
          if (h.nap <= 0) continue;
          h.nap = 0;
          this.events.push({ type: "wake", hen: h.id });
        }
        return;
      case "late":
        s.overtime += memo.eggs;
        s.tomorrow.tired = true;
        return;
      case "sooner":
      case "later": {
        const { today, tomorrow } = memo.id === "sooner" ? B.SOONER : B.LATER;
        s.quota = memo.eggs;
        s.today.asks = today;
        s.tomorrow.asks = tomorrow;
        return;
      }
      case "bet":
        s.today.bet = memo.eggs;
        return;
    }
  }

  /** Out of the door, with her things in a box. */
  private release(hen: Hen, to: "fox" | "agency"): void {
    const s = this.state;
    s.hens = s.hens.filter((h) => h !== hen);
    s.calls = s.calls.filter((c) => c.hen !== hen.id);
    this.remember([hen]);
    s.departed.unshift({ name: hen.name, rank: hen.rank, day: s.day, to });
    s.departed.length = Math.min(s.departed.length, 40);
    this.events.push({ type: "left", hen: hen.id, desk: hen.desk, name: hen.name, to });
  }

  private withdraw(): void {
    if (!this.state.memo) return;
    this.state.memo = null;
    this.events.push({ type: "memoGone" });
  }

  /** Whether there will be one today, and when. The manager deals with hers by herself. */
  private memoToday(): number {
    const s = this.state;
    if (s.managed || s.day < B.MEMO_FROM || s.day - s.memoDay < 2) return -1;
    if (s.filed.length && this.random() >= B.MEMO_CHANCE) return -1;
    const [latest, earliest] = B.MEMO_ARRIVES;
    return B.DAY_SECONDS * (latest + (earliest - latest) * this.random());
  }

  private deliver(): void {
    const s = this.state;
    s.memoDue = -1;
    s.memo = draw(this, () => this.random());
    if (!s.memo) return;
    s.memoDay = s.day;
    s.filed = [...s.filed, s.memo.id].slice(-B.MEMOS_KEPT);
    this.events.push({ type: "memo", id: s.memo.id });
  }

  // ---- Names --------------------------------------------------------------

  /** Whether somebody else here is already called that. */
  nameTaken(id: number, name: string): string | null {
    const { hens, manager } = this.state;
    const same = (other: string) => other.toLowerCase() === tidyName(name).toLowerCase();
    return [...hens, ...(manager ? [manager] : [])].find((h) => h.id !== id && same(h.name))?.name ?? null;
  }

  rename(id: number, name: string): boolean {
    const hen = this.hen(id);
    const now = tidyName(name);
    if (!hen || !now || now === hen.name || this.nameTaken(id, now)) return false;
    hen.name = now;
    this.events.push({ type: "name", hen: id });
    return true;
  }

  // ---- Hands-on work ------------------------------------------------------

  /** Tap a hen: wakes her if asleep, and startles an egg out of her. */
  /** Nobody else here has got this far. */
  isFirst(hen: Hen): boolean {
    return hen.rank > 0 && this.state.hens.every((h) => h === hen || h.rank < hen.rank);
  }

  poke(id: number): boolean {
    const hen = this.state.hens.find((h) => h.id === id);
    if (hen && this.takeCall(id)) return true;
    if (!hen || !this.open || hen.pokeWait > 0) return false;
    let seconds = B.POKE_SECONDS;
    if (hen.nap > 0) {
      hen.nap = 0;
      seconds = B.WAKE_SECONDS;
      this.events.push({ type: "wake", hen: id });
    }
    if (this.has("poster")) seconds *= B.POSTER_POKE_FACTOR;
    hen.pokeWait = B.POKE_COOLDOWN;
    this.layEggs(hen, Math.max(1, this.henRate(hen) * seconds), true);
    return true;
  }

  catchGolden(): boolean {
    if (this.state.golden <= 0 || !this.open) return false;
    this.bringIn("goldenCaught");
    return true;
  }

  private bringIn(type: "goldenCaught" | "goldenSwept"): void {
    this.state.golden = 0;
    const amount = Math.max(1, this.rate * B.GOLDEN_SECONDS);
    this.earn(amount);
    this.events.push({ type, amount });
  }

  answerPhone(): boolean {
    if (this.state.phone <= 0 || !this.open) return false;
    this.state.phone = 0;
    // Once he has been for the first half, it does not get to be morning again.
    const latest = this.state.noon ? this.firstVisit : B.DAY_SECONDS;
    this.state.clock = Math.min(latest, this.state.clock + B.PHONE_STALLS_FOR);
    this.events.push({ type: "phoneAnswered" });
    return true;
  }

  /** The phone on a hen's own desk. */
  takeCall(id: number): boolean {
    const s = this.state;
    const hen = s.hens.find((h) => h.id === id);
    if (!hen || !this.open || !s.calls.some((c) => c.hen === id)) return false;
    s.calls = s.calls.filter((c) => c.hen !== id);
    this.events.push({ type: "callTaken", hen: id });
    this.layEggs(hen, this.callWorth(hen), true);
    return true;
  }

  private callWorth(hen: Hen): number {
    let amount = 0;
    for (const h of this.state.hens) if (podOf(h) === podOf(hen)) amount += this.henRate(h) * B.CALL_SECONDS;
    return Math.max(1, amount);
  }

  private earn(amount: number): void {
    this.state.eggs += amount;
    this.state.totals.laid += amount;
  }

  private layEggs(hen: Hen, amount: number, poked: boolean): void {
    hen.laid += amount;
    this.earn(amount);
    this.events.push({ type: "lay", hen: hen.id, amount, poked });
  }

  private random(): number {
    // mulberry32, so a seed replays the same office.
    let t = (this.state.seed = (this.state.seed + 0x6d2b79f5) >>> 0);
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }

  // ---- Time ---------------------------------------------------------------

  step(dt: number): void {
    // Small slices keep egg timing right at high test speeds. With nobody watching,
    // four times as big is close enough, and a night is over in a blink.
    const most = this.alone ? 1 : 0.25;
    while (dt > 0) {
      const slice = Math.min(dt, most);
      dt -= slice;
      if (this.state.visit) this.stepVisit(this.state.visit, slice);
      else this.stepWork(slice);
    }
  }

  private stepWork(dt: number): void {
    const s = this.state;
    const still = s.clock > B.NOON ? s.quiet : [];
    const stopped = s.today.stop > 0;
    s.today.stop = Math.max(0, s.today.stop - dt);
    for (const hen of s.hens) {
      if (hen.pokeWait > 0) hen.pokeWait = Math.max(0, hen.pokeWait - dt);
      if (stopped) continue;
      if (hen.nap > 0) {
        hen.nap = Math.max(0, hen.nap - dt);
        if (hen.nap === 0) this.events.push({ type: "wake", hen: hen.id });
        continue;
      }
      const pod = podOf(hen);
      if (still.length && still.includes(pod)) continue;
      const { every, lasts } = this.naps(hen);
      if (this.random() < dt / every) {
        hen.nap = lasts;
        this.events.push({ type: "nap", hen: hen.id });
        continue;
      }
      hen.lay += (dt / B.LAY_SECONDS) * (s.slow[pod]! > 0 ? B.CALL_SLOWS_TO : 1);
      if (hen.lay >= 1) {
        hen.lay -= 1;
        this.layEggs(hen, this.henRate(hen) * B.LAY_SECONDS, false);
      }
    }

    if (s.golden > 0) {
      s.golden = Math.max(0, s.golden - dt);
      if (s.golden === 0) {
        if (this.has("polisher")) this.bringIn("goldenSwept");
        else this.events.push({ type: "goldenGone" });
      }
    } else if (this.has("nest") && this.random() < dt / B.GOLDEN_EVERY) {
      s.golden = B.GOLDEN_LASTS;
      this.events.push({ type: "golden" });
    }

    this.stepCalls(dt);

    const before = s.clock;
    s.clock -= dt;
    if (s.managed && Math.floor(before / B.MANAGER_LOOKS_EVERY) !== Math.floor(s.clock / B.MANAGER_LOOKS_EVERY)) doTheBooks(this);
    if (before > B.NOON && s.clock <= B.NOON) s.quiet = [];
    if (before > s.memoDue && s.clock <= s.memoDue) this.deliver();
    if (this.place.twice && !s.noon && !s.truck && before > this.firstVisit && s.clock <= this.firstVisit) {
      s.clock = this.firstVisit;
      return this.startVisit();
    }
    if (s.phone > 0) {
      s.phone = Math.max(0, s.phone - dt);
      if (s.phone === 0) this.events.push({ type: "phoneGone" });
    } else if (this.has("phone") && before > s.phoneDue && s.clock <= s.phoneDue) {
      s.phone = B.PHONE_RINGS_FOR;
      s.phoneDue = -1;
      this.events.push({ type: "phone" });
    }

    if (s.clock <= 0) this.startVisit();
  }

  /** On the manager's days they go through to her, and she deals with them. */
  private stepCalls(dt: number): void {
    const s = this.state;
    if (!this.place.calls) return;
    for (const [pod, left] of s.slow.entries()) if (left > 0) s.slow[pod] = Math.max(0, left - dt);
    if (s.managed) return;
    for (const call of s.calls) {
      call.left -= dt;
      const hen = call.left <= 0 && s.hens.find((h) => h.id === call.hen);
      if (!hen) continue;
      if (this.has("switchboard")) {
        this.events.push({ type: "callPassed", hen: hen.id });
        this.layEggs(hen, this.callWorth(hen) * B.SWITCHBOARD_SHARE, false);
        continue;
      }
      s.slow[podOf(hen)] = B.CALL_SLOWS_FOR;
      this.events.push({ type: "callMissed", hen: hen.id });
    }
    s.calls = s.calls.filter((c) => c.left > 0);
    if (this.random() >= (dt * s.pods) / B.CALL_EVERY) return;
    const free = s.hens.filter((h) => h.nap <= 0 && !s.calls.some((c) => c.hen === h.id));
    const hen = free[Math.floor(this.random() * free.length)];
    if (!hen) return;
    s.calls.push({ hen: hen.id, left: B.CALL_RINGS_FOR });
    this.events.push({ type: "call", hen: hen.id });
  }

  // ---- The farmer ---------------------------------------------------------

  private startVisit(): void {
    const s = this.state;
    const { amount, noon } = this.due;
    if (!noon) s.clock = 0;
    this.quieten();
    const eggs = Math.floor(s.eggs);
    if (s.today.bet > 0) {
      const won = eggs >= s.today.bet;
      s.tomorrow.asks = won ? B.BET.won : B.BET.lost;
      s.today.bet = 0;
      this.events.push({ type: won ? "betWon" : "betLost" });
    }
    const shortfall = Math.max(0, amount - eggs);
    // Hens only ever leave in front of the player.
    const stage = s.truck ? "nobody" : shortfall > 0 && this.alone ? "wait" : "arrive";
    s.visit = {
      stage,
      left: B.VISIT[stage],
      quota: amount,
      paid: amount - shortfall,
      shortfall,
      picked: [],
      taken: [],
      nextQuota: 0,
    };
    this.events.push({ type: "visit", stage });
  }

  /** Whatever was going on stops when a visit starts. */
  private quieten(): void {
    const s = this.state;
    s.golden = 0;
    s.phone = 0;
    s.calls = [];
    this.withdraw();
    for (const hen of s.hens) hen.nap = 0;
  }

  private enter(stage: VisitStage, seconds: number): void {
    this.state.visit!.stage = stage;
    this.state.visit!.left = seconds;
    this.events.push({ type: "visit", stage });
  }

  private stepVisit(v: Visit, dt: number): void {
    // He waits for the player, and an empty office waits for the next one.
    if (v.stage === "gone" || (v.stage === "wait" && this.alone)) return;
    v.left -= dt;
    if (v.left > 0) return;
    switch (v.stage) {
      case "nobody":
        return this.settle(true);
      case "wait":
      case "arrive":
        if (this.state.moving) return this.pack(this.state.moving.keep);
        this.state.eggs -= v.paid;
        return this.enter("count", B.VISIT.count);
      case "count":
        if (v.shortfall === 0) return this.settle(true);
        // Down to the last hen, there is nothing to choose.
        if (this.mostHeTakes === 0) return this.settle(false);
        return this.enter("choose", B.VISIT.choose);
      case "choose":
        this.handOver(this.settles(v.picked) ? v.picked : this.suggestPayment());
        return;
      case "load":
        return this.state.moving ? this.enter("gone", 0) : this.settle(false);
      case "leave":
        return this.state.clock > 0 ? this.afternoon() : this.newDay();
    }
  }

  /** The most hens he will take. He always leaves one. */
  get mostHeTakes(): number {
    return Math.max(0, this.state.hens.length - 1);
  }

  /** Whether these hens settle the shortfall (or are all he can take). */
  settles(ids: readonly number[]): boolean {
    const v = this.state.visit;
    if (!v) return false;
    if (ids.length > this.mostHeTakes) return false;
    if (ids.length === this.mostHeTakes) return true;
    return this.valueOf(ids) >= v.shortfall;
  }

  valueOf(ids: readonly number[]): number {
    return ids.reduce((sum, id) => sum + (this.hen(id) ? this.covers(this.hen(id)!) : 0), 0);
  }

  /**
   * Two ways to pay. "juniors" empties desks from the bottom up: many birds,
   * cheap to replace. "seniors" gives up as few birds as possible: the desks
   * stay full, but the promotions are gone.
   */
  suggestPayment(style: PayStyle = "juniors"): number[] {
    const v = this.state.visit;
    if (!v) return [];
    const line = this.state.hens
      .map((hen) => ({ id: hen.id, value: this.covers(hen) }))
      .sort((a, b) => a.value - b.value || b.id - a.id);
    const useful = line.filter((h) => h.value > 0);
    if (style === "seniors") useful.reverse();
    const picked: typeof line = [];
    let sum = 0;
    for (const hen of useful) {
      if (sum >= v.shortfall || picked.length >= this.mostHeTakes) break;
      picked.push(hen);
      sum += hen.value;
    }
    // Not enough birds that way: try again from the top, then give him everyone.
    if (sum < v.shortfall) {
      if (style === "juniors") return this.suggestPayment("seniors");
      return line.reverse().slice(0, this.mostHeTakes).map((h) => h.id);
    }
    // The last bird in may be bigger than needed, or make others unnecessary.
    const last = picked.at(-1)!;
    const rest = sum - last.value;
    const smaller = line.find((h) => !picked.includes(h) && rest + h.value >= v.shortfall);
    if (smaller && smaller.value < last.value) {
      picked[picked.length - 1] = smaller;
      sum = rest + smaller.value;
    }
    for (const hen of [...picked].sort((a, b) => b.value - a.value)) {
      if (sum - hen.value < v.shortfall) continue;
      picked.splice(picked.indexOf(hen), 1);
      sum -= hen.value;
    }
    return picked.map((h) => h.id);
  }

  /** Remember the player's selection, so running out of time still uses it. */
  pick(ids: readonly number[]): void {
    if (this.state.visit) this.state.visit.picked = [...ids];
  }

  handOver(ids: readonly number[]): boolean {
    const s = this.state;
    const v = s.visit;
    if (!v || v.stage !== "choose" || !this.settles(ids)) return false;
    const going = new Set(ids);
    v.taken = s.hens.filter((h) => going.has(h.id));
    s.hens = s.hens.filter((h) => !going.has(h.id));
    this.remember(v.taken);
    s.totals.lost += v.taken.length;
    s.departed.unshift(...v.taken.map((h) => ({ name: h.name, rank: h.rank, day: s.day })));
    s.departed.length = Math.min(s.departed.length, 40);
    const seconds = B.VISIT.loadBase + B.VISIT.loadPerHen * v.taken.length;
    this.enter("load", Math.min(seconds, B.VISIT.loadMax));
    return true;
  }

  /** What losing them does to the ones who stay. */
  private remember(taken: readonly Hen[]): void {
    const s = this.state;
    for (const gone of taken) {
      if (gone.trait === "liked") {
        const pods = this.place.open ? Array.from({ length: s.pods }, (_, pod) => pod) : [podOf(gone)];
        s.quiet = [...new Set([...s.quiet, ...pods])];
      }
      // She had been here long enough to have something on her desk.
      const near = gone.days > 0 && beside(gone.desk).map((desk) => s.hens.find((h) => h.desk === desk)).find((h) => h && h.keeps === null);
      if (near) near.keeps = gone.name;
    }
  }

  /** Once in each office, where it was agreed, he can be talked round. */
  get canLetGo(): boolean {
    return this.state.visit?.stage === "choose" && this.agreed("faith") && !this.state.letGo;
  }

  askHimToLetGo(): boolean {
    if (!this.canLetGo) return false;
    this.state.letGo = true;
    this.settle(false);
    return true;
  }

  private settle(met: boolean): void {
    const s = this.state;
    const v = s.visit!;
    const held = v.paid + Math.floor(s.eggs);
    // One day has one result, even where he comes twice: both halves have to be there.
    const missedBefore = s.noon?.met === false;
    if (!met && !missedBefore) s.totals.missed++;
    if (!met) s.streak = 0;
    if (s.clock > 0) {
      s.noon = { held: v.paid, taken: v.taken.length, met };
      return this.enter("leave", B.VISIT.leave);
    }
    if (met && !missedBefore) {
      s.streak++;
      s.totals.met++;
      s.totals.bestStreak = Math.max(s.totals.bestStreak, s.streak);
    }
    if (!s.truck) {
      s.days.push({ day: s.day, quota: s.quota, held: held + (s.noon?.held ?? 0), taken: v.taken.length + (s.noon?.taken ?? 0) });
      s.days.splice(0, s.days.length - B.DAYS_KEPT);
      v.nextQuota = this.nextQuota(met && !missedBefore);
    }
    if (v.stage === "nobody") return this.newDay();
    this.enter("leave", B.VISIT.leave);
  }

  /** He has been, and there is still half a day to go. */
  private afternoon(): void {
    this.state.visit = null;
    this.events.push({ type: "afternoon" });
  }

  /** "The farmer saw what you can do." The target follows output, within limits. */
  nextQuota(met: boolean): number {
    const { today, tomorrow } = this.state;
    const ruled = this.state.handed || this.alone;
    const most = this.mostHeAsks(ruled);
    // What was agreed about today is over. Only what he would have asked counts.
    const next = Math.min(most, this.ordinarily(() => this.asksNext(met, this.state.quota / today.asks)));
    if (tomorrow.asks === 1) return next;
    const agreed = tidy(next * tomorrow.asks);
    // Not on her days. She has to be able to manage it.
    return ruled ? Math.min(most, agreed) : agreed;
  }

  /** As on a day about which nothing has been agreed. */
  private ordinarily<T>(read: () => T): T {
    const { today } = this.state;
    this.state.today = usual();
    try {
      return read();
    } finally {
      this.state.today = today;
    }
  }

  private asksNext(met: boolean, asked: number): number {
    const s = this.state;
    const t = Math.min(1, s.day / B.QUOTA_SHARE_DAYS);
    const share = B.QUOTA_SHARE_START + (B.QUOTA_SHARE_END - B.QUOTA_SHARE_START) * t;
    let next = share * this.rate * B.DAY_SECONDS * this.asks;
    next = Math.min(next, asked * B.QUOTA_MAX_GROWTH);
    // A miss still follows output. Otherwise missing on purpose every day
    // would pin the target near zero for the price of one hen.
    next = met ? Math.max(next, asked * B.QUOTA_MIN_GROWTH) : next * B.QUOTA_AFTER_MISS;
    if (this.has("cabinet")) next *= B.CABINET_FACTOR;
    return tidy(Math.max(B.FIRST_QUOTA / 2, next));
  }

  /** What he wants here, against Downtown. */
  private get asks(): number {
    return this.place.asks * (this.has("green") ? B.GREEN_FACTOR : 1);
  }

  /** Targets grow every day whether or not the office does, so they need a ceiling. */
  private mostHeAsks(managed: boolean): number {
    return this.ordinarily(() => this.ceiling(managed));
  }

  private ceiling(managed: boolean): number {
    const { hens, quiet } = this.state;
    const share = managed ? B.QUOTA_CEILING_MANAGED : this.complete ? B.QUOTA_CEILING_COMPLETE : B.QUOTA_CEILING;
    let laid = 0;
    // A department that will lay nothing until noon is not asked for its morning.
    for (const h of hens) laid += this.henRate(h) * this.uptime(h) * (quiet.includes(podOf(h)) ? B.NOON : B.DAY_SECONDS);
    return Math.max(B.FIRST_QUOTA / 2, tidy(laid * share * this.asks, Math.floor));
  }

  private newDay(): void {
    const s = this.state;
    // The player may have handed over, or taken over, since he said a number.
    s.quota = s.truck ? 0 : this.nextQuota(s.visit!.shortfall === 0 && s.noon?.met !== false);
    s.today = s.tomorrow;
    s.tomorrow = usual();
    s.visit = null;
    s.noon = null;
    s.trained = false;
    s.managed = s.manager !== null && (s.handed || this.alone);
    s.day++;
    s.clock = B.DAY_SECONDS;
    for (const hen of s.manager ? [...s.hens, s.manager] : s.hens) {
      hen.dawnRank = hen.rank;
      hen.days++;
    }
    if (this.has("copier")) this.earn(s.quota * B.COPIER_SHARE);
    const overtime = s.overtime;
    s.overtime = 0;
    if (overtime > 0) this.earn(overtime);
    // The phone rings on two days out of three, mid-shift.
    s.phoneDue = !s.truck && this.random() < 2 / 3 ? B.DAY_SECONDS * (0.35 + 0.35 * this.random()) : -1;
    s.memoDue = this.memoToday();
    this.events.push({ type: "newDay", overtime });
  }

  // ---- Away ---------------------------------------------------------------

  /**
   * The clock stops while the player is away, so the farmer never collects behind
   * their back. Overtime stays locked until after his next visit, so leaving
   * is not a way to stall him either.
   */
  away(seconds: number): number {
    const amount = this.overtimeFor(seconds);
    this.state.overtime += amount;
    return amount;
  }

  /** What the flock lays if the player is gone this long, without a manager's days. */
  overtimeFor(seconds: number): number {
    return seconds < B.AWAY_MIN_SECONDS ? 0 : this.ordinarily(() => this.rate) * B.AWAY_RATE * Math.min(seconds, B.AWAY_CAP_SECONDS);
  }

  /** Whether the manager can carry on by herself from here. Nobody is owed and nobody is packing. */
  get sheCanRun(): boolean {
    const { manager, visit, moving } = this.state;
    return manager !== null && moving === null && !(visit && visit.shortfall > 0);
  }

  /**
   * The player was gone for this long. Up to two hours is overtime. After that a
   * manager has worked real days instead, and stops the clock if she is ever short.
   */
  absent(seconds: number): { overtime: number; report: Report | null } {
    if (seconds <= B.AWAY_CAP_SECONDS || !this.sheCanRun) return { overtime: this.away(seconds), report: null };
    const s = this.state;
    const report: Report = { days: 0, hired: [], promoted: [], waiting: false };
    const owed = this.rate * B.AWAY_RATE * B.AWAY_CAP_SECONDS;
    const from = { day: s.day, laid: s.totals.laid };
    let handed = 0;
    let released = 0;
    this.alone = true;
    this.events.length = 0;
    s.managed = true;
    s.calls = [];
    s.memo = null;
    s.memoDue = -1;
    if (!s.visit && !s.truck) s.quota = Math.min(s.quota, this.mostHeAsks(true));
    for (let left = Math.min(seconds, B.MANAGER_CAP_SECONDS); left > 0 && s.visit?.stage !== "wait"; left -= 1) {
      this.step(Math.min(1, left));
      for (const e of this.events) {
        if (e.type === "hire") report.hired.push(this.hen(e.hen)!.name);
        if (e.type === "promote") report.promoted.push({ name: this.hen(e.hen)!.name, rank: this.hen(e.hen)!.rank });
        if (e.type === "visit" && e.stage === "count") handed += s.visit?.paid ?? 0;
        if (e.type === "newDay") released += e.overtime;
      }
      this.events.length = 0;
    }
    this.alone = false;
    report.days = s.day - from.day;
    report.waiting = s.visit?.stage === "wait";
    // Long after there is much to promote, two hours of overtime can come to more
    // than a night of days. Staying away longer should never pay less.
    const kept = s.totals.laid - from.laid - handed - released;
    const overtime = Math.max(0, owed - kept);
    s.overtime += overtime;
    return { overtime, report };
  }

  // ---- The next office ----------------------------------------------------

  /** How many have reached the top, out of the number it takes. */
  get atTheTop(): number {
    const { hens, manager } = this.state;
    return [...hens, ...(manager ? [manager] : [])].filter((h) => h.rank === this.topRank).length;
  }

  get canMove(): boolean {
    const s = this.state;
    return this.open && s.company.office < C.LAST_OFFICE && s.pods >= C.MOVE_PODS && this.atTheTop >= this.place.tops;
  }

  /** How many hens come with you. */
  get brings(): number {
    return this.agreed("relocation") ? C.BRINGS_MORE : C.BRINGS;
  }

  /** Shares you would leave with today. */
  get sharesHere(): number {
    return C.sharesFor(this.state.totals.laid);
  }

  /** Three the company has not agreed to yet. Asking again does not change them. */
  get policiesOffered(): C.PolicyDef[] {
    const { origin, office, policies } = this.state.company;
    const left = C.POLICIES.filter((p) => !policies.includes(p.id));
    let roll = (origin ^ Math.imul(office + 1, 0x9e3779b1)) >>> 0;
    const offered: C.PolicyDef[] = [];
    while (offered.length < C.POLICIES_OFFERED && left.length) {
      roll = Math.imul(roll ^ (roll >>> 15), 0x2c1b3c6d) >>> 0;
      roll = (roll ^ (roll >>> 12)) >>> 0;
      offered.push(...left.splice(roll % left.length, 1));
    }
    return offered;
  }

  /** Moving day. He comes at once, for everybody you are not taking. */
  moveOut(keep: readonly number[], policy: PolicyId): boolean {
    const s = this.state;
    const all = [...s.hens, ...(s.manager ? [s.manager] : [])];
    if (!this.canMove || new Set(keep).size !== this.brings || !keep.every((id) => all.some((h) => h.id === id))) return false;
    if (!this.policiesOffered.some((p) => p.id === policy)) return false;
    s.moving = { keep: [...keep], policy };
    s.clock = 0;
    this.quieten();
    s.visit = { stage: "arrive", left: B.VISIT.arrive, quota: 0, paid: 0, shortfall: 0, picked: [], taken: [], nextQuota: 0 };
    this.events.push({ type: "visit", stage: "arrive" });
    return true;
  }

  private pack(keep: readonly number[]): void {
    const s = this.state;
    const all = [...s.hens, ...(s.manager ? [s.manager] : [])];
    s.visit!.taken = all.filter((h) => !keep.includes(h.id));
    s.hens = all.filter((h) => keep.includes(h.id));
    s.manager = null;
    this.enter("load", B.VISIT.move);
  }

  /** Everybody else has gone. The ones you kept start again as interns, somewhere bigger. */
  moveIn(): boolean {
    const old = this.state;
    if (!old.moving || old.visit?.stage !== "gone") return false;
    const c = old.company;
    const shares = this.sharesHere;
    const state = Game.fresh(Math.floor(this.random() * 2 ** 32), {
      office: c.office + 1,
      shares: c.shares + shares,
      policies: [...c.policies, old.moving.policy],
      origin: c.origin,
      past: [...c.past, {
        office: c.office, days: old.day, laid: old.totals.laid, lost: old.totals.lost + old.visit.taken.length, shares, brought: old.hens.map((h) => h.name),
      }],
    });
    state.names = old.names;
    state.filed = old.filed;
    state.hens = old.hens.map((h, i) => ({ ...h, id: i, desk: i, rank: 0, dawnRank: 0, lay: i / old.hens.length, nap: 0, pokeWait: 0 }));
    state.nextHen = state.hens.length;
    this.state = state;
    this.floor = null;
    if (this.agreed("kitchen")) state.assets = { coffee: true, cooler: true };
    state.next = this.whoIsNext();
    this.events.length = 0;
    return true;
  }
}

export function podOf(hen: Hen): number {
  return Math.floor(hen.desk / B.DESKS_PER_POD);
}

/** The desks on either side of this one, in the same row of four. */
export function beside(desk: number): number[] {
  if (desk < 0) return [];
  const row = Math.floor(desk / 4);
  return [desk - 1, desk + 1].filter((d) => d >= 0 && Math.floor(d / 4) === row);
}

function newHen(id: number, name: string, trait: TraitId | null, desk: number, from: number): Hen {
  return {
    id,
    name,
    rank: 0,
    dawnRank: -1,
    desk,
    lay: 0,
    nap: 0,
    pokeWait: 0,
    laid: 0,
    days: 0,
    trait,
    keeps: null,
    from,
  };
}

/** As long as there is room for on the plate by the door. */
export const NAME_LENGTH = 16;
/** A name as it will be written, whatever was typed. */
export const tidyName = (name: string): string => [...name.replace(/\s+/g, " ").trim()].slice(0, NAME_LENGTH).join("").trim();

/** Round to two significant figures, so targets read like targets. */
export function tidy(n: number, round = Math.ceil): number {
  if (n < 100) return round(n / 5) * 5;
  const unit = 10 ** (Math.floor(Math.log10(n)) - 1);
  return round(n / unit) * unit;
}
