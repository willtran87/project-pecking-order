// The whole game, with no rendering in it. The scene and the HUD read `state`
// and drain `events`; they never change anything except through these methods.

import * as B from "./balance.ts";
import type { AssetId } from "./balance.ts";
import { nameFor } from "./names.ts";

export interface Hen {
  id: number;
  name: string;
  rank: number;
  /** Rank at the start of today. The farmer gives no credit for same-day changes; -1 = hired today. */
  dawnRank: number;
  /** Desk index. Desk / DESKS_PER_POD is her department. */
  desk: number;
  /** Progress towards her next egg, 0..1. */
  lay: number;
  /** Seconds of sleep left. 0 = awake. */
  nap: number;
  pokeWait: number;
  laid: number;
  days: number;
}

export type PayStyle = "juniors" | "seniors";

export type VisitStage = "arrive" | "count" | "choose" | "load" | "leave";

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
  /** Most recent birds the farmer took, newest first. */
  departed: { name: string; rank: number; day: number }[];
  /** The last DAYS_KEPT days, oldest first. */
  days: DayRecord[];
  seed: number;
}

export type GameEvent =
  | { type: "lay"; hen: number; amount: number; poked: boolean }
  | { type: "hire" | "promote" | "nap" | "wake"; hen: number }
  | { type: "lease"; pod: number }
  | { type: "rooster"; pod: number }
  | { type: "asset"; id: AssetId }
  | { type: "golden" | "goldenGone" | "phone" | "phoneGone" | "phoneAnswered" }
  | { type: "goldenCaught"; amount: number }
  | { type: "visit"; stage: VisitStage }
  | { type: "newDay"; overtime: number };

export const SAVE_VERSION = 1;

export class Game {
  state: GameState;
  events: GameEvent[] = [];

  constructor(state?: GameState, seed = 1) {
    this.state = state ?? Game.fresh(seed);
    // Offices saved before the days were written down.
    this.state.days ??= [];
    // Offices saved before the target had a ceiling can owe several days' work.
    if (state) this.state.quota = Math.min(this.state.quota, this.mostHeAsks);
  }

  static fresh(seed: number): GameState {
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
    };
    for (let i = 0; i < B.START_HENS; i++) {
      // The starters already count as staff, so day one is survivable.
      state.hens.push({ ...newHen(state.nextHen++, i), dawnRank: 0, lay: i / B.START_HENS });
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
    return this.state.hens.find((h) => h.id === id);
  }

  /** Every desk filled, everyone at the top, and nothing left in the shop. */
  get complete(): boolean {
    const { pods, hens, roosters } = this.state;
    return pods === B.MAX_PODS
      && hens.length === this.desks
      && hens.every((h) => h.rank === B.RANKS.length - 1)
      && roosters.every(Boolean)
      && B.ASSETS.every((a) => this.has(a.id));
  }

  get streakBonus(): number {
    const step = B.STREAK_STEP * (this.has("wall") ? 2 : 1);
    return Math.min(this.state.streak, B.STREAK_CAP) * step;
  }

  get multiplier(): number {
    let m = 1 + this.streakBonus;
    if (this.has("coffee")) m *= B.COFFEE_BONUS;
    if (this.has("mainframe")) m *= B.MAINFRAME_BONUS;
    return m;
  }

  /** Eggs per second for one hen while she is awake. */
  henRate(hen: Hen, rank = hen.rank): number {
    const boss = this.state.roosters[podOf(hen)] ? 1 + B.ROOSTER_BONUS : 1;
    return B.RANKS[rank]!.rate * boss * this.multiplier;
  }

  /** Share of the day a hen at this desk is expected to be awake. */
  uptime(pod: number): number {
    const awake = B.NAP_EVERY * (this.has("cooler") ? B.COOLER_NAP_FACTOR : 1);
    const asleep = this.state.roosters[pod] ? B.ROOSTER_WAKES_AFTER : B.NAP_LASTS;
    return awake / (awake + asleep);
  }

  /** Expected eggs per second across the flock, naps included. */
  get rate(): number {
    let sum = 0;
    for (const h of this.state.hens) sum += this.henRate(h) * this.uptime(podOf(h));
    return sum;
  }

  /** Eggs we expect to be holding at 5:00 if nothing more is bought. */
  get projected(): number {
    return this.state.eggs + this.rate * this.state.clock;
  }

  /** What the farmer lets one hen stand in for, in eggs. */
  covers(hen: Hen): number {
    if (hen.dawnRank < 0) return 0;
    const table = this.has("table") ? B.TABLE_FACTOR : 1;
    return Math.ceil(this.henRate(hen, hen.dawnRank) * B.HEN_COVERS_SECONDS * table);
  }

