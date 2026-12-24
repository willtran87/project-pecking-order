// The office floor, its departments and everything bought for it.

import * as THREE from "three";
import { ASSETS, DESKS_PER_POD, MAX_PODS, type AssetId } from "../sim/balance.ts";
import { FINISH, glazing, place, type Batch, type Kit } from "./kit.ts";
import {
  ASSET_SPOTS, DOOR, HOPPER, HOPPER_LINE, PLAN, POD_COLORS, TILE_D, TILE_W, podCenter, seat,
} from "./layout.ts";
import * as paint from "./paint.ts";

const SCREEN_ON = new THREE.Color(1.15, 1.18, 1.2);
const SCREEN_NAP = new THREE.Color("#33586b");
const SCREEN_OFF = new THREE.Color("#10181c");
const BEZEL = new THREE.Color("#23343d");
const MAX_DESKS = MAX_PODS * DESKS_PER_POD;

interface Pop {
  target: THREE.Object3D;
  t: number;
}

export interface DeskLook {
  screen: "on" | "nap" | "off";
  /** She has been here a night, and has brought something from home. */
  settled: boolean;
}

export class Office {
  readonly root = new THREE.Group();
  private kit: Kit;
  private furniture: { batch: Batch; pivot: THREE.Vector3; tinted: boolean }[] = [];
  private bezels: Batch;
  private extras: Batch[];
  private screens: THREE.InstancedMesh;
  private boxes: Batch;
  private podLamps: THREE.PointLight[] = [];
  private podFloors: THREE.Group[] = [];
  private toLet: THREE.Object3D[] = [];
  private pods = 0;
  private podAge: number[] = [];
  private assets = new Map<AssetId, THREE.Group>();
  private tapes = new Map<AssetId, THREE.Object3D>();
  private pops: Pop[] = [];
  private reels: THREE.Object3D[] = [];
  private lights: THREE.Object3D | null = null;
  private handset: THREE.Object3D | null = null;
  private hands: THREE.Object3D[] = [];
  private steam: THREE.Sprite[] = [];
  private star: THREE.Mesh | null = null;
  private starName = "";
  private time = 0;
  private dueSign = new paint.Sign(512, 256, (c, w, h, [top, bottom]) => {
    c.fillStyle = "#26323d";
    c.fillRect(0, 0, w, h);
    c.textAlign = "center";
    c.fillStyle = "#f7f0de";
    c.font = "600 52px 'Barlow Semi Condensed'";
    c.fillText(top!, w / 2, 78);
    c.fillStyle = "#f7b921";
    c.font = "120px Caprasimo";
    c.fillText(bottom!, w / 2, 200, w - 40);
  });
  private levelGroup = new THREE.Group();
  /** Desks whose hen was taken, with her box of things still on them. */
  readonly vacated = new Set<number>();
  /** How far each desk's own things are out of the bag, 0 to 1. */
  private moved = new Float32Array(MAX_DESKS);
  private fresh = true;

  constructor(kit: Kit) {
    this.kit = kit;
    this.buildShell();
    this.buildForecourt();
    for (const name of ["desk", "monitor", "chair", "nest", "partition", "partition_trim"]) {
      const batch = kit.batch(name, MAX_DESKS, { cast: name === "desk" || name === "monitor" || name === "partition" });
      this.furniture.push({ batch, pivot: kit.part(name).pivot, tinted: name === "partition" });
      this.root.add(batch);
    }
    this.bezels = kit.batch("screen", MAX_DESKS, { cast: false });
    this.screens = programs();
    this.boxes = kit.batch("belongings", MAX_DESKS);
    this.extras = DESK_EXTRAS.map((name) => kit.batch(name, MAX_DESKS));
    this.root.add(this.bezels, this.screens, this.boxes, ...this.extras);
  }

  /** Back to an empty floor, for a different office. */
  clear(): void {
    for (const group of this.assets.values()) this.root.remove(group);
    for (const tape of this.tapes.values()) tape.visible = true;
    this.assets.clear();
    this.vacated.clear();
    this.fresh = true;
    this.pops = [];
    this.reels = [];
    this.steam = [];
    this.lights = this.handset = this.star = null;
    this.starName = "";
    this.pods = 0;
    for (const floor of this.podFloors) floor.visible = false;
    for (const lamp of this.podLamps) lamp.intensity = 0;
  }

  // ---- Departments --------------------------------------------------------

