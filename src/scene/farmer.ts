// The farmer and his truck. The truck's place on the road is a function of the clock,
// so you can watch the deadline drive towards you.

import * as THREE from "three";
import { VISIT } from "../sim/balance.ts";
import type { Visit } from "../sim/game.ts";
import type { Kit } from "./kit.ts";
import { CHOOSE_SPOT, COUNT_SPOT, HOPPER, ROAD_Z, TRUCK_DOOR, TRUCK_PARK_X } from "./layout.ts";

/** Seconds before 5:00 that the truck comes into view. */
export const TRUCK_SEEN = 26;
export const PEDAL_AFTER = 1.3;
const WHEEL_RADIUS = 0.6;

type Act = "stand" | "count" | "wait" | "point";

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

  constructor(kit: Kit) {
    this.truck.add(kit.make("truck"), kit.make("truck_lights"), this.bed);
    for (const x of [-2.24, 2.31]) {
      for (const z of [-1.14, 1.14]) {
        const wheel = kit.make("truck_wheel");
        wheel.position.set(x, WHEEL_RADIUS, z);
        this.wheels.push(wheel);
        this.truck.add(wheel);
      }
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

  update(dt: number, clock: number, visit: Visit | null, lamps: number): void {
    this.time += dt;
    let x: number;
    let seen = true;
    if (!visit) {
      seen = clock < TRUCK_SEEN;
      const p = THREE.MathUtils.clamp(1 - clock / TRUCK_SEEN, 0, 1);
      x = THREE.MathUtils.lerp(-78, TRUCK_PARK_X, 1 - (1 - p) ** 2);
    } else if (visit.stage === "leave") {
      const t = Math.max(0, (VISIT.leave - visit.left - PEDAL_AFTER) / (VISIT.leave - PEDAL_AFTER));
      x = TRUCK_PARK_X + 52 * t * t;
    } else {
      x = TRUCK_PARK_X;
    }
    const rolled = x - this.lastX;
    this.lastX = x;
    this.truck.visible = seen;
    const rolling = Math.abs(rolled) > 0.0005;
    this.truck.position.x = x;
    this.truck.position.y = -0.05 + (rolling ? Math.abs(Math.sin(x * 1.9)) * 0.045 : visit ? Math.sin(this.time * 42) * 0.004 : 0);
    this.truck.rotation.z = rolling ? Math.sin(x * 1.3) * 0.012 : 0;
    for (const w of this.wheels) w.rotation.z -= rolled / WHEEL_RADIUS;
    this.beams.intensity = seen ? lamps * 90 : 0;
    this.beams.position.set(x + 3.5, 1.5, ROAD_Z);
    this.beams.target.position.set(x + 17, -0.05, ROAD_Z);

    this.moveMan(dt, visit);
  }

  private moveMan(dt: number, visit: Visit | null): void {
    if (!visit) {
      this.man.visible = false;
      this.pos.set(TRUCK_DOOR.x, 0, TRUCK_DOOR.z);
      return;
    }
    const gone = VISIT.leave - visit.left;
    this.man.visible = visit.stage !== "leave" || gone < PEDAL_AFTER;
    let goal: { x: number; z: number } = COUNT_SPOT;
    let face = Math.atan2(HOPPER.x - COUNT_SPOT.x, HOPPER.z - COUNT_SPOT.z);
    let act: Act = visit.stage === "count" ? "count" : "stand";
    if (this.cue) {
      goal = this.cue;
      ({ face, act } = this.cue);
    } else if (visit.stage === "choose" || visit.stage === "load") {
      goal = CHOOSE_SPOT;
      face = visit.stage === "choose" ? Math.PI * 1.04 : -2.0;
      act = visit.stage === "choose" ? "wait" : "point";
    } else if (visit.stage === "leave") {
      goal = TRUCK_DOOR;
    }
    const speed = this.cue?.speed ?? (visit.stage === "leave" ? 8 : 4.6);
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
    let left = -swing * 0.45;
    let right = swing * 0.45;
    let nod = walking ? 0 : (this.cue?.nod ?? 0);
    let look = 0;
    if (!walking && act === "count") {
      // Counting, one finger at a time.
      right = -1.25 + Math.sin(this.time * 9) * 0.12;
      nod = 0.05 + Math.sin(this.time * 9) * 0.06;
    } else if (!walking && act === "wait") {
      // Tapping a boot, looking along the desks.
      legR.rotation.x = -0.12 - Math.max(0, Math.sin(this.time * 7)) * 0.16;
      look = Math.sin(this.time * 0.8) * 0.55;
      left = 0.12;
      right = 0.12;
    } else if (!walking && act === "point") {
      // A thumb towards the truck.
      left = -1.35 + Math.sin(this.time * 4) * 0.1;
    }
    armL.rotation.x += (left - armL.rotation.x) * ease;
    armR.rotation.x += (right - armR.rotation.x) * ease;
    head.rotation.x += (nod - head.rotation.x) * ease;
    head.rotation.y += (look - head.rotation.y) * ease;
    this.man.position.set(this.pos.x, walking ? Math.abs(Math.sin(this.stride)) * 0.07 : 0, this.pos.z);
  }
}
