import assert from "node:assert/strict";
import { test } from "node:test";
import { Vector3 as Vector } from "three";
import { DESKS_PER_POD, MAX_PODS, type AssetId } from "../src/sim/balance.ts";
import { Breaks, PASTIMES, takes, wayThere } from "../src/scene/breaks.ts";
import type { Bird, Flock } from "../src/scene/flock.ts";
import { ASSET_SPOTS, seat } from "../src/scene/layout.ts";
import { Game, MANAGER_DESK } from "../src/sim/game.ts";

const DESKS = MAX_PODS * DESKS_PER_POD;
const SEATS = Array.from({ length: DESKS }, (_, desk) => seat(desk));
/** Half as wide as a hen. */
const HEN = 0.22;

/** Every tenth of a step along a path. */
function* along(way: readonly { x: number; z: number }[]): Generator<[number, number]> {
  for (let i = 1; i < way.length; i++) {
    const [a, b] = [way[i - 1]!, way[i]!];
    const steps = Math.ceil(Math.hypot(b.x - a.x, b.z - a.z) / 0.1);
    for (let k = 0; k <= steps; k++) yield [a.x + ((b.x - a.x) * k) / steps, a.z + ((b.z - a.z) * k) / steps];
  }
}

test("nobody walks through the furniture on her way to a break", () => {
  let ways = 0;
  for (const what of PASTIMES) {
    for (const stand of what.stands) {
      for (let desk = 0; desk < DESKS; desk++) {
        const way = wayThere(desk, what, stand);
        if (!way) continue;
        ways++;
        for (const [x, z] of along(way)) {
          for (const [id, spot] of Object.entries(ASSET_SPOTS)) {
            if (!spot.w || !spot.d) continue;
            const [c, s] = [Math.cos(spot.turn ?? 0), Math.sin(spot.turn ?? 0)];
            const [dx, dz] = [x - spot.x, z - spot.z];
            const [u, v] = [dx * c - dz * s, dx * s + dz * c];
            // The tape is laid with room to spare all round.
            if (Math.abs(u) < spot.w / 2 - 0.12 && Math.abs(v) < spot.d / 2 - 0.12) assert.fail(`${what.id} from desk ${desk} goes through the ${id} at ${x.toFixed(1)}, ${z.toFixed(1)}`);
          }
          for (let other = 0; other < DESKS; other++) {
            if (other === desk) continue;
            const at = SEATS[other]!;
            if (Math.abs(x - at.x) < 0.6 + HEN && z > at.z - 0.3 - HEN && z < at.z + 1.1 + HEN) assert.fail(`${what.id} from desk ${desk} goes through desk ${other}`);
          }
        }
      }
    }
  }
  assert.ok(ways > 400);
});

test("there is time for most of it where he comes twice a day", () => {
  for (const what of PASTIMES) {
    const quickest = Math.max(...what.stands.map((stand) => Math.min(...SEATS.map((_, desk) => takes(desk, what, stand)))));
    assert.ok(quickest < 45, `${what.id} takes ${quickest}`);
  }
});

test("two of them stand clear of each other, and facing something", () => {
  for (const { id, stands } of PASTIMES) {
    for (const { at, to } of stands) assert.ok(Math.hypot(at[0] - to[0], at[1] - to[1]) > 0.4, id);
    if (stands[1]) assert.ok(Math.hypot(stands[0]!.at[0] - stands[1].at[0], stands[0]!.at[1] - stands[1].at[1]) > 0.8, id);
  }
});

/** Enough of a flock to send somebody for a walk, with nothing to draw. */
function flockFor(game: Game): Flock {
  const birds = new Map<number, Partial<Bird>>();
  for (const hen of game.state.hens) {
    const pos = { ...seat(hen.desk), y: 0 };
    birds.set(hen.id, { id: hen.id, mode: "sit", desk: hen.desk, yaw: 0, hop: 0, hopV: 0, flap: 0, cue: null, quiet: false, pose: null, pos: Object.assign(new Vector(), pos) } as Partial<Bird>);
  }
  return {
    birds,
    stroll(id: number, path: Vector[], _speed: number, _wait: number, arrive: () => void) {
      const bird = birds.get(id)!;
      bird.mode = "walk";
      Object.assign(bird, { path, arrive });
    },
    sit(bird: Bird, desk: number) {
      bird.mode = "sit";
      bird.pos.set(seat(desk).x, 0, seat(desk).z);
    },
  } as unknown as Flock;
}


