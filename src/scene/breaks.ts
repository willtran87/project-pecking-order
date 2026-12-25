// Hens on a break. Now and then somebody gets up, uses something the office has
// bought, and goes back to her desk. It is only for show: the rules know nothing
// about it, and she lays just as many eggs as she would have sitting down.

import * as THREE from "three";
import { DESKS_PER_POD, type AssetId } from "../sim/balance.ts";
import type { Game, Hen } from "../sim/game.ts";
import type { MoodName } from "./faces.ts";
import type { Flock } from "./flock.ts";
import { ASSET_SPOTS, STRIP, podCenter, wayAcross, wayOut } from "./layout.ts";

type Point = readonly [x: number, z: number];

/** Somewhere to stand, and how to get there from the nearest aisle that is wide enough. */
interface Stand {
  at: Point;
  /** What she turns to. */
  to: Point;
  via: readonly Point[];
}

export type Noise = "sip" | "clunk" | "bat" | "putt" | "in";

interface Pastime {
  id: AssetId;
  /** One each. Whoever goes furthest in is first. */
  stands: readonly Stand[];
  seconds: number;
  /** It is out on the pavement. */
  outside?: boolean;
  /** What her name tag says while she is there. */
  says: string;
}

const at = (id: AssetId, dx = 0, dz = 0): Point => [ASSET_SPOTS[id].x + dx, ASSET_SPOTS[id].z + dz];
/** Between the building and everything on the pavement. */
const FRONT = 8.68;
/** The way in behind the second row, between the vending machine and the loudspeaker. */
const NOOK: readonly Point[] = [[-11.65, STRIP], [-11.65, -7.05]];

export const PASTIMES: readonly Pastime[] = [
  { id: "coffee", seconds: 7, says: "Getting a coffee", stands: [{ at: [-12.3, -7.1], to: at("coffee", 0.3), via: NOOK }] },
  {
    id: "cooler", seconds: 11, says: "At the water cooler", stands: [
      { at: [-10.7, -7.2], to: at("cooler"), via: NOOK },
      { at: [-11.6, -7.35], to: at("cooler", 0, 0.9), via: NOOK },
    ],
  },
  { id: "poster", seconds: 7, says: "Being motivated", stands: [{ at: [-9.2, -6.95], to: at("poster"), via: [[-9.2, STRIP]] }] },
  { id: "copier", seconds: 8, says: "Copying something", stands: [{ at: [-5.5, -7.05], to: at("copier", 0.3), via: [[-5.3, STRIP], [-5.3, -6.8]] }] },
  { id: "wall", seconds: 7, says: "Seeing who it is this month", stands: [{ at: [11.4, -7.15], to: at("wall"), via: [[11.4, STRIP]] }] },
  { id: "vending", seconds: 9, says: "At the vending machine", stands: [{ at: [-12.8, -5.25], to: at("vending"), via: [[-12.4, STRIP]] }] },
  { id: "ticker", seconds: 8, says: "Reading the tape", stands: [{ at: [-1.35, -5.75], to: at("ticker", 0, 0.5), via: [[-1.35, STRIP]] }] },
  {
    id: "tennis", seconds: 18.2, says: "Playing table tennis", stands: [
      { at: at("tennis", -1.85), to: at("tennis"), via: [[-9.1, STRIP]] },
      { at: at("tennis", 1.85), to: at("tennis"), via: [[-5.35, STRIP]] },
    ],
  },
  { id: "statue", seconds: 7, outside: true, says: "Admiring the statue", stands: [{ at: at("statue", -1.65, -0.2), to: at("statue"), via: [[5.65, FRONT]] }] },
  { id: "green", seconds: 15, outside: true, says: "Practising her putting", stands: [{ at: at("green", -0.45), to: at("green"), via: [[12.15, FRONT]] }] },
];

/** From her chair to where she is going, along the aisles. Null if it is no place for a hen from there. */
export function wayThere(desk: number, { outside = false }: { outside?: boolean }, stand: Stand): THREE.Vector3[] | null {
  const pod = podCenter(Math.floor(desk / DESKS_PER_POD));
  // The manager is by the door, and it is a long way round her.
  if (desk < 0 || (outside && pod.x < 0)) return null;
  const out = wayOut(desk, true).slice(1, 4);
  const aisle = out.at(-1)!;
  const along = outside ? FRONT : STRIP;
  return [...out, new THREE.Vector3(aisle.x, 0, along), ...stand.via.map(([x, z]) => new THREE.Vector3(x, 0, z)), new THREE.Vector3(stand.at[0], 0, stand.at[1])];
}

