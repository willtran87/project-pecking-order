// Turns game state and events into the 3D office. Nothing here changes the game.

import * as THREE from "three";
import { CAKE_STOPS, DAY_SECONDS, DESKS_PER_POD, NOON, VISIT, WALLBOARD_BONUS, type AssetId } from "../sim/balance.ts";
import { MANAGER_DESK, podOf, type Game, type GameEvent, type Hen } from "../sim/game.ts";
import { dueAt, eggs as eggText } from "../sim/offers.ts";
import { Breaks } from "./breaks.ts";
import { Cake } from "./cake.ts";
import { City } from "./city.ts";
import { Bits, Eggs } from "./effects.ts";
import { BIGGER, Farmer, TRUCK_SEEN } from "./farmer.ts";
import { Flock, HEN_COLORS, type Bird } from "./flock.ts";
import type { Kit } from "./kit.ts";
import { BLOCK, DOOR, DOWN_THE_STREET, HOPPER, HOPPER_LINE, PLAN, ROAD_Z, TILE_W, TRUCK_PARK_X, TRUCK_REAR, podCenter, seat, wayOut } from "./layout.ts";
import { Office, setGlow, type DeskLook } from "./office.ts";
import { LOOKS } from "./places.ts";
import type { Stage } from "./stage.ts";
import { Tubes } from "./tubes.ts";

export type Target =
  | { kind: "hen"; id: number }
  | { kind: "golden" }
  | { kind: "memo" }
  | { kind: "phone" };

const TMP = new THREE.Vector3();
/** Clear of a top hat. */
const RING_OVER = new THREE.Vector3(0, 0.5, 0);
/** Where a memo about nobody in particular is put down: just inside the door. */
const TRAY = new THREE.Vector3(DOOR.x, 1.5, DOOR.z - 1.1);

export class World {
  readonly flock: Flock;
  readonly office: Office;
  readonly eggs: Eggs;
  readonly tubes: Tubes;
  readonly farmer: Farmer;
  readonly breaks: Breaks;
  /** Set during the cold open, which keeps its own time and its own sign. */
  film: { hour: number; sign?: readonly [string, string] } | null = null;
  private city: City;
  private bits = new Bits();
  private cake = new Cake();
  /** Somebody on her way out who is not going with the farmer. */
  private going: Bird | null = null;
  private stage: Stage;
  private game: Game;
  /** The desk under the pointer, while the player is choosing one. */
  aim: number | null = null;
  private spot = new THREE.Mesh(new THREE.BoxGeometry(1.92, 1.5, 2.1), new THREE.MeshBasicMaterial({ color: "#ffc53d", transparent: true, opacity: 0.42, depthWrite: false, toneMapped: false }));
  private later: { at: number; run: () => void }[] = [];
  private riders: { bird: Bird; x: number; y: number; z: number }[] = [];
  private time = 0;
  private snoreWait = 0;
  private glances = 0;

  constructor(stage: Stage, kit: Kit, game: Game) {
    this.stage = stage;
    this.game = game;
    this.city = new City(kit);
    this.office = new Office(kit);
    this.flock = new Flock(kit);
    this.eggs = new Eggs(kit);
    this.tubes = new Tubes(kit);
    this.farmer = new Farmer(kit);
    this.breaks = new Breaks(this.flock);
    this.eggs.toys = this.breaks.eggs;
    this.spot.visible = false;
    stage.scene.add(this.spot, this.city.root, this.office.root, this.flock.root, this.eggs.batch, this.tubes.root, this.bits.root, this.farmer.root, this.cake.root);
    this.reset(game);
  }

  /** Rebuild from state: at start-up, and whenever a different office comes on. */
  reset(game: Game): void {
    this.game = game;
    const s = game.state;
    this.flock.birds.clear();
    this.riders = [];
    this.later = [];
    this.eggs.clear();
    this.breaks.clear();
    this.cake.clear();
    this.going = null;
    this.farmer.reset(s.truck);
    this.stage.setShot(null);
    this.stage.setNight(game.place.night === true);
    this.city.dress(LOOKS[s.company.office]!);
    this.office.clear();
    this.office.dress({ office: s.company.office, branch: s.company.past.length ? game.place.name : "", open: game.place.open === true, calls: game.place.calls === true });
    this.aim = null;
    this.seatManager();
    this.office.leaveHat(s.truck);
    this.office.setPods(s.pods, false);
    this.tubes.setPods(s.pods, false);
    for (const id of Object.keys(s.assets)) this.office.addAsset(id as keyof typeof s.assets, false);
    for (const hen of s.manager ? [...s.hens, s.manager] : s.hens) this.flock.add(hen.id, hen.rank, hen.desk, false, hen.trait).asleep = hen.nap > 0;
    s.roosters.forEach((has, pod) => has && this.flock.addRooster(pod));
    this.frame();
  }

