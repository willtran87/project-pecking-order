// Every bird on screen. A bird is a pose (position, nods, squash) that gets
// written into shared instanced batches each frame, so 48 hens cost ~30 draws.

import * as THREE from "three";
import { DESKS_PER_POD, MAX_PODS } from "../sim/balance.ts";
import type { TraitId } from "../sim/traits.ts";
import type { Pose } from "./breaks.ts";
import { Face, type MoodName } from "./faces.ts";
import type { Batch, Kit } from "./kit.ts";
import { TILE_W, podCenter, seat, wayAcross, wayOut } from "./layout.ts";

/** By rank. The last is the blue of the farmer's own overalls. */
export const HEN_COLORS = [
  "#ffd84f", "#fbf6ea", "#c06e3e", "#93a9b6", "#45424c", "#bda6d0", "#9cc3ad", "#e2aaa2", "#3f828a", "#7a5487", "#5b7dab",
] as const;
const COLORS = HEN_COLORS.map((c) => new THREE.Color(c));
const ROOSTER = new THREE.Color("#93401f");
const SIZE = [0.78, 0.96, 1.0, 1.04, 1.08, 1.14, 1.15, 1.16, 1.18, 1.18, 1.2] as const;
const COMB = [0, 0.75, 0.95, 1.1, 1.25, 1.35, 1.35, 1.35, 1.35, 1.5, 1.35] as const;
/** What each rank wears. Also what the pictures in the shop are of. */
export const WEARS: readonly (readonly string[])[] = [
  ["acc_lanyard"], ["acc_visor"], ["acc_glasses"], ["acc_headset"], ["acc_tie"], ["acc_tophat"],
  ["acc_bowler", "acc_pearls"], ["acc_tophat", "acc_stole"], ["acc_stovepipe", "acc_chain"], ["acc_glasses", "acc_chain", "acc_wingback"], ["acc_strawhat"],
];
/** Under a hat there is no room for a comb. */
const HATS = new Set(["acc_tophat", "acc_bowler", "acc_stovepipe", "acc_strawhat"]);
export const hatted = (rank: number): boolean => WEARS[rank]!.some((name) => HATS.has(name));
const HATTED = WEARS.map((_, rank) => hatted(rank));
const ON_BODY = new Set<string>(["acc_lanyard", "acc_tie", "acc_pearls", "acc_stole", "acc_chain", "acc_wingback", "acc_clipboard", "rooster_tail"]);
const CASTS = new Set(["hen_body", "hen_head", "rooster_tail", "acc_wingback", ...HATS]);
const MAX_BIRDS = MAX_PODS * (DESKS_PER_POD + 1) + DESKS_PER_POD + 1;

/** Two eyes, and a lid above and below each. */
const EACH: Record<string, number> = { hen_eye: 2, hen_lid: 4 };

type Mode = "walk" | "sit" | "stand" | "patrol" | "truck";

export interface Bird {
  id: number;
  rooster: boolean;
  rank: number;
  desk: number;
  trait: TraitId | null;
  mode: Mode;
  pos: THREE.Vector3;
  yaw: number;
  path: THREE.Vector3[];
  speed: number;
  wait: number;
  arrive: (() => void) | null;
  asleep: boolean;
  /** Somebody she liked has gone, and she is not up to it before noon. */
  quiet: boolean;
  nod: number;
  turn: number;
  /** Which way she sits, against straight ahead. */
  aside: number;
  phase: number;
  /** Squash spring: height above or below normal, and its speed. */
  squash: number;
  squashV: number;
  hop: number;
  hopV: number;
  flap: number;
  grow: number;
  /** Off to the truck, and not by choice. */
  leaving: boolean;
  face: Face;
  /** Something has just happened to her, and it shows for this long. */
  feels: { mood: MoodName; left: number } | null;
  /** Direction for the cold open: hold this look, or work on whatever happens. */
  cue: { nod: number; turn: number; mood: MoodName } | "work" | null;
  /** What she is doing on her break, once she is there. */
  pose: Pose | null;
  /** Whose things are still on the next desk, though she is not: to her left (1) or her right (-1). */
  misses: -1 | 0 | 1;
}

