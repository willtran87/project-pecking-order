// Where everything stands. North is -Z, the road runs along +Z, and the camera
// looks in from the south-east, so the office has walls only on the north and west.
//
// One unit is 70 cm. Desks are cut down for hens; the farmer, the street and the
// building are life size. Sizes are set at the top of blender/build_kit.py.

import { Vector3 } from "three";
import { DESKS_PER_POD, type AssetId } from "../sim/balance.ts";

export const TILE_W = 9.4;
export const TILE_D = 6.6;
export const PLAN = { west: -14.7, east: 14.7, north: -9, south: 8.5 } as const;
/** The pavement the building stands on, out to the kerbs. */
export const BLOCK = { west: -20, east: 20, north: -13.6 } as const;

/** Departments open from the middle outwards, nearest the street first. */
const PODS: readonly [number, number][] = [
  [0, 4.7],
  [0, -1.9],
  [-TILE_W, 4.7],
  [-TILE_W, -1.9],
  [TILE_W, 4.7],
  [TILE_W, -1.9],
];

export const POD_COLORS = [
  { panel: "#57A0A6", carpet: "#2F6771" },
  { panel: "#BD8399", carpet: "#7C4F64" },
  { panel: "#6E93CB", carpet: "#3D5A8C" },
  { panel: "#8BAA7C", carpet: "#4F6E4B" },
  { panel: "#CDAE77", carpet: "#7F6B49" },
  { panel: "#9384B6", carpet: "#5C4F7D" },
] as const;

export function podCenter(pod: number): { x: number; z: number } {
  const [x, z] = PODS[pod]!;
  return { x, z };
}

/** The manager's desk, just inside the door, and the chair kept for the farmer. */
export const MANAGER = { x: 2.35, z: 7.62 } as const;
/** It faces the tank, so that he can watch it, and so that you can see he is sitting. */
export const VISITOR = { x: 0.62, z: 7.5, face: -0.98 } as const;

/** Where a hen sits. She faces +Z with the desk in front of her. The manager's desk is -1. */
export function seat(desk: number): { x: number; z: number } {
  if (desk < 0) return MANAGER;
  const c = podCenter(Math.floor(desk / DESKS_PER_POD));
  const i = desk % DESKS_PER_POD;
  return { x: c.x + ((i % 4) - 1.5) * 2.1 + 0.06, z: c.z - 0.25 + (i < 4 ? 1.45 : -1.45) };
}

export const DOOR = { x: -1.4, z: 9.6 } as const;
export const HOPPER = { x: -6.4, z: 11.0, radius: 1.16, floor: 1.13, top: 4.25 } as const;
/** How full the hopper is, 0..1, when it holds exactly the target. */
export const HOPPER_LINE = 0.72;

/** The truck's lane. The street runs from KERB_Z to FAR_KERB_Z with its line at LANE_Z:
 *  two lanes of 3 m, and room to park on the far side. */
export const ROAD_Z = 14.7;
export const ROAD_Y = -0.06;
export const KERB_Z = 12.95;
export const LANE_Z = 17.3;
export const FAR_KERB_Z = 24.3;
/** Side streets: one lane, and cars parked along one kerb. */
export const SIDE_STREET = 8.6;
export const TRUCK_PARK_X = 2.2;
export const TRUCK_REAR = { x: TRUCK_PARK_X - 4.3, z: ROAD_Z } as const;
export const TRUCK_DOOR = { x: TRUCK_PARK_X + 0.3, z: ROAD_Z - 2.1 } as const;
export const COUNT_SPOT = { x: -3.9, z: 12.0 } as const;
export const CHOOSE_SPOT = { x: 0.6, z: 10.2 } as const;

/** Behind her chair, and in front of her desk, once there is a manager to walk round. */
const BEHIND = 1.36;
const IN_FRONT = 9.3;

