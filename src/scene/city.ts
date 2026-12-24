// Downtown, outside the office: pavements, the street, and towers with drawn-on
// windows that light up as the day ends. Only the farmer's truck ever moves out here.

import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";
import { place, type Kit } from "./kit.ts";
import { BLOCK, FAR_KERB_Z, KERB_Z, LANE_Z, ROAD_Y, SIDE_STREET } from "./layout.ts";
import * as paint from "./paint.ts";

/** One window bay and one storey, in world units. Towers are whole numbers of both. */
const BAY = 2.4;
const STOREY = 4;
/** Kerb to the middle of a parked car. */
const PARKED = 1.5;

/** Centre, then size in bays and storeys, then which facade. */
type Tower = readonly [x: number, z: number, wide: number, deep: number, tall: number, style: 0 | 1 | 2];

// The player's camera looks north-west, so nothing tall may stand south or east
// of the office except in the film, when the camera is down at street level.
const TOWERS: readonly Tower[] = [
  [-38, -32, 6, 6, 7, 2], [-12.6, -31, 6, 5, 5, 0], [3.2, -32, 7, 6, 8, 1], [15.8, -31, 3, 5, 6, 2], [39.5, -32, 7, 6, 9, 0],
  [-38, -5, 6, 7, 6, 1], [-38, 7.1, 6, 3, 8, 0], [38, -6, 6, 6, 4, 0],
  [-53, -32, 6, 6, 13, 0], [-54, -5, 7, 6, 11, 2], [-15, -52, 4, 6, 14, 1], [4, -54, 7, 6, 12, 0], [38, -52, 7, 6, 15, 2], [57, -32, 7, 6, 12, 1],
];
const FILM_TOWERS: readonly Tower[] = [
  [-39, 36, 6, 6, 9, 1], [-22, 35, 6, 5, 6, 0], [-5, 36, 7, 6, 8, 2], [13, 35, 7, 5, 6, 1], [31, 36, 6, 6, 10, 0], [48, 36, 7, 6, 8, 2],
  [-58, 36, 7, 6, 12, 2], [-60, 6, 6, 4, 9, 1], [-80, 5, 6, 4, 14, 0], [-80, 37, 6, 6, 10, 1],
  [38, 6, 6, 3, 7, 2], [54, 5, 6, 4, 10, 1], [72, 5, 6, 4, 13, 0], [68, 37, 7, 6, 14, 1], [90, 6, 6, 4, 9, 2],
  [-14, 57, 8, 6, 16, 1], [20, 58, 8, 6, 14, 0],
];

export class City {
  readonly root = new THREE.Group();
  /** The south side of the street, where the player's camera would be standing. */
  private film = new THREE.Group();
  private facades = [0, 1, 2].map((style) => {
    const { map, lights } = paint.facade(style);
    return new THREE.MeshStandardMaterial({ map, emissiveMap: lights, emissive: "#ffffff", emissiveIntensity: 0, roughness: style === 0 ? 0.35 : 0.8 });
  });

  constructor(kit: Kit) {
    this.pave();
    this.furnish(kit);
    this.raise(TOWERS, this.root, kit);
    this.raise(FILM_TOWERS, this.film, kit);
    this.root.add(this.film);
  }

  update(lamps: number, filming: boolean): void {
    this.film.visible = filming;
    for (const m of this.facades) m.emissiveIntensity = Math.max(0, lamps - 0.1) * 0.95;
  }