const root = new THREE.Matrix4();
const head = new THREE.Matrix4();
const local = new THREE.Matrix4();
const out = new THREE.Matrix4();
const q = new THREE.Quaternion();
const e = new THREE.Euler();
const v = new THREE.Vector3();
const s = new THREE.Vector3();

export class Flock {
  readonly root = new THREE.Group();
  readonly birds = new Map<number, Bird>();
  /** 0 = calm, 1 = everyone can see the truck and the hopper is short. */
  dread = 0;
  /** The hens the player has picked for him, while there is still time to change it. */
  marked: ReadonlySet<number> | null = null;
  /** There is cake. */
  party = false;
  /** Where the ones who are leaving have got to. Everybody else watches. */
  watching: THREE.Vector3 | null = null;
  /** There is a manager's desk by the door to walk round. */
  guarded = false;
  private batches = new Map<string, Batch>();
  private pivots = new Map<string, THREE.Vector3>();
  private time = 0;
  /** Her left eye and the hinge of her beak, against the neck. */
  private eye: THREE.Vector3;
  private jaw: THREE.Vector3;

  constructor(kit: Kit) {
    const names = [
      "hen_body", "hen_head", "hen_face", "hen_jaw", "hen_eye", "hen_lid", "hen_comb", "hen_wing_l", "hen_wing_r", "hen_leg_l", "hen_leg_r",
      "rooster_tail", "rooster_cape", "acc_clipboard", ...new Set(WEARS.flat()),
    ];
    for (const name of names) {
      // Only the big shapes cast shadows; nobody can see a wattle's.
      const batch = kit.batch(name, MAX_BIRDS * (EACH[name] ?? 1), { cast: CASTS.has(name) });
      this.batches.set(name, batch);
      this.pivots.set(name, kit.part(name).pivot);
      this.root.add(batch);
    }
    const neck = this.pivots.get("hen_head")!;
    this.eye = this.pivots.get("hen_eye")!.clone().sub(neck);
    this.jaw = this.pivots.get("hen_jaw")!.clone().sub(neck);
  }

  add(id: number, rank: number, desk: number, walkIn: boolean, trait: TraitId | null = null): Bird {
    const at = seat(desk);
    const bird = this.create(id, rank, false);
    bird.desk = desk;
    bird.trait = trait;
    if (walkIn) {
      bird.mode = "walk";
      bird.path = wayOut(desk, this.guarded).reverse();
      bird.pos.copy(bird.path.shift()!);
      bird.speed = 6.5;
      bird.feels = { mood: "happy", left: 6 };
      bird.arrive = () => this.sit(bird, desk);
    } else {
      bird.pos.set(at.x, 0, at.z);
      this.sit(bird, desk);
    }
    return bird;
  }

  addRooster(pod: number): void {
    const bird = this.create(-1 - pod, 0, true);
    const c = podCenter(pod);
    bird.pos.set(c.x - TILE_W / 2, 0, c.z - 0.05);
    bird.mode = "patrol";
    bird.speed = 1.5;
    this.patrol(bird, pod);
  }

  private create(id: number, rank: number, rooster: boolean): Bird {
    const bird: Bird = {
      id, rooster, rank, desk: 0, trait: null, mode: "sit", pos: new THREE.Vector3(), yaw: 0, path: [], speed: 5, wait: 0, arrive: null,
      asleep: false, quiet: false, nod: 0, turn: 0, aside: 0, phase: Math.abs(id * 2.39) % 10, squash: 0, squashV: 0, hop: 0, hopV: 0, flap: 0, grow: 1,
      leaving: false, face: new Face(), feels: null, cue: null, pose: null, misses: 0,
    };
    this.birds.set(id, bird);
    return bird;
  }

  /** To another desk, on foot. */
  reseat(id: number, desk: number): void {
    const bird = this.birds.get(id);
    if (!bird || bird.desk === desk) return;
    bird.path = bird.mode === "sit" ? wayAcross(bird.desk, desk) : wayOut(desk, true).reverse().slice(1);
    bird.desk = desk;
    bird.mode = "walk";
    bird.asleep = false;
    bird.speed = 7;
    bird.wait = 0;
    bird.arrive = () => this.sit(bird, desk);
  }

