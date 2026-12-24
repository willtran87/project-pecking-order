// The barn, its departments and everything bought for it, plus the farm outside.

import * as THREE from "three";
import { ASSETS, DESKS_PER_POD, MAX_PODS, type AssetId } from "../sim/balance.ts";
import { FINISH, place, type Batch, type Kit } from "./kit.ts";
import {
  ASSET_SPOTS, BARN, HOPPER, HOPPER_LINE, POD_COLORS, ROAD_Z, TILE_D, TILE_W, podCenter, seat,
} from "./layout.ts";
import * as paint from "./paint.ts";

const SCREEN_ON = new THREE.Color("#8dffc0");
const SCREEN_NAP = new THREE.Color("#2f6d55");
const SCREEN_OFF = new THREE.Color("#1c2420");
const MAX_DESKS = MAX_PODS * DESKS_PER_POD;

interface Pop {
  target: THREE.Object3D;
  t: number;
}

export interface DeskLook {
  screen: "on" | "nap" | "off";
}

export class Office {
  readonly root = new THREE.Group();
  private kit: Kit;
  private furniture: { batch: Batch; pivot: THREE.Vector3; tinted: boolean }[] = [];
  private screens: Batch;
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

  constructor(kit: Kit) {
    this.kit = kit;
    this.buildFarm();
    this.buildBarn();
    this.buildDock();
    for (const name of ["desk", "monitor", "chair", "nest", "partition", "partition_trim"]) {
      const batch = kit.batch(name, MAX_DESKS, { cast: name === "desk" || name === "monitor" || name === "partition" });
      this.furniture.push({ batch, pivot: kit.part(name).pivot, tinted: name === "partition" });
      this.root.add(batch);
    }
    this.screens = kit.batch("screen", MAX_DESKS, { cast: false });
    this.boxes = kit.batch("belongings", MAX_DESKS);
    this.root.add(this.screens, this.boxes);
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
    this.screens.begin();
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
      this.screens.push(place(s.x + p.x, fall + p.y, s.z + p.z), c);
      if (this.vacated.has(desk)) this.boxes.push(place(s.x + 0.05, 0.63, s.z + 0.76, 0.35));
    }
    for (const f of this.furniture) f.batch.end();
    this.screens.end();
    this.boxes.end();
  }

  // ---- Assets -------------------------------------------------------------

  addAsset(id: AssetId, animate: boolean): void {
    if (this.assets.has(id)) return;
    const spot = ASSET_SPOTS[id];
    const group = this.kit.make(`asset_${id}`);
    group.position.set(spot.x, 0, spot.z);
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
    if (this.handset) {
      const shake = ringing ? Math.sin(this.time * 60) * (Math.sin(this.time * 7) > -0.2 ? 1 : 0) : 0;
      this.handset.rotation.z = shake * 0.08;
      this.handset.position.y = 1.19 + (ringing ? Math.abs(shake) * 0.05 : 0);
    }
  }

  // ---- Building it --------------------------------------------------------

  private buildBarn(): void {
    const w = BARN.east - BARN.west + 0.6;
    const d = BARN.south - BARN.north + 0.3;
    const cx = (BARN.east + BARN.west) / 2;
    const cz = (BARN.south + BARN.north) / 2;
    const boards = paint.planks();
    boards.repeat.set(w / 6, d / 6);
    const floor = new THREE.Mesh(new THREE.BoxGeometry(w, 0.3, d), [
      flat("#6f4c30"), flat("#6f4c30"), new THREE.MeshStandardMaterial({ map: boards, roughness: 0.9 }), flat("#6f4c30"), flat("#7b5130"), flat("#6f4c30"),
    ]);
    floor.position.set(cx, -0.15, cz);
    floor.receiveShadow = true;
    this.root.add(floor);

    const wall = this.kit.batch("wall", 24);
    const pane = this.kit.batch("wall_window", 24);
    const post = this.kit.batch("post", 12);
    wall.begin();
    pane.begin();
    post.begin();
    for (let i = 0; i < 10; i++) {
      (i % 3 === 1 ? pane : wall).push(place(BARN.west + 0.2 + 1.4 + i * 2.94, 0, BARN.north - 0.1, 0, 0.98));
    }
    for (let i = 0; i < 6; i++) {
      (i % 2 === 1 ? pane : wall).push(place(BARN.west - 0.1, 0, BARN.north + 1.5 + i * 2.94, Math.PI / 2, 0.98));
    }
    for (const [x, z] of [[BARN.west - 0.1, BARN.north - 0.1], [BARN.east + 0.1, BARN.north - 0.1], [BARN.west - 0.1, BARN.south + 0.05]] as const) {
      post.push(place(x, 0, z));
    }
    wall.end();
    pane.end();
    post.end();
    this.root.add(wall, pane, post);

    const letBoard = new paint.Sign(512, 256, (c, sw, sh, [a, b]) => {
      c.fillStyle = "#f7f0de";
      c.fillRect(0, 0, sw, sh);
      c.fillStyle = "#a9382b";
      c.textAlign = "center";
      c.font = "104px Caprasimo";
      c.fillText(a!, sw / 2, 128);
      c.fillStyle = "#26323d";
      c.font = "500 44px 'Barlow Semi Condensed'";
      c.fillText(b!, sw / 2, 200);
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

      const light = new THREE.PointLight("#ffc879", 0, 10, 1.6);
      light.position.set(c.x, 2.9, c.z + 0.2);
      this.podLamps.push(light);
      this.root.add(light);

      const empty = new THREE.Group();
      empty.position.set(c.x, 0, c.z);
      for (const [x, z, yaw, y] of [[-2.9, -1.5, 0.2, 0], [-1.6, -1.9, -0.1, 0], [-2.3, -1.7, 0.4, 0.7], [2.8, 1.1, 1.2, 0]] as const) {
        const bale = this.kit.make("hay");
        bale.position.set(x, y, z);
        bale.rotation.y = yaw;
        empty.add(bale);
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
    for (const [x, z] of [[-13.9, 7.6], [14.0, 7.6], [14.0, -8.1]] as const) {
      const plant = this.kit.make("plant");
      plant.position.set(x, 0, z);
      plant.scale.setScalar(1.25);
      this.root.add(plant);
    }
  }

  private buildDock(): void {
    const hopper = this.kit.make("hopper");
    hopper.position.set(HOPPER.x, 0, HOPPER.z);
    const line = this.kit.make("hopper_line");
    line.position.y = HOPPER.floor + (HOPPER.top - HOPPER.floor) * HOPPER_LINE;
    const glass = new THREE.Mesh(
      new THREE.CylinderGeometry(1.3, 1.3, HOPPER.top - HOPPER.floor, 40, 1, true),
      new THREE.MeshStandardMaterial({ color: "#cfeaf0", transparent: true, opacity: 0.13, roughness: 0.08, side: THREE.DoubleSide, depthWrite: false }),
    );
    glass.position.y = (HOPPER.top + HOPPER.floor) / 2;
    hopper.add(line, glass);
    this.root.add(hopper, this.levelGroup);

    const pad = new THREE.Mesh(new THREE.BoxGeometry(11.5, 0.12, 4.2), flat("#a9a391"));
    pad.position.set(-3.6, -0.02, 10.75);
    pad.receiveShadow = true;
    this.root.add(pad);

    const sign = this.kit.make("sign");
    sign.position.set(HOPPER.x + 2.35, 0, HOPPER.z + 0.1);
    sign.rotation.y = 0.5;
    sign.add(picture(this.dueSign.texture, 1.8, 0.86, 0, 1.55, 0.05));
    this.root.add(sign);
  }

  private buildFarm(): void {
    const ground = new THREE.Mesh(new THREE.PlaneGeometry(320, 320), new THREE.MeshStandardMaterial({ map: paint.grass(), roughness: 1 }));
    ground.rotation.x = -Math.PI / 2;
    ground.position.y = -0.1;
    ground.receiveShadow = true;
    const road = new THREE.Mesh(new THREE.PlaneGeometry(220, 4.6), new THREE.MeshStandardMaterial({ map: paint.dirt(), roughness: 1 }));
    road.rotation.x = -Math.PI / 2;
    road.position.set(0, -0.075, ROAD_Z + 0.2);
    road.receiveShadow = true;
    this.root.add(ground, road);

    const corn = this.kit.batch("corn", 700, { cast: false });
    corn.begin();
    let n = 0;
    const row = (x: number, z: number) => {
      n++;
      corn.push(place(x + Math.sin(n * 12.9) * 0.15, -0.1, z + Math.sin(n * 7.3) * 0.12, n * 2.4, 1 + 0.18 * Math.sin(n * 3.1)));
    };
    for (let z = 22; z < 27; z += 1.6) for (let x = -40; x < 30; x += 1.05) row(x, z);
    for (let x = -34; x < -20; x += 1.5) for (let z = -22; z < 8; z += 1.1) row(x, z);
    corn.end();
    this.root.add(corn);

    const fence = this.kit.batch("fence", 80);
    fence.begin();
    for (let x = -66; x < 66; x += 3) fence.push(place(x + 1.5, -0.1, 18.6));
    for (let x = -64; x < -19; x += 3) fence.push(place(x + 1.5, -0.1, 11.2));
    for (let x = 20; x < 64; x += 3) fence.push(place(x + 1.5, -0.1, 11.2));
    fence.end();
    this.root.add(fence);

    for (const [x, z, s, r] of [
      [20, 4, 1.2, 0], [23, -3, 1.5, 1], [19.5, -10, 1.1, 2], [27, 7, 1.0, 3], [-20, 13.0, 0.9, 1], [12, -15, 1.4, 4],
      [3, -17, 1.2, 2], [-8, -16, 1.5, 0], [30, -14, 1.6, 1], [35, 0, 1.4, 2], [16, 20.6, 0.9, 3], [-26, 20.4, 0.9, 5],
    ] as const) {
      const tree = this.kit.make("tree");
      tree.position.set(x, -0.1, z);
      tree.rotation.y = r;
      tree.scale.setScalar(s);
      this.root.add(tree);
    }
    for (const [x, z] of [[-18.6, -9.5], [-18.9, -13.2]] as const) {
      const silo = this.kit.make("silo");
      silo.position.set(x, -0.1, z);
      this.root.add(silo);
    }
  }
}

const PANEL = POD_COLORS.map((p) => new THREE.Color(p.panel));

function flat(color: string): THREE.MeshStandardMaterial {
  return new THREE.MeshStandardMaterial({ color, roughness: 0.95 });
}

function picture(map: THREE.Texture, w: number, h: number, x: number, y: number, z: number): THREE.Mesh {
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshStandardMaterial({ map, roughness: 0.8 }));
  mesh.position.set(x, y, z);
  mesh.receiveShadow = true;
  return mesh;
}

/** Brightens or dims everything that glows, such as headlights and lamps. */
export function setGlow(k: number): void {
  FINISH.glow.color.setScalar(k);
}