  private seatManager(): void {
    const { manager } = this.game.state;
    this.flock.guarded = manager !== null;
    this.office.setManager(manager?.name ?? null);
  }

  private frame(): void {
    const { pods, assets } = this.game.state;
    // Start close on the first eight desks; step back as there is more to see.
    if (pods === 1 && Object.keys(assets).length === 0) this.stage.setHome(-3.4, 2.7, 39);
    else if (pods <= 2 && !assets.nest) this.stage.setHome(-5.4, 1.4, 42);
    else if (pods <= 4 && !assets.nest && !assets.mainframe && !assets.wall) this.stage.setHome(-6.4, 1.2, 45);
    else this.stage.setHome(-0.2, -0.4, 57);
  }

  on(e: GameEvent): void {
    const s = this.game.state;
    switch (e.type) {
      case "lay": {
        const bird = this.flock.birds.get(e.hen);
        const hen = this.game.hen(e.hen);
        if (!bird || !hen) return;
        this.flock.bump(e.hen, e.poked);
        const at = this.flock.headOf(bird, TMP).clone();
        // On her break it still counts. Only one she is asked for has to be seen to go in.
        const out = this.breaks.has(e.hen);
        if (!out || e.poked) this.eggs.send(at.setY(at.y - 0.2), out ? this.tubes.nearest(at) : this.tubes.entry(hen.desk));
        if (e.poked) this.bits.burst(at, HEN_COLORS[bird.rank]!, 5);
        return;
      }
      case "hire": {
        const hen = this.game.hen(e.hen);
        if (!hen) return;
        this.office.vacated.delete(hen.desk);
        this.flock.add(hen.id, hen.rank, hen.desk, true, hen.trait);
        this.bits.burst(new THREE.Vector3(DOOR.x, 0.6, DOOR.z), HEN_COLORS[0], 7);
        return;
      }
      case "promote": {
        const bird = this.flock.birds.get(e.hen);
        const hen = this.game.hen(e.hen);
        if (!bird || !hen) return;
        this.bits.burst(this.flock.headOf(bird), HEN_COLORS[bird.rank]!, 9);
        this.flock.promote(hen.id, hen.rank);
        this.bits.burst(this.flock.headOf(bird), HEN_COLORS[hen.rank]!, 9);
        if (this.game.isFirst(hen)) this.applaud(hen);
        return;
      }
      case "seat":
        for (const id of e.hens) {
          const hen = this.game.hen(id);
          if (!hen) continue;
          this.office.vacated.delete(hen.desk);
          if (!this.breaks.recall(id, hen.desk)) this.flock.reseat(id, hen.desk);
        }
        return;
      case "manager": {
        this.seatManager();
        if (!this.breaks.recall(e.hen, MANAGER_DESK)) this.flock.reseat(e.hen, MANAGER_DESK);
        const before = e.before === null ? undefined : this.game.hen(e.before);
        if (before) this.flock.reseat(before.id, before.desk);
        this.bits.burst(new THREE.Vector3(seat(MANAGER_DESK).x, 0.9, seat(MANAGER_DESK).z + 0.7), "#ffd166", 14);
        return;
      }
      case "name":
        this.seatManager();
        return;
      case "trait": {
        const bird = this.flock.birds.get(e.hen);
        const hen = this.game.hen(e.hen);
        if (!bird || !hen) return;
        bird.trait = hen.trait;
        bird.feels = { mood: "happy", left: 2 };
        this.bits.burst(this.flock.headOf(bird), "#ffd166", 9);
        return;
      }
      case "memo": {
        const at = this.memoAt();
        if (at) this.bits.burst(at, "#f4f5f1", 6);
        return;
      }
      case "memoAnswered":
        if (e.yes && e.memo.id === "cake") this.stopForCake(e.memo.hen!);
        return;
      case "left":
        this.walkAway(e.hen, e.desk);
        return;
      case "callTaken": {
        const bird = this.flock.birds.get(e.hen);
        if (bird) this.bits.burst(this.flock.headOf(bird), "#ffd166", 6);
        return;
      }
      case "truck":
        this.office.leaveHat(true);
        this.stage.setShot({ x: -1, z: 10.5, distance: 34 });
        this.after(5.5, () => !this.game.state.visit && this.stage.setShot(null));
        return;
      case "afternoon":
        this.backToWork();
        return;
      case "nap":
      case "wake": {
        const bird = this.flock.birds.get(e.hen);
        if (bird) bird.asleep = e.type === "nap";
        // She can do that at her desk.
        if (e.type === "nap") this.breaks.recall(e.hen);
        return;
      }
      case "call":
        this.breaks.recall(e.hen);
        return;
      case "lease": {
        this.office.setPods(s.pods, true);
        this.tubes.setPods(s.pods, true);
        this.frame();
        const c = podCenter(e.pod);
        for (let i = 0; i < DESKS_PER_POD; i++) {
          const p = seat(e.pod * DESKS_PER_POD + i);
          this.after(0.42 + i * 0.07, () => this.bits.burst(new THREE.Vector3(p.x, 0.1, p.z + 0.6), "#cfd6d8", 6, false));
        }
        this.bits.burst(new THREE.Vector3(c.x, 0.4, c.z), "#f4f5f1", 24);
        return;
      }
      case "rooster":
        this.flock.addRooster(e.pod);
        this.bits.burst(new THREE.Vector3(podCenter(e.pod).x - TILE_W / 2, 0.7, podCenter(e.pod).z), "#93401f", 12);
        return;
      case "asset":
        this.office.addAsset(e.id, true);
        this.frame();
        this.breaks.tryOut(e.id);
        // A quick look at the new thing, which may be behind the shop panel.
        if (!this.stage.calm) this.glance(e.id);
        this.after(0.25, () => this.bits.burst(this.office.assetPosition(e.id, 0.15), "#cfd6d8", 14, false));
        return;
      case "golden": {
        const pod = Math.floor(Math.random() * s.pods);
        const c = podCenter(pod);
        let along = (Math.random() - 0.5) * 4.5;
        // The polisher will not go past a rooster. Every department can be reached from
        // the north, and the ones along the north wall from the south as well.
        if (this.office.polisher) along = (c.z < 0 && Math.random() < 0.5 ? 1 : -1) * (1.2 + Math.random());
        this.eggs.golden = new THREE.Vector3(c.x + TILE_W / 2 - 0.1, 0, c.z + along);
        return;
      }
      case "goldenGone":
        this.eggs.golden = null;
        return;
      case "callPassed":
        this.bits.burst(this.office.assetPosition("switchboard", 1.6).setX(-13.5), "#ffd166", 6);
        return;
      case "goldenSwept":
      case "goldenCaught": {
        const at = this.eggs.golden;
        this.eggs.golden = null;
        if (!at) return;
        this.bits.burst(at.clone().setY(0.6), "#ffc02e", e.type === "goldenSwept" ? 10 : 22);
        for (let i = 0; i < 12; i++) this.after(i * 0.05, () => this.eggs.send(at.clone().setY(0.5), this.tubes.nearest(at), { golden: true }));
        return;
      }
      case "visit":
        return this.onVisit(e.stage);
      case "newDay":
        this.backToWork();
        if (e.overtime > 0) {
          // The night shift's work, left at the desks.
          for (let i = 0; i < 26; i++) {
            const hen = s.hens[(i * 5) % s.hens.length]!;
            const desk = seat(hen.desk);
            this.after(0.3 + i * 0.06, () => this.eggs.send(new THREE.Vector3(desk.x, 0.8, desk.z + 0.7), this.tubes.entry(hen.desk)));
          }
        }
        return;
    }
  }