  setPods(count: number, animate: boolean): void {
    while (this.pods < count) {
      const pod = this.pods++;
      this.podAge[pod] = animate ? 0 : 9;
      this.podFloors[pod]!.visible = true;
      this.toLet[pod]!.visible = false;
    }
    this.toLet.forEach((sign, pod) => (sign.visible = pod >= count));
    this.toLet.forEach((group, pod) => {
      const board = group.getObjectByName("board");
      if (board) board.visible = pod === count;
    });
  }

  private layDesks(looks: DeskLook[]): void {
    for (const f of this.furniture) f.batch.begin();
    this.bezels.begin();
    for (const extra of this.extras) extra.begin();
    let shown = 0;
    this.boxes.begin();
    for (let desk = 0; desk < this.pods * DESKS_PER_POD; desk++) {
      const pod = Math.floor(desk / DESKS_PER_POD);
      // Desks drop in one after another when a department opens.
      const t = THREE.MathUtils.clamp((this.podAge[pod]! - (desk % DESKS_PER_POD) * 0.07) / 0.45, 0, 1);
      if (t <= 0) continue;
      const fall = (1 - t) * (1 - t) * 5;
      const s = seat(desk);
      for (const f of this.furniture) {
        const m = place(s.x + f.pivot.x, fall + f.pivot.y, s.z + f.pivot.z);
        if (f.tinted) f.batch.push(m, PANEL[pod]);
        else f.batch.push(m);
      }
      const look = looks[desk]?.screen ?? "off";
      const c = look === "on" ? SCREEN_ON : look === "nap" ? SCREEN_NAP : SCREEN_OFF;
      const p = this.kit.part("screen").pivot;
      this.bezels.push(place(s.x + p.x, fall + p.y, s.z + p.z), BEZEL);
      // In front of the glass, turned as far as the monitor is.
      this.screens.setMatrixAt(shown, place(s.x - 0.262, fall + 0.905, s.z + 0.945, SCREEN_TURN));
      this.screens.setColorAt(shown++, c);
      // Her own things go in the box with her.
      if (this.vacated.has(desk)) this.boxes.push(place(s.x + 0.05, 0.63, s.z + 0.76, 0.35));
      else if (this.moved[desk]! > 0) {
        const kind = (desk * 5 + (desk >> 2) * 3 + (desk >> 3)) % DESK_EXTRAS.length;
        const grown = 1 - (1 - this.moved[desk]!) ** 3;
        this.extras[kind]!.push(place(s.x + 0.2 + (desk % 3) * 0.02, fall + 0.63, s.z + 1.02, -0.25 + ((desk * 3) % 5) * 0.12, grown));
      }
    }
    for (const f of this.furniture) f.batch.end();
    this.bezels.end();
    for (const extra of this.extras) extra.end();
    this.screens.count = shown;
    this.screens.instanceMatrix.needsUpdate = true;
    this.screens.instanceColor!.needsUpdate = true;
    this.boxes.end();
  }

  // ---- Assets -------------------------------------------------------------

  addAsset(id: AssetId, animate: boolean): void {
    if (this.assets.has(id)) return;
    const spot = ASSET_SPOTS[id];
    const group = this.kit.make(`asset_${id}`);
    group.position.set(spot.x, 0, spot.z);
    if (id === "coffee") {
      for (let i = 0; i < 4; i++) {
        const puff = new THREE.Sprite(new THREE.SpriteMaterial({ map: STEAM, color: "#f4f8fa", transparent: true, depthWrite: false }));
        this.steam.push(puff);
        group.add(puff);
      }
    }
    if (id === "poster") group.add(picture(paint.posterArt(), 1.42, 1.76, 0, 1.75, 0.062));
    if (id === "wall") {
      this.star = picture(paint.starArt("You?", "#fbf6ea"), 0.72, 0.9, 0, 1.56, 0.075);
      group.add(this.star);
    }
    if (id === "phone") {
      const base = this.kit.make("phone_base");
      this.handset = this.kit.make("phone_handset");
      group.add(base, this.handset);
    }
    if (id === "mainframe") {
      this.lights = this.kit.make("mainframe_lights");
      group.add(this.lights);
      for (const x of [-1, 1]) {
        for (const [dx, y] of [[-0.19, 1.68], [0.19, 1.3]] as const) {
          const reel = this.kit.make("mainframe_reel");
          reel.position.set(x + dx, y, 0.42);
          this.reels.push(reel);
          group.add(reel);
        }
      }
    }
    this.assets.set(id, group);
    this.tapes.get(id)!.visible = false;
    this.root.add(group);
    if (animate) {
      group.scale.setScalar(0.001);
      this.pops.push({ target: group, t: 0 });
    }
  }