  /** Somewhere and back in her own time. The path is all of it, with nothing filled in. */
  stroll(id: number, path: THREE.Vector3[], speed: number, wait: number, arrive: () => void): void {
    const bird = this.birds.get(id);
    if (!bird) return;
    bird.mode = "walk";
    bird.path = path;
    bird.speed = speed;
    bird.wait = wait;
    bird.arrive = arrive;
  }

  sit(bird: Bird, desk: number): void {
    const at = seat(desk);
    bird.mode = "sit";
    bird.pose = null;
    bird.pos.set(at.x, 0, at.z);
    bird.yaw = 0;
    bird.squashV = -3;
  }

  /** Up and down the aisle between the two rows, all day. */
  private patrol(bird: Bird, pod: number): void {
    const c = podCenter(pod);
    const lane = c.z - 0.05;
    const side = bird.pos.x < c.x ? 1 : -1;
    bird.path = [new THREE.Vector3(c.x + side * (TILE_W / 2 - 0.35), 0, lane)];
    bird.wait = 0.8;
    bird.arrive = () => this.patrol(bird, pod);
  }

  /**
   * The long walk, in single file. They all go at one pace and board `gap`
   * seconds apart, nearest first, so nobody walks through anybody. `aboard` is
   * called as each one hops into the truck. On moving day they are `glad` to go.
   */
  march(line: readonly { bird: Bird; desk: number }[], truck: THREE.Vector3[], seconds: number, gap: number, glad: boolean, aboard: (bird: Bird, i: number) => void): void {
    const walks = line.map(({ bird, desk }) => {
      const path = [...wayOut(desk, this.guarded).slice(bird.mode === "sit" ? 1 : 3), ...truck];
      const length = path.reduce((sum, p, i) => sum + p.distanceTo(i ? path[i - 1]! : bird.pos), 0);
      return { bird, path, length };
    });
    walks.sort((a, b) => a.length - b.length);
    const due = (i: number) => Math.max(0.5, seconds - (walks.length - 1 - i) * gap);
    const pace = Math.max(3, ...walks.map((w, i) => w.length / due(i)));
    walks.forEach(({ bird, path, length }, i) => {
      bird.mode = "walk";
      bird.asleep = false;
      bird.leaving = !glad;
      bird.feels = glad ? { mood: "happy", left: 60 } : null;
      bird.path = path;
      bird.speed = pace;
      bird.wait = due(i) - length / pace;
      bird.arrive = () => {
        bird.mode = "truck";
        aboard(bird, i);
      };
    });
  }

  /** She lays: a squash, and a hop if someone tapped her. */
  bump(id: number, hard: boolean): void {
    const bird = this.birds.get(id);
    if (!bird) return;
    bird.squashV -= hard ? 5.5 : 3;
    // A squeeze, or a treat.
    if (hard) bird.feels = { mood: "happy", left: 1.1 };
    else if (!bird.feels && !bird.quiet) bird.feels = { mood: "strain", left: 0.32 };
    if (hard) {
      bird.hopV = 3;
      bird.flap = 1;
    }
  }

  promote(id: number, rank: number): void {
    const bird = this.birds.get(id);
    if (!bird) return;
    bird.rank = rank;
    bird.grow = 0.55;
    bird.feels = { mood: "happy", left: 2.6 };
    bird.hopV = 4;
    bird.flap = 1.4;
  }

  /** Eye level, for tapping, name tags and effects. */
  headOf(bird: Bird, target = new THREE.Vector3()): THREE.Vector3 {
    return target.set(bird.pos.x, this.seatHeight(bird) + bird.hop + 0.72 * SIZE[bird.rank]!, bird.pos.z);
  }

  private seatHeight(bird: Bird): number {
    if (bird.mode === "sit") return 0.40 - 0.14 * SIZE[bird.rank]!;
    return bird.pos.y;
  }

  update(dt: number): void {
    this.time += dt;
    for (const batch of this.batches.values()) batch.begin();
    for (const bird of this.birds.values()) {
      this.move(bird, dt);
      this.draw(bird, dt);
    }
    for (const batch of this.batches.values()) batch.end();
  }