  /** He has gone, and so has everybody who went with him. */
  private backToWork(): void {
    for (const id of [...this.flock.birds.keys()]) if (id >= 0 && !this.game.hen(id)) this.flock.birds.delete(id);
    this.riders = [];
    this.eggs.loaded = 0;
    this.stage.setShot(null);
  }

  /** She leaves her things on her desk, and goes the other way from the truck. */
  private walkAway(id: number, desk: number): void {
    const bird = this.flock.birds.get(id);
    if (!bird) return;
    this.office.vacated.add(desk);
    const out = wayOut(desk, this.flock.guarded);
    const back = this.breaks.excuse(id);
    const way = [...(back ? [...back, ...out.slice(4)] : bird.mode === "sit" ? out.slice(1) : out.slice(3)), ...DOWN_THE_STREET].map((p) => p.clone());
    this.going = bird;
    bird.asleep = false;
    bird.feels = null;
    this.flock.stroll(id, way, 3.4, 0.6, () => {
      this.flock.birds.delete(id);
      if (this.going === bird) this.going = null;
    });
  }

  private stopForCake(id: number): void {
    const hen = this.game.hen(id);
    if (!hen) return;
    this.breaks.over();
    const at = seat(hen.desk);
    this.cake.bring(new THREE.Vector3(at.x + 0.05, 0.63, at.z + 0.62), CAKE_STOPS);
    // Out go the candles, and up go the rest of them.
    this.after(3.2, () => this.bits.burst(new THREE.Vector3(at.x, 1.2, at.z + 0.62), "#ffd166", 16));
    if (!this.stage.calm) this.after(3.3, () => this.wave());
  }

