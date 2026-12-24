// What each of the six offices looks like. They share one floor plan, so the look
// has to say where you are: the floor, the walls, the carpets, the street and the sky.

import { POD_COLORS } from "./layout.ts";

/** Centre, then size in bays and storeys, then which facade. */
export type Tower = readonly [x: number, z: number, wide: number, deep: number, tall: number, style: 0 | 1 | 2];

export interface Look {
  floor: "tiles" | "boards";
  /** Hue, saturation and lightness. */
  tint: readonly [number, number, number];
  pods: readonly { panel: string; carpet: string }[];
  /** Painted over the walls, and over the one behind the name. White leaves them as they are. */
  walls: string;
  feature: string;
  /** The blocks across the street. */
  ground: "paving" | "lawn";
  towers: readonly Tower[];
  facades: string;
  /** More trees and more parked cars, for the edge of town. */
  trees?: true;
  cars?: true;
  night?: true;
}

// The player's camera looks north-west, so nothing tall may stand south or east
// of the office except in the film, when the camera is down at street level.
const DOWNTOWN: readonly Tower[] = [
  [-38, -32, 6, 6, 7, 2], [-12.6, -31, 6, 5, 5, 0], [3.2, -32, 7, 6, 8, 1], [15.8, -31, 3, 5, 6, 2], [39.5, -32, 7, 6, 9, 0],
  [-38, -5, 6, 7, 6, 1], [-38, 7.1, 6, 3, 8, 0], [38, -6, 6, 6, 4, 0],
  [-53, -32, 6, 6, 13, 0], [-54, -5, 7, 6, 11, 2], [-15, -52, 4, 6, 14, 1], [4, -54, 7, 6, 12, 0], [38, -52, 7, 6, 15, 2], [57, -32, 7, 6, 12, 1],
];

const two = (a: string, b: string, c: string, d: string) => [
  { panel: a, carpet: b }, { panel: c, carpet: d }, { panel: a, carpet: b }, { panel: c, carpet: d }, { panel: a, carpet: b }, { panel: c, carpet: d },
];

export const LOOKS: readonly Look[] = [
  { floor: "tiles", tint: [202, 11, 60], pods: POD_COLORS, walls: "#ffffff", feature: "#ffffff", ground: "paving", towers: DOWNTOWN, facades: "#ffffff" },
  {
    // Low, green and spread out.
    floor: "tiles", tint: [82, 10, 69],
    pods: [
      { panel: "#8fb39a", carpet: "#466b57" }, { panel: "#c7b98a", carpet: "#7d7146" }, { panel: "#7fa9b5", carpet: "#3f6c78" },
      { panel: "#b9a58c", carpet: "#6e5f4d" }, { panel: "#9db879", carpet: "#5c7a3e" }, { panel: "#a7b6bd", carpet: "#5b6c75" },
    ],
    walls: "#f6f7e8", feature: "#c4e2ae", ground: "lawn", facades: "#f0f1e6", trees: true,
    towers: [
      [-42, -34, 11, 5, 2, 1], [-6, -37, 13, 5, 3, 0], [38, -35, 9, 6, 2, 1], [-46, -3, 6, 9, 2, 0], [46, -4, 6, 7, 2, 1],
      [-30, -62, 12, 5, 3, 1], [16, -64, 14, 5, 2, 0],
    ],
  },
  {
    // Sheds, cars and a great many telephones.
    floor: "tiles", tint: [216, 13, 62],
    pods: [
      { panel: "#e0a75e", carpet: "#86592c" }, { panel: "#63abc9", carpet: "#2d6079" }, { panel: "#d5c65f", carpet: "#7c7230" },
      { panel: "#7f8fd0", carpet: "#414f8b" }, { panel: "#66b59b", carpet: "#2f6b59" }, { panel: "#d497b4", carpet: "#83506b" },
    ],
    walls: "#eaf1ff", feature: "#a9c6f2", ground: "paving", facades: "#dfe5ea", cars: true,
    towers: [
      [-40, -33, 10, 8, 2, 1], [-4, -36, 16, 8, 3, 1], [40, -34, 10, 8, 2, 1], [-40, 1, 8, 9, 3, 1], [40, -5, 8, 8, 2, 1],
      [-34, -62, 14, 6, 4, 1], [20, -64, 16, 6, 3, 1], [-66, -20, 6, 14, 5, 0],
    ],
  },
  {
    // An old warehouse with the walls taken out.
    floor: "boards", tint: [30, 30, 50],
    pods: two("#a9b0a6", "#6d7772", "#b7ab9a", "#7b6f61"),
    walls: "#efd3b8", feature: "#d9a87f", ground: "paving", facades: "#d8b094", trees: true,
    towers: [
      [-38, -32, 7, 6, 4, 2], [-13, -31, 7, 5, 5, 2], [6, -32, 6, 6, 4, 2], [21, -31, 5, 5, 6, 2], [42, -32, 7, 6, 4, 2],
      [-38, -5, 6, 7, 4, 2], [-38, 7.1, 6, 3, 5, 2], [38, -6, 6, 6, 3, 2], [-56, -32, 6, 6, 7, 2], [-10, -54, 8, 6, 8, 2], [18, -54, 7, 6, 6, 2], [56, -36, 7, 6, 8, 2],
    ],
  },
  {
    // Downtown again, seen by the people who clean it.
    floor: "tiles", tint: [232, 16, 45],
    pods: [
      { panel: "#5d6fb0", carpet: "#2f3a6b" }, { panel: "#8a6cb0", carpet: "#4a3a6b" }, { panel: "#4f8aa6", carpet: "#25505f" },
      { panel: "#6d7fc4", carpet: "#38467c" }, { panel: "#7a86a6", carpet: "#414a63" }, { panel: "#9a78a8", carpet: "#553f60" },
    ],
    walls: "#c3cdec", feature: "#8fa0dc", ground: "paving", facades: "#b9c2dc", night: true,
    towers: DOWNTOWN.map(([x, z, wide, deep, tall, style]): Tower => [x, z, wide, deep, Math.round(tall * 1.25), style]),
  },
  {
    // Marble and brass, with nothing round it but more of the same.
    floor: "tiles", tint: [42, 24, 83],
    pods: two("#3f7486", "#1c4452", "#c2a062", "#604a24"),
    walls: "#fbf0da", feature: "#e6c27a", ground: "paving", facades: "#c6dcec",
    towers: [
      [-38, -32, 6, 6, 14, 0], [-12.6, -31, 6, 5, 11, 0], [3.2, -32, 7, 6, 17, 0], [15.8, -31, 3, 5, 12, 1], [39.5, -32, 7, 6, 15, 0],
      [-38, -5, 6, 7, 12, 0], [-38, 7.1, 6, 3, 9, 1], [38, -6, 6, 6, 4, 0], [-54, -32, 6, 6, 20, 0], [-54, -5, 7, 6, 18, 1], [-15, -52, 5, 6, 22, 0], [6, -54, 7, 6, 19, 1], [38, -52, 7, 6, 22, 0], [57, -32, 7, 6, 18, 0],
    ],
  },
];
