// What is behind the title screen: the player's own office at work, seen from
// the street. Nothing in the game moves on. The eggs here are only for show.

import type { Game } from "../sim/game.ts";
import type { Cut, Stage } from "./stage.ts";
import type { World } from "./world.ts";

interface Framing extends Cut {
  /** Sway sideways by this much either way. */
  sway: number;
}

const WIDE: Framing = { from: [12.6, 6.0, 24.5], to: [-3.2, 2.9, 2.6], fov: 33, shift: [0.13, 0.02], fog: [44, 150], sway: 1.3 };
const TALL: Framing = { from: [8.2, 13.5, 30], to: [-3.6, 1.6, 6], fov: 47, shift: [0, -0.06], fog: [44, 150], sway: 0.7 };

export class Front {
  on = false;
  private stage: Stage;
  private world: World;
  private game!: Game;
  private t = 0;
  private lay = 0;
  private turn = 0;
  private lean = { x: 0, y: 0 };
  private wanted = { x: 0, y: 0 };

  constructor(stage: Stage, world: World) {
    this.stage = stage;
    this.world = world;
    addEventListener("pointermove", (e) => {
      if (e.pointerType !== "mouse") return;
      this.wanted = { x: (e.clientX / innerWidth) * 2 - 1, y: (e.clientY / innerHeight) * 2 - 1 };
    }, { passive: true });
  }

  /** `hour` is for an office that is not being played, like yesterday's. */
  show(game: Game, hour?: number): void {
    this.on = true;
    this.game = game;
    this.t = 0;
    this.world.film = hour === undefined ? null : { hour };
    this.world.reset(game);
    this.stage.setHour(this.world.hour);
    this.frame();
  }

  /** Into the office, or out of the way for the film. */
  leave(sweep = 0): void {
    if (!this.on) return;
    this.on = false;
    this.world.film = null;
    this.stage.setCut(null, sweep);
  }

  update(dt: number): void {
    dt = Math.min(dt, 0.1);
    this.t += dt;
    const ease = Math.min(1, dt * 2);
    this.lean.x += (this.wanted.x - this.lean.x) * ease;
    this.lean.y += (this.wanted.y - this.lean.y) * ease;
    this.frame();
    const { hens, visit } = this.game.state;
    if (!visit && (this.lay -= dt) <= 0) {
      this.lay = 0.3 + 1.6 / Math.sqrt(hens.length);
      this.turn = (this.turn + 5) % hens.length;
      const hen = hens[this.turn]!;
      if (hen.nap <= 0) this.world.on({ type: "lay", hen: hen.id, amount: 0, poked: false });
    }
    this.world.update(dt);
  }

  private frame(): void {
    const aspect = innerWidth / innerHeight;
    const upright = aspect < 0.9;
    const f = upright ? TALL : WIDE;
    // Drift a little, and lean with the mouse.
    const side = this.stage.calm ? 0 : Math.sin(this.t * 0.11) * f.sway + this.lean.x * 0.5;
    const lift = this.stage.calm ? 0 : Math.sin(this.t * 0.073) * 0.3 - this.lean.y * 0.25;
    const widen = Math.max(1, (upright ? 0.46 : 1.6) / aspect);
    const fov = (360 / Math.PI) * Math.atan(Math.tan((f.fov * Math.PI) / 360) * widen);
    this.stage.setCut({ ...f, fov, from: [f.from[0] + side * 0.86, f.from[1] + lift, f.from[2] - side * 0.5] });
  }
}
