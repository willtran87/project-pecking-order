import "@fontsource/caprasimo";
import "@fontsource/barlow-semi-condensed/500.css";
import "@fontsource/barlow-semi-condensed/600.css";
import "./ui/style.css";

import { Sound } from "./audio.ts";
import * as store from "./save.ts";
import { ColdOpen } from "./scene/coldopen.ts";
import { ASIDE, FULL, Frames, STILL } from "./scene/frames.ts";
import { Kit } from "./scene/kit.ts";
import { TRUCK_SEEN } from "./scene/farmer.ts";
import { Front } from "./scene/front.ts";
import { Stage } from "./scene/stage.ts";
import { World } from "./scene/world.ts";
import { AWAY_MIN_SECONDS, DAY_SECONDS } from "./sim/balance.ts";
import { Game } from "./sim/game.ts";
import { eggs } from "./sim/offers.ts";
import { MABEL, yesterday } from "./sim/yesterday.ts";
import { Curtain } from "./ui/curtain.ts";
import { Hud, clockTime } from "./ui/hud.ts";
import { Menu } from "./ui/menu.ts";
import { pausePage, titlePage, type Desk } from "./ui/pages.ts";
import { loadPictures } from "./ui/pictures.ts";

const canvas = document.querySelector<HTMLCanvasElement>("#stage")!;