  /** Where today's memo is lying, or null without one. */
  private memoAt(): THREE.Vector3 | null {
    const { memo, visit } = this.game.state;
    if (!memo || visit || this.film) return null;
    const bird = memo.hen === null ? undefined : this.flock.birds.get(memo.hen);
    return bird ? this.flock.headOf(bird).add(new THREE.Vector3(0, 0.75, 0)) : TRAY.clone();
  }

  /** Show the player something in the office, then give them their own view back. */
  glance(id: AssetId): void {
    if (this.game.state.visit) return;
    const at = this.office.assetPosition(id);
    this.stage.setShot({ x: at.x, z: at.z + 2.5, distance: 27 });
    const mine = ++this.glances;
    this.after(1.8, () => mine === this.glances && !this.game.state.visit && this.stage.setShot(null));
  }

  private onVisit(stage: string): void {
    const v = this.game.state.visit;
    if (!v) return;
    this.breaks.over();
    if (stage === "arrive" || stage === "wait" || stage === "nobody") {
      this.eggs.golden = null;
      for (const bird of this.flock.birds.values()) bird.asleep = false;
      this.stage.setShot(stage === "wait" ? { x: 1.2, z: 8.2, distance: 21 } : { x: -2.2, z: 9.4, distance: 32 });
    }
    if (stage === "count") {
      const n = Math.min(30, Math.ceil((v.paid / v.quota) * 30));
      for (let i = 0; i < n; i++) {
        this.after((i * (VISIT.count - 0.9)) / 30, () => {
          const to = new THREE.Vector3(TRUCK_PARK_X - 2.1 + Math.sin(i * 9), 1.65, ROAD_Z + Math.cos(i * 5) * 0.65);
          this.eggs.fly(this.eggs.mouth.setY(HOPPER.floor + 1), to, { seconds: 0.7, height: 2.4 });
          this.after(0.7, () => this.eggs.loaded++);
        });
      }
    }
    // Aim low, so the desks and the farmer sit above the dialog.
    if (stage === "choose") {
      const big = this.game.state.pods > 2;
      const { stacked, shape } = this.stage;
      // On a phone or a tablet the dialog leaves only a strip at the top. It goes to the hens.
      if (stacked) this.stage.setShot(big ? { x: 0, z: 4, distance: 60 } : { x: -1.5, z: 7.5, distance: 40 });
      else if (shape > 0.6 && shape < 1.1) this.stage.setShot(big ? { x: 4.5, z: 18.5, distance: 54 } : { x: 3, z: 15.5, distance: 42 });
      else this.stage.setShot({ x: 1.6, z: 12.6, distance: big ? 50 : 40 });
    }
    if (stage === "load") {
      const kerb = { x: -1.6, z: 8.6, distance: 34 };
      // Start with the hens getting up, who may be at the far end, and go out with them.
      let x = 0;
      let z = 0;
      for (const hen of v.taken) {
        x += seat(hen.desk).x / v.taken.length;
        z += seat(hen.desk).z / v.taken.length;
      }
      if (this.game.state.pods > 2 && !this.stage.calm) {
        this.stage.setShot({ x: x * 0.8, z: z + 3, distance: 40 });
        this.after(v.left * 0.32, () => this.game.state.visit?.stage === "load" && this.stage.setShot(kerb));
      } else this.stage.setShot(kerb);
      this.marchOut(v.taken, v.left);
    }
    if (stage === "leave") {
      this.stage.setShot({ x: 0.5, z: 10.4, distance: 34 });
      if (v.shortfall === 0 && !this.stage.calm) this.wave();
    }
  }