  assetPosition(id: AssetId, y = 1): THREE.Vector3 {
    const s = ASSET_SPOTS[id];
    return new THREE.Vector3(s.x, y, s.z);
  }

  setStar(name: string, color: string): void {
    if (!this.star || this.starName === name) return;
    this.starName = name;
    const mat = this.star.material as THREE.MeshStandardMaterial;
    mat.map?.dispose();
    mat.map = paint.starArt(name, color);
    mat.needsUpdate = true;
  }

  /** 0 = 9:00, 1 = 5:00. After that the clock waits with everybody else. */
  setClock(hour: number): void {
    const t = 9 + Math.min(1, Math.max(0, hour)) * 8;
    const [short, long] = this.hands;
    short!.rotation.z = -(t / 12) * Math.PI * 2;
    long!.rotation.z = -t * Math.PI * 2;
  }

  setDue(line: string, amount: string): void {
    this.dueSign.write(line, amount);
  }

  // ---- Per frame ----------------------------------------------------------

  update(dt: number, looks: DeskLook[], lamps: number, ringing: boolean): void {
    this.time += dt;
    for (let p = 0; p < this.pods; p++) {
      this.podAge[p]! += dt;
      const on = Math.min(1, this.podAge[p]!);
      this.podLamps[p]!.intensity = on * lamps * 34;
      this.podFloors[p]!.scale.setScalar(THREE.MathUtils.lerp(0.6, 1, THREE.MathUtils.smoothstep(on, 0, 0.5)));
    }
    for (let desk = 0; desk < MAX_DESKS; desk++) {
      if (!looks[desk]?.settled) this.moved[desk] = 0;
      // Already there when the office comes on, one after another in the morning.
      else this.moved[desk] = this.fresh ? 1 : Math.min(1, Math.max(this.moved[desk]!, 0.001) + dt * (1.6 + (desk % 5) * 0.3));
    }
    this.fresh = false;
    this.layDesks(looks);
    for (const pop of this.pops) {
      pop.t = Math.min(1, pop.t + dt * 1.9);
      const t = pop.t;
      // Overshoot and settle.
      pop.target.scale.setScalar(Math.max(0.001, 1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2));
    }
    this.pops = this.pops.filter((p) => p.t < 1);
    for (const [i, reel] of this.reels.entries()) reel.rotation.z = -this.time * (2 + (i % 3));
    if (this.lights) this.lights.visible = Math.sin(this.time * 9) + Math.sin(this.time * 5.3) > -0.9;
    for (const [i, puff] of this.steam.entries()) {
      const t = (this.time * 0.34 + i / this.steam.length) % 1;
      puff.position.set(-0.6 + Math.sin(this.time * 0.9 + i * 2) * 0.05 * (1 + t), 1.75 + t * 0.8, 0);
      puff.scale.setScalar(0.22 + t * 0.42);
      puff.material.opacity = Math.sin(t * Math.PI) * 0.34;
    }
    if (this.handset) {
      const shake = ringing ? Math.sin(this.time * 60) * (Math.sin(this.time * 7) > -0.2 ? 1 : 0) : 0;
      this.handset.rotation.z = shake * 0.08;
      this.handset.position.y = 1.19 + (ringing ? Math.abs(shake) * 0.05 : 0);
    }
  }

  // ---- Building it --------------------------------------------------------