  private move(bird: Bird, dt: number): void {
    bird.squashV += (-bird.squash * 260 - bird.squashV * 13) * dt;
    bird.squash = THREE.MathUtils.clamp(bird.squash + bird.squashV * dt, -0.4, 0.4);
    if (bird.hop > 0 || bird.hopV > 0) {
      bird.hopV -= 16 * dt;
      bird.hop = Math.max(0, bird.hop + bird.hopV * dt);
      if (bird.hop === 0) {
        bird.hopV = 0;
        bird.squashV -= 2;
      }
    }
    bird.flap = Math.max(0, bird.flap - dt * 1.6);
    bird.grow += (1 - bird.grow) * Math.min(1, dt * 7);

    if (bird.mode !== "walk" && bird.mode !== "patrol") return;
    if (bird.wait > 0) {
      bird.wait -= dt;
      return;
    }
    let step = bird.speed * dt;
    while (step > 0 && bird.path.length) {
      const next = bird.path[0]!;
      const gap = bird.pos.distanceTo(next);
      if (gap > 0.001) {
        const aim = Math.atan2(next.x - bird.pos.x, next.z - bird.pos.z);
        let d = aim - bird.yaw;
        d = Math.atan2(Math.sin(d), Math.cos(d));
        bird.yaw += d * Math.min(1, dt * 14);
      }
      if (gap <= step) {
        bird.pos.copy(next);
        bird.path.shift();
        step -= gap;
      } else {
        bird.pos.lerp(next, step / gap);
        step = 0;
      }
    }
    if (!bird.path.length) {
      const done = bird.arrive;
      bird.arrive = null;
      done?.();
    }
  }

