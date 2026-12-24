// The cold open: somebody else's last day. Fourteen shots, fifty seconds, no
// words over the picture. It plays yesterday's Game through the ordinary World,
// and only adds a camera, some direction and some foley.
//
// Storyboard numbers are kept in the comments. Each shot is framed twice, for
// landscape and for phones held upright.

import { MathUtils, Vector3 } from "three";
import type { Sound } from "../audio.ts";
import { DAY_SECONDS, VISIT } from "../sim/balance.ts";
import type { Game } from "../sim/game.ts";
import { eggs } from "../sim/offers.ts";
import { LAID, MABEL, NEWCOMERS, SHORT_BY, farmerChooses, strikeFive, yesterday } from "../sim/yesterday.ts";
import type { MoodName } from "./faces.ts";
import { PEDAL_AFTER } from "./farmer.ts";
import { CHOOSE_SPOT, HOPPER, TRUCK_DOOR } from "./layout.ts";
import type { Cut, Stage } from "./stage.ts";
import type { World } from "./world.ts";

interface Framing extends Cut {
  /** Dolly towards the subject by this share of the distance. Negative pulls out. */
  push?: number;
  /** Track sideways by this much over the shot. */
  slide?: readonly [number, number, number];
}

interface Shot {
  seconds: number;
  /** Stage hour: 0 = 9:00, 1 = 5:00, 1.25 = dusk. */
  hour: number;
  wide: Framing;
  tall: Framing;
  /** Take the tubes off the set: the camera is standing where they run. */
  struck?: boolean;
  start?: () => void;
  each?: (dt: number) => void;
}

/** What the film needs from the page around it. */
export interface Screen {
  title(on: boolean): void;
}

const SILENCE = { ambient: 0, base: 0, momentum: 0, pressure: 0, review: 0 };
const FULL = { ...SILENCE, ambient: 0.7, base: 0.9, momentum: 0.7 };
const DARK = 0.07;
const LIT = 0.92;
const STILL_TO_LAY = ["Still to lay by 5:00", eggs(SHORT_BY)] as const;
const ROAD_HAZE = [30, 120] as const;
const HERS = new Vector3();

export class ColdOpen {
  private stage: Stage;
  private world: World;
  private sound: Sound;
  private screen: Screen;
  private today: Game;
  private done: () => void;
  private past = yesterday();
  private shots: Shot[];
  private index = -1;
  private t = 0;
  private before = 0;
  private exposure = DARK;
  private waits = { lay: 0, key: 0, foot: 0 };
  private turn = 0;

  constructor(stage: Stage, world: World, sound: Sound, screen: Screen, today: Game, done: () => void) {
    this.stage = stage;
    this.world = world;
    this.sound = sound;
    this.screen = screen;
    this.today = today;
    this.done = done;
    this.shots = this.script();
    // Until the player clocks in: shot 1 with the lights off.
    world.reset(this.past);
    this.light(this.shots[0]!.hour);
    this.frame(this.shots[0]!);
  }

  get running(): boolean {
    return this.index >= 0;
  }

  /** Total running time in seconds. */
  get length(): number {
    return this.shots.reduce((n, s) => n + s.seconds, 0);
  }

  play(): void {
    if (!this.running) this.cutTo(0);
  }

  /** The end, whether they watched it or not. */
  finish(): void {
    this.sound.engine(0, 0.05);
    this.screen.title(false);
    this.world.film = null;
    this.world.tubes.root.visible = true;
    this.world.reset(this.today);
    // Rise out of the last shot into the player's view. Skipping just cuts.
    this.stage.setCut(null, this.index === this.shots.length - 1 ? 1.9 : 0);
    this.stage.setHour(0);
    this.done();
  }

  update(dt: number): void {
    // A slow machine sees a slow film, not one with beats missing.
    dt = Math.min(dt, 0.1);
    if (this.running) {
      this.before = this.t;
      this.t += dt;
      if (this.t >= this.shots[this.index]!.seconds) {
        if (this.index === this.shots.length - 1) return this.finish();
        this.cutTo(this.index + 1);
      }
      this.shots[this.index]!.each?.(dt);
    }
    this.frame(this.shots[Math.max(0, this.index)]!);
    this.world.update(dt);
  }

