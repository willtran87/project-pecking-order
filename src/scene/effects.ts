// Small things that move: eggs in flight, the pile in the hopper, feathers,
// dust and snores.

import * as THREE from "three";
import { Batch, place, type Kit } from "./kit.ts";
import { HOPPER } from "./layout.ts";
import { halo, letter, ringing, slip } from "./paint.ts";
import type { Entry } from "./tubes.ts";

const SHELL = new THREE.Color("#fff6e4");
const BROWN = new THREE.Color("#e2b48a");
const GOLD = new THREE.Color("#ffc02e");
const PILE = 330;
const EGG_SIZE = 1.62;
/** A squeeze, but they fit. */
const TUBE_EGG = 1.3;
const TUBE_SPEED = 13;
const MAX_RIDES = 110;

interface Flight {
  from: THREE.Vector3;
  to: THREE.Vector3;
  t: number;
  seconds: number;
  height: number;
  color: THREE.Color;
  size: number;
  spin: number;
}

/** An egg on its way to the tank by tube: a hop to the intake, the ride, the drop. */
interface Ride {
  from: THREE.Vector3;
  entry: Entry;
  color: THREE.Color;
  /** 0..1 through the hop, then 0..1 through the drop. */
  t: number;
  hop: number;
  stage: "hop" | "ride" | "drop";
  along: number;
  speed: number;
  seconds: number;
  aside: number;
}

/** Every loose egg in the game shares one batch. */
export class Eggs {
  readonly batch: Batch;
  private flights: Flight[] = [];
  private rides: Ride[] = [];
  private sent = 0;
  private pile: { m: THREE.Matrix4; color: THREE.Color }[] = [];
  private shown = 0;
  private cargo: THREE.Matrix4[] = [];
  /** Eggs lying in the truck bed. */
  loaded = 0;
  golden: THREE.Vector3 | null = null;
  /** Somebody is playing with these. */
  toys: readonly { x: number; y: number; z: number; spin: number }[] = [];
  private time = 0;

  constructor(kit: Kit) {
    this.batch = kit.batch("egg", 640, { cast: false });
    // Pack the hopper bottom to top, so "how full" is just how many to draw.
    const gap = 0.36;
    const height = HOPPER.top - HOPPER.floor;
    const layers = 11;
    let n = 0;
    for (let l = 0; l < layers; l++) {
      const y = HOPPER.floor + 0.16 + (l * (height - 0.2)) / layers;
      const spots: [number, number][] = [];
      for (let r = HOPPER.radius - 0.12; r > 0; r -= gap) {
        const count = Math.max(1, Math.floor((Math.PI * 2 * r) / gap));
        for (let i = 0; i < count; i++) {
          const a = (i / count) * Math.PI * 2 + l * 0.7;
          spots.push([Math.cos(a) * r, Math.sin(a) * r]);
        }
      }
      // Fill each layer in a scattered order rather than round the rim.
      spots.sort((p, q) => Math.sin(p[0] * 91 + p[1] * 47) - Math.sin(q[0] * 91 + q[1] * 47));
      for (const [x, z] of spots) {
        n++;
        const m = place(HOPPER.x + x, y + Math.sin(n * 5.1) * 0.05, HOPPER.z + z, n, EGG_SIZE, Math.sin(n * 3.3) * 1.2, Math.sin(n * 7.7) * 1.2).clone();
        this.pile.push({ m, color: n % 5 === 0 ? BROWN : SHELL });
      }
    }
    this.pile.length = Math.min(this.pile.length, PILE);
    for (let i = 0; i < 40; i++) {
      this.cargo.push(place(-3.2 + (i % 8) * 0.33, 1.53 + Math.floor(i / 24) * 0.22, -0.8 + (Math.floor(i / 8) % 3) * 0.8, i, EGG_SIZE, Math.sin(i * 3) * 1.2).clone());
    }
  }

  fly(from: THREE.Vector3, to: THREE.Vector3, options: { height?: number; seconds?: number; golden?: boolean; size?: number } = {}): void {
    if (this.flights.length > 150) return;
    const far = from.distanceTo(to);
    this.flights.push({
      from: from.clone(),
      to: to.clone(),
      t: 0,
      seconds: options.seconds ?? 0.55 + far * 0.035,
      height: options.height ?? 1.6 + far * 0.16,
      color: options.golden ? GOLD : this.flights.length % 5 === 0 ? BROWN : SHELL,
      size: options.size ?? EGG_SIZE,
      spin: 5 + (this.flights.length % 4) * 2,
    });
  }

