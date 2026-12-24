// The farmer and his truck. The truck's place on the road is a function of the clock,
// so you can watch the deadline drive towards you.

import * as THREE from "three";
import { VISIT } from "../sim/balance.ts";
import type { Visit } from "../sim/game.ts";
import type { Kit } from "./kit.ts";
import { CHOOSE_SPOT, COUNT_SPOT, HOPPER, ROAD_Z, TRUCK_DOOR, TRUCK_PARK_X, VISITOR } from "./layout.ts";

/** Seconds before 5:00 that the truck comes into view. */
export const TRUCK_SEEN = 26;
export const PEDAL_AFTER = 1.3;
export const WHEEL_RADIUS = 0.6;
export const WHEELS = [[-2.24, -1.14], [-2.24, 1.14], [2.31, -1.14], [2.31, 1.14]] as const;
/** The truck he brings on moving day, against the usual one. */
export const BIGGER = 1.45;
/** On moving day he is off this long before the end of it. */
const OFF = 4.2;
/** Seconds for the truck to be brought round, once it is yours. */
const BROUGHT_ROUND = 4.5;

type Act = "stand" | "count" | "wait" | "point" | "sit";

/** What he needs to know about the day. */
export interface Round {
  /** Seconds until he is due. */
  left: number;
  visit: Visit | null;
  /** Moving day. */
  moving: boolean;
  /** You bought the truck. */
  yours: boolean;
}

/** Direction for the cold open: where the farmer walks to, and what he does there. */
export interface Cue {
  x: number;
  z: number;
  face: number;
  act: Act;
  /** Looking down at someone small. */
  nod?: number;
  speed?: number;
}

/** What can be seen of him under the hat. */
interface Look {
  /** How far down his eyelids are: 0 open, 1 shut. */
  lid: number;
  /** Eyebrows. More is crosser, less than nothing is surprised. */
  brow: number;
  /** Eyebrows, up. */
  lift: number;
  /** Where his eyes are: to his left, and up. */
  aside: number;
  up: number;
}

const LID_OPEN = THREE.MathUtils.degToRad(165);
const LID_SHUT = THREE.MathUtils.degToRad(30);

export class Farmer {
  readonly root = new THREE.Group();
  readonly truck = new THREE.Group();
  /** Riders and eggs loaded here travel with the truck. */
  readonly bed = new THREE.Group();
  cue: Cue | null = null;
  private wheels: THREE.Object3D[] = [];
  private beams: THREE.SpotLight;
  private man = new THREE.Group();
  private limbs: Record<"armL" | "armR" | "legL" | "legR" | "head", THREE.Object3D>;
  private pos = new THREE.Vector3(TRUCK_DOOR.x, 0, TRUCK_DOOR.z);
  private stride = 0;
  private time = 0;
  private lastX = -80;
  private face: Record<"eyeL" | "eyeR" | "lidL" | "lidR" | "browL" | "browR" | "tache", THREE.Object3D>;
  private look: Look = { lid: 0.35, brow: 0, lift: 0, aside: 0, up: 0 };
  private browY: number;
  private blink = 3;
  /** Seconds since the truck changed hands. */
  private owned = 0;

  constructor(kit: Kit) {
    this.truck.add(kit.make("truck"), kit.make("truck_lights"), this.bed);
    for (const [x, z] of WHEELS) {
      const wheel = kit.make("truck_wheel");
      wheel.position.set(x, WHEEL_RADIUS, z);
      this.wheels.push(wheel);
      this.truck.add(wheel);
    }
    this.beams = new THREE.SpotLight("#ffe2a0", 0, 26, 0.5, 0.7, 1.1);
    this.truck.position.set(-80, -0.05, ROAD_Z);

    const part = (name: string) => {
      const o = kit.make(name);
      this.man.add(o);
      return o;
    };
    part("farmer_body");
    part("farmer_trim");
    this.limbs = {
      head: part("farmer_head"),
      armL: part("farmer_arm_l"),
      armR: part("farmer_arm_r"),
      legL: part("farmer_leg_l"),
      legR: part("farmer_leg_r"),
    };
    // His face goes where his head does. One eye is modelled, for his left.
    const feature = (name: string, side = 1) => {
      const o = kit.make(name);
      o.position.sub(this.limbs.head.position);
      o.position.x *= side;
      this.limbs.head.add(o);
      return o;
    };
    this.face = {
      eyeL: feature("farmer_eye"),
      eyeR: feature("farmer_eye", -1),
      lidL: feature("farmer_lid"),
      lidR: feature("farmer_lid", -1),
      browL: feature("farmer_brow_l"),
      browR: feature("farmer_brow_r"),
      tache: feature("farmer_tache"),
    };
    this.browY = this.face.browL.position.y;
    this.man.visible = false;
    // Not on the truck itself: hiding and showing a light makes three.js rebuild
    // every material, which froze the game as he came into view.
    this.root.add(this.truck, this.man, this.beams, this.beams.target);
  }

