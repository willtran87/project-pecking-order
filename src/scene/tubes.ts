// The pneumatic tubes. Each department has one along the partition between its
// two rows of desks. They all join a main over the aisle, which empties into the
// egg tank. This file knows the routes; the eggs in them belong to effects.ts.

import * as THREE from "three";
import { MAX_PODS } from "../sim/balance.ts";
import { place, type Batch, type Kit } from "./kit.ts";
import { HOPPER, podCenter, seat } from "./layout.ts";

const RADIUS = 0.19;
/** Resting on the partitions: low enough to hide nobody. */
const LOW = 1.28;
/** Over the aisles: high enough for a vice president in her hat. */
const HIGH = 1.95;
const TOP = 5.1;
const MAIN_X = -4.7;
const STEP = 0.12;

/** The tank end of every route. */
const OUTLET = new THREE.Vector3(HOPPER.x, HOPPER.top + 0.25, HOPPER.z);

/** Where an egg gets in, and the tube it rides from there to the tank. */
export interface Entry {
  mouth: THREE.Vector3;
  path: Path;
  start: number;
}

type Point = readonly [x: number, y: number, z: number];

/** A line of pipe with rounded corners, measured from its far end. */
export class Path {
  readonly length: number;
  private points: THREE.Vector3[];

  constructor(corners: readonly Point[], bend = 0.42) {
    const at = corners.map((c) => new THREE.Vector3(...c));
    const curve = new THREE.CurvePath<THREE.Vector3>();
    let from = at[0]!;
    for (let i = 1; i < at.length - 1; i++) {
      const [before, corner, after] = [at[i - 1]!, at[i]!, at[i + 1]!];
      const r = Math.min(bend, before.distanceTo(corner) / 2, corner.distanceTo(after) / 2);
      const into = corner.clone().lerp(before, r / corner.distanceTo(before));
      const out = corner.clone().lerp(after, r / corner.distanceTo(after));
      if (from.distanceTo(into) > 0.001) curve.add(new THREE.LineCurve3(from, into));
      curve.add(new THREE.QuadraticBezierCurve3(into, corner, out));
      from = out;
    }
    curve.add(new THREE.LineCurve3(from, at.at(-1)!));
    this.length = curve.getLength();
    const n = Math.ceil(this.length / STEP);
    this.points = Array.from({ length: n + 1 }, (_, i) => curve.getPoint(i / n));
  }

  /** The point this far along. `ahead`, if given, is set to the direction of travel. */
  at(distance: number, target: THREE.Vector3, ahead?: THREE.Vector3): THREE.Vector3 {
    const f = THREE.MathUtils.clamp(distance / this.length, 0, 1) * (this.points.length - 1);
    const i = Math.min(Math.floor(f), this.points.length - 2);
    const [a, b] = [this.points[i]!, this.points[i + 1]!];
    ahead?.subVectors(b, a).normalize();
    return target.lerpVectors(a, b, f - i);
  }

  /** How far along a place on the pipe is. */
  find(p: THREE.Vector3): number {
    let best = 0;
    this.points.forEach((q, i) => q.distanceToSquared(p) < this.points[best]!.distanceToSquared(p) && (best = i));
    return (best / (this.points.length - 1)) * this.length;
  }

  glass(): THREE.BufferGeometry {
    return new THREE.TubeGeometry(new THREE.CatmullRomCurve3(this.points), this.points.length - 1, RADIUS, 10);
  }
}

interface Section {
  /** The department that brings this piece of tube with it. */
  pod: number;
  path: Path;
  mesh: THREE.Mesh;
}

export class Tubes {
  readonly root = new THREE.Group();
  private sections: Section[] = [];
  private entries: Entry[] = [];
  private joints: Batch;
  private intakes: Batch;
  private ages: number[] = [];
  private settled = false;