  /** Off to the tank. `skip` starts it that far from the end, already moving. */
  send(from: THREE.Vector3, entry: Entry, options: { golden?: boolean; skip?: number } = {}): void {
    if (this.rides.length >= MAX_RIDES) return;
    this.sent++;
    const { skip } = options;
    this.rides.push({
      from: from.clone(),
      entry,
      color: options.golden ? GOLD : this.sent % 5 === 0 ? BROWN : SHELL,
      t: 0,
      hop: 0.26 + from.distanceTo(entry.mouth) * 0.11,
      stage: skip === undefined ? "hop" : "ride",
      along: skip === undefined ? entry.start : entry.path.length - skip,
      speed: skip === undefined ? 3 : TUBE_SPEED,
      seconds: 0,
      aside: Math.sin(this.sent * 2.4),
    });
  }

  /** How many are in the tubes or on their way in. */
  get riding(): number {
    return this.rides.length;
  }

  /** Nothing in the air and nothing on the truck. */
  clear(): void {
    this.flights = [];
    this.rides = [];
    this.loaded = 0;
    this.golden = null;
  }

  /** Mouth of the hopper, a little scattered. */
  get mouth(): THREE.Vector3 {
    const a = this.time * 7.3;
    return new THREE.Vector3(HOPPER.x + Math.cos(a) * 0.5, HOPPER.top - 0.5, HOPPER.z + Math.sin(a) * 0.5);
  }

  update(dt: number, fill: number, truck: THREE.Object3D): void {
    this.time += dt;
    this.batch.begin();
    const want = Math.min(1, fill) * this.pile.length;
    this.shown += (want - this.shown) * Math.min(1, dt * 5);
    // One egg is always worth showing, however small a share it is.
    const count = Math.max(fill > 0 ? 1 : 0, Math.round(this.shown));
    for (let i = 0; i < count; i++) this.batch.push(this.pile[i]!.m, this.pile[i]!.color);

    for (const f of this.flights) {
      f.t += dt / f.seconds;
      const t = Math.min(1, f.t);
      const p = POINT.lerpVectors(f.from, f.to, t);
      p.y += Math.sin(t * Math.PI) * f.height;
      this.batch.push(place(p.x, p.y, p.z, t * f.spin, f.size * Math.min(1, t * 8 + 0.2), t * f.spin * 0.7), f.color);
    }
    this.flights = this.flights.filter((f) => f.t < 1);

    this.ride(dt);
    for (const { x, y, z, spin } of this.toys) this.batch.push(place(x, y, z, spin * 0.4, 1.25, spin), SHELL);

    if (this.golden) {
      const bounce = Math.abs(Math.sin(this.time * 4));
      this.batch.push(place(this.golden.x, 0.36 + bounce * 0.3, this.golden.z, this.time * 2, 3, 0.2, Math.sin(this.time * 4) * 0.2), GOLD);
    }
    if (this.loaded > 0 && truck.visible) {
      truck.updateMatrixWorld();
      for (let i = 0; i < Math.min(this.loaded, this.cargo.length); i++) {
        this.batch.push(CARGO.multiplyMatrices(truck.matrixWorld, this.cargo[i]!), i % 5 ? SHELL : BROWN);
      }
    }
    this.batch.end();
  }

  private ride(dt: number): void {
    for (const r of this.rides) {
      const { path, start, mouth } = r.entry;
      if (r.stage === "hop") {
        r.t = Math.min(1, r.t + dt / r.hop);
        const p = POINT.lerpVectors(r.from, mouth, r.t);
        p.y += Math.sin(r.t * Math.PI) * (0.35 + r.hop * 0.9);
        const size = Math.min(1, r.t * 8 + 0.2) * THREE.MathUtils.lerp(EGG_SIZE, TUBE_EGG, r.t * r.t);
        this.batch.push(place(p.x, p.y, p.z, r.aside * 3, size, (1 - r.t) * 5), r.color);
        if (r.t === 1) r.stage = "ride";
      } else if (r.stage === "ride") {
        r.speed += (TUBE_SPEED - r.speed) * Math.min(1, dt * 5);
        r.along += r.speed * dt;
        const p = path.at(r.along, POINT, AHEAD);
        // Still dropping in from the mouth of the intake.
        p.y += (mouth.y - p.y) * Math.max(0, 1 - (r.along - start) / 0.4);
        this.batch.push(place(p.x, p.y, p.z, Math.atan2(AHEAD.x, AHEAD.z), TUBE_EGG, Math.acos(THREE.MathUtils.clamp(AHEAD.y, -1, 1))), r.color);
        if (r.along >= path.length) {
          r.stage = "drop";
          r.t = 0;
          r.seconds = Math.sqrt((2 * Math.max(0.1, path.at(path.length, POINT).y - this.level)) / 26);
        }
      } else {
        r.t = Math.min(1, r.t + dt / r.seconds);
        const p = path.at(path.length, POINT);
        p.y = THREE.MathUtils.lerp(p.y, this.level, r.t * r.t);
        this.batch.push(place(p.x + r.aside * 0.55 * r.t, p.y, p.z + Math.cos(r.aside * 9) * 0.55 * r.t, r.aside * 3, THREE.MathUtils.lerp(TUBE_EGG, EGG_SIZE, r.t), r.t * 4), r.color);
      }
    }
    this.rides = this.rides.filter((r) => r.stage !== "drop" || r.t < 1);
  }