/** How she holds herself while she is on her feet. */
export interface Pose {
  nod: number;
  turn: number;
  mood: MoodName;
  talk: number;
}

interface Guest {
  id: number;
  desk: number;
  stand: Stand;
  there: boolean;
}

/** One or two hens, and what they are up to. */
interface Party {
  what: Pastime;
  guests: Guest[];
  stage: "going" | "there" | "back";
  t: number;
  /** The last shot that was played, and everything that has made a noise once. */
  last: number;
  heard: Set<string>;
}

const NORMAL = 2.9;
const HURRY = 7.5;
/** Everybody is back this long before he is due. */
const SPARE = 4;
/** Two rallies, a shot at a time. */
const SHOT = 0.78;
const RALLY = 11;
/** One go at the hole: out, and usually back again. */
const PUTT = 4.6;

const lerp = THREE.MathUtils.lerp;
const wrap = (a: number): number => Math.atan2(Math.sin(a), Math.cos(a));

export class Breaks {
  /** Balls, as it were. An egg is what there was. */
  readonly eggs: { x: number; y: number; z: number; spin: number }[] = [];
  heard: ((what: Noise) => void) | null = null;
  private parties: Party[] = [];
  private wait = 5;
  /** Just bought, and not tried yet. */
  private fresh: AssetId | null = null;
  private flock: Flock;
  private random: () => number;

  constructor(flock: Flock, random: () => number = Math.random) {
    this.flock = flock;
    this.random = random;
  }

  clear(): void {
    this.parties = [];
    this.eggs.length = 0;
    this.wait = 5;
    this.fresh = null;
  }

  /** Something new has come. Somebody will want to know what it does. */
  tryOut(id: AssetId): void {
    if (!PASTIMES.some((p) => p.id === id)) return;
    this.fresh = id;
    this.wait = Math.min(this.wait, 2.5);
  }

  /** Is she away from her desk? */
  has(id: number): boolean {
    return this.parties.some((p) => p.guests.some((g) => g.id === id));
  }

  /** For her name tag. */
  says(id: number): string {
    const party = this.parties.find((p) => p.guests.some((g) => g.id === id));
    if (!party) return "";
    return party.stage === "there" ? party.what.says : party.stage === "back" ? "Back from her break" : "On a break";
  }

  /** Somebody is needed at her desk, which may not be the one she left. */
  recall(id: number, desk?: number): boolean {
    const party = this.parties.find((p) => p.guests.some((g) => g.id === id));
    if (!party) return false;
    this.finish(party, HURRY);
    const guest = party.guests.find((g) => g.id === id);
    if (guest && desk !== undefined && desk !== guest.desk) this.home(party, guest, HURRY, 0, desk);
    return true;
  }

  /** She is not coming back from it. The way from where she is to the end of her row, or null if she is at her desk. */
  excuse(id: number): THREE.Vector3[] | null {
    const party = this.parties.find((p) => p.guests.some((g) => g.id === id));
    const guest = party?.guests.find((g) => g.id === id);
    const bird = this.flock.birds.get(id);
    if (!party || !guest || !bird) return null;
    party.guests = party.guests.filter((g) => g !== guest);
    this.finish(party, NORMAL);
    bird.pose = null;
    return nearest(wayThere(guest.desk, party.what, guest.stand)!, bird.pos).slice(2).reverse();
  }

  /** He is here. Everybody look busy. */
  over(): void {
    for (const party of this.parties) this.finish(party, HURRY);
  }

  /** `left` is how long there is until he comes: 0 if it is no time to get up at all. */
  update(dt: number, game: Game, left: number): void {
    this.eggs.length = 0;
    this.wait -= dt;
    if (left > 0 && this.wait <= 0) this.start(game, left);
    for (const party of this.parties) {
      party.guests = party.guests.filter((g) => game.hen(g.id) && this.flock.birds.has(g.id));
      party.t += dt;
      if (party.stage === "going" && party.guests.every((g) => g.there)) {
        party.stage = "there";
        party.t = 0;
      }
      if (party.stage === "there") {
        this.play(party, dt);
        if (party.t >= party.what.seconds) this.finish(party, NORMAL);
      } else if (party.stage === "going") {
        for (const g of party.guests) if (g.there) this.face(g, dt, { nod: -0.05, turn: Math.sin(party.t * 1.4) * 0.5, mood: "calm", talk: 0 });
      }
    }
    this.parties = this.parties.filter((p) => p.guests.length > 0);
  }

  // ---- Coming and going ---------------------------------------------------