  /** Everybody still has a desk. It goes round the room from the street end. */
  private wave(): void {
    for (const hen of this.game.state.hens) {
      const at = seat(hen.desk);
      this.after(0.35 + (DOOR.z - at.z) * 0.07 + (at.x - PLAN.west) * 0.025, () => this.flock.bump(hen.id, true));
    }
  }

  private marchOut(taken: Hen[], seconds: number): void {
    const gap = Math.min(0.4, (seconds * 0.45) / Math.max(1, taken.length));
    const line: { bird: Bird; desk: number }[] = [];
    const moving = this.game.state.moving !== null;
    const big = moving ? BIGGER : 1;
    // He has to have driven off by the end of moving day, and not a moment later.
    if (moving) seconds -= 3.4;
    for (const { id, desk } of taken) {
      const bird = this.flock.birds.get(id);
      if (!bird) continue;
      this.office.vacated.add(desk);
      line.push({ bird, desk });
    }
    const rear = TRUCK_PARK_X - (TRUCK_PARK_X - TRUCK_REAR.x) * big;
    const truck = [new THREE.Vector3(rear - 0.9, 0, 12.4), new THREE.Vector3(rear, 0, TRUCK_REAR.z)];
    this.flock.march(line, truck, seconds - 0.7, gap, moving, (bird, i) => {
      const slot = { x: (-1.1 - (i % 5) * 0.52) * big, y: 1.41 * big + Math.floor(i / 15) * 0.55, z: ((Math.floor(i / 5) % 3) - 1) * 0.72 * big };
      this.riders.push({ bird, ...slot });
      bird.yaw = -Math.PI / 2 + Math.sin(i * 4) * 0.8;
      bird.hopV = 2.4;
      this.bits.burst(new THREE.Vector3(TRUCK_PARK_X + slot.x, 2.1, ROAD_Z), HEN_COLORS[bird.rank]!, 9);
    });
  }

  private after(seconds: number, run: () => void): void {
    this.later.push({ at: this.time + seconds, run });
  }

  /** The time of day the office should be showing, as the stage counts it. */
  get hour(): number {
    if (this.film) return this.film.hour;
    const { visit, clock } = this.game.state;
    // At noon he is in and out in broad daylight.
    return visit && clock === 0 ? (visit.stage === "arrive" ? 1.06 : 1.25) : 1 - clock / DAY_SECONDS;
  }

  /** The target is in the tank: a little fuss over it. */
  /** Nobody here had got that far before, so her department has something to say about it. */
  private applaud(hen: Hen): void {
    const at = this.flock.headOf(this.flock.birds.get(hen.id)!).clone();
    this.after(0.12, () => this.bits.burst(at.clone(), "#ffd166", 20));
    if (this.stage.calm) return;
    const near = this.game.state.hens.filter((h) => h !== hen && h.nap <= 0 && podOf(h) === podOf(hen));
    near.forEach((h, i) => {
      for (const again of [0, 0.34]) this.after(0.2 + again + i * 0.05, () => this.flock.bump(h.id, true));
    });
  }

  cheer(): void {
    const top = new THREE.Vector3(HOPPER.x, HOPPER.top, HOPPER.z);
    for (const [wait, color, n] of [[0, "#f7b92e", 26], [0.16, "#fbf6ea", 18], [0.34, "#ffd166", 22]] as const) {
      this.after(wait, () => this.bits.burst(top.clone(), color, n));
    }
  }