  private pave(): void {
    const ground = new THREE.Mesh(new THREE.PlaneGeometry(320, 320), new THREE.MeshStandardMaterial({ map: paint.asphalt(), roughness: 1 }));
    ground.rotation.x = -Math.PI / 2;
    ground.position.y = ROAD_Y;
    ground.receiveShadow = true;
    this.root.add(ground);

    const slabs = new THREE.MeshStandardMaterial({ map: paint.paving(), roughness: 0.95 });
    const kerb = new THREE.MeshStandardMaterial({ color: "#c3c7c5", roughness: 0.9 });
    const block = (x0: number, x1: number, z0: number, z1: number, into: THREE.Object3D = this.root) => {
      const w = x1 - x0;
      const d = z1 - z0;
      const edge = new THREE.Mesh(new THREE.BoxGeometry(w, 0.2, d), kerb);
      edge.position.set((x0 + x1) / 2, -0.115, (z0 + z1) / 2);
      const top = new THREE.PlaneGeometry(w - 0.5, d - 0.5);
      const uv = top.getAttribute("uv");
      for (let i = 0; i < uv.count; i++) uv.setXY(i, (uv.getX(i) * w) / 4, (uv.getY(i) * d) / 4);
      const walk = new THREE.Mesh(top, slabs);
      walk.rotation.x = -Math.PI / 2;
      walk.position.set((x0 + x1) / 2, -0.012, (z0 + z1) / 2);
      edge.receiveShadow = walk.receiveShadow = true;
      into.add(edge, walk);
    };
    const { west, east, north } = BLOCK;
    block(west, east, north, KERB_Z);
    for (const [z0, z1] of [[north, KERB_Z], [-80, north - SIDE_STREET]] as const) {
      block(-110, west - SIDE_STREET, z0, z1);
      block(east + SIDE_STREET, 110, z0, z1);
    }
    block(west, east, -80, north - SIDE_STREET);
    block(-130, 130, FAR_KERB_Z, 60);

    // Lane line down the middle, dashes in ours, and a crossing at each corner.
    const white = new THREE.MeshStandardMaterial({ color: "#d9dcd8", roughness: 1 });
    const yellow = new THREE.MeshStandardMaterial({ color: "#d9a93a", roughness: 1 });
    const strips: Record<"white" | "yellow", THREE.BufferGeometry[]> = { white: [], yellow: [] };
    const strip = (kind: "white" | "yellow", x: number, z: number, w: number, d: number) =>
      strips[kind].push(new THREE.PlaneGeometry(w, d).rotateX(-Math.PI / 2).translate(x, ROAD_Y + 0.008, z));
    for (const [from, to] of [[-130, west - 4.6], [west + 1.6, east - 1.6], [east + 4.6, 130]] as const) {
      for (const dz of [-0.13, 0.13]) strip("yellow", (from + to) / 2, LANE_Z + dz, to - from, 0.1);
    }
    for (const x of [west - 1.4, east + 1.4]) {
      for (let z = KERB_Z + 0.5; z < FAR_KERB_Z - 0.2; z += 0.95) strip("white", x, z, 2.4, 0.5);
    }
    // The edge of the parking bays in the side streets.
    for (const x of [west - PARKED * 2, east + PARKED * 2]) {
      for (let z = north - 40; z < KERB_Z - 3; z += 3.2) strip("white", x, z, 0.12, 1.5);
    }
    for (const [kind, m] of [["white", white], ["yellow", yellow]] as const) {
      const mesh = new THREE.Mesh(mergeGeometries(strips[kind]), m);
      mesh.receiveShadow = true;
      this.root.add(mesh);
    }
  }

