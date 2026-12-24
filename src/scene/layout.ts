// Where everything stands. North is -Z, the road runs along +Z, and the camera
// looks in from the south-east, so the barn has walls only on the north and west.

import { Vector3 } from "three";
import { DESKS_PER_POD, type AssetId } from "../sim/balance.ts";

export const TILE_W = 9.4;
export const TILE_D = 6.6;
export const BARN = { west: -14.7, east: 14.7, north: -9, south: 8.5 } as const;

/** Departments open from the middle outwards, nearest the road first. */
const PODS: readonly [number, number][] = [
  [0, 4.7],
  [0, -1.9],
  [-TILE_W, 4.7],
  [-TILE_W, -1.9],
  [TILE_W, 4.7],
  [TILE_W, -1.9],
];

export const POD_COLORS = [
  { panel: "#5E9C98", carpet: "#3C5F63" },
  { panel: "#E0A23A", carpet: "#66703C" },
  { panel: "#D9774A", carpet: "#7A4A38" },
  { panel: "#93A85A", carpet: "#55613A" },
  { panel: "#D58F96", carpet: "#75505A" },
  { panel: "#7D9CC4", carpet: "#42546F" },
] as const;

export function podCenter(pod: number): { x: number; z: number } {
  const [x, z] = PODS[pod]!;
  return { x, z };
}

/** Where a hen sits. She faces +Z with the desk in front of her. */
export function seat(desk: number): { x: number; z: number } {
  const c = podCenter(Math.floor(desk / DESKS_PER_POD));
  const i = desk % DESKS_PER_POD;
  return { x: c.x + ((i % 4) - 1.5) * 2.1 + 0.06, z: c.z - 0.25 + (i < 4 ? 1.45 : -1.45) };
}

export const DOOR = { x: -1.4, z: 9.6 } as const;
export const HOPPER = { x: -6.4, z: 11.0, radius: 1.16, floor: 1.13, top: 4.25 } as const;
/** How full the hopper is, 0..1, when it holds exactly the target. */
export const HOPPER_LINE = 0.72;

export const ROAD_Z = 14.6;
export const TRUCK_PARK_X = 1.6;
export const TRUCK_REAR = { x: TRUCK_PARK_X - 3.4, z: ROAD_Z } as const;
export const TRUCK_DOOR = { x: TRUCK_PARK_X + 0.2, z: ROAD_Z - 1.9 } as const;
export const COUNT_SPOT = { x: -3.9, z: 12.0 } as const;
export const CHOOSE_SPOT = { x: 0.6, z: 10.2 } as const;

/** Walk from a desk to the door, along the aisles. Reverse it to come in. */
export function wayOut(desk: number): Vector3[] {
  const s = seat(desk);
  const c = podCenter(Math.floor(desk / DESKS_PER_POD));
  const aisleX = c.x + TILE_W / 2;
  return [
    new Vector3(s.x, 0, s.z),
    new Vector3(s.x + 0.98, 0, s.z + 0.1),
    new Vector3(s.x + 0.98, 0, s.z + 1.62),
    new Vector3(aisleX, 0, s.z + 1.62),
    new Vector3(aisleX, 0, 8.7),
    new Vector3(DOOR.x, 0, DOOR.z),
  ];
}

/** Assets line the north wall in price order. `w` and `d` are the taped-out footprint. */
export const ASSET_SPOTS: Record<AssetId, { x: number; z: number; w: number; d: number }> = {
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
};