async function boot(): Promise<void> {
  // Development only: ?coldopen plays the opening again and leaves the save alone.
  const rehearsal = import.meta.env.DEV && new URLSearchParams(location.search).has("coldopen");
  const saved = rehearsal ? null : store.load();
  let game = saved?.game ?? new Game(undefined, Date.now());
  const straightIn = saved !== null && store.resuming();
  const curtain = new Curtain();
  const menu = new Menu();
  const sound = new Sound(store.isMuted());
  const settings = store.loadSettings();
  sound.volume(settings.music, settings.effects);
  sound.load();
  loadPictures();

  const stage = new Stage(canvas);
  const [kit] = await Promise.all([
    Kit.load(`${import.meta.env.BASE_URL}models/kit.glb`),
    // Signs are drawn on canvases, which do not wait for fonts by themselves.
    document.fonts.load("40px Caprasimo"),
    document.fonts.load("600 40px 'Barlow Semi Condensed'"),
    document.fonts.load("500 40px 'Barlow Semi Condensed'"),
  ]);
  const world = new World(stage, kit, game);
  stage.warm();
  /** False on the title screen and during the film. */
  let playing = false;
  let paused = false;
  // Day 1 holds at 9:00 until the player taps Mabel, even across a reload.
  let waiting = game.state.day === 1 && game.state.clock === DAY_SECONDS;
  /** There is an office to go back to. */
  let open = saved !== null;
  /** The last day the target was met before 5:00. */
  let metOn = 0;
  /** When the player last left it. The flock works on, slowly, until they are back. */
  let leftAt = Date.now() - (saved?.away ?? 0) * 1000;

  const hud = new Hud(game, {
    buy: (offer) => {
      if (!offer.buy()) sound.refuse();
    },
    look: (id) => world.glance(id),
    wakeOne: () => {
      const sleeper = game.state.hens.find((h) => h.nap > 0);
      if (sleeper) poke(sleeper.id);
    },
    answerPhone: () => game.answerPhone(),
    catchGolden: () => game.catchGolden(),
    handOver: (ids) => game.handOver(ids),
    pause: () => pause(true),
    inset: (right, bottom) => stage.setInset(right, bottom),
  });

  // ---- Title screen, film, office, pause ------------------------------------

  const front = new Front(stage, world);
  let film: ColdOpen | null = null;

  const desk: Desk = {
    menu,
    settings,
    office: () => {
      if (!open) return null;
      const s = game.state;
      return { day: s.day, time: s.visit ? "5:00" : clockTime(s.clock), hens: s.hens.length, held: s.eggs, quota: s.visit?.quota ?? s.quota };
    },
    enter: () => enter(1.7),
    open: () => void curtain.change(openOffice),
    watch: () => void curtain.change(() => roll(new Game(undefined, Date.now()), () => void curtain.change(home))),
    resume: () => pause(false),
    goHome: () => {
      if (!leaving) store.save(game);
      leftAt = Date.now();
      void curtain.change(home);
    },
    apply: () => {
      sound.volume(settings.music, settings.effects);
      store.saveSettings(settings);
    },
    applyPicture: () => {
      // Asking for a picture is also asking for another try at it.
      store.saveHabit(null);
      stage.setPicture(settings.picture);
      store.saveSettings(settings);
    },
    muted: () => sound.muted,
    mute: (on) => {
      sound.mute(on);
      store.setMuted(on);
    },
  };
  stage.setPicture(settings.picture, store.loadHabit());
  menu.felt = (kind) => sound.key(kind === "press" ? 0.09 : 0.03);

  function met(): boolean {
    const { visit, eggs: held, quota } = game.state;
    return !visit && held >= quota;
  }

  /** The title screen, with the player's own office behind it. */
  function home(): void {
    playing = paused = stage.veiled = false;
    sound.hush(false);
    hover = news = null;
    curtain.cut();
    curtain.dismissMabel();
    curtain.controls(false);
    // Before the first office there is only yesterday's.
    if (open) front.show(game);
    else front.show(yesterday(), 0.74);
    menu.show("title", titlePage(desk));
  }

  /** Into the office, where the player left it. */
  function enter(sweep: number): void {
    menu.close();
    front.leave(sweep);
    hud.setGame(game);
    curtain.controls(true);
    playing = true;
    // It was met before they left, so they have had their fuss.
    metOn = met() ? game.state.day : 0;
    if (waiting) holdForMabel();
    else welcomeBack((Date.now() - leftAt) / 1000);
  }

  /** A new office, which starts with how the last one ended. */
  function openOffice(): void {
    if (!rehearsal) store.clear();
    game = new Game(undefined, Date.now());
    // The one the film watches her lay.
    game.hen(MABEL)!.laid = 1;
    waiting = true;
    roll(game, () => {
      open = true;
      enter(0);
    });
  }

  function roll(today: Game, after: () => void): void {
    menu.close();
    front.leave();
    film = new ColdOpen(stage, world, sound, curtain, today, () => {
      film = null;
      curtain.cut();
      after();
    });
    curtain.rolling(() => film?.finish());
    film.play();
  }

  function pause(on: boolean): void {
    if (!playing || paused === on) return;
    paused = stage.veiled = on;
    sound.hush(on);
    if (on) {
      hover = null;
      hud.nameTag(null, null);
      menu.show("pause", pausePage(desk));
    } else menu.close();
  }

  function holdForMabel(): void {
    // She looks up at the player until they tap her.
    world.flock.birds.get(MABEL)!.cue = { nod: -0.2, turn: 0.6 };
    curtain.waitForMabel(() => startTheDay());
    curtain.overMabel(world.tagPosition(MABEL));
  }

  function startTheDay(): void {
    if (!waiting) return;
    waiting = false;
    world.flock.birds.get(MABEL)!.cue = null;
    curtain.started();
    sound.start();
    poke(MABEL);
  }

  document.addEventListener("fullscreenchange", () => menu.refresh());

  // Browsers allow sound only after a tap or a key.
  addEventListener("pointerdown", () => sound.start(), { passive: true });
  addEventListener("keydown", () => sound.start());

  // ---- Hands on -----------------------------------------------------------

  function poke(id: number): void {
    const before = game.state.eggs;
    if (!game.poke(id)) return;
    const at = world.tagPosition(id);
    if (at) hud.floater(at.x, at.y + 10, game.state.eggs - before);
  }

  let hover: number | null = null;
  /** Whoever has just been hired or promoted, with her name over her for a moment. */
  let news: { id: number; words: string; left: number } | null = null;
  stage.tapped = (x, y) => {
    if (!playing) return;
    const target = world.pick(x, y);
    if (waiting) {
      if (target?.kind === "hen" && target.id === MABEL) startTheDay();
    } else if (target?.kind === "hen") {
      hover = target.id;
      if (game.state.visit) hud.toggle(target.id);
      else poke(target.id);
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
    if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key === "Escape") {
      if (film) film.finish();
      else if (menu.open) menu.back();
      else pause(true);
    }
    if (e.key === "m" || e.key === "M") {
      desk.mute(!sound.muted);
      menu.refresh();
      if (playing && !paused) hud.toast(sound.muted ? "Sound off. Press M to turn it on." : "Sound on.");
    }
  });

  addEventListener("keydown", (e) => {
    if (!playing || paused) return;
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
  /** When the office last moved. */
  let seen = Date.now();
  function welcomeBack(seconds: number): void {
    if (waiting) return;
    const earned = game.away(seconds);
    if (earned >= 1 && seconds > 60) hud.toast(`While you were out the flock laid ${eggs(earned)} eggs. Payroll releases them after the farmer's visit.`);
  }
  /**
   * The page stops while it is hidden. It can also stop without being told, when the
   * computer sleeps or another window covers this one. Either way the flock worked on.
   */
  function catchUp(): void {
    const gap = (Date.now() - seen) / 1000;
    seen = Date.now();
    if (playing && gap > AWAY_MIN_SECONDS) welcomeBack(gap);
  }
  document.addEventListener("visibilitychange", () => {
    sound.sleep(document.hidden);
    if (!document.hidden) catchUp();
    else if (!leaving && playing) store.save(game);
  });
  // The browser took the graphics card away and gave it back. The floors and signs
  // were drawn on canvases that went with it, so open the office again from the save.
  canvas.addEventListener("webglcontextrestored", () => {
    if (!leaving && playing) {
      store.save(game);
      store.resumeNext();
    }
    leaving = true;
    location.reload();
  });
  addEventListener("pagehide", () => {
    if (!leaving && playing) store.save(game);
  });

  // ---- The loop -----------------------------------------------------------

  // Development only: ?speed=10 runs the clock faster.
  const speed = import.meta.env.DEV ? Number(new URLSearchParams(location.search).get("speed") ?? 1) : 1;
  const frames = new Frames();
  let hudWait = 0;
  let saveWait = 5;

  function tick(dt: number): void {
    if (film) return film.update(dt * speed);
    stage.settle(dt);
    if (front.on) {
      front.update(dt);
      // Only the strings. The rest of the band comes in with the player.
      return sound.mix({ ambient: 0.9, base: 0, momentum: 0, pressure: 0, review: 0 }, false, 0.6, game.state.day);
    }
    // The film has ended and the title screen is about to come up.
    if (!playing) return world.update(dt);
    if (paused) {
      // Nothing moves, but the picture behind the menu still has to be drawn.
      return world.update(0);
    }
    if (!waiting) game.step(dt * speed);
    const short = (game.state.visit?.shortfall ?? 0) > 0;
    for (const e of game.events) {
      world.on(e);
      hud.on(e);
      sound.on(e, short);
      if (e.type === "hire") news = { id: e.hen, words: "New today", left: 2.4 };
      if (e.type === "promote") news = { id: e.hen, words: "Just promoted", left: 2 };
      if (e.type === "visit") news = null;
    }
    game.events.length = 0;
    // Once a day, when the tank first holds what he wants.
    if (metOn !== game.state.day && met()) {
      metOn = game.state.day;
      world.cheer();
      hud.cheer();
      sound.enough();
    }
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
    if (news && (news.left -= dt) <= 0) news = null;
    const about = hud.pointed ?? hover ?? news?.id;
    const hen = about === undefined ? undefined : game.hen(about);
    const words = news?.id === about ? news?.words : hen && game.state.visit ? `Covers ${eggs(game.covers(hen))}` : "";
    hud.nameTag(hen ?? null, hen ? world.tagPosition(hen.id) : null, words);
    if (waiting) curtain.overMabel(world.tagPosition(MABEL));
    if (playing && !leaving && (saveWait -= dt) <= 0) {
      saveWait = 5;
      store.save(game);
    }
  }

  if (straightIn) enter(0);
  else home();

  stage.renderer.setAnimationLoop((now) => {
    catchUp();
    const rate = paused && stage.still ? STILL : document.hasFocus() ? FULL : ASIDE;
    // An emptied canvas cannot wait for its turn.
    const gap = frames.next(now, stage.stale ? Infinity : rate);
    if (gap === null) return;
    // A long gap is time away, and catchUp has paid for it. Shorter hitches
    // still count in full, so a slow machine keeps real time.
    tick(gap > AWAY_MIN_SECONDS ? 0 : gap);
    stage.render();
    // Only frames drawn as fast as they come say anything about the machine.
    const habit = rate === FULL ? stage.pace(gap) : null;
    if (habit) store.saveHabit(habit);
  });

  if (import.meta.env.DEV) {
    Object.assign(window, { dev: { game: () => game, film: () => film, front, menu, desk, stage, world, hud, sound, tick, render: () => stage.render() } });
  }
}

boot().catch((error: unknown) => {
  console.error(error);
  new Menu().failed(() => location.reload());
});