/** Walk from a desk to the door, along the aisles. Reverse it to come in. */
export function wayOut(desk: number, guarded = false): Vector3[] {
  const s = seat(desk);
  if (desk < 0) {
    return [new Vector3(s.x, 0, s.z), new Vector3(s.x + 0.98, 0, s.z + 0.1), new Vector3(s.x + 0.98, 0, IN_FRONT), new Vector3(DOOR.x, 0, DOOR.z)];
  }
  const row = s.z + (guarded ? BEHIND : 1.62);
  const c = podCenter(Math.floor(desk / DESKS_PER_POD));
  const aisleX = c.x + TILE_W / 2;
  return [
    new Vector3(s.x, 0, s.z),
    new Vector3(s.x + 0.98, 0, s.z + 0.1),
    new Vector3(s.x + 0.98, 0, row),
    new Vector3(aisleX, 0, row),
    new Vector3(aisleX, 0, guarded && aisleX > DOOR.x ? IN_FRONT : 8.7),
    new Vector3(DOOR.x, 0, DOOR.z),
  ];
}

/** From the door to the corner and round it, for somebody who is not going with the farmer. */
export const DOWN_THE_STREET: readonly Vector3[] = [new Vector3(DOOR.x, 0, 11.4), new Vector3(DOOR.x - 1.4, 0, 12.55), new Vector3(BLOCK.west + 1.3, 0, 12.55), new Vector3(BLOCK.west + 1.3, 0, BLOCK.north)];

/** The gap between the north departments and the south ones, clear from side to side. */
export const CROSSING = 1.4;

/** Behind the last row of chairs, and in front of everything along the north wall. */
export const STRIP = -4.85;

/** From one desk to another, without walking through anybody's. */
export function wayAcross(from: number, to: number): Vector3[] {
  const out = wayOut(from, true);
  const into = wayOut(to, true).reverse();
  // To or from the manager's desk it is past the door.
  if (from < 0 || to < 0) return [...out.slice(1, -1), ...into.slice(1)];
  const [a, b] = [out[3]!, into[2]!];
  const cross = a.x === b.x ? [] : [new Vector3(a.x, 0, CROSSING), new Vector3(b.x, 0, CROSSING)];
  return [...out.slice(1, 4), ...cross, ...into.slice(2)];
}

export interface Spot {
  x: number;
  z: number;
  /** The footprint taped out for it. What hangs up, or stands outside, has none. */
  w?: number;
  d?: number;
  turn?: number;
}

/** What Downtown sells lines the north wall in price order. The rest goes in front of
 *  that, along the west wall, and out on the pavement. */
export const ASSET_SPOTS: Record<AssetId, Spot> = {
  coffee: { x: -12.9, z: -8.2, w: 2.6, d: 1.2 },
  cooler: { x: -10.7, z: -8.2, w: 0.9, d: 1.0 },
  poster: { x: -8.8, z: -8.2, w: 1.9, d: 0.9 },
  copier: { x: -6.6, z: -8.1, w: 1.9, d: 1.2 },
  phone: { x: -4.1, z: -8.0, w: 2.2, d: 1.1 },
  cabinet: { x: -1.6, z: -8.2, w: 2.1, d: 1.1 },
  table: { x: 1.6, z: -7.3, w: 2.9, d: 2.8 },
  nest: { x: 4.5, z: -7.9, w: 1.4, d: 1.4 },
  mainframe: { x: 7.5, z: -8.1, w: 3.3, d: 1.2 },
  wall: { x: 11.4, z: -8.3, w: 2.6, d: 1.0 },
  speakers: { x: -10.4, z: -6.2, w: 1.3, d: 1.0 },
  parking: { x: 5.0, z: 12.35 },
  wallboard: { x: 3.07, z: -8.85 },
  switchboard: { x: -14.1, z: 1.4, w: 2.2, d: 1.1, turn: Math.PI / 2 },
  tennis: { x: -7.2, z: -6.1, w: 2.9, d: 1.6 },
  noise: { x: 5.2, z: -5.9, w: 1.0, d: 1.0 },
  vending: { x: -13.6, z: -6.2, w: 1.7, d: 1.1, turn: 0.7 },
  polisher: { x: 9.9, z: -6.1, w: 1.3, d: 1.2 },
  ticker: { x: -2.2, z: -6.2, w: 0.9, d: 1.5 },
  green: { x: 12.6, z: 9.9 },
  statue: { x: 7.3, z: 10.1 },
};