  private buildShell(): void {
    const w = PLAN.east - PLAN.west + 0.6;
    const d = PLAN.south - PLAN.north + 0.3;
    const cx = (PLAN.east + PLAN.west) / 2;
    const cz = (PLAN.south + PLAN.north) / 2;
    const tiles = paint.floorTiles();
    tiles.repeat.set(w / 9.6, d / 9.6);
    const slab = flat("#aeb3b3");
    const floor = new THREE.Mesh(new THREE.BoxGeometry(w, 0.3, d), [
      slab, slab, new THREE.MeshStandardMaterial({ map: tiles, roughness: 0.42 }), slab, slab, slab,
    ]);
    floor.position.set(cx, -0.15, cz);
    floor.receiveShadow = true;
    this.root.add(floor);

    // Glass towards the street and the city, solid behind the front desk.
    const north = ["glass", "glass", "feature", "feature", "feature", "glass", "glass", "wall", "wall", "elevator"] as const;
    const west = ["glass", "glass", "wall", "glass", "glass", "glass"] as const;
    const panels = {
      wall: this.kit.batch("wall", 16),
      glass: this.kit.batch("wall_window", 16),
      feature: this.kit.batch("wall_feature", 4),
      elevator: this.kit.batch("elevator", 1),
      post: this.kit.batch("post", 3),
    };
    for (const batch of Object.values(panels)) batch.begin();
    const northX = (i: number) => PLAN.west + 1.6 + i * 2.94;
    north.forEach((kind, i) => panels[kind].push(place(northX(i), 0, PLAN.north - 0.1, 0, 0.98)));
    west.forEach((kind, i) => panels[kind].push(place(PLAN.west - 0.1, 0, PLAN.north + 1.5 + i * 2.94, Math.PI / 2, 0.98)));
    for (const [x, z] of [[PLAN.west - 0.1, PLAN.north - 0.1], [PLAN.east + 0.2, PLAN.north - 0.1], [PLAN.west - 0.1, PLAN.south + 0.15]] as const) {
      panels.post.push(place(x, 0, z));
    }
    for (const batch of Object.values(panels)) {
      batch.end();
      this.root.add(batch);
    }
    const plate = picture(paint.nameplate(), 5.6, 1.05, northX(3), 2.92, PLAN.north + 0.02);
    (plate.material as THREE.MeshStandardMaterial).transparent = true;
    this.root.add(plate);

    // On the blank stretch by the elevator, over where the machines will go.
    const clock = this.kit.make("clock", false);
    clock.position.set(northX(7) + 1.47, 2.82, PLAN.north + 0.06);
    this.hands = [this.kit.make("clock_hour", false), this.kit.make("clock_minute", false)];
    clock.add(...this.hands);
    const prints = this.kit.make("prints", false);
    prints.position.set(PLAN.west + 0.02, 2.2, PLAN.north + 1.5 + 2 * 2.94);
    prints.rotation.y = Math.PI / 2;
    this.root.add(clock, prints);
    this.setClock(0);

    const letBoard = new paint.Sign(512, 256, (c, sw, sh, [a, b]) => {
      c.fillStyle = "#f4f5f1";
      c.fillRect(0, 0, sw, sh);
      c.fillStyle = "#274e5d";
      c.fillRect(0, sh - 26, sw, 26);
      c.textAlign = "center";
      c.font = "104px Caprasimo";
      c.fillText(a!, sw / 2, 118);
      c.fillStyle = "#26323d";
      c.font = "500 44px 'Barlow Semi Condensed'";
      c.fillText(b!, sw / 2, 188);
    });
    letBoard.write("To let", "Suit eight hens");

    for (let pod = 0; pod < MAX_PODS; pod++) {
      const c = podCenter(pod);
      const area = new THREE.Group();
      area.position.set(c.x, 0, c.z);
      const rug = new THREE.Mesh(
        new THREE.PlaneGeometry(TILE_W - 0.5, TILE_D - 0.35),
        new THREE.MeshStandardMaterial({ map: paint.carpet(POD_COLORS[pod]!.carpet), roughness: 1 }),
      );
      rug.rotation.x = -Math.PI / 2;
      rug.position.y = 0.012;
      rug.receiveShadow = true;
      area.add(rug);
      for (const dx of [-2.1, 2.1]) {
        const lamp = this.kit.make("lamp");
        lamp.position.set(dx, 4.3, 0);
        area.add(lamp);
      }
      area.visible = false;
      this.podFloors.push(area);
      this.root.add(area);

      const light = new THREE.PointLight("#ffe9c9", 0, 10, 1.6);
      light.position.set(c.x, 2.9, c.z + 0.2);
      this.podLamps.push(light);
      this.root.add(light);

      const empty = new THREE.Group();
      empty.position.set(c.x, 0, c.z);
      for (const [x, z, yaw, y] of [[-2.9, -1.5, 0.1, 0], [-1.45, -1.75, -0.06, 0], [-2.3, -1.62, 0.16, 0.68], [2.8, 1.1, 1.2, 0]] as const) {
        const boxes = this.kit.make("files");
        boxes.position.set(x, y, z);
        boxes.rotation.y = yaw;
        empty.add(boxes);
      }
      const board = new THREE.Group();
      board.name = "board";
      const stand = this.kit.make("sign");
      board.add(stand, picture(letBoard.texture, 1.78, 0.84, 0, 1.55, 0.05));
      board.position.set(0, 0, 0.8);
      board.rotation.y = 0.45;
      empty.add(board);
      this.toLet.push(empty);
      this.root.add(empty);
    }

    for (const a of ASSETS) {
      const s = ASSET_SPOTS[a.id];
      const mark = new THREE.Mesh(
        new THREE.PlaneGeometry(s.w, s.d),
        new THREE.MeshStandardMaterial({ map: paint.tape(s.w, s.d), transparent: true, roughness: 1, opacity: 0.75 }),
      );
      mark.rotation.x = -Math.PI / 2;
      mark.position.set(s.x, 0.014, s.z);
      mark.receiveShadow = true;
      this.tapes.set(a.id, mark);
      this.root.add(mark);
    }
    for (const [x, z] of [[-14.0, 7.8], [14.1, 7.8]] as const) {
      const plant = this.kit.make("plant");
      plant.position.set(x, 0, z);
      plant.scale.setScalar(1.25);
      this.root.add(plant);
    }
  }