  private furnish(kit: Kit): void {
    const { west, east, north } = BLOCK;
    const put = (name: string, into: THREE.Object3D, at: readonly (readonly [x: number, z: number, yaw?: number, size?: number])[], cast = true) => {
      const batch = kit.batch(name, at.length, { cast });
      batch.begin();
      for (const [x, z, yaw = 0, size = 1] of at) batch.push(place(x, -0.012, z, yaw, size));
      batch.end();
      into.add(batch);
    };
    put("tree", this.root, [
      [east - 1.6, 6.5, 0], [east - 1.6, 0, 1, 1.1], [east - 1.6, -7, 2], [-7, north + 1.3, 3], [2, north + 1.3, 4, 1.1], [11, north + 1.3, 5],
      [west + 1.6, 8, 1, 0.95], [west - 9.7, 2, 2, 0.9], [west - 9.7, 10, 3, 0.9], [east + 9.9, 4, 4], [-14, north - 9.8, 1], [6, north - 9.8, 2], [18.4, north - 9.8, 5],
    ]);
    put("tree", this.film, [[-26, FAR_KERB_Z + 1.4, 0, 1.2], [-15.5, FAR_KERB_Z + 1.4, 2, 1.1], [15.5, FAR_KERB_Z + 1.4, 4, 1.2], [27, FAR_KERB_Z + 1.4, 1, 1.1], [-44, FAR_KERB_Z + 1.4, 3, 1.2], [42, FAR_KERB_Z + 1.4, 5, 1.2]], false);
    put("planter", this.root, [[-15.4, KERB_Z - 1.4], [9.5, KERB_Z - 1.3], [13.2, KERB_Z - 1.3], [east - 1.2, 10.3, Math.PI / 2], [-26.5 - 4, KERB_Z - 1.4], [30, KERB_Z - 1.4]]);
    // The arm of the model points at +Z, over the road.
    put("streetlamp", this.root, [[west + 1.2, KERB_Z - 0.7], [east + SIDE_STREET + 1, KERB_Z - 0.7], [-38, KERB_Z - 0.7], [46, KERB_Z - 0.7], [-60, KERB_Z - 0.7], [62, KERB_Z - 0.7]]);
    put("streetlamp", this.film, [[-30, FAR_KERB_Z + 0.7, Math.PI], [-11, FAR_KERB_Z + 0.7, Math.PI], [22, FAR_KERB_Z + 0.7, Math.PI], [50, FAR_KERB_Z + 0.7, Math.PI], [-50, FAR_KERB_Z + 0.7, Math.PI]], false);

    // Everybody else in this street drives something sensible.
    const cars = kit.batch("car", 16);
    cars.begin();
    const far = FAR_KERB_Z - PARKED;
    const back = north - SIDE_STREET + PARKED;
    for (const [i, [x, z, yaw]] of ([
      [-39, far, Math.PI], [-31, far, Math.PI], [-14.6, far, Math.PI], [-7.2, far, Math.PI], [13.6, far, Math.PI], [28, far, Math.PI], [35.4, far, Math.PI],
      [west - PARKED, -1.6, Math.PI / 2], [west - PARKED, -9, Math.PI / 2], [east + PARKED, 3.4, -Math.PI / 2], [east + PARKED, -5.4, -Math.PI / 2],
      [-9, back, 0], [4, back, 0], [11.4, back, 0],
    ] as const).entries()) {
      cars.push(place(x, ROAD_Y, z, yaw), SEDANS[(i * 5) % SEDANS.length]);
    }
    cars.end();
    this.root.add(cars);
  }

  private raise(towers: readonly Tower[], into: THREE.Object3D, kit: Kit): void {
    const shapes: THREE.BufferGeometry[][] = [[], [], []];
    const roofs = kit.batch("rooftop", towers.length, { cast: false });
    roofs.begin();
    for (const [i, [x, z, wide, deep, tall, style]] of towers.entries()) {
      const box = new THREE.BoxGeometry(wide * BAY, tall * STOREY, deep * BAY);
      const uv = box.getAttribute("uv");
      // Faces come in the order +x -x +y -y +z -z, four corners each.
      for (let v = 0; v < uv.count; v++) {
        const face = v >> 2;
        const across = face < 2 ? deep : wide;
        if (face === 2 || face === 3) uv.setXY(v, 0.002, 0.002);
        else uv.setXY(v, (uv.getX(v) * across + (i % 5)) / paint.FACADE_BAYS, (uv.getY(v) * tall + (i % 3)) / paint.FACADE_BAYS);
      }
      shapes[style]!.push(box.translate(x, (tall * STOREY) / 2, z));
      roofs.push(place(x + (i % 3) - 1, tall * STOREY, z + (i % 2), (i % 4) * (Math.PI / 2), 1.2));
    }
    roofs.end();
    into.add(roofs);
    shapes.forEach((parts, style) => {
      if (!parts.length) return;
      // No shadows: one long tower shadow at 5:00 would put out the sunset.
      into.add(new THREE.Mesh(mergeGeometries(parts), this.facades[style]!));
    });
  }
}

const SEDANS = ["#5b6871", "#c9ccc9", "#39475a", "#8d979c", "#2e3438", "#6d7f86"].map((c) => new THREE.Color(c));