  update(dt: number): void {
    this.time += dt;
    const s = this.game.state;
    const ready = this.later.filter((l) => l.at <= this.time);
    this.later = this.later.filter((l) => l.at > this.time);
    for (const l of ready) l.run();

    const hour = this.hour;
    this.stage.update(dt, hour);
    this.office.setClock(hour);
    setGlow(0.75 + this.stage.lamps * 0.5);
    this.city.update(this.stage.lamps, this.film !== null);

    const looks: DeskLook[] = [];
    const morning = !s.visit && s.clock > NOON;
    for (const hen of s.hens) {
      const pod = podOf(hen);
      const quiet = morning && s.quiet.includes(pod);
      const bird = this.flock.birds.get(hen.id);
      if (bird) {
        bird.quiet = quiet;
        bird.misses = this.office.vacated.has(hen.desk ^ 1) ? (hen.desk % 2 ? -1 : 1) : 0;
      }
      looks[hen.desk] = {
        // Nothing gets done in a quiet department, and less in one that let a call go.
        screen: s.visit || quiet || s.today.stop > 0 ? "off" : hen.nap > 0 || s.slow[pod]! > 0 ? "nap" : "on",
        settled: hen.dawnRank >= 0,
        // Whoever it was sat beside her.
        keeps: hen.keeps === null ? undefined : hen.desk ^ 1,
        ringing: s.calls.some((c) => c.hen === hen.id),
      };
    }
    this.office.update(dt, looks, this.stage.lamps, s.phone > 0);
    this.office.polisher?.update(dt, this.eggs.golden, s.golden);
    const due = this.game.due;
    const at = dueAt(this.game);
    const left = due.amount - Math.floor(s.eggs);
    if (this.film?.sign) this.office.setDue(...this.film.sign);
    else if (s.truck) this.office.setDue("Due at 5:00", "Nothing");
    else if (s.visit?.stage === "gone" || s.moving) this.office.setDue("Moving today", "All out");
    else if (s.visit) this.office.setDue(s.visit.shortfall > 0 ? "Short by" : "Paid in full", s.visit.shortfall > 0 ? eggText(s.visit.shortfall) : eggText(s.visit.quota));
    else this.office.setDue(left > 0 ? `Still to lay by ${at}` : `Ready for ${at}`, left > 0 ? eggText(left) : "All in");
    if (this.game.has("wall")) {
      const best = s.hens.reduce((a, b) => (b.laid > a.laid ? b : a));
      this.office.setStar(best.name, HEN_COLORS[best.rank]!);
    }
    if (this.game.has("wallboard")) {
      const top = this.game.atTheTop;
      this.office.setWallboard("At the top", `${top} of ${s.hens.length}`, "Everybody lays", `+${Math.round(top * WALLBOARD_BONUS * 100)}%`, "Eggs a second", eggText(this.game.rate));
    }

    const near = s.visit ? (s.visit.shortfall > 0 && s.visit.stage !== "leave" ? 1 : 0) : s.truck ? 0 : THREE.MathUtils.clamp(1 - due.left / TRUCK_SEEN, 0, 1);
    const short = s.visit ? 1 : this.game.projected < due.amount ? 1 : 0;
    this.flock.dread += (near * short - this.flock.dread) * Math.min(1, dt * 2);

    // The film leaves this out: it has no player to choose.
    const choosing = !this.film && s.visit?.stage === "choose";
    this.flock.marked = choosing ? new Set(s.visit!.picked) : null;
    const his = choosing ? s.visit!.picked : !this.film && s.visit?.stage === "load" ? s.visit.taken.map((h) => h.id) : [];

    this.farmer.update(dt, { left: due.left, visit: s.visit, moving: s.moving !== null, yours: s.truck }, this.stage.lamps);
    this.flock.watching = this.leavers();
    // Out of his way.
    if (this.going && s.visit) this.going.speed = Math.max(this.going.speed, 7.5);
    this.flock.party = s.today.stop > 0 && !s.visit && !this.film;
    this.cake.update(dt);
    const busy = this.film !== null || this.stage.calm || s.visit !== null || s.moving !== null || short > 0 || s.today.stop > 0;
    this.breaks.update(dt, this.game, busy ? 0 : s.truck ? Infinity : due.left);
    const truck = this.farmer.truck.position;
    for (const r of this.riders) r.bird.pos.set(truck.x + r.x, truck.y + r.y, truck.z + r.z);
    this.flock.update(dt);

    this.tubes.update(dt);
    this.eggs.update(dt, (s.eggs / Math.max(1, due.amount)) * HOPPER_LINE, this.farmer.truck);
    if ((this.snoreWait -= dt) <= 0) {
      this.snoreWait = 0.75;
      for (const bird of this.flock.birds.values()) if (bird.asleep && bird.mode === "sit") this.bits.snore(this.flock.headOf(bird, TMP));
    }
    const over = new Map<number, THREE.Vector3>();
    for (const id of his) {
      const bird = this.flock.birds.get(id);
      if (bird && bird.mode !== "truck") over.set(id, this.flock.headOf(bird).add(RING_OVER));
    }
    this.bits.hang(over, dt);
    const ringing: THREE.Vector3[] = [];
    for (const call of s.calls) {
      const bird = this.flock.birds.get(call.hen);
      if (bird) ringing.push(this.flock.headOf(bird));
    }
    this.bits.ring(ringing, this.time, 40 / this.stage.pixelsPerUnit);
    this.bits.memo(this.memoAt(), this.time, 40 / this.stage.pixelsPerUnit);
    this.spot.visible = this.aim !== null;
    if (this.aim !== null) this.spot.position.set(seat(this.aim).x, 0.77, seat(this.aim).z + 0.3);
    // As easy to spot across six departments as it would be in one.
    this.bits.halo(this.eggs.golden, this.time, 47 / this.stage.pixelsPerUnit);
    this.bits.update(dt);
  }