  /** Stand him somewhere at once, for a cut. */
  put(x: number, z: number, face: number): void {
    this.pos.set(x, 0, z);
    this.man.rotation.y = face;
  }

  /** A different office has come on. Whatever is outside is there already. */
  reset(yours: boolean): void {
    this.cue = null;
    this.owned = yours ? BROUGHT_ROUND : 0;
  }

  update(dt: number, round: Round, lamps: number): void {
    const { visit, moving, yours } = round;
    this.time += dt;
    let x: number;
    let seen = true;
    if (yours) {
      this.owned += dt;
      const p = Math.min(1, this.owned / BROUGHT_ROUND);
      x = THREE.MathUtils.lerp(-78, TRUCK_PARK_X, 1 - (1 - p) ** 2);
    } else if (!visit) {
      seen = round.left < TRUCK_SEEN;
      const p = THREE.MathUtils.clamp(1 - round.left / TRUCK_SEEN, 0, 1);
      x = THREE.MathUtils.lerp(-78, TRUCK_PARK_X, 1 - (1 - p) ** 2);
    } else if (visit.stage === "leave") {
      const t = Math.max(0, (VISIT.leave - visit.left - PEDAL_AFTER) / (VISIT.leave - PEDAL_AFTER));
      x = TRUCK_PARK_X + 52 * t * t;
    } else if (visit.stage === "gone") {
      seen = false;
      x = TRUCK_PARK_X + 60;
    } else if (moving && visit.stage === "load") {
      const t = Math.max(0, 1 - visit.left / (OFF - PEDAL_AFTER));
      x = TRUCK_PARK_X + 56 * t * t;
    } else {
      x = TRUCK_PARK_X;
    }
    const rolled = x - this.lastX;
    this.lastX = x;
    this.truck.visible = seen;
    this.truck.scale.setScalar(moving ? BIGGER : 1);
    const rolling = Math.abs(rolled) > 0.0005;
    this.truck.position.x = x;
    this.truck.position.y = -0.05 + (rolling ? Math.abs(Math.sin(x * 1.9)) * 0.045 : visit && !yours ? Math.sin(this.time * 42) * 0.004 : 0);
    this.truck.rotation.z = rolling ? Math.sin(x * 1.3) * 0.012 : 0;
    for (const w of this.wheels) w.rotation.z -= rolled / WHEEL_RADIUS;
    this.beams.intensity = seen && !(yours && !rolling) ? lamps * 90 : 0;
    this.beams.position.set(x + 3.5, 1.5, ROAD_Z);
    this.beams.target.position.set(x + 17, -0.05, ROAD_Z);

    this.moveMan(dt, yours ? null : visit, moving);
  }

