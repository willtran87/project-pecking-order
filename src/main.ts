import "@fontsource/caprasimo";
import "@fontsource/barlow-semi-condensed/500.css";
import "@fontsource/barlow-semi-condensed/600.css";
import "./ui/style.css";

import { Sound } from "./audio.ts";
import * as store from "./save.ts";
import { ColdOpen } from "./scene/coldopen.ts";
import { Kit } from "./scene/kit.ts";
import { TRUCK_SEEN } from "./scene/farmer.ts";
import { Stage } from "./scene/stage.ts";
import { World } from "./scene/world.ts";
import { ASSETS, AWAY_MIN_SECONDS, DAY_SECONDS } from "./sim/balance.ts";
import { Game } from "./sim/game.ts";
import { eggs } from "./sim/offers.ts";
import { MABEL } from "./sim/yesterday.ts";
import { Curtain } from "./ui/curtain.ts";
import { Hud } from "./ui/hud.ts";

const canvas = document.querySelector<HTMLCanvasElement>("#stage")!;

async function boot(): Promise<void> {
  // Development only: ?coldopen plays the opening again and leaves the save alone.
  const rehearsal = import.meta.env.DEV && new URLSearchParams(location.search).has("coldopen");
  const saved = rehearsal ? null : store.load();
  let game = saved?.game ?? new Game(undefined, Date.now());
  const curtain = new Curtain();
  if (!saved) curtain.drop();
  const sound = new Sound(store.isMuted());
  sound.load();

  const stage = new Stage(canvas);
  const [kit] = await Promise.all([
    Kit.load(`${import.meta.env.BASE_URL}models/kit.glb`),
    // Signs are drawn on canvases, which do not wait for fonts by themselves.
    document.fonts.load("40px Caprasimo"),
    document.fonts.load("600 40px 'Barlow Semi Condensed'"),
    document.fonts.load("500 40px 'Barlow Semi Condensed'"),
  ]);
  const thumbs = World.thumbnails(kit, ASSETS.map((a) => a.id));
  const world = new World(stage, kit, game);
  stage.warm();
  let playing = saved !== null;
  // Day 1 holds at 9:00 until the player taps Mabel, even across a reload.
  let waiting = game.state.day === 1 && game.state.clock === DAY_SECONDS;

  const hud = new Hud(game, thumbs, sound.muted, {
    buy: (offer) => {
      if (!offer.buy()) sound.refuse();
    },
    wakeOne: () => {
      const sleeper = game.state.hens.find((h) => h.nap > 0);
      if (sleeper) poke(sleeper.id);
    },
    answerPhone: () => game.answerPhone(),
    catchGolden: () => game.catchGolden(),
    handOver: (ids) => game.handOver(ids),
    mute: (muted) => {
      sound.mute(muted);
      store.setMuted(muted);
    },
    startOver: () => {
      if (!rehearsal) store.clear();
      // Assets are only ever added to the scene, so begin again from scratch.
      game = new Game(undefined, Date.now());
      leaving = true;
      location.reload();
    },
    inset: (right, bottom) => stage.setInset(right, bottom),
  });

  // ---- The cold open, for new players ---------------------------------------

  let film: ColdOpen | null = null;
  if (saved) {
    if (waiting) holdForMabel();
  } else {
    // The one we just watched her lay.
    game.hen(MABEL)!.laid = 1;
    film = new ColdOpen(stage, world, sound, curtain, game, () => {
      film = null;
      playing = true;
      curtain.lift();
      holdForMabel();
    });
    curtain.ready(
      () => {
        sound.start();
        film?.play();
      },
      () => film?.finish(),
    );
  }

  function holdForMabel(): void {
    // She looks up at the player until they tap her.
    world.flock.birds.get(MABEL)!.cue = { nod: -0.2, turn: 0.6 };
    curtain.waitForMabel(() => startTheDay());
  }

  function startTheDay(): void {
    if (!waiting) return;
    waiting = false;
    world.flock.birds.get(MABEL)!.cue = null;
    curtain.started();
    sound.start();
    poke(MABEL);
  }

  addEventListener("pointerdown", () => playing && sound.start(), { passive: true });
  addEventListener("keydown", () => playing && sound.start());

  // ---- Hands on -----------------------------------------------------------

  function poke(id: number): void {
    const before = game.state.eggs;
    if (!game.poke(id)) return;
    const at = world.tagPosition(id);
    if (at) hud.floater(at.x, at.y + 10, game.state.eggs - before);
  }

  let hover: number | null = null;
  stage.tapped = (x, y) => {
    if (!playing) return;
    const target = world.pick(x, y);
    if (waiting) {
      if (target?.kind === "hen" && target.id === MABEL) startTheDay();
    } else if (target?.kind === "hen") {
      hover = target.id;
      poke(target.id);
    } else {
      hover = null;
      if (target?.kind === "golden") game.catchGolden();
      if (target?.kind === "phone") game.answerPhone();
    }
  };
  canvas.addEventListener("pointermove", (e) => {
    if (!playing || waiting || e.pointerType !== "mouse" || e.buttons) return;
    const target = world.pick(e.clientX, e.clientY);
    hover = target?.kind === "hen" ? target.id : null;
    canvas.classList.toggle("over", target !== null);
  });
  canvas.addEventListener("pointerleave", () => (hover = null));

  addEventListener("keydown", (e) => {
    if (e.target instanceof HTMLElement && e.target.closest("input, [role=tablist]")) return;
    const step = 1.4;
    if (e.key === "ArrowLeft") stage.nudge(-step, step * 0.7);
    else if (e.key === "ArrowRight") stage.nudge(step, -step * 0.7);
    else if (e.key === "ArrowUp") stage.nudge(-step * 0.7, -step);
    else if (e.key === "ArrowDown") stage.nudge(step * 0.7, step);
    else if (e.key === "+" || e.key === "=") stage.nudge(0, 0, -0.1);
    else if (e.key === "-") stage.nudge(0, 0, 0.1);
  });

  // ---- Coming and going ---------------------------------------------------

  let leaving = rehearsal;
  let hiddenAt = 0;
  function welcomeBack(seconds: number): void {
    if (waiting) return;
    const earned = game.away(seconds);
    if (earned >= 1 && seconds > 60) hud.toast(`While you were out the flock laid ${eggs(earned)} eggs. Payroll releases them after the farmer's visit.`);
  }
  if (saved) welcomeBack(saved.away);
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) {
      hiddenAt = Date.now();
      sound.sleep(true);
      if (!leaving && playing) store.save(game);
    } else {
      sound.sleep(false);
      if (hiddenAt && playing) welcomeBack((Date.now() - hiddenAt) / 1000);
      hiddenAt = 0;
      last = performance.now();
    }
  });
  // The browser took the graphics card away and gave it back. The floors and signs
  // were drawn on canvases that went with it, so open the office again from the save.
  canvas.addEventListener("webglcontextrestored", () => {
    if (!leaving && playing) store.save(game);
    leaving = true;
    location.reload();
  });
  addEventListener("pagehide", () => {
    if (!leaving && playing) store.save(game);
  });

  // ---- The loop -----------------------------------------------------------

  // Development only: ?speed=10 runs the clock faster.
  const speed = import.meta.env.DEV ? Number(new URLSearchParams(location.search).get("speed") ?? 1) : 1;
  let last = performance.now();
  let hudWait = 0;
  let saveWait = 5;

  function tick(dt: number): void {
    if (film) return film.update(dt * speed);
    if (playing && !waiting) game.step(dt * speed);
    const short = (game.state.visit?.shortfall ?? 0) > 0;
    for (const e of game.events) {
      world.on(e);
      hud.on(e);
      sound.on(e, short);
    }
    game.events.length = 0;
    world.update(Math.min(dt, 0.1) * Math.max(1, Math.min(speed, 4)));

    if ((hudWait -= dt) <= 0) {
      hudWait = 0.1;
      hud.update();
      const s = game.state;
      const late = s.visit ? (short ? 1 : 0) : game.projected < s.quota ? Math.max(0, 1 - s.clock / (TRUCK_SEEN * 1.6)) : 0;
      sound.mix(
        s.visit
          ? { ambient: 0.4, base: 0, momentum: 0, pressure: short ? 0.7 : 0, review: 1 }
          : { ambient: 0.7, base: 0.9, momentum: Math.min(0.7, s.hens.length / 30), pressure: late, review: 0 },
        s.phone > 0,
        0.6,
        s.day,
      );
    }
    const hen = hover === null ? undefined : game.hen(hover);
    hud.nameTag(hen ?? null, hen ? world.tagPosition(hen.id) : null);
    if (waiting) curtain.overMabel(world.tagPosition(MABEL));
    if (playing && !leaving && (saveWait -= dt) <= 0) {
      saveWait = 5;
      store.save(game);
    }
  }

  stage.renderer.setAnimationLoop(() => {
    const now = performance.now();
    const gap = (now - last) / 1000;
    last = now;
    // A long gap means the tab was asleep; visibilitychange has dealt with it.
    // Shorter hitches still count in full, so a slow machine keeps real time.
    tick(gap > AWAY_MIN_SECONDS ? 0 : gap);
    stage.render();
    if (!document.hidden) stage.pace(gap);
  });

  if (import.meta.env.DEV) {
    Object.assign(window, { dev: { game: () => game, film: () => film, stage, world, hud, sound, tick, render: () => stage.render() } });
  }
}

boot().catch((error: unknown) => {
  console.error(error);
  const button = document.querySelector<HTMLButtonElement>(".gate .open")!;
  document.querySelector<HTMLElement>(".gate")!.hidden = false;
  button.disabled = false;
  button.textContent = "The office did not load. Try again";
  button.addEventListener("click", () => location.reload());
});
