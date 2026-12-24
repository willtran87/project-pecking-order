// Every bird on screen. A bird is a pose (position, nods, squash) that gets
// written into shared instanced batches each frame, so 48 hens cost ~20 draws.

import * as THREE from "three";
import { DESKS_PER_POD, MAX_PODS } from "../sim/balance.ts";
import type { Batch, Kit } from "./kit.ts";
import { TILE_W, podCenter, seat, wayOut } from "./layout.ts";

export const HEN_COLORS = ["#ffd84f", "#fbf6ea", "#c06e3e", "#93a9b6", "#45424c", "#bda6d0"] as const;
const COLORS = HEN_COLORS.map((c) => new THREE.Color(c));
const ROOSTER = new THREE.Color("#93401f");
const SIZE = [0.78, 0.96, 1.0, 1.04, 1.08, 1.14] as const;
const COMB = [0, 0.75, 0.95, 1.1, 1.25, 1.35] as const;
const HAT = ["acc_lanyard", "acc_visor", "acc_glasses", "acc_headset", "acc_tie", "acc_tophat"] as const;
const ON_BODY = new Set<string>(["acc_lanyard", "acc_tie", "acc_clipboard", "rooster_tail"]);
const CASTS = new Set(["hen_body", "hen_head", "rooster_tail", "acc_tophat"]);
const MAX_BIRDS = MAX_PODS * (DESKS_PER_POD + 1) + DESKS_PER_POD;

type Mode = "walk" | "sit" | "patrol" | "truck";

export interface Bird {
  id: number;
  rooster: boolean;
  rank: number;
  mode: Mode;
  pos: THREE.Vector3;
  yaw: number;
  path: THREE.Vector3[];
  speed: number;
  wait: number;
  arrive: (() => void) | null;
  asleep: boolean;
  nod: number;
  turn: number;
  phase: number;
  /** Squash spring: height above or below normal, and its speed. */
  squash: number;
  squashV: number;
  hop: number;
  hopV: number;
  flap: number;
  grow: number;
  /** Direction for the cold open: hold this look, or work on whatever happens. */
  cue: { nod: number; turn: number } | "work" | null;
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
  private batches = new Map<string, Batch>();
  private pivots = new Map<string, THREE.Vector3>();
  private time = 0;

  constructor(kit: Kit) {
    const names = ["hen_body", "hen_head", "hen_face", "hen_comb", "hen_wing_l", "hen_wing_r", "hen_leg_l", "hen_leg_r", "rooster_tail", "acc_clipboard", ...HAT];
    for (const name of names) {
      // Only the big shapes cast shadows; nobody can see a wattle's.
      const batch = kit.batch(name, MAX_BIRDS, { cast: CASTS.has(name) });
      this.batches.set(name, batch);
      this.pivots.set(name, kit.part(name).pivot);
      this.root.add(batch);
    }
  }

  add(id: number, rank: number, desk: number, walkIn: boolean): Bird {
    const at = seat(desk);
    const bird = this.create(id, rank, false);
    if (walkIn) {
      bird.mode = "walk";
      bird.path = wayOut(desk).reverse();
      bird.pos.copy(bird.path.shift()!);
      bird.speed = 6.5;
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
      id, rooster, rank, mode: "sit", pos: new THREE.Vector3(), yaw: 0, path: [], speed: 5, wait: 0, arrive: null,
      asleep: false, nod: 0, turn: 0, phase: Math.abs(id * 2.39) % 10, squash: 0, squashV: 0, hop: 0, hopV: 0, flap: 0, grow: 1, cue: null,
    };
    this.birds.set(id, bird);
    return bird;
  }