  private start(game: Game, left: number): void {
    const { hens, pods, quiet, calls, truck } = game.state;
    // A small office has less going on in it, and one that nobody comes to has more.
    this.wait = lerp(16, truck ? 2.5 : 5, Math.min(1, hens.length / 40)) * (0.7 + this.random() * 0.6);
    if (this.parties.length >= (truck ? 5 : pods > 4 ? 3 : pods > 1 ? 2 : 1)) return;
    const free = hens.filter((h) => this.free(h) && !quiet.includes(Math.floor(h.desk / DESKS_PER_POD)) && !calls.some((c) => c.hen === h.id));
    // Somebody has to mind the shop.
    if (hens.length < 4 || free.length < 3) return;
    const choices = PASTIMES.filter((p) => game.has(p.id) && p.seconds < left && !this.parties.some((other) => clash(p, other.what)));
    if (!choices.length) return;
    const what = choices.find((p) => p.id === this.fresh) ?? choices[Math.floor(this.random() * choices.length)]!;
    if (what.id === this.fresh) this.fresh = null;
    const guests: Guest[] = [];
    for (const stand of what.stands) {
      const able = free.filter((h) => !guests.some((g) => g.id === h.id) && takes(h.desk, what, stand) < left);
      if (!able.length) return;
      // Whoever's picture it is goes to see it. The rest take turns.
      const best = what.id === "wall" ? hens.reduce((a, b) => (b.laid > a.laid ? b : a)) : null;
      const hen = best && able.includes(best) ? best : able[Math.floor(this.random() * able.length)]!;
      guests.push({ id: hen.id, desk: hen.desk, stand, there: false });
    }
    this.parties.push({ what, guests, stage: "going", t: 0, last: -1, heard: new Set() });
    guests.forEach((g, i) => {
      this.flock.stroll(g.id, wayThere(g.desk, what, g.stand)!, NORMAL, i * 0.7, () => {
        g.there = true;
        this.flock.birds.get(g.id)!.mode = "stand";
      });
    });
  }

  private free(hen: Hen): boolean {
    const bird = this.flock.birds.get(hen.id);
    // A quick learner never looks up from it, let alone gets up.
    return !!bird && bird.mode === "sit" && !bird.cue && !bird.quiet && hen.nap <= 0 && hen.trait !== "learner" && hen.desk >= 0;
  }

  private finish(party: Party, speed: number): void {
    if (party.stage === "back") {
      for (const g of party.guests) {
        const bird = this.flock.birds.get(g.id);
        if (bird) bird.speed = Math.max(bird.speed, speed);
      }
      return;
    }
    party.stage = "back";
    // The one nearest the way out goes first.
    [...party.guests].reverse().forEach((g, i) => this.home(party, g, speed, speed === NORMAL ? i * 0.7 : 0));
  }

  /** Back the way she came, from however far she got, and on to `desk` if it is not hers any more. */
  private home(party: Party, guest: Guest, speed: number, wait = 0, desk = guest.desk): void {
    const bird = this.flock.birds.get(guest.id);
    if (!bird) return;
    const back = nearest(wayThere(guest.desk, party.what, guest.stand)!, bird.pos);
    // The third step of either is the end of her row.
    const way = desk === guest.desk ? [...back.reverse(), ...wayOut(desk, true).slice(0, 1)] : [...back.slice(2).reverse(), ...wayAcross(guest.desk, desk).slice(3)];
    bird.pose = null;
    bird.desk = desk;
    this.flock.stroll(guest.id, way, speed, wait, () => {
      party.guests = party.guests.filter((g) => g !== guest);
      this.flock.sit(bird, desk);
    });
  }

  // ---- What they do there -------------------------------------------------

  private face(guest: Guest, dt: number, pose: Pose, to: Point = guest.stand.to): void {
    const bird = this.flock.birds.get(guest.id);
    if (!bird) return;
    bird.pose = pose;
    bird.yaw += wrap(Math.atan2(to[0] - bird.pos.x, to[1] - bird.pos.z) - bird.yaw) * Math.min(1, dt * 8);
  }

  private once(party: Party, key: string, what: Noise): void {
    if (party.heard.has(key)) return;
    party.heard.add(key);
    this.heard?.(what);
  }