  /** The stone out front, where the egg tank stands and the farmer does his sums. */
  private buildForecourt(): void {
    const hopper = this.kit.make("hopper");
    hopper.position.set(HOPPER.x, 0, HOPPER.z);
    const line = this.kit.make("hopper_line");
    line.position.y = HOPPER.floor + (HOPPER.top - HOPPER.floor) * HOPPER_LINE;
    const glass = new THREE.Mesh(
      new THREE.CylinderGeometry(1.3, 1.3, HOPPER.top - HOPPER.floor, 40, 1, true),
      glazing({ color: "#d6eff5", roughness: 0.05, side: THREE.DoubleSide, envMapIntensity: 2.4 }, 0.07, 0.75, 2.6),
    );
    glass.position.y = (HOPPER.top + HOPPER.floor) / 2;
    hopper.add(line, glass);
    this.root.add(hopper, this.levelGroup);

    const edge = flat("#b4b9b8");
    const pad = new THREE.Mesh(new THREE.BoxGeometry(11.5, 0.12, 4.2), [
      edge, edge, new THREE.MeshStandardMaterial({ map: paint.terrazzo(), roughness: 0.45 }), edge, edge, edge,
    ]);
    pad.position.set(-3.6, -0.02, 10.75);
    pad.receiveShadow = true;
    const mat = new THREE.Mesh(new THREE.PlaneGeometry(2.9, 1.2), new THREE.MeshStandardMaterial({ map: paint.doormat(), roughness: 1 }));
    mat.rotation.x = -Math.PI / 2;
    mat.position.set(DOOR.x, 0.05, DOOR.z - 0.2);
    mat.receiveShadow = true;
    this.root.add(pad, mat);

    const sign = this.kit.make("sign");
    sign.position.set(HOPPER.x + 2.35, 0, HOPPER.z + 0.1);
    sign.rotation.y = 0.5;
    sign.add(picture(this.dueSign.texture, 1.8, 0.86, 0, 1.55, 0.05));
    this.root.add(sign);
  }
}

const STEAM = paint.halo();
const DESK_EXTRAS = ["desk_cactus", "desk_photo", "desk_lamp", "desk_binders"] as const;

const SCREEN_TURN = THREE.MathUtils.degToRad(62);

/** One picture on every monitor, a quarter of the sheet each. */
function programs(): THREE.InstancedMesh {
  const plane = new THREE.PlaneGeometry(0.345, 0.255);
  const cells = new Float32Array(MAX_DESKS * 2);
  for (let i = 0; i < MAX_DESKS; i++) {
    const n = (i * 7 + (i >> 2)) % 4;
    cells[i * 2] = (n % 2) / 2;
    cells[i * 2 + 1] = (n >> 1) / 2;
  }
  plane.setAttribute("cell", new THREE.InstancedBufferAttribute(cells, 2));
  const material = new THREE.MeshBasicMaterial({ map: paint.screens() });
  material.onBeforeCompile = (shader) => {
    shader.vertexShader = shader.vertexShader
      .replace("#include <common>", "#include <common>\nattribute vec2 cell;")
      .replace("#include <uv_vertex>", "#include <uv_vertex>\nvMapUv = uv * 0.5 + cell;");
  };
  const mesh = new THREE.InstancedMesh(plane, material, MAX_DESKS);
  mesh.frustumCulled = false;
  mesh.setColorAt(0, SCREEN_ON);
  return mesh;
}

const PANEL = POD_COLORS.map((p) => new THREE.Color(p.panel));

function flat(color: string): THREE.MeshStandardMaterial {
  return new THREE.MeshStandardMaterial({ color, roughness: 0.95 });
}

export function picture(map: THREE.Texture, w: number, h: number, x: number, y: number, z: number): THREE.Mesh {
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshStandardMaterial({ map, roughness: 0.8 }));
  mesh.position.set(x, y, z);
  mesh.receiveShadow = true;
  return mesh;
}

/** Brightens or dims everything that glows, such as headlights and lamps. */
export function setGlow(k: number): void {
  FINISH.glow.color.setScalar(k);
}