  // ---- Prices -------------------------------------------------------------

  get hirePrice(): number {
    const extra = Math.max(0, this.state.hens.length - B.START_HENS);
    return Math.round(B.HIRE_PRICE * B.HIRE_GROWTH ** extra);
  }

  promotePrice(toRank: number): number {
    const above = this.state.hens.filter((h) => h.rank >= toRank).length;
    return Math.round(B.RANKS[toRank]!.price * B.PROMOTE_GROWTH ** above);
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
    if (this.state.hens.length >= this.desks || !this.spend(this.hirePrice)) return false;
    const taken = new Set(this.state.hens.map((h) => h.desk));
    let desk = 0;
    while (taken.has(desk)) desk++;
    const hen = newHen(this.state.nextHen++, desk);
    this.state.hens.push(hen);
    this.events.push({ type: "hire", hen: hen.id });
    return true;
  }

  /** Who goes up next: the longest-serving hen one rank below. */
  candidate(toRank: number): Hen | undefined {
    return this.state.hens.find((h) => h.rank === toRank - 1);
  }

  promote(toRank: number): boolean {
    const hen = this.candidate(toRank);
    if (!hen || !this.spend(this.promotePrice(toRank))) return false;
    hen.rank = toRank;
    hen.nap = 0;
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
    const def = B.ASSETS.find((a) => a.id === id)!;
    if (this.has(id) || !this.spend(def.price)) return false;
    this.state.assets[id] = true;
    this.events.push({ type: "asset", id });
    return true;
  }

  // ---- Hands-on work ------------------------------------------------------

  /** Tap a hen: wakes her if asleep, and startles an egg out of her. */
  poke(id: number): boolean {
    const hen = this.hen(id);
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
    this.state.golden = 0;
    const amount = Math.max(1, this.rate * B.GOLDEN_SECONDS);
    this.earn(amount);
    this.events.push({ type: "goldenCaught", amount });
    return true;
  }

  answerPhone(): boolean {
    if (this.state.phone <= 0 || !this.open) return false;
    this.state.phone = 0;
    this.state.clock = Math.min(B.DAY_SECONDS, this.state.clock + B.PHONE_STALLS_FOR);
    this.events.push({ type: "phoneAnswered" });
    return true;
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
    // Small slices keep egg timing right at high test speeds.
    while (dt > 0) {
      const slice = Math.min(dt, 0.25);
      dt -= slice;
      if (this.state.visit) this.stepVisit(this.state.visit, slice);
      else this.stepWork(slice);
    }
  }