  private play(party: Party, dt: number): void {
    const { t, what, guests } = party;
    const [one, two] = guests as [Guest, Guest?];
    switch (what.id) {
      case "coffee":
        return this.face(one, dt, t < 1.4 ? { nod: 0.1, turn: 0.3, mood: "calm", talk: 0 } : this.sip(party, t - 1.4));
      case "cooler": {
        // One drinks while the other talks, and then they both do.
        if (!two) return this.face(one, dt, this.sip(party, t));
        const hers = Math.sin(t * 2.6) > 0;
        const say = (mine: boolean): Pose => ({ nod: mine ? Math.sin(t * 7) * 0.12 : 0.06, turn: 0, mood: mine ? "chatty" : t > 8 ? "happy" : "calm", talk: mine ? Math.max(0, Math.sin(t * 13) + Math.sin(t * 5.3) * 0.5) * 0.7 : 0 });
        if (t < 3.6) this.face(one, dt, this.sip(party, t));
        else this.face(one, dt, say(!hers), two.stand.at);
        return this.face(two, dt, say(hers || t < 3.6), one.stand.at);
      }
      case "poster":
        return this.face(one, dt, { nod: t > 5 ? Math.sin(t * 6) * 0.14 : -0.42, turn: Math.sin(t * 0.9) * 0.3, mood: t > 5 ? "keen" : "calm", talk: 0 });
      case "copier": {
        const press = t > 1 && t < 1.8;
        return this.face(one, dt, { nod: press ? 0.55 : 0.02, turn: press ? 0 : Math.sin(t * 1.1) * 0.8, mood: press ? "busy" : "calm", talk: 0 });
      }
      case "wall":
        return this.face(one, dt, { nod: -0.38, turn: Math.sin(t * 0.8) * 0.22, mood: "smug", talk: 0 });
      case "statue":
        return this.face(one, dt, { nod: -0.52, turn: Math.sin(t * 0.7) * 0.25, mood: t > 4.5 ? "sad" : "calm", talk: 0 });
      case "ticker":
        return this.face(one, dt, { nod: 0.34 + Math.sin(t * 2.2) * 0.1, turn: Math.sin(t * 2.2) * 0.25, mood: Math.floor(t / 2) % 2 ? "worried" : "busy", talk: 0 });
      case "vending": {
        if (t < 2) return this.face(one, dt, { nod: -0.2 + Math.sin(t * 2) * 0.12, turn: Math.sin(t * 3) * 0.45, mood: "keen", talk: 0 });
        if (t < 2.6) return this.face(one, dt, { nod: 0.4, turn: -0.3, mood: "busy", talk: 0 });
        this.once(party, "clunk", "clunk");
        if (t < 3.6) return this.face(one, dt, { nod: 0.5, turn: 0, mood: "alert", talk: 0 });
        // Whatever it was, it did not last.
        return this.face(one, dt, { nod: 0.75 + 0.35 * Math.max(0, Math.sin(t * 12)), turn: 0, mood: "happy", talk: 0 });
      }
      case "tennis":
        return two ? this.rally(party, one, two, dt) : undefined;
      case "green":
        return this.putt(party, one, dt);
    }
  }

  /** Chickens cannot swallow with their heads down. */
  private sip(party: Party, t: number): Pose {
    const beat = t % 2;
    if (beat < 0.6) this.once(party, `sip ${Math.floor(t / 2)}`, "sip");
    return beat < 0.7 ? { nod: 0.62, turn: 0, mood: "busy", talk: 0 } : { nod: -0.62, turn: 0, mood: beat < 1.5 ? "strain" : "happy", talk: beat < 1.3 ? 0.25 : 0 };
  }

  /** The table is the size it is, so every shot is a jump. */
  private rally(party: Party, one: Guest, two: Guest, dt: number): void {
    const { x, z } = ASSET_SPOTS.tennis;
    const t = Math.max(0, party.t - 0.6);
    const shot = Math.floor(t / SHOT);
    const k = (t % SHOT) / SHOT;
    /** The last shot of each gets away from somebody. */
    const inRally = shot % RALLY;
    const lost = inRally === RALLY - 1;
    // Whoever misses serves next.
    const from = (inRally + Math.floor(shot / RALLY)) % 2 ? 1 : -1;
    const wobble = (n: number) => Math.sin(n * 7.7) * 0.42;
    const [z0, z1] = [wobble(shot), wobble(shot + 1)];
    const reach = lost ? 2.9 : 1.5;
    const table = 0.86;
    const bounce = 0.62;
    const y = k < bounce
      ? lerp(1.12, table, k / bounce) + Math.sin((k / bounce) * Math.PI) * 0.34
      : lost ? lerp(table, 0.12, ((k - bounce) / (1 - bounce)) ** 2) + Math.sin(((k - bounce) / (1 - bounce)) * Math.PI) * 0.2
        : lerp(table, 1.12, (k - bounce) / (1 - bounce)) + Math.sin(((k - bounce) / (1 - bounce)) * Math.PI) * 0.12;
    const over = shot >= RALLY * 2;
    if (!over) this.eggs.push({ x: x + lerp(1.5, -reach, k) * from, y, z: z + lerp(z0, z1, k), spin: t * 9 });

    if (shot !== party.last && !over) {
      party.last = shot;
      this.heard?.("bat");
    }
    for (const g of [one, two]) {
      const side = g === one ? -1 : 1;
      const mine = side !== from;
      const bird = this.flock.birds.get(g.id);
      if (!bird) continue;
      // Up in time to meet it, unless this is the one she misses.
      if (mine && !over && k > 0.76 && bird.hop === 0 && bird.hopV === 0) {
        bird.hopV = lost ? 1.6 : 3;
        bird.flap = 0.8;
      }
      const missed = over || (lost && k > 0.8);
      this.face(g, dt, {
        nod: mine ? -0.1 : 0.05,
        turn: side * Math.atan2(lerp(z0, z1, k), 2.6) * 1.4,
        mood: missed ? (mine ? "worried" : "happy") : "keen",
        talk: missed && !mine ? 0.7 : 0,
      });
    }
  }

