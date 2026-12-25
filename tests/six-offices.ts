// One whole company, start to finish, on a thread of its own: six offices take a
// while to play. `company.test.ts` starts one of these for every seed.

import { parentPort, workerData } from "node:worker_threads";
import { CAREFUL, wholeCompany, type Leaving } from "../scripts/players.ts";
import { Game } from "../src/sim/game.ts";

const { seed, leaving } = workerData as { seed: number; leaving: Leaving };
const g = new Game(undefined, seed);
const stays = wholeCompany(g, CAREFUL, leaving);
parentPort!.postMessage({ offices: stays.length, truck: g.state.truck, hours: stays.reduce((n, s) => n + s.hours, 0) });