  private moveMan(dt: number, visit: Visit | null, moving: boolean): void {
    if (!visit || visit.stage === "gone") {
      this.man.visible = false;
      this.pos.set(TRUCK_DOOR.x, 0, TRUCK_DOOR.z);
      return;
    }
    const gone = VISIT.leave - visit.left;
    const off = moving && visit.stage === "load" && visit.left < OFF;
    this.man.visible = visit.stage === "leave" ? gone < PEDAL_AFTER : !(off && visit.left < OFF - PEDAL_AFTER);
    let goal: { x: number; z: number } = COUNT_SPOT;
    let face = Math.atan2(HOPPER.x - COUNT_SPOT.x, HOPPER.z - COUNT_SPOT.z);
    let act: Act = visit.stage === "count" ? "count" : "stand";
    if (this.cue) {
      goal = this.cue;
      ({ face, act } = this.cue);
    } else if (visit.stage === "wait") {
      // He was here already. Nobody saw him come in.
      goal = VISITOR;
      face = VISITOR.face;
      act = "sit";
      if (this.pos.x !== VISITOR.x) this.put(VISITOR.x, VISITOR.z, face);
    } else if (off) {
      goal = TRUCK_DOOR;
    } else if (visit.stage === "choose" || visit.stage === "load") {
      goal = CHOOSE_SPOT;
      face = visit.stage === "choose" ? Math.PI * 1.04 : -2.0;
      act = visit.stage === "choose" ? "wait" : "point";
    } else if (visit.stage === "leave") {
      goal = TRUCK_DOOR;
    }
    const speed = this.cue?.speed ?? (visit.stage === "leave" || off ? 8 : 4.6);
    const dx = goal.x - this.pos.x;
    const dz = goal.z - this.pos.z;
    const gap = Math.hypot(dx, dz);
    const walking = gap > 0.05;
    if (walking) {
      const step = Math.min(gap, speed * dt);
      this.pos.x += (dx / gap) * step;
      this.pos.z += (dz / gap) * step;
      face = Math.atan2(dx, dz);
      this.stride += dt * speed * 2.1;
    }
    let turn = face - this.man.rotation.y;
    turn = Math.atan2(Math.sin(turn), Math.cos(turn));
    this.man.rotation.y += turn * Math.min(1, dt * 9);

    const swing = walking ? Math.sin(this.stride) : 0;
    const ease = Math.min(1, dt * 14);
    const { head, armL, armR, legL, legR } = this.limbs;
    legL.rotation.x += (swing * 0.55 - legL.rotation.x) * ease;
    legR.rotation.x += (-swing * 0.55 - legR.rotation.x) * ease;
    const sitting = !walking && act === "sit";
    if (sitting) {
      // Boots out, hands on his knees, in no hurry.
      legL.rotation.x = -1.16;
      legR.rotation.x = -1.1 - Math.max(0, Math.sin(this.time * 1.7)) * 0.05;
    }
    let left = -swing * 0.45;
    let right = swing * 0.45;
    let out = 0;
    let nod = walking ? 0 : (this.cue?.nod ?? 0);
    let look = 0;
    // He is not a cross man. It is only that he can count.
    const short = visit.shortfall > 0 && visit.stage !== "arrive" && visit.stage !== "wait";
    const says: Look = { lid: 0.34, brow: short ? 0.3 : 0.05, lift: 0, aside: 0, up: 0 };
    let mutter = 0;
    if (!walking && act === "count") {
      // Counting, one finger at a time.
      right = -1.25 + Math.sin(this.time * 9) * 0.12;
      nod = 0.05 + Math.sin(this.time * 9) * 0.06;
      Object.assign(says, { lid: 0.46, brow: 0.22, up: 0.25 });
      mutter = Math.max(0, Math.sin(this.time * 9 + 1)) * 0.22;
    } else if (!walking && act === "wait") {
      // Tapping a boot, looking along the desks.
      legR.rotation.x = -0.12 - Math.max(0, Math.sin(this.time * 7)) * 0.16;
      look = Math.sin(this.time * 0.8) * 0.55;
      left = 0.12;
      right = 0.12;
      says.aside = Math.cos(this.time * 0.8) * 0.45;
      says.up = -0.12;
    } else if (sitting) {
      left = right = -0.62;
      look = Math.sin(this.time * 0.5) * 0.4;
      nod = 0.06;
      Object.assign(says, { lid: 0.52, brow: -0.05, aside: Math.cos(this.time * 0.5) * 0.35 });
      mutter = Math.max(0, Math.sin(this.time * 2.6)) * 0.12;
    } else if (!walking && act === "point") {
      // A finger towards the truck, which is beside him, and a jab with every word.
      left = -1.3;
      out = 0.95 + Math.sin(this.time * 4) * 0.09;
      says.brow = 0.36;
    } else if (!walking && nod > 0.2) {
      // At somebody small. The eyebrows go up, and then they come down.
      Object.assign(says, { lid: 0.3, brow: -0.3, lift: 0.022, up: -0.3 });
    }
    // Paid in full. You would have to know him.
    if (!short && !this.cue && !walking && act !== "count" && visit.stage !== "wait") Object.assign(says, { brow: -0.2, lift: 0.02 });
    armL.rotation.x += (left - armL.rotation.x) * ease;
    armL.rotation.z += (out - armL.rotation.z) * ease;
    armR.rotation.x += (right - armR.rotation.x) * ease;
    head.rotation.x += (nod - head.rotation.x) * ease;
    head.rotation.y += (look - head.rotation.y) * ease;
    this.expression(dt, says, mutter);
    this.man.position.set(this.pos.x, walking ? Math.abs(Math.sin(this.stride)) * 0.07 : sitting ? -0.5 : 0, this.pos.z);
  }

  private expression(dt: number, to: Look, mutter: number): void {
    const now = this.look;
    const ease = Math.min(1, dt * 7);
    for (const key of Object.keys(now) as (keyof Look)[]) now[key] += (to[key] - now[key]) * ease;
    if ((this.blink -= dt) < -0.2) this.blink = 2.2 + Math.random() * 3.5;
    const lid = Math.max(now.lid, this.blink > 0 ? 0 : Math.sin((-this.blink / 0.2) * Math.PI));
    const f = this.face;
    for (const [eye, shut, brow, side] of [[f.eyeL, f.lidL, f.browL, 1], [f.eyeR, f.lidR, f.browR, -1]] as const) {
      eye.rotation.set(-now.up, now.aside, 0, "YXZ");
      shut.rotation.set(-THREE.MathUtils.lerp(LID_OPEN, LID_SHUT, lid), 0, side * now.brow * 0.5, "ZXY");
      brow.position.y = this.browY + now.lift - Math.max(0, now.brow) * 0.03;
      brow.rotation.z = side * now.brow;
    }
    f.tache.rotation.x += (-mutter - f.tache.rotation.x) * Math.min(1, dt * 18);
  }
}