  // ---- Running it -----------------------------------------------------------

  private cutTo(index: number): void {
    const shot = this.shots[index]!;
    this.index = index;
    this.t = 0;
    this.before = -1;
    this.light(shot.hour);
    this.world.tubes.root.visible = !shot.struck;
    shot.start?.();
  }

  private light(hour: number): void {
    this.world.film = { hour };
    this.stage.setHour(hour);
  }

  /** True on the one frame that passes this moment of the shot. */
  private at(moment: number): boolean {
    return this.before < moment && this.t >= moment;
  }

  private frame(shot: Shot): void {
    const aspect = innerWidth / innerHeight;
    const upright = aspect < 0.9;
    const f = upright ? shot.tall : shot.wide;
    const through = this.stage.calm || !this.running ? 0 : this.t / shot.seconds;
    const push = (f.push ?? 0) * through;
    const slide = (i: 0 | 1 | 2) => (f.slide?.[i] ?? 0) * through;
    const eye = (i: 0 | 1 | 2) => MathUtils.lerp(f.from[i], f.to[i], push) + slide(i);
    const aim = (i: 0 | 1 | 2) => f.to[i] + slide(i);
    // On screens narrower than it was framed for, keep the width and gain height.
    const widen = Math.max(1, (upright ? 0.46 : 1.6) / aspect);
    const fov = 2 * MathUtils.radToDeg(Math.atan(Math.tan(MathUtils.degToRad(f.fov / 2)) * widen));
    this.stage.setCut({
      from: [eye(0), eye(1), eye(2)],
      to: [aim(0), aim(1), aim(2)],
      fov,
      ...(f.fog && { fog: f.fog }),
      exposure: this.exposure * (f.exposure ?? 1),
    });
  }

  // ---- Direction ------------------------------------------------------------

  private look(hen: number, nod: number, turn: number, mood: MoodName = "calm"): void {
    const bird = this.world.flock.birds.get(hen);
    if (bird) bird.cue = { nod, turn, mood };
  }

  private work(hen: number): void {
    const bird = this.world.flock.birds.get(hen);
    if (bird) bird.cue = "work";
  }

  private send(): void {
    for (const e of this.past.events) {
      this.world.on(e);
      this.sound.on(e, true);
    }
    this.past.events.length = 0;
  }

  /** Everybody lays in turn, so the sign keeps moving. */
  private laying(dt: number): void {
    if ((this.waits.lay -= dt) > 0) return;
    this.waits.lay = 0.34;
    this.turn = (this.turn % 7) + 1;
    this.past.state.eggs += 42;
    const e = { type: "lay", hen: this.turn, amount: 42, poked: false } as const;
    this.world.on(e);
    this.sound.on(e, true);
  }

  /** Typing, at about this many keys a second. */
  private typing(dt: number, rate: number, volume = 0.025): void {
    if ((this.waits.key -= dt) > 0 || rate <= 0) return;
    this.waits.key = (0.5 + Math.random()) / rate;
    this.sound.key(volume);
  }

  private walking(dt: number, every: number, heavy: boolean): void {
    if ((this.waits.foot -= dt) > 0) return;
    this.waits.foot = every * (heavy ? 1 : 0.6 + Math.random() * 0.8);
    this.sound.step(heavy);
  }

  // ---- The script -----------------------------------------------------------