  /** Whereabouts they are, on their way out, or null if nobody is. */
  private leavers(): THREE.Vector3 | null {
    const { visit } = this.game.state;
    // Until she is round the corner.
    if (!visit && this.going && this.going.pos.x > BLOCK.west + 2) return this.going.pos;
    if (this.film || !visit?.taken.length || (visit.stage !== "load" && visit.stage !== "leave")) return null;
    const to = new THREE.Vector3();
    let n = 0;
    for (const { id } of visit.taken) {
      const bird = this.flock.birds.get(id);
      if (bird?.mode !== "walk") continue;
      to.add(bird.pos);
      n++;
    }
    if (n) to.divideScalar(n);
    else to.copy(this.farmer.truck.position);
    return this.flock.watching ? this.flock.watching.clone().lerp(to, 0.12) : to;
  }

  /** What is under the pointer? Generous, so small birds are easy to hit. */
  pick(x: number, y: number): Target | null {
    const s = this.game.state;
    if (s.visit && s.visit.stage !== "choose") return null;
    const unit = this.stage.pixelsPerUnit;
    let best: Target | null = null;
    let score = 1;
    const consider = (p: THREE.Vector3, reach: number, target: Target) => {
      const at = this.stage.project(p);
      const d = Math.hypot(at.x - x, at.y - y) / reach;
      if (d < score) {
        score = d;
        best = target;
      }
    };
    for (const hen of s.manager ? [...s.hens, s.manager] : s.hens) {
      const bird = this.flock.birds.get(hen.id);
      // A ringing telephone is urgent, so it is also easier to hit.
      const size = s.calls.some((c) => c.hen === hen.id) ? Math.max(34, unit * 0.85) : Math.max(24, unit * 0.62);
      if (bird) consider(this.flock.headOf(bird, TMP).setY(TMP.y - 0.1), size, { kind: "hen", id: hen.id });
    }
    const memo = this.memoAt();
    if (memo) consider(memo, Math.max(30, unit * 0.6), { kind: "memo" });
    if (this.eggs.golden) consider(TMP.copy(this.eggs.golden).setY(0.5), Math.max(44, unit * 0.9), { kind: "golden" });
    if (s.phone > 0) consider(this.office.assetPosition("phone", 1.1), Math.max(48, unit * 1.1), { kind: "phone" });
    return best;
  }

  /** The desk nearest the pointer, or null if none is near. */
  pickDesk(x: number, y: number): number | null {
    let best: number | null = null;
    let score = Math.max(46, this.stage.pixelsPerUnit * 1.5);
    for (let desk = 0; desk < this.game.desks; desk++) {
      const at = this.stage.project(TMP.set(seat(desk).x, 0.6, seat(desk).z + 0.3));
      const d = Math.hypot(at.x - x, at.y - y);
      if (d < score) {
        score = d;
        best = desk;
      }
    }
    return best;
  }

  /** Where to put a hen's name tag, in CSS pixels. */
  tagPosition(id: number): { x: number; y: number } | null {
    const bird = this.flock.birds.get(id);
    if (!bird) return null;
    const p = this.flock.headOf(bird, TMP);
    p.y += 0.55;
    return this.stage.project(p);
  }
}