  /** The top of the pile in the tank. */
  private get level(): number {
    return HOPPER.floor + 0.2 + (this.shown / this.pile.length) * (HOPPER.top - HOPPER.floor - 0.2);
  }
}

const POINT = new THREE.Vector3();
const AHEAD = new THREE.Vector3();
const CARGO = new THREE.Matrix4();

interface Bit {
  p: THREE.Vector3;
  v: THREE.Vector3;
  age: number;
  life: number;
  size: number;
  color: THREE.Color;
  spin: number;
  feather: boolean;
}

interface Ring {
  /** Where it hangs. Follows her. */
  at: THREE.Vector3;
  age: number;
}

export class Bits {
  readonly root = new THREE.Group();
  private bits: Bit[] = [];
  private feathers: Batch;
  private dust: Batch;
  private snores: { sprite: THREE.Sprite; age: number; from: THREE.Vector3 }[] = [];
  private glow: THREE.Sprite;
  private rings = new Map<number, Ring>();
  private hoops: Batch;
  private bells: THREE.Sprite[] = [];
  private paper: THREE.Sprite;

  constructor() {
    const shape = new THREE.SphereGeometry(1, 6, 4);
    const white = (g: THREE.BufferGeometry) =>
      g.setAttribute("color", new THREE.BufferAttribute(new Float32Array(g.getAttribute("position").count * 3).fill(1), 3));
    const feather = white(shape.clone().scale(0.05, 0.012, 0.15));
    const puff = white(new THREE.IcosahedronGeometry(0.2, 1));
    const matte = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1 });
    this.feathers = new Batch([{ geometry: feather, material: matte }], 260, { receive: false });
    this.dust = new Batch([{ geometry: puff, material: matte }], 160, { cast: false, receive: false });
    const red = new THREE.MeshStandardMaterial({ color: "#d8402f", emissive: "#d8402f", emissiveIntensity: 0.55, roughness: 0.5 });
    this.hoops = new Batch([{ geometry: new THREE.TorusGeometry(0.34, 0.05, 8, 28).rotateX(Math.PI / 2), material: red }], 64, { cast: false, receive: false });
    this.root.add(this.feathers, this.dust, this.hoops);
    const z = letter("z", "#ffffff");
    for (let i = 0; i < 36; i++) {
      const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: z, transparent: true, depthTest: false, fog: false }));
      sprite.visible = false;
      this.snores.push({ sprite, age: 9, from: new THREE.Vector3() });
      this.root.add(sprite);
    }
    this.glow = new THREE.Sprite(new THREE.SpriteMaterial({ map: halo(), color: "#ffcf4a", transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false }));
    this.glow.visible = false;
    this.root.add(this.glow);
    this.paper = new THREE.Sprite(new THREE.SpriteMaterial({ map: slip(), transparent: true, depthTest: false, fog: false }));
    this.paper.visible = false;
    this.root.add(this.paper);
    const bell = ringing();
    for (let i = 0; i < 12; i++) {
      const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: bell, transparent: true, depthTest: false, fog: false }));
      sprite.visible = false;
      this.bells.push(sprite);
      this.root.add(sprite);
    }
  }

  burst(at: THREE.Vector3, color: THREE.ColorRepresentation, count: number, feather = true): void {
    const c = new THREE.Color(color);
    for (let i = 0; i < count && this.bits.length < 260; i++) {
      const a = Math.random() * Math.PI * 2;
      const out = feather ? 0.6 + Math.random() * 1.4 : 0.8 + Math.random() * 1.6;
      this.bits.push({
        p: at.clone().add(new THREE.Vector3(Math.cos(a) * 0.2, 0, Math.sin(a) * 0.2)),
        v: new THREE.Vector3(Math.cos(a) * out, feather ? 1.6 + Math.random() * 2 : 0.4 + Math.random() * 0.8, Math.sin(a) * out),
        age: 0,
        life: feather ? 1.5 + Math.random() : 0.5 + Math.random() * 0.5,
        size: 0.7 + Math.random() * 0.8,
        color: c,
        spin: Math.random() * 6,
        feather,
      });
    }
  }

  snore(at: THREE.Vector3): void {
    const free = this.snores.find((s) => s.age > 1.8);
    if (!free) return;
    free.age = 0;
    free.from.copy(at);
  }

  /** One over every hen whose telephone is ringing. `far` as for the halo. */
  ring(at: readonly THREE.Vector3[], time: number, far = 1): void {
    for (const [i, sprite] of this.bells.entries()) {
      const p = at[i];
      sprite.visible = p !== undefined;
      if (!p) continue;
      const shake = Math.sin(time * 48) * (Math.sin(time * 6 + i) > -0.3 ? 1 : 0);
      sprite.position.set(p.x + shake * 0.03, p.y + 0.55, p.z);
      sprite.material.rotation = shake * 0.16;
      sprite.scale.setScalar(0.62 * Math.max(1, far));
    }
  }

  /** A memo, waiting where it was put down. `far` as for the halo. */
  memo(at: THREE.Vector3 | null, time: number, far = 1): void {
    this.paper.visible = at !== null;
    if (!at) return;
    this.paper.position.set(at.x, at.y + Math.sin(time * 2.2) * 0.05, at.z);
    this.paper.material.rotation = Math.sin(time * 1.3) * 0.07;
    this.paper.scale.setScalar(0.74 * Math.max(1, far));
  }

  /** `far` is how many times further off than usual it is seen from. */
  halo(at: THREE.Vector3 | null, time: number, far = 1): void {
    this.glow.visible = at !== null;
    if (at) {
      this.glow.position.set(at.x, 0.7, at.z);
      this.glow.scale.setScalar((3 + Math.sin(time * 5) * 0.4) * Math.max(1, far));
    }
  }

  /** The ring round the tank is what he wants. These hang over who he gets. */
  hang(over: ReadonlyMap<number, THREE.Vector3>, dt: number): void {
    for (const id of this.rings.keys()) if (!over.has(id)) this.rings.delete(id);
    this.hoops.begin();
    for (const [id, at] of over) {
      let ring = this.rings.get(id);
      if (!ring) this.rings.set(id, (ring = { at: at.clone(), age: 0 }));
      ring.at.copy(at);
      ring.age += dt;
      // Dropped over her, and it settles.
      const t = Math.min(1, ring.age / 0.32);
      const settle = 1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2;
      const sway = Math.sin(ring.age * 2.4 + id) * 0.07;
      this.hoops.push(place(at.x, at.y + (1 - settle) * 0.9 + Math.sin(ring.age * 3 + id) * 0.02, at.z, 0, Math.max(0.01, settle), sway, sway));
    }
    this.hoops.end();
  }

  update(dt: number): void {
    this.feathers.begin();
    this.dust.begin();
    for (const b of this.bits) {
      b.age += dt;
      b.v.y -= (b.feather ? 3.4 : 0.6) * dt;
      b.v.multiplyScalar(Math.exp(-dt * (b.feather ? 1.9 : 2.6)));
      b.p.addScaledVector(b.v, dt);
      if (b.p.y < 0.04) b.p.y = 0.04;
      const fade = Math.min(1, (b.life - b.age) * 3);
      if (fade <= 0) continue;
      const wobble = b.feather ? Math.sin(b.age * 6 + b.spin) : 0;
      const m = place(b.p.x + wobble * 0.08, b.p.y, b.p.z, b.spin + b.age * 2, b.size * fade * (b.feather ? 1 : 0.5 + b.age), wobble * 0.7, wobble * 0.5);
      (b.feather ? this.feathers : this.dust).push(m, b.color);
    }
    this.bits = this.bits.filter((b) => b.age < b.life);
    this.feathers.end();
    this.dust.end();
    for (const s of this.snores) {
      s.age += dt;
      const t = s.age / 1.8;
      s.sprite.visible = t < 1;
      if (t >= 1) continue;
      s.sprite.position.set(s.from.x + 0.25 + Math.sin(s.age * 4) * 0.12, s.from.y + 0.35 + t * 1.1, s.from.z);
      s.sprite.scale.setScalar(0.26 + t * 0.32);
      s.sprite.material.opacity = Math.sin(t * Math.PI);
    }
  }
}
