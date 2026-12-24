// What a face is up to. A mood is a handful of numbers. A face eases from one to
// the next, blinks, and looks where it is about to turn before the head gets there.
// The eyes, lids and beak it moves are modelled in blender/hens.py.

import * as THREE from "three";

export interface Mood {
  /** The top lid: 0 is wide open and 1 is shut. */
  lid: number;
  /** The bottom lid, which comes up with a smile. */
  low: number;
  /** Tip of the top lid. More is crosser, less than nothing is worried. */
  slant: number;
  /** One lid lower than the other. */
  odd: number;
  /** How far the beak is open. */
  beak: number;
  /** Where the eyes are, against the head: to her left, and up. */
  aside: number;
  up: number;
  /** Size of the eyes. */
  wide: number;
  /** Neck stretched, or pulled in. */
  neck: number;
}

const CALM: Mood = { lid: 0.03, low: 0.22, slant: -0.1, odd: 0, beak: 0, aside: 0, up: 0, wide: 1, neck: 0 };
const mood = (change: Partial<Mood>): Mood => ({ ...CALM, ...change });

export const MOODS = {
  calm: CALM,
  /** Eyes on the keyboard. */
  busy: mood({ lid: 0.16, low: 0.28, slant: 0.06, up: -0.22 }),
  asleep: mood({ lid: 1, low: 0.38, slant: 0, neck: -0.035 }),
  happy: mood({ lid: 0, low: 0.74, slant: -0.24, beak: 0.8, wide: 1.05, neck: 0.025 }),
  /** The moment before the egg. */
  strain: mood({ lid: 0.72, low: 0.72, slant: 0.22, neck: -0.03 }),
  worried: mood({ lid: 0.34, low: 0, slant: -0.42, beak: 0.14, wide: 1.08, neck: 0.03 }),
  sad: mood({ lid: 0.6, low: 0.05, slant: -0.38, up: -0.32, neck: -0.03 }),
  cross: mood({ lid: 0.52, low: 0.2, slant: 0.42 }),
  /** Nose to the page. */
  keen: mood({ lid: 0.3, low: 0.42, slant: 0.2, up: -0.3 }),
  smug: mood({ lid: 0.6, low: 0.4, slant: 0, aside: 0.3, neck: 0.015 }),
  /** In the middle of a speech. The beak is worked separately. */
  loud: mood({ lid: 0.3, low: 0.5, slant: 0.1, neck: 0.04 }),
  chatty: mood({ lid: 0.12, low: 0.6, neck: 0.01 }),
  alert: mood({ lid: 0, low: 0, slant: -0.12, wide: 1.12, neck: 0.045 }),
  /** Something is always slightly wrong. */
  odd: mood({ lid: 0.12, low: 0.12, slant: 0.05, odd: 0.42 }),
  stern: mood({ lid: 0.34, low: 0.12, slant: 0.35 }),
} as const satisfies Record<string, Mood>;

export type MoodName = keyof typeof MOODS;

/** How far an eye points out from straight ahead: EYE_OUT in blender/hens.py. */
const EYE_OUT = THREE.MathUtils.degToRad(20);
/** The lid is half a shell, rolled between these two. */
const LID_OPEN = THREE.MathUtils.degToRad(172);
const LID_SHUT = THREE.MathUtils.degToRad(42);
const BEAK_OPEN = 0.45;
const BLINK = 0.17;
const KEYS = Object.keys(CALM) as (keyof Mood)[];

const socket = new THREE.Matrix4();
const local = new THREE.Matrix4();
const q = new THREE.Quaternion();
const e = new THREE.Euler();
const v = new THREE.Vector3();
const s = new THREE.Vector3();

/** Seconds to the next blink. Now and then there are two at once. */
const rest = (): number => (Math.random() < 0.16 ? 0.12 : 1.4 + Math.random() * 3.8);

export class Face {
  /** As it is this moment. */
  readonly now: Mood = { ...CALM };
  private blink = rest();
  private dart = 0;
  private darted = 0;

  /**
   * `ahead` is how much further round the head is about to go: the eyes get there
   * first. `talk` opens the beak on top of whatever the mood does with it.
   */
  update(dt: number, name: MoodName, ahead: number, talk = 0): void {
    const to = MOODS[name];
    const ease = Math.min(1, dt * 11);
    if ((this.dart -= dt) <= 0) {
      this.dart = 0.7 + Math.random() * 2.2;
      // Nobody looks at one thing for long, unless it is a thing to be worried about.
      this.darted = (Math.random() - 0.5) * (name === "worried" ? 0.9 : 0.34);
    }
    for (const key of KEYS) {
      let goal = to[key];
      if (key === "aside" && name !== "asleep") goal += THREE.MathUtils.clamp(ahead * 1.6, -0.55, 0.55) + this.darted;
      if (key === "beak") goal = Math.max(goal, talk);
      this.now[key] += (goal - this.now[key]) * (key === "beak" ? Math.min(1, dt * 24) : ease);
    }
    if ((this.blink -= dt) <= -BLINK) this.blink = rest();
  }

  /** 0, or on the way to 1 and back in the middle of a blink. */
  private get shutting(): number {
    return this.blink > 0 ? 0 : Math.sin((-this.blink / BLINK) * Math.PI);
  }

  /** Both eyes and their lids. `side` is 1 for her left. */
  eyes(head: THREE.Matrix4, at: THREE.Vector3, eye: (m: THREE.Matrix4) => void, lid: (m: THREE.Matrix4) => void): void {
    const now = this.now;
    for (const side of [1, -1]) {
      local.compose(v.set(at.x * side, at.y, at.z), q.setFromEuler(e.set(0, side * EYE_OUT, 0)), s.setScalar(now.wide));
      socket.multiplyMatrices(head, local);
      local.makeRotationFromEuler(e.set(-now.up, now.aside - side * EYE_OUT * 0.65, 0, "YXZ"));
      eye(local.premultiply(socket));
      const top = Math.max(now.lid + (side < 0 ? now.odd : 0), this.shutting);
      local.makeRotationFromEuler(e.set(-THREE.MathUtils.lerp(LID_OPEN, LID_SHUT, Math.min(1, top)), 0, side * now.slant, "ZXY"));
      lid(local.premultiply(socket));
      if (now.low < 0.04) continue;
      // Higher towards the beak, or a smile comes out as a scowl.
      local.makeRotationFromEuler(e.set(THREE.MathUtils.lerp(LID_OPEN, LID_SHUT, now.low), 0, side * now.low * -0.34, "ZXY"));
      lid(local.premultiply(socket));
    }
  }

  /** Where the beak hangs from, against the head. */
  jaw(head: THREE.Matrix4, at: THREE.Vector3): THREE.Matrix4 {
    local.makeRotationX(this.now.beak * BEAK_OPEN).setPosition(at);
    return local.premultiply(head);
  }
}