  /** Up the slope, round the hole, and back to where she is standing. */
  private putt(party: Party, one: Guest, dt: number): void {
    const { x, z } = ASSET_SPOTS.green;
    const go = Math.floor(party.t / PUTT);
    const t = party.t % PUTT;
    const strike = 1.3;
    const top = 1.36 - go * 0.09;
    /** Along the green from its middle. */
    let along = 0.02;
    if (t > strike) {
      const out = (t - strike) / 1.25;
      along = out < 1 ? lerp(0.02, top, 1 - (1 - out) ** 2) : lerp(top, 0.02, Math.min(1, (out - 1) / 1.3) ** 1.6);
      this.once(party, `putt ${go}`, "putt");
    }
    // Just the once, on the last go, it stays up there.
    const sunk = go === 2 && t > strike + 1.25;
    if (sunk) this.once(party, "in", "in");
    const slope = THREE.MathUtils.smoothstep(along, 0.75, 1.55) * 0.115;
    if (!sunk) this.eggs.push({ x: x + along, y: 0.17 + slope, z: z - 0.02, spin: along * 6 });
    const bird = this.flock.birds.get(one.id);
    if (sunk && bird && bird.hop === 0 && bird.hopV === 0 && t < strike + 2.6) {
      bird.hopV = 3.2;
      bird.flap = 1;
    }
    const swing = t > strike - 0.18 && t < strike + 0.16;
    const rolling = t > strike + 1.25;
    this.face(one, dt, {
      nod: swing ? 0.95 : t < strike ? (Math.sin(t * 5) > 0 ? 0.55 : -0.05) : rolling ? 0.35 : 0.02,
      turn: 0,
      mood: sunk ? "happy" : swing || t < strike ? "keen" : rolling ? "sad" : "alert",
      talk: 0,
    });
  }
}

/** The rest of a path from its start to the point on it nearest to here. */
function nearest(way: readonly THREE.Vector3[], here: THREE.Vector3): THREE.Vector3[] {
  let best = 0;
  let score = Infinity;
  const on = new THREE.Vector3();
  const line = new THREE.Line3();
  for (let i = 1; i < way.length; i++) {
    line.set(way[i - 1]!, way[i]!).closestPointToPoint(here, true, on);
    const d = on.distanceTo(here);
    if (d < score - 1e-6) {
      score = d;
      best = i;
    }
  }
  return way.slice(0, best);
}

/** Seconds from getting up to sitting down again. */
export function takes(desk: number, what: Pastime, stand: Stand): number {
  const way = wayThere(desk, what, stand);
  if (!way) return Infinity;
  const far = way.reduce((sum, p, i) => sum + (i ? p.distanceTo(way[i - 1]!) : 1), 0);
  return what.seconds + (far * 2) / NORMAL + (what.stands.length - 1) * 1.4 + SPARE;
}

/** Would they be standing in each other's way? */
function clash(a: Pastime, b: Pastime): boolean {
  if (a.id === b.id) return true;
  const spots = (p: Pastime, all: boolean): Point[] => p.stands.flatMap((s) => (all ? [s.at, ...s.via] : [s.at]));
  const close = (p: Point[], q: Point[]) => p.some(([x, z]) => q.some(([u, v]) => Math.hypot(x - u, z - v) < 0.95));
  return close(spots(a, true), spots(b, false)) || close(spots(a, false), spots(b, true));
}
