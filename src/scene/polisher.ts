// The floor polisher. Nobody holds it. It lets the player have first go at a golden
// egg, and gets there as the time runs out.

import * as THREE from "three";
import type { Kit } from "./kit.ts";
import { ASSET_SPOTS, CROSSING, podCenter } from "./layout.ts";

const HOME = ASSET_SPOTS.polisher;
/** Behind the last row of chairs, and in front of everything along the north wall. */
const STRIP = -4.85;
/** The only aisle with no rooster standing in it. */
const AISLE = 14.0;
const NORTH = podCenter(1).z;
const PACE = 2.3;

/** From where it lives to somewhere in an aisle, without disturbing a rooster. */
export function wayTo(x: number, z: number): THREE.Vector3[] {
  const way = [[HOME.x, HOME.z], [HOME.x, STRIP]];
  if (x > AISLE - 1 || z < NORTH) way.push([x, STRIP]);
  else way.push([AISLE, STRIP], [AISLE, CROSSING], [x, CROSSING]);
  way.push([x, z]);
  return way.map(([a, b]) => new THREE.Vector3(a, 0, b));
}

export class Polisher {
  readonly root: THREE.Group;
  private way: THREE.Vector3[] = [];
  private ends: number[] = [];
  private gone = 0;
  private bound = false;
  private time = 0;

  constructor(kit: Kit) {
    this.root = kit.make("polisher_machine");
  }

  /** `egg` is where one is lying, if one is, and `left` how long it has. Places itself
   *  as measured from where it lives. */
  update(dt: number, egg: THREE.Vector3 | null, left: number): void {
    this.time += dt;
    if (egg && !this.bound && this.gone === 0) {
      this.way = wayTo(egg.x, egg.z);
      this.ends = [0];
      for (let i = 1; i < this.way.length; i++) this.ends.push(this.ends[i - 1]! + this.way[i]!.distanceTo(this.way[i - 1]!));
      this.bound = true;
    }
    if (!egg) this.bound = false;
    const before = this.gone;
    if (this.bound) {
      const far = this.ends.at(-1)! - this.gone;
      // Not before it has to.
      if (this.gone > 0 || far / PACE >= left - 0.4) this.gone += Math.min(far, dt * Math.max(PACE, far / Math.max(0.2, left - 0.3)));
    } else this.gone = Math.max(0, this.gone - dt * PACE);

    const at = this.along(this.gone);
    const moved = this.gone - before;
    let face = 0;
    if (Math.abs(moved) > 1e-6) {
      const ahead = this.along(this.gone + Math.sign(moved) * 0.35);
      if (ahead.distanceTo(at) > 0.01) face = Math.atan2(ahead.x - at.x, ahead.z - at.z);
      // They all pull to one side and then the other.
      face += Math.sin(this.time * 5) * 0.16;
    } else if (this.gone > 0) face = this.root.rotation.y;
    const turn = Math.atan2(Math.sin(face - this.root.rotation.y), Math.cos(face - this.root.rotation.y));
    this.root.rotation.y += turn * Math.min(1, dt * 7);
    this.root.position.set(at.x - HOME.x, this.gone > 0 ? 0 : 0.03, at.z - HOME.z);
  }

  private along(d: number): THREE.Vector3 {
    if (!this.way.length || d <= 0) return new THREE.Vector3(HOME.x, 0, HOME.z);
    const i = Math.max(1, this.ends.findIndex((end) => end >= d));
    if (d >= this.ends.at(-1)!) return this.way.at(-1)!.clone();
    const [a, b] = [this.ends[i - 1]!, this.ends[i]!];
    return this.way[i - 1]!.clone().lerp(this.way[i]!, (d - a) / Math.max(1e-6, b - a));
  }
}