  private draw(bird: Bird, dt: number): void {
    const t = this.time + bird.phase;
    const moving = (bird.mode === "walk" || bird.mode === "patrol") && bird.wait <= 0;
    const stride = t * (bird.mode === "patrol" ? 9 : 17);
    const size = (bird.rooster ? 1.28 : SIZE[bird.rank]!) * bird.grow;
    /** Which way she sits, how far she leans, and how much of a fuss she makes. */
    let aside = 0;
    let lean = 0;
    let fuss = 0;
    let mood: MoodName = "calm";
    let talk = 0;

    // Decide what the head is doing, and what the face makes of it.
    let nod = 0.05;
    let turn = 0;
    let lift = 0;
    let tremble = 0;
    if (bird.mode === "sit" && bird.cue && bird.cue !== "work") {
      ({ nod, turn, mood } = bird.cue);
    } else if (bird.mode === "sit" && bird.asleep) {
      nod = 0.95 + Math.sin(t * 1.7) * 0.05;
      mood = "asleep";
    } else if (bird.mode === "sit") {
      // Bursts of pecking at the keyboard, then a look at the screen.
      const beat = (t * 0.42) % 1;
      // Once some are picked, those look up and the rest have never been so busy.
      const uneasy = this.marked ? this.marked.has(bird.id) : this.dread > 0.05 && Math.sin(bird.phase * 9) < this.dread * 1.6 - 0.6;
      if (bird.cue !== "work" && uneasy) {
        turn = -0.35 + Math.sin(t * 2.3) * 0.25;
        nod = -0.12;
        tremble = 0.012;
        mood = "worried";
      } else if (beat < 0.62) {
        nod = 0.42 + 0.34 * Math.max(0, Math.sin(t * 15));
        mood = "busy";
      } else {
        turn = beat < 0.85 ? -0.55 : 0.5;
        nod = 0.02;
      }
      // What she is like shows in how she sits, from right across the room.
      if (bird.quiet && !uneasy) {
        nod = 0.34 + Math.sin(t * 0.8) * 0.05;
        turn = Math.sin(t * 0.33) * 0.3;
        mood = "sad";
      } else if (bird.cue !== "work" && !uneasy) {
        const now = Math.sin(t * 0.9);
        switch (bird.trait) {
          case "learner":
            // Never looks up from it.
            nod = 0.5 + 0.38 * Math.max(0, Math.sin(t * 24));
            turn = 0;
            mood = "keen";
            break;
          case "stubborn":
            aside = 0.75;
            nod = 0.3 + 0.12 * Math.max(0, Math.sin(t * 6));
            turn = 0;
            mood = "cross";
            break;
          case "company":
            // A word with everybody, both sides.
            turn = now > 0 ? 1.05 : -1.05;
            nod = 0.04 + Math.sin(t * 7) * 0.12;
            lean = now * 0.10;
            mood = "chatty";
            talk = Math.max(0, Math.sin(t * 13) + Math.sin(t * 5.3) * 0.5) * 0.7;
            break;
          case "loud":
            if (now > 0.25) {
              nod = -0.55 + Math.sin(t * 19) * 0.14;
              turn = Math.sin(t * 2.1) * 0.8;
              fuss = 0.75;
              mood = "loud";
              talk = 0.55 + 0.45 * Math.sin(t * 19);
            }
            break;
          case "light":
            // Bolt upright, looking about.
            nod = -0.14;
            mood = "alert";
            turn = Math.sin(t * 1.9) > 0.2 ? 0.9 : Math.sin(t * 1.3) > 0 ? -0.9 : 0;
            break;
          case "favourite":
            // One eye on the door.
            turn = 0.75;
            nod = -0.05 + Math.sin(t * 2) * 0.04;
            lean = -0.07;
            mood = "smug";
            break;
          case "hard":
            lean = Math.sin(t * 5.2) * 0.13;
            aside = Math.sin(t * 0.7) * 0.6;
            mood = "odd";
            break;
          case "liked":
            // Waves to somebody.
            if (now > 0.55) {
              fuss = 0.4;
              turn = 0.6;
              nod = -0.05;
              mood = "happy";
            }
            break;
        }
      }
      if (!bird.cue && this.party && !bird.quiet) {
        // A bite, and a word with whoever is next to her, and another bite.
        const bite = (t * 0.45) % 1;
        const side = Math.sin(t * 0.7 + bird.phase * 3) > 0 ? 1 : -1;
        nod = bite < 0.32 ? 0.55 + 0.3 * Math.max(0, Math.sin(t * 13)) : -0.05 + Math.sin(t * 6) * 0.08;
        turn = bite < 0.32 ? 0 : side * 0.95;
        aside = side * 0.18;
        lean = fuss = 0;
        talk = bite < 0.32 ? 0 : Math.max(0, Math.sin(t * 12) + Math.sin(t * 5.1) * 0.5) * 0.6;
        mood = bite < 0.32 ? "busy" : "happy";
      } else if (!bird.cue && this.watching) {
        // Everybody looks. Nobody says anything.
        const way = Math.atan2(this.watching.x - bird.pos.x, this.watching.z - bird.pos.z);
        aside = THREE.MathUtils.clamp(way * 0.4, -0.7, 0.7);
        turn = THREE.MathUtils.clamp(way - aside, -1.25, 1.25);
        nod = -0.06;
        lean = fuss = talk = 0;
        mood = bird.misses || bird.quiet ? "sad" : "worried";
      } else if (!bird.cue && bird.misses && !uneasy && Math.sin(t * 0.55) > 0.5) {
        // Her box is still there.
        turn = bird.misses * 1.2;
        nod = 0.14;
        fuss = talk = 0;
        mood = "sad";
      }
    } else if (bird.mode === "stand" && bird.pose) {
      ({ nod, turn, mood, talk } = bird.pose);
    } else if (moving) {
      // Chickens keep the head still while the body catches up.
      nod = 0.05 + Math.sin(stride) * 0.12;
      lift = Math.abs(Math.sin(stride)) * 0.055;
    } else if (bird.mode === "patrol") {
      turn = Math.sin(t * 2.2) * 0.9;
    } else if (bird.mode === "truck") {
      // The ones who are not coming back look at the office for as long as they can.
      const back = Math.PI - bird.yaw;
      turn = bird.leaving ? THREE.MathUtils.clamp(Math.atan2(Math.sin(back), Math.cos(back)), -1.3, 1.3) : Math.sin(t * 1.3) * 0.6;
    }
    if (bird.rooster) mood = "stern";
    if (bird.leaving) mood = bird.mode === "truck" ? "sad" : "worried";
    if (bird.feels) {
      // Nobody is pleased in her sleep, or out of turn in the film.
      if (!bird.leaving && mood !== "asleep" && (!bird.cue || bird.cue === "work" || bird.feels.mood === "strain")) mood = bird.feels.mood;
      // A smile at the keyboard is no use to anybody.
      if (mood === "happy") nod = Math.min(nod, -0.14);
      if ((bird.feels.left -= dt) <= 0) bird.feels = null;
    }
    bird.face.update(dt, mood, turn - bird.turn, talk);
    const k = Math.min(1, dt * 16);
    bird.nod += (nod - bird.nod) * k;
    bird.turn += (turn - bird.turn) * k;
    bird.aside += (aside - bird.aside) * k;

    const breath = Math.sin(t * (bird.asleep ? 1.7 : 3.1)) * (bird.asleep ? 0.03 : 0.012);
    const tall = 1 + bird.squash + breath;
    const wide = 1 / Math.sqrt(Math.max(0.4, tall));
    const roll = moving ? Math.sin(stride) * 0.09 : 0;
    root.compose(
      v.set(bird.pos.x + (tremble ? Math.sin(t * 47) * tremble : 0), this.seatHeight(bird) + bird.hop + lift, bird.pos.z),
      q.setFromEuler(e.set(0, bird.yaw + bird.aside, roll + lean, "YXZ")),
      s.set(size * wide, size * tall, size * wide),
    );

    const color = bird.rooster ? ROOSTER : COLORS[bird.rank]!;
    this.batches.get("hen_body")!.push(root, color);

    const neck = this.pivots.get("hen_head")!;
    local.compose(v.copy(neck).setY(neck.y + bird.face.now.neck), q.setFromEuler(e.set(bird.nod, bird.turn, 0, "YXZ")), s.setScalar(bird.rank === 0 && !bird.rooster ? 1.16 : 1));
    head.multiplyMatrices(root, local);
    this.batches.get("hen_head")!.push(head, color);
    this.batches.get("hen_face")!.push(head);
    if (bird.rooster) this.batches.get("rooster_cape")!.push(head);
    bird.face.eyes(head, this.eye, (m) => this.batches.get("hen_eye")!.push(m), (m) => this.batches.get("hen_lid")!.push(m, color));
    this.batches.get("hen_jaw")!.push(bird.face.jaw(head, this.jaw));

    const comb = bird.rooster ? 1.55 : COMB[bird.rank]!;
    if (comb > 0) {
      const p = this.pivots.get("hen_comb")!;
      local.compose(v.copy(p).sub(neck), q.identity(), s.setScalar(comb));
      if (bird.rooster || !HATTED[bird.rank]) this.batches.get("hen_comb")!.push(out.multiplyMatrices(head, local));
    }

    const flap = bird.flap > 0 ? Math.abs(Math.sin(t * 26)) * Math.min(1, bird.flap) * 1.1 : 0;
    // One wing up for a wave, both for a speech.
    const wave = fuss * (0.6 + 0.4 * Math.sin(t * 16));
    const typing = bird.mode === "sit" && !bird.asleep && !bird.quiet ? Math.max(0, Math.sin(t * 15 + 1)) * 0.08 : 0;
    for (const [name, side] of [["hen_wing_l", 1], ["hen_wing_r", -1]] as const) {
      local.compose(this.pivots.get(name)!, q.setFromEuler(e.set(0, 0, side * (flap + typing + (side > 0 || bird.trait === "loud" ? wave : 0)))), s.setScalar(1));
      this.batches.get(name)!.push(out.multiplyMatrices(root, local), color);
    }
    if (bird.mode !== "sit") {
      for (const [name, side] of [["hen_leg_l", 1], ["hen_leg_r", -1]] as const) {
        local.compose(this.pivots.get(name)!, q.setFromEuler(e.set(moving ? Math.sin(stride) * side * 0.65 : 0, 0, 0)), s.setScalar(1));
        this.batches.get(name)!.push(out.multiplyMatrices(root, local));
      }
    }

    if (bird.rooster) {
      this.batches.get("rooster_tail")!.push(root);
      this.batches.get("acc_tie")!.push(root);
      local.makeTranslation(this.pivots.get("acc_clipboard")!);
      this.batches.get("acc_clipboard")!.push(out.multiplyMatrices(root, local));
    } else {
      for (const extra of WEARS[bird.rank]!) {
        // The Chair's chair stays at the desk.
        if (extra === "acc_wingback" && bird.mode !== "sit") continue;
        this.batches.get(extra)!.push(ON_BODY.has(extra) ? root : head);
      }
    }
  }
}