  constructor(kit: Kit) {
    const glass = glassTube();
    const add = (pod: number, corners: readonly Point[]) => {
      const path = new Path(corners);
      const mesh = new THREE.Mesh(path.glass(), glass);
      mesh.visible = false;
      this.sections.push({ pod, path, mesh });
      this.root.add(mesh);
    };

    const spine = (pod: number) => podCenter(pod).z + 0.58;
    const [front, back] = [spine(0), spine(1)];
    const main = (z: number): Point[] => [
      [MAIN_X, HIGH, z], [MAIN_X, HIGH, HOPPER.z], [MAIN_X, TOP, HOPPER.z], [OUTLET.x, TOP, OUTLET.z], [OUTLET.x, OUTLET.y, OUTLET.z],
    ];
    add(0, main(front));
    add(1, [[MAIN_X, HIGH, back], [MAIN_X, HIGH, front]]);

    for (let pod = 0; pod < MAX_PODS; pod++) {
      const { x } = podCenter(pod);
      const z = spine(pod);
      // Up at the last partition post, over the aisle, and into the main.
      const join = (from: number): Point[] => [[from, LOW, z], [from, HIGH, z], [MAIN_X, HIGH, z]];
      const own: Point[] =
        x < 0 ? [[x - 2.95, LOW, z], ...join(x + 4.18)]
        : x === 0 ? [[3.95, LOW, z], ...join(-4.06)]
        // The east side goes over its aisle and through the middle department.
        : [[x + 4.1, LOW, z], [x - 4.06, LOW, z], [x - 4.06, HIGH, z], [4.18, HIGH, z], [4.18, LOW, z], [3.5, LOW, z]];
      add(pod, own);

      const rest = x > 0 ? [...own.slice(0, -1), ...join(-4.06)] : own;
      const path = new Path([...rest.slice(0, -1), ...main(z)]);
      for (let i = 0; i < 8; i++) {
        const mouth = new THREE.Vector3(seat(pod * 8 + i).x + 0.6, LOW, z);
        const start = path.find(mouth);
        mouth.y += 0.38;
        this.entries.push({ mouth, path, start });
      }
    }

    this.joints = kit.batch("tube_joint", 90, { cast: false });
    this.intakes = kit.batch("tube_intake", MAX_PODS * 4, { cast: false });
    const outlet = kit.make("tube_outlet", false);
    outlet.position.copy(OUTLET);
    this.root.add(this.joints, this.intakes, outlet);
  }

  setPods(count: number, animate: boolean): void {
    for (let pod = 0; pod < MAX_PODS; pod++) {
      if (pod >= count) delete this.ages[pod];
      // New glass follows the desks in.
      else this.ages[pod] ??= animate ? -0.7 : 9;
    }
    this.settled = false;
  }

  /** The intake for this desk. */
  entry(desk: number): Entry {
    return this.entries[desk]!;
  }

  /** The nearest open intake to a spot on the floor. */
  nearest(p: THREE.Vector3): Entry {
    const open = this.entries.filter((_, desk) => this.ages[Math.floor(desk / 8)] !== undefined);
    return open.reduce((a, b) => (flat(b.mouth, p) < flat(a.mouth, p) ? b : a));
  }

  update(dt: number): void {
    if (this.settled) return;
    this.settled = true;
    this.joints.begin();
    this.intakes.begin();
    for (const s of this.sections) {
      const age = (this.ages[s.pod] ?? -1) as number;
      // It grows out from the end that is already connected.
      const shown = THREE.MathUtils.smoothstep(age, 0, 0.9);
      s.mesh.visible = shown > 0;
      const n = s.mesh.geometry.index!.count;
      const hidden = Math.floor(((1 - shown) * n) / 60) * 60;
      s.mesh.geometry.setDrawRange(hidden, n - hidden);
      if (shown === 0) continue;
      const gaps = Math.max(1, Math.round(s.path.length / 2.1));
      for (let i = 0; i <= gaps; i++) {
        const d = (i / gaps) * s.path.length;
        if (d < (1 - shown) * s.path.length) continue;
        s.path.at(d, P, T);
        this.joints.push(place(P.x, P.y, P.z, Math.atan2(T.x, T.z), 1, Math.acos(THREE.MathUtils.clamp(T.y, -1, 1))));
      }
    }
    for (let pod = 0; pod < MAX_PODS; pod++) {
      const age = this.ages[pod];
      if (age === undefined) continue;
      if (age < 1.6) {
        this.ages[pod] = age + dt;
        this.settled = false;
      }
      for (let i = 0; i < 4; i++) {
        const t = THREE.MathUtils.smoothstep(age, 0.5 + i * 0.12, 0.8 + i * 0.12);
        const { mouth } = this.entries[pod * 8 + i]!;
        if (t > 0) this.intakes.push(place(mouth.x, LOW, mouth.z, 0, t));
      }
    }
    this.joints.end();
    this.intakes.end();
  }
}

const P = new THREE.Vector3();
const T = new THREE.Vector3();

function flat(a: THREE.Vector3, b: THREE.Vector3): number {
  return Math.hypot(a.x - b.x, a.z - b.z);
}

/** Clear in the middle and bright at the edges, or it would vanish on a busy floor. */
function glassTube(): THREE.Material {
  const m = new THREE.MeshStandardMaterial({ color: "#c4e9f0", emissive: "#a9dbe6", emissiveIntensity: 0.22, transparent: true, roughness: 0.12, depthWrite: false });
  m.onBeforeCompile = (shader) => {
    shader.fragmentShader = shader.fragmentShader.replace(
      "#include <normal_fragment_maps>",
      `#include <normal_fragment_maps>
      diffuseColor.a = mix(0.26, 0.95, pow(1.0 - abs(dot(normal, normalize(vViewPosition))), 1.3));`,
    );
  };
  return m;
}