  private sit(bird: Bird, desk: number): void {
    const at = seat(desk);
    bird.mode = "sit";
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
   * called as each one hops into the truck.
   */
  march(line: readonly { bird: Bird; desk: number }[], truck: THREE.Vector3[], seconds: number, gap: number, aboard: (bird: Bird, i: number) => void): void {
    const walks = line.map(({ bird, desk }) => {
      const path = [...wayOut(desk).slice(bird.mode === "sit" ? 1 : 3), ...truck];
      const length = path.reduce((sum, p, i) => sum + p.distanceTo(i ? path[i - 1]! : bird.pos), 0);
      return { bird, path, length };
    });
    walks.sort((a, b) => a.length - b.length);
    const due = (i: number) => Math.max(0.5, seconds - (walks.length - 1 - i) * gap);
    const pace = Math.max(3, ...walks.map((w, i) => w.length / due(i)));
    walks.forEach(({ bird, path, length }, i) => {
      bird.mode = "walk";
      bird.asleep = false;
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

    // Decide what the head is doing.
    let nod = 0.05;
    let turn = 0;
    let lift = 0;
    let tremble = 0;
    if (bird.mode === "sit" && bird.cue && bird.cue !== "work") {
      ({ nod, turn } = bird.cue);
    } else if (bird.mode === "sit" && bird.asleep) {
      nod = 0.95 + Math.sin(t * 1.7) * 0.05;
    } else if (bird.mode === "sit") {
      // Bursts of pecking at the keyboard, then a look at the screen.
      const beat = (t * 0.42) % 1;
      // Once some are picked, those look up and the rest have never been so busy.
      const uneasy = this.marked ? this.marked.has(bird.id) : this.dread > 0.05 && Math.sin(bird.phase * 9) < this.dread * 1.6 - 0.6;
      if (bird.cue !== "work" && uneasy) {
        turn = -0.35 + Math.sin(t * 2.3) * 0.25;
        nod = -0.12;
        tremble = 0.012;
      } else if (beat < 0.62) {
        nod = 0.42 + 0.34 * Math.max(0, Math.sin(t * 15));
      } else {
        turn = beat < 0.85 ? -0.55 : 0.5;
        nod = 0.02;
      }
    } else if (moving) {
      // Chickens keep the head still while the body catches up.
      nod = 0.05 + Math.sin(stride) * 0.12;
      lift = Math.abs(Math.sin(stride)) * 0.055;
    } else if (bird.mode === "patrol") {
      turn = Math.sin(t * 2.2) * 0.9;
    } else if (bird.mode === "truck") {
      turn = Math.sin(t * 1.3) * 0.6;
    }
    const k = Math.min(1, dt * 16);
    bird.nod += (nod - bird.nod) * k;
    bird.turn += (turn - bird.turn) * k;

    const breath = Math.sin(t * (bird.asleep ? 1.7 : 3.1)) * (bird.asleep ? 0.03 : 0.012);
    const tall = 1 + bird.squash + breath;
    const wide = 1 / Math.sqrt(Math.max(0.4, tall));
    const roll = moving ? Math.sin(stride) * 0.09 : 0;
    root.compose(
      v.set(bird.pos.x + (tremble ? Math.sin(t * 47) * tremble : 0), this.seatHeight(bird) + bird.hop + lift, bird.pos.z),
      q.setFromEuler(e.set(0, bird.yaw, roll, "YXZ")),
      s.set(size * wide, size * tall, size * wide),
    );

    const color = bird.rooster ? ROOSTER : COLORS[bird.rank]!;
    this.batches.get("hen_body")!.push(root, color);

    const neck = this.pivots.get("hen_head")!;
    local.compose(neck, q.setFromEuler(e.set(bird.nod, bird.turn, 0, "YXZ")), s.setScalar(bird.rank === 0 && !bird.rooster ? 1.16 : 1));
    head.multiplyMatrices(root, local);
    this.batches.get("hen_head")!.push(head, color);
    this.batches.get("hen_face")!.push(head);

    const comb = bird.rooster ? 1.7 : COMB[bird.rank]!;
    if (comb > 0) {
      const p = this.pivots.get("hen_comb")!;
      local.compose(v.copy(p).sub(neck), q.identity(), s.setScalar(comb));
      // Under a hat there is no room for one.
      if (bird.rooster || bird.rank < 5) this.batches.get("hen_comb")!.push(out.multiplyMatrices(head, local));
    }

    const flap = bird.flap > 0 ? Math.abs(Math.sin(t * 26)) * Math.min(1, bird.flap) * 1.1 : 0;
    const typing = bird.mode === "sit" && !bird.asleep ? Math.max(0, Math.sin(t * 15 + 1)) * 0.08 : 0;
    for (const [name, side] of [["hen_wing_l", 1], ["hen_wing_r", -1]] as const) {
      local.compose(this.pivots.get(name)!, q.setFromEuler(e.set(0, 0, side * (flap + typing))), s.setScalar(1));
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
      const extra = HAT[bird.rank]!;
      this.batches.get(extra)!.push(ON_BODY.has(extra) ? root : head);
    }
  }
}