  private script(): Shot[] {
    const { world, sound } = this;
    const { farmer, flock } = world;
    const s = () => this.past.state;
    const regulars = [1, 2, 3, 4, 5, 6, 7];
    const toHopper = (x: number, z: number) => Math.atan2(HOPPER.x - x, HOPPER.z - z);

    return [
      // 1. The office at full tilt. It looks like a nice place to work.
      {
        seconds: 4,
        hour: 0.74,
        wide: { from: [8.5, 7.2, 21.5], to: [-2.3, 1.1, 6.4], fov: 29, push: 0.1 },
        tall: { from: [8.6, 15, 28.5], to: [-2.9, 0.9, 7.4], fov: 52, push: 0.08 },
        start: () => sound.mix(FULL, false, 0.12),
        each: (dt) => {
          this.exposure = MathUtils.lerp(DARK, LIT, MathUtils.smoothstep(this.t, 0, 0.7));
          this.laying(dt);
          this.typing(dt, 15);
        },
      },

      // 2. Mabel, on her first day, lays her first egg.
      {
        seconds: 4.5,
        hour: 0.76,
        wide: { from: [-2.0, 1.75, 10.6], to: [-3.0, 1.12, 5.9], fov: 22 },
        tall: { from: [-2.0, 1.9, 11.2], to: [-3.0, 1.15, 5.9], fov: 34 },
        start: () => (this.exposure = LIT),
        each: (dt) => {
          this.typing(dt, 12, 0.018);
          // Something is happening. Something has happened. It was an egg.
          if (this.at(1.4)) this.look(MABEL, -0.12, 0.25, "strain");
          if (this.at(2.1)) this.look(MABEL, -0.16, 0.3, "alert");
          if (this.at(2.65)) this.look(MABEL, -0.1, 0.25, "happy");
          if (this.at(1.5) || this.at(1.75)) flock.bump(MABEL, false);
          if (this.at(2.1)) {
            const e = { type: "lay", hen: MABEL, amount: 1, poked: true } as const;
            world.on(e);
            sound.on(e, true);
          }
          if (this.at(2.65) || this.at(3.1)) flock.bump(MABEL, true);
          if (this.at(3.7)) this.work(MABEL);
        },
      },

      // 3. It lands. The sign goes down by one.
      {
        seconds: 2.5,
        hour: 0.78,
        wide: { from: [-0.9, 1.35, 16.6], to: [-5.1, 2.85, 11.0], fov: 36 },
        tall: { from: [-2.2, 1.2, 18.3], to: [-5.0, 2.6, 11.0], fov: 60 },
        start: () => {
          s().eggs = 3_779;
          sound.mix({ ...SILENCE, ambient: 0.4, base: 0.6 }, false, 0.25);
        },
        each: (dt) => {
          this.typing(dt, 8, 0.014);
          // Up the side of the tank, over the top, and in.
          if (this.at(0.12)) {
            world.eggs.send(HERS, world.tubes.entry(0), { skip: 7 });
            sound.puff();
          }
          if (this.at(1.1)) {
            s().eggs = 3_780;
            sound.tick(8);
          }
        },
      },

      // 4. The keyboards stop, one by one. Mabel keeps pecking.
      {
        seconds: 3.5,
        hour: 0.9,
        wide: { from: [0.4, 1.85, 10.9], to: [-2.5, 0.98, 5.3], fov: 31, slide: [0.7, 0, 0] },
        tall: { from: [-0.7, 2.3, 12.6], to: [-2.4, 0.9, 5.3], fov: 50, slide: [0.15, 0, 0] },
        start: () => {
          s().eggs = 4_300;
          sound.mix(SILENCE, false, 0.06);
          for (const hen of [MABEL, ...regulars]) this.work(hen);
        },
        each: (dt) => {
          const stopped = regulars.filter((_, i) => this.t > 0.3 + i * 0.26).length;
          regulars.forEach((hen, i) => this.at(0.3 + i * 0.26) && this.look(hen, -0.14, -0.5 - (hen % 3) * 0.12, "worried"));
          if (stopped < 7) this.typing(dt, 14 * (1 - stopped / 7), 0.03);
          else this.typing(dt, 4.5, 0.05);
          if (this.at(2.3)) sound.engine(0.18, 0.7);
        },
      },

      // 5. The truck, in no hurry.
      {
        seconds: 2.5,
        hour: 0.92,
        wide: { from: [6.5, 0.55, 16.6], to: [-20, 1.9, 14.4], fov: 27, fog: ROAD_HAZE },
        tall: { from: [5.2, 0.6, 15.6], to: [-20, 2.4, 14.5], fov: 36, fog: ROAD_HAZE },
        start: () => {
          s().eggs = LAID;
          sound.engine(0.8, 0.9);
        },
        each: () => (s().clock = MathUtils.lerp(13, 10.2, this.t / 2.5)),
      },

      // 6. 5:00. Every screen goes off at once.
      {
        seconds: 3,
        hour: 1.06,
        wide: { from: [11.5, 7.6, 24.5], to: [-1.2, 1.0, 9.6], fov: 28 },
        tall: { from: [6.6, 11.5, 26.0], to: [-1.7, 0.8, 9.8], fov: 50 },
        start: () => {
          s().clock = 0.001;
          for (const hen of regulars) this.look(hen, -0.12, 0.05 + (hen % 3) * 0.08, "worried");
          sound.engine(0, 0.12);
          // The sign only turns once he has counted, in the next shot.
          world.film!.sign = STILL_TO_LAY;
        },
        each: (dt) => {
          if (this.at(0.45)) {
            strikeFive(this.past);
            this.send();
            sound.powerDown();
          }
          if (this.at(1.3)) this.look(MABEL, -0.16, 0.2, "alert");
          if (this.t > 0.7 && this.t < 1.9) this.walking(dt, 0.3, true);
        },
      },

      // 7. He counts with one finger. He does not get far.
      {
        seconds: 3.5,
        hour: 1.25,
        wide: { from: [-6.3, 1.15, 17.3], to: [-4.25, 2.05, 11.6], fov: 31 },
        tall: { from: [-5.2, 1.15, 18.3], to: [-3.75, 2.1, 11.6], fov: 60 },
        start: () => {
          farmer.put(-2.75, 12.5, toHopper(-2.75, 12.5));
          farmer.cue = { x: -2.75, z: 12.5, face: toHopper(-2.75, 12.5), act: "count" };
          world.film!.sign = STILL_TO_LAY;
        },
        each: () => {
          for (let i = 0; i < 5; i++) if (this.at(0.45 + i * 0.26)) sound.tick(i);
          if (this.at(1.75)) farmer.cue!.act = "stand";
          if (this.at(2.1)) {
            delete world.film!.sign;
            sound.tick(-9);
          }
          if (this.at(2.4)) {
            // What there is goes on the truck.
            s().visit!.stage = "count";
            s().eggs = 0;
            world.on({ type: "visit", stage: "count" });
          }
        },
      },

      // 8. He points at the truck. The walk begins here, out of shot.
      {
        seconds: 2,
        hour: 1.25,
        wide: { from: [-1.9, 0.75, 8.3], to: [0.8, 1.7, 10.5], fov: 40 },
        tall: { from: [-2.3, 0.75, 7.7], to: [0.72, 1.6, 10.6], fov: 52 },
        start: () => {
          const face = -2.2;
          farmer.put(CHOOSE_SPOT.x, CHOOSE_SPOT.z, face);
          farmer.cue = { ...CHOOSE_SPOT, face, act: "stand" };
          farmerChooses(this.past);
          for (const e of this.past.events) world.on(e);
          this.past.events.length = 0;
          sound.on({ type: "visit", stage: "choose" }, true);
        },
        each: () => {
          if (this.at(0.55)) farmer.cue!.act = "point";
        },
      },

      // 9. Seven hens file past her desk. Nobody explains it to her.
      {
        seconds: 6.5,
        hour: 1.25,
        struck: true,
        wide: { from: [-5.0, 1.7, 4.1], to: [-0.9, 0.95, 9.4], fov: 35 },
        tall: { from: [-5.0, 2.9, 1.9], to: [-1.35, 0.95, 9.2], fov: 60 },
        start: () => sound.on({ type: "visit", stage: "load" }, true),
        each: (dt) => {
          // Her eyes follow them across.
          this.look(MABEL, -0.02, MathUtils.lerp(0.85, -0.35, MathUtils.smoothstep(this.t, 1.8, 5)), this.t < 3.4 ? "calm" : "worried");
          if (this.t < 4.9) this.walking(dt, 0.1, false);
        },
      },

      // 10. A hen hired today covers nothing. He leaves her.
      {
        seconds: 3.5,
        hour: 1.25,
        struck: true,
        wide: { from: [-3.85, 1.34, 3.9], to: [-2.75, 1.55, 8.2], fov: 38, push: 0.06 },
        tall: { from: [-3.8, 1.5, 3.1], to: [-2.75, 1.5, 8.2], fov: 48, push: 0.05 },
        start: () => {
          this.look(MABEL, -0.5, 0.2, "worried");
          farmer.put(-0.3, 9.7, -1.9);
          farmer.cue = { x: -2.55, z: 8.35, face: Math.PI + 0.12, act: "stand", nod: 0.42, speed: 2.6 };
        },
        each: (dt) => {
          if (this.t < 1) this.walking(dt, 0.42, true);
          if (this.at(2.75)) farmer.cue = { ...TRUCK_DOOR, face: 0, act: "stand", speed: 3.4 };
          if (this.t > 2.85) this.walking(dt, 0.34, true);
        },
      },

      // 11. The flock looks back.
      {
        seconds: 3,
        hour: 1.25,
        wide: { from: [-3.6, 1.9, 16.4], to: [9.5, 1.9, 14.4], fov: 27, fog: ROAD_HAZE },
        tall: { from: [-3.2, 1.9, 15.9], to: [9.5, 2.0, 14.5], fov: 40, fog: ROAD_HAZE },
        start: () => {
          farmer.cue = null;
          s().visit!.stage = "leave";
          sound.engine(0.8, 0.1);
        },
        each: () => {
          const away = MathUtils.lerp(0.26, 0.72, this.t / 3);
          s().visit!.left = (VISIT.leave - PEDAL_AFTER) * (1 - away);
          if (this.at(0.5)) sound.engine(0, 0.9);
        },
      },

      // 12. Seven desks, seven boxes, one screen still on.
      {
        seconds: 4.5,
        hour: 1.25,
        wide: { from: [5.6, 6.2, 17.2], to: [-0.6, 0.7, 4.9], fov: 27, exposure: 0.54, push: -0.08 },
        tall: { from: [4.4, 13, 22], to: [-0.2, 0.3, 4.8], fov: 50, exposure: 0.54, push: -0.06 },
        start: () => {
          s().visit = null;
          s().clock = DAY_SECONDS;
          world.on({ type: "newDay", overtime: 0 });
          this.look(MABEL, -0.05, -0.35, "sad");
          // The strings, by themselves, from somewhere down the corridor.
          sound.mix({ ...SILENCE, ambient: 0.9 }, false, 0.4);
        },
        each: () => {
          if (this.at(1.8)) this.look(MABEL, 0.05, -0.1, "sad");
          for (const peck of [2.4, 4.3]) {
            if (this.at(peck)) {
              this.look(MABEL, 0.8, 0, "busy");
              sound.key(0.12);
            }
            if (this.at(peck + 0.18)) this.look(MABEL, 0.05, -0.1, "sad");
          }
        },
      },

      // 13. Hard cut on the second key.
      {
        seconds: 2.5,
        hour: 0.03,
        wide: { from: [7.4, 1.25, 12.4], to: [-0.4, 0.85, 7.4], fov: 27 },
        tall: { from: [7.4, 1.25, 12.4], to: [-0.4, 0.85, 7.4], fov: 27 },
        start: () => {
          this.screen.title(true);
          sound.on({ type: "newDay", overtime: 0 }, true);
          // The boxes are gone by morning, and nobody mentions them.
          world.reset(this.today);
          for (const hen of NEWCOMERS) flock.birds.delete(hen);
          this.look(MABEL, -0.02, -0.4);
        },
        each: () => {
          if (this.at(0.7)) sound.mix(FULL, false, 0.08);
        },
      },

      // 14. Morning. Dot and Pip bounce in on new lanyards.
      {
        seconds: 4,
        hour: 0.03,
        wide: { from: [2.7, 1.4, 14.2], to: [-0.2, 0.9, 6.8], fov: 32, slide: [0.3, 0, 0] },
        tall: { from: [1.6, 4.4, 16.6], to: [-0.8, 0.5, 6.8], fov: 56, slide: [0.2, 0, 0] },
        start: () => {
          this.screen.title(false);
          NEWCOMERS.forEach((hen, i) => {
            const bird = flock.add(hen, 0, hen, true);
            bird.speed = 5.4;
            bird.wait = 0.1 + i * 0.34;
          });
        },
        each: (dt) => {
          if (this.t < 2.9) this.walking(dt, 0.09, false);
          for (const [moment, hen] of [[0.5, 1], [1.15, 2]] as const) {
            if (!this.at(moment)) continue;
            const bird = flock.birds.get(hen);
            if (bird) bird.hopV = 2.6;
            sound.on({ type: "lay", hen, amount: 0, poked: true }, true);
          }
        },
      },
    ];
  }
}