/** Everybody who is walking gets there. */
function arrive(flock: Flock): void {
  for (const bird of flock.birds.values()) {
    if (bird.mode !== "walk") continue;
    bird.pos.copy(bird.path.at(-1)!);
    const done = bird.arrive;
    bird.arrive = null;
    done?.();
  }
}

function equipped(...ids: AssetId[]): Game {
  const game = new Game(Game.fresh(4));
  game.state.eggs = 1e12;
  while (game.state.pods < 3) game.lease();
  while (game.state.hens.length < 20) {
    game.state.eggs = 1e12;
    if (!game.hire()) break;
  }
  for (const id of ids) game.state.assets[id] = true as never;
  game.events.length = 0;
  return game;
}

test("everybody who gets up sits down again at her own desk", () => {
  const game = equipped("coffee", "cooler", "poster", "copier", "wall");
  const flock = flockFor(game);
  let n = 0;
  const breaks = new Breaks(flock, () => ((n = (n * 16807 + 11) % 2147483647) / 2147483647));
  const seen = new Set<string>();
  for (let i = 0; i < 6000; i++) {
    breaks.update(0.1, game, 100);
    for (const hen of game.state.hens) if (breaks.has(hen.id)) seen.add(breaks.says(hen.id));
    if (i % 40 === 0) arrive(flock);
  }
  assert.ok(seen.has("At the water cooler") && seen.has("Getting a coffee") && seen.has("Copying something"), [...seen].join());
  breaks.over();
  arrive(flock);
  breaks.update(0.1, game, 0);
  for (const hen of game.state.hens) {
    const bird = flock.birds.get(hen.id)!;
    assert.equal(bird.mode, "sit", hen.name);
    assert.deepEqual([bird.pos.x, bird.pos.z], [seat(hen.desk).x, seat(hen.desk).z]);
    assert.equal(breaks.has(hen.id), false);
  }
});

test("one whose desk has changed goes to the new one", () => {
  for (const to of [23, MANAGER_DESK]) {
    const game = equipped("copier");
    const flock = flockFor(game);
    const breaks = new Breaks(flock, () => 0.4);
    for (let i = 0; i < 60; i++) breaks.update(0.1, game, 100);
    arrive(flock);
    breaks.update(0.1, game, 100);
    const hen = game.state.hens.find((h) => breaks.has(h.id))!;
    assert.equal(breaks.recall(hen.id, to), true);
    const bird = flock.birds.get(hen.id)!;
    for (const [x, z] of along([bird.pos, ...bird.path])) {
      for (const [desk, at] of SEATS.entries()) {
        if (desk !== to && Math.abs(x - at.x) < 0.6 && z > at.z - 0.3 && z < at.z + 1.1) assert.fail(`through desk ${desk}`);
      }
    }
    arrive(flock);
    assert.deepEqual([bird.pos.x, bird.pos.z, bird.desk], [seat(to).x, seat(to).z, to]);
    assert.equal(breaks.recall(hen.id), false);
  }
});

test("nobody gets up when it is a bad time, or with nothing to get up for", () => {
  for (const [ids, left] of [[["coffee"], 0], [["coffee"], 9], [[], 100]] as const) {
    const game = equipped(...ids);
    const flock = flockFor(game);
    const breaks = new Breaks(flock);
    for (let i = 0; i < 2000; i++) breaks.update(0.1, game, left);
    assert.ok([...flock.birds.values()].every((b) => b.mode === "sit"));
  }
});

test("somebody tries a new thing first", () => {
  const game = equipped("coffee", "cooler", "poster", "copier", "wall");
  const flock = flockFor(game);
  const breaks = new Breaks(flock, () => 0.01);
  breaks.tryOut("copier");
  for (let i = 0; i < 30; i++) breaks.update(0.1, game, 100);
  arrive(flock);
  breaks.update(0.1, game, 100);
  assert.equal(game.state.hens.filter((h) => breaks.says(h.id) === "Copying something").length, 1);
});