  private stepWork(dt: number): void {
    const s = this.state;
    const napChance = dt / (B.NAP_EVERY * (this.has("cooler") ? B.COOLER_NAP_FACTOR : 1));
    for (const hen of s.hens) {
      if (hen.pokeWait > 0) hen.pokeWait = Math.max(0, hen.pokeWait - dt);
      if (hen.nap > 0) {
        hen.nap = Math.max(0, hen.nap - dt);
        if (hen.nap === 0) this.events.push({ type: "wake", hen: hen.id });
        continue;
      }
      if (this.random() < napChance) {
        hen.nap = s.roosters[podOf(hen)] ? B.ROOSTER_WAKES_AFTER : B.NAP_LASTS;
        this.events.push({ type: "nap", hen: hen.id });
        continue;
      }
      hen.lay += dt / B.LAY_SECONDS;
      if (hen.lay >= 1) {
        hen.lay -= 1;
        this.layEggs(hen, this.henRate(hen) * B.LAY_SECONDS, false);
      }
    }

    if (s.golden > 0) {
      s.golden = Math.max(0, s.golden - dt);
      if (s.golden === 0) this.events.push({ type: "goldenGone" });
    } else if (this.has("nest") && this.random() < dt / B.GOLDEN_EVERY) {
      s.golden = B.GOLDEN_LASTS;
      this.events.push({ type: "golden" });
    }

    const before = s.clock;
    s.clock -= dt;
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

  // ---- The farmer ---------------------------------------------------------

  private startVisit(): void {
    const s = this.state;
    s.clock = 0;
    s.golden = 0;
    s.phone = 0;
    for (const hen of s.hens) hen.nap = 0;
    const eggs = Math.floor(s.eggs);
    s.visit = {
      stage: "arrive",
      left: B.VISIT.arrive,
      quota: s.quota,
      paid: Math.min(eggs, s.quota),
      shortfall: Math.max(0, s.quota - eggs),
      picked: [],
      taken: [],
      nextQuota: 0,
    };
    this.events.push({ type: "visit", stage: "arrive" });
  }

  private enter(stage: VisitStage, seconds: number): void {
    this.state.visit!.stage = stage;
    this.state.visit!.left = seconds;
    this.events.push({ type: "visit", stage });
  }

  private stepVisit(v: Visit, dt: number): void {
    v.left -= dt;
    if (v.left > 0) return;
    switch (v.stage) {
      case "arrive":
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
        return this.settle(false);
      case "leave":
        return this.newDay();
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
    s.totals.lost += v.taken.length;
    s.departed.unshift(...v.taken.map((h) => ({ name: h.name, rank: h.rank, day: s.day })));
    s.departed.length = Math.min(s.departed.length, 40);
    const seconds = B.VISIT.loadBase + B.VISIT.loadPerHen * v.taken.length;
    this.enter("load", Math.min(seconds, B.VISIT.loadMax));
    return true;
  }

  private settle(met: boolean): void {
    const s = this.state;
    if (met) {
      s.streak++;
      s.totals.met++;
      s.totals.bestStreak = Math.max(s.totals.bestStreak, s.streak);
    } else {
      s.streak = 0;
      s.totals.missed++;
    }
    const v = s.visit!;
    s.days.push({ day: s.day, quota: v.quota, held: v.paid + Math.floor(s.eggs), taken: v.taken.length });
    s.days.splice(0, s.days.length - B.DAYS_KEPT);
    v.nextQuota = this.nextQuota(met);
    this.enter("leave", B.VISIT.leave);
  }

  /** "The farmer saw what you can do." The target follows output, within limits. */
  nextQuota(met: boolean): number {
    const s = this.state;
    const t = Math.min(1, s.day / B.QUOTA_SHARE_DAYS);
    const share = B.QUOTA_SHARE_START + (B.QUOTA_SHARE_END - B.QUOTA_SHARE_START) * t;
    let next = share * this.rate * B.DAY_SECONDS;
    next = Math.min(next, s.quota * B.QUOTA_MAX_GROWTH);
    // A miss still follows output. Otherwise missing on purpose every day
    // would pin the target near zero for the price of one hen.
    next = met ? Math.max(next, s.quota * B.QUOTA_MIN_GROWTH) : next * B.QUOTA_AFTER_MISS;
    if (this.has("cabinet")) next *= B.CABINET_FACTOR;
    return Math.min(this.mostHeAsks, tidy(Math.max(B.FIRST_QUOTA / 2, next)));
  }

  /** Targets grow every day whether or not the office does, so they need a ceiling. */
  private get mostHeAsks(): number {
    const share = this.complete ? B.QUOTA_CEILING_COMPLETE : B.QUOTA_CEILING;
    return Math.max(B.FIRST_QUOTA / 2, tidy(this.rate * B.DAY_SECONDS * share, Math.floor));
  }

  private newDay(): void {
    const s = this.state;
    s.quota = s.visit!.nextQuota;
    s.visit = null;
    s.day++;
    s.clock = B.DAY_SECONDS;
    for (const hen of s.hens) {
      hen.dawnRank = hen.rank;
      hen.days++;
    }
    if (this.has("copier")) this.earn(s.quota * B.COPIER_SHARE);
    const overtime = s.overtime;
    s.overtime = 0;
    if (overtime > 0) this.earn(overtime);
    // The phone rings on two days out of three, mid-shift.
    s.phoneDue = this.random() < 2 / 3 ? B.DAY_SECONDS * (0.35 + 0.35 * this.random()) : -1;
    this.events.push({ type: "newDay", overtime });
  }

  // ---- Away ---------------------------------------------------------------

  /**
   * The clock stops while the player is away, so the farmer never collects behind
   * their back. Overtime stays locked until after his next visit, so leaving
   * is not a way to stall him either.
   */
  away(seconds: number): number {
    if (seconds < B.AWAY_MIN_SECONDS) return 0;
    const amount = this.rate * B.AWAY_RATE * Math.min(seconds, B.AWAY_CAP_SECONDS);
    this.state.overtime += amount;
    return amount;
  }
}

export function podOf(hen: Hen): number {
  return Math.floor(hen.desk / B.DESKS_PER_POD);
}

function newHen(serial: number, desk: number): Hen {
  return {
    id: serial,
    name: nameFor(serial),
    rank: 0,
    dawnRank: -1,
    desk,
    lay: 0,
    nap: 0,
    pokeWait: 0,
    laid: 0,
    days: 0,
  };
}

/** Round to two significant figures, so targets read like targets. */
export function tidy(n: number, round = Math.ceil): number {
  if (n < 100) return round(n / 5) * 5;
  const unit = 10 ** (Math.floor(Math.log10(n)) - 1);
  return round(n / unit) * unit;
}
