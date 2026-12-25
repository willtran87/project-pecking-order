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
import { NoGraphics, Stage } from "./scene/stage.ts";
import { World } from "./scene/world.ts";
import { AWAY_MIN_SECONDS, DAY_SECONDS } from "./sim/balance.ts";
import { won } from "./sim/awards.ts";
import { Game, type GameEvent, type Hen } from "./sim/game.ts";
import { clockTime, eggs } from "./sim/offers.ts";
import { traitOf } from "./sim/traits.ts";
import { MABEL, yesterday } from "./sim/yesterday.ts";
import { Curtain } from "./ui/curtain.ts";
import { awardsPage, held } from "./ui/awards.ts";
import { awayHeading, heading } from "./ui/heading.ts";
import { Hud } from "./ui/hud.ts";
import { Menu, type Board, type Page } from "./ui/menu.ts";
import { choose, download } from "./ui/files.ts";
import { memoPage } from "./ui/memo.ts";
import { badFilePage, brokenPage, elsewherePage, newerPage, noGraphicsPage, notLoadedPage, pausePage, replacePage, titlePage, type Desk } from "./ui/pages.ts";
import { about, arrivalPage, cardPage, companyPage, endPage, managerPage, movePage, peoplePage, reportPage, type Floor } from "./ui/people.ts";
import { Pad } from "./ui/pad.ts";
import { loadPictures } from "./ui/pictures.ts";

const canvas = document.querySelector<HTMLCanvasElement>("#stage")!;
const NAME = document.title;
const reload = () => location.reload();

/** The office this browser has, to a file. Null if it has none. */
function rescue(): (() => void) | null {
  const text = store.asSaved();
  return text === null ? null : () => download("pecking-order.json", text);
}

/** What to show when the game has broken, and what can be done about it. */
function broken(): Page {
  const day = store.spareDay();
  const instead = (by: "spare" | "nothing") => () => {
    store.replaceBroken(by);
    reload();
  };
  const ways = store.brokeAgain() ? { spare: day === null ? null : { day, open: instead("spare") }, fresh: instead("nothing") } : null;
  return brokenPage(() => {
    store.resumeNext();
    reload();
  }, rescue(), ways);
}

/** Everything the game is made of is here, so whatever fails from now on is not the connection. */
let arrived = false;

async function boot(): Promise<void> {
  // Development only: ?coldopen plays the opening again and leaves the save alone.
  const rehearsal = import.meta.env.DEV && new URLSearchParams(location.search).has("coldopen");
  const found = rehearsal ? null : store.load();
  const menu = new Menu();
  if (found === "newer") return menu.alone(newerPage(reload));
  const saved = found === "unreadable" ? null : found;
  let game = saved?.office.game ?? new Game(undefined, Date.now());
  /** Something to tell the player on the title screen, until they have been in. */
  let news = "";
  if (found === "unreadable") news = "Your saved office could not be read. If you have it in a file, you can open that instead.";
  if (saved?.fromBackup) news = "Your last save was damaged. This is the copy from the day before.";
  const straightIn = store.resuming() && saved !== null && !news;
  const curtain = new Curtain();
  const sound = new Sound(store.isMuted());
  const settings = store.loadSettings();
  const sizeText = () => document.documentElement.style.setProperty("--text", String(store.TEXT_SIZES[settings.text]));
  sizeText();
  const still = matchMedia("(prefers-reduced-motion: reduce)");
  const isCalm = () => settings.motion === "less" || (settings.motion === "auto" && still.matches);
  document.documentElement.toggleAttribute("data-calm", isCalm());
  sound.volume(settings.music, settings.effects);
  sound.load();
  loadPictures();

  const stage = new Stage(canvas);
  const calmDown = () => {
    stage.calm = isCalm();
    document.documentElement.toggleAttribute("data-calm", stage.calm);
  };
  calmDown();
  still.addEventListener("change", calmDown);
  const [kit] = await Promise.all([
    Kit.load(`${import.meta.env.BASE_URL}models/kit.glb?${__KIT__.mark}`, (bytes) => menu.loading(bytes / __KIT__.bytes)),
    // Signs are drawn on canvases, which do not wait for fonts by themselves.
    document.fonts.load("40px Caprasimo"),
    document.fonts.load("600 40px 'Barlow Semi Condensed'"),
    document.fonts.load("500 40px 'Barlow Semi Condensed'"),
  ]);
  arrived = true;
  const world = new World(stage, kit, game);
  world.breaks.heard = (what) => sound.idle(what);
  stage.warm();
  /** False on the title screen and during the film. */
  let playing = false;
  let paused = false;
  // Day 1 holds at 9:00 until the player taps Mabel, even across a reload.
  const unopened = (g: Game) => g.state.day === 1 && g.state.clock === DAY_SECONDS;
  let waiting = unopened(game);
  /** There is an office to go back to. */
  let open = saved !== null;
  /** The last visit whose eggs were ready before he came. */
  let metFor = "";
  /** The hen the player is finding a desk for. */
  let seating: number | null = null;
  /** When the player last left it. The flock works on, slowly, until they are back. */
  let leftAt = saved?.office.at ?? Date.now();
  let awards = store.loadAwards();
  /** What has happened since anybody last thought about awards. */
  const heard = new Set<GameEvent["type"]>();
  /** They have been thought about since the player came in. */
  let reviewed = false;

  const hud = new Hud(game, {
    buy: (offer) => {
      if (!offer.buy()) sound.refuse();
    },
    look: (id) => world.glance(id),
    ask: (question) => {
      const pages = { manager: managerPage, move: movePage, people: peoplePage, company: companyPage, awards: () => awardsPage(awards, floor.leave) };
      openBoard(() => pages[question](floor));
    },
    wakeOne: () => {
      const sleeper = game.state.hens.find((h) => h.nap > 0);
      if (sleeper) poke(sleeper.id);
    },
    answerPhone: () => game.answerPhone(),
    takeCall: () => {
      const call = game.state.calls[0];
      if (call) poke(call.hen);
    },
    readMemo: () => readMemo(),
    stopSeating: () => seat(null),
    letItGo: () => game.askHimToLetGo(),
    catchGolden: () => game.catchGolden(),
    handOver: (ids) => game.handOver(ids),
    learnedHolding: () => store.learnedHolding(),
    pause: () => pause(true),
    inset: (right, bottom) => stage.setInset(right, bottom),
  });

  hud.awards = held(awards);
  hud.knowsHolding = store.knowsHolding();

  // ---- Title screen, film, office, pause ------------------------------------

  const front = new Front(stage, world);
  let film: ColdOpen | null = null;

  const desk: Desk = {
    menu,
    settings,
    office: () => {
      if (!open) return null;
      const s = game.state;
      return {
        place: game.place.name, day: s.day, time: clockTime(s.clock), hens: s.hens.length + (s.manager ? 1 : 0),
        held: s.eggs, quota: game.due.amount, past: s.company.past.length, free: s.truck || s.moving !== null,
      };
    },
    enter: () => enter(1.7),
    open: () => void curtain.change(openOffice),
    watch: () => void curtain.change(() => roll(new Game(undefined, Date.now()), () => void curtain.change(home))),
    resume: () => pause(false),
    goHome: () => {
      if (!keep()) return;
      leftAt = Date.now();
      void curtain.change(home);
    },
    saveFile: () => download(`pecking-order-${game.state.company.office ? `office-${game.state.company.office + 1}-` : ""}day-${game.state.day}.json`, store.write(game, playing ? Date.now() : leftAt, awards)),
    awards: () => awards,
    openFile: () => void openFile(),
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
    applyText: () => {
      sizeText();
      hud.resized();
      store.saveSettings(settings);
    },
    applyMotion: () => {
      calmDown();
      store.saveSettings(settings);
    },
    muted: () => sound.muted,
    pad: () => pad.names,
    mute: (on) => {
      sound.mute(on);
      store.setMuted(on);
    },
  };
  const floor: Floor = {
    menu,
    game: () => game,
    leave: () => closeBoard(),
    point: (id) => {
      closeBoard();
      seat(id);
    },
    answer: (yes) => {
      closeBoard();
      if (!game.answerMemo(yes)) sound.refuse();
    },
    moveOut: (keep, policy) => {
      closeBoard();
      if (!game.moveOut(keep, policy)) sound.refuse();
    },
    saveFile: desk.saveFile,
  };
  stage.setPicture(settings.picture, store.loadHabit());
  menu.felt = (kind) => sound.key(kind === "press" ? 0.09 : 0.03);

  function met(): boolean {
    const { visit, truck, eggs: held } = game.state;
    return !visit && !truck && held >= game.due.amount;
  }

  /** Which of his visits is next. Some offices get two a day. */
  const nextVisit = () => `${game.state.day}${game.due.noon ? " noon" : ""}`;

  /** The title screen, with the player's own office behind it. */
  function home(): void {
    playing = paused = stage.veiled = false;
    sound.hush(false);
    hover = fresh = null;
    seat(null);
    curtain.cut();
    curtain.dismissMabel();
    curtain.controls(false);
    retitle();
    // Before the first office there is only yesterday's.
    if (open) front.show(game);
    else front.show(yesterday(), 0.74);
    menu.show("title", titlePage(desk, news));
  }

  /** Into the office, where the player left it. */
  function enter(sweep: number): void {
    if (!leaving && !store.isOurs()) return stepAside();
    news = "";
    menu.close();
    front.leave(sweep);
    hud.setGame(game);
    curtain.controls(true);
    playing = true;
    reviewed = false;
    heard.clear();
    // It was met before they left, so they have had their fuss.
    metFor = met() ? nextVisit() : "";
    if (waiting) firstMorning();
    else welcomeBack((Date.now() - leftAt) / 1000);
    // At once, so that any other tab with this office knows it is here now.
    keep();
  }

  /** A new office, which starts with how the last one ended. */
  function openOffice(): void {
    if (!leaving && !store.isOurs()) return stepAside();
    news = "";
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

  async function openFile(): Promise<void> {
    const text = await choose();
    if (text === null || leaving) return;
    const office = store.read(text);
    if (typeof office === "string") return menu.go(badFilePage(office));
    const move = () => void curtain.change(() => {
      if (!store.isOurs()) return stepAside();
      store.clear();
      moveIn(office);
    });
    const { day, hens } = office.game.state;
    if (open) menu.go(replacePage(desk, { day, hens: hens.length }, move));
    else move();
  }

  /** An office from a file, or from another tab, takes the place of the one here. */
  function moveIn(office: store.Office): void {
    game = office.game;
    leftAt = office.at;
    waiting = unopened(game);
    open = true;
    news = "";
    give(office.awards);
    store.save(game);
    home();
  }

  /** Take the office back from the other tab, as that one left it. */
  function carryOn(): void {
    const found = store.load();
    // Something is wrong with it, and starting the page again explains what.
    if (!found || typeof found === "string") return location.reload();
    leaving = false;
    moveIn(found.office);
    enter(0);
  }

  /** On top of the ones the player has. */
  function give(more: store.Awards): void {
    awards = rehearsal ? new Map([...more, ...awards]) : store.keepAwards(awards, more);
    hud.awards = held(awards);
  }

  /** Looks for service awards that have come due. */
  function review(): void {
    const due = won(game, heard).filter((a) => !awards.has(a.id));
    heard.clear();
    const late = !reviewed;
    reviewed = true;
    if (!due.length) return;
    // An office from before there were awards has some coming, but nobody wrote down since when.
    const given = late ? null : { office: game.state.company.office, day: game.state.day };
    give(new Map(due.map((a) => [a.id, given])));
    hud.award(due, late);
    sound.award();
  }

  /** The words on the browser's tab. */
  function retitle(): void {
    const words = !playing || waiting || leaving && !rehearsal ? "" : document.hidden ? awayHeading(game, (Date.now() - seen) / 1000) : paused ? "Paused" : heading(game);
    const title = words ? `${words} | ${NAME}` : NAME;
    if (document.title !== title) document.title = title;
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
    if (on) openBoard(() => pausePage(desk));
    else closeBoard();
  }

  /** The day stands still while there is a board up. */
  function openBoard(board: Board): void {
    if (!playing || leaving && !rehearsal) return;
    seat(null);
    paused = stage.veiled = true;
    sound.hush(true);
    hover = null;
    hud.update();
    hud.clearTheWay();
    hud.nameTag(null, null);
    retitle();
    menu.show("pause", board);
  }

  function closeBoard(): void {
    paused = stage.veiled = false;
    sound.hush(false);
    menu.close();
    retitle();
  }

  /** Point at a desk for this hen, or stop doing that. */
  function seat(id: number | null): void {
    seating = id;
    world.aim = null;
    hud.seating = id === null ? null : (game.hen(id) ?? null);
  }

  /** A new office opens. Everywhere but Downtown there is something to read first. */
  function firstMorning(): void {
    if (game.state.company.office === 0) return holdForFirst();
    const read = { ...floor, leave: () => {
      closeBoard();
      holdForFirst();
    } };
    openBoard(() => arrivalPage(read));
  }

  /** Whoever has been here longest: Mabel, or the first of the hens who came along. */
  function first(): number {
    return game.state.hens[0]!.id;
  }

  function holdForFirst(): void {
    // She looks up at the player until they tap her.
    world.flock.birds.get(first())!.cue = { nod: -0.2, turn: 0.6, mood: "alert" };
    curtain.waitForMabel(game.hen(first())!.name, () => startTheDay());
    curtain.overMabel(world.tagPosition(first()));
  }

  function startTheDay(): void {
    if (!waiting || paused) return;
    waiting = false;
    world.flock.birds.get(first())!.cue = null;
    curtain.started();
    sound.start();
    poke(first());
  }

  let relocating = false;
  /** Everybody else has gone. The next office opens behind the fade. */
  async function relocate(): Promise<void> {
    if (relocating) return;
    relocating = true;
    await curtain.change(() => {
      if (!playing || !game.moveIn()) return;
      world.reset(game);
      stage.setHour(world.hour);
      hud.setGame(game);
      waiting = true;
      metFor = "";
      keep();
      firstMorning();
    });
    relocating = false;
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

  /** From the keyboard: wake somebody, or hurry the best layer who is ready for it. */
  function hurry(): void {
    if (waiting) return startTheDay();
    const ready = game.state.hens.filter((h) => h.pokeWait <= 0);
    const hen = ready.find((h) => h.nap > 0) ?? ready.reduce<Hen | null>((best, h) => (!best || h.rank > best.rank ? h : best), null);
    if (hen) poke(hen.id);
  }

  /** A hen was held or right clicked: here is her file. */
  function openFileOf(id: number): void {
    openBoard(() => (id === game.state.manager?.id ? managerPage(floor) : cardPage(floor, id)));
  }

  function readMemo(): void {
    if (game.state.memo && !game.state.visit) openBoard(() => memoPage(floor));
  }

  let hover: number | null = null;
  /** Whoever has just been hired or promoted, with her name over her for a moment. */
  let fresh: { id: number; words: string; left: number } | null = null;
  stage.askedAbout = (x, y) => {
    if (!playing || waiting || paused) return;
    const target = world.pick(x, y);
    if (target?.kind === "hen") openFileOf(target.id);
  };
  stage.tapped = (x, y) => {
    if (!playing || paused) return;
    if (seating !== null) {
      const to = world.pickDesk(x, y);
      if (to === null) return;
      game.reseat(seating, to);
      return seat(null);
    }
    const target = world.pick(x, y);
    if (waiting) {
      if (target?.kind === "hen" && target.id === first()) startTheDay();
    } else if (target?.kind === "hen") {
      hover = target.id;
      if (target.id === game.state.manager?.id) openFileOf(target.id);
      else if (game.state.visit) hud.toggle(target.id);
      else poke(target.id);
    } else {
      hover = null;
      if (target?.kind === "golden") game.catchGolden();
      if (target?.kind === "phone") game.answerPhone();
      if (target?.kind === "memo") readMemo();
    }
  };
  canvas.addEventListener("pointermove", (e) => {
    if (!playing || waiting || paused || e.pointerType !== "mouse" || e.buttons) return;
    if (seating !== null) {
      world.aim = world.pickDesk(e.clientX, e.clientY);
      canvas.classList.toggle("over", world.aim !== null);
      return;
    }
    const target = world.pick(e.clientX, e.clientY);
    hover = target?.kind === "hen" ? target.id : null;
    canvas.classList.toggle("over", target !== null);
  });
  canvas.addEventListener("pointerleave", () => (hover = null));

  /** Out of whatever is open. False if nothing is. */
  function stepBack(): boolean {
    if (film) film.finish();
    else if (menu.open) menu.back();
    else if (seating !== null) seat(null);
    else return false;
    return true;
  }

  const pad = new Pad({
    met: (names) => playing && !paused && hud.toast(`Controller found. ${names.press} presses, ${names.back} goes back, and the rest is under How to play.`, true),
    back: () => void stepBack(),
    pause: () => stepBack() || pause(true),
    hurry: () => playing && !paused && hurry(),
    turn: (by) => playing && !paused && hud.turn(by),
    // Along the screen, which the office stands at an angle to.
    look: (x, y, zoom) => playing && !paused && stage.nudge((x * 0.82 + y * 0.57) * 14, (y * 0.82 - x * 0.57) * 14, -zoom * 0.9),
  });

  addEventListener("keydown", (e) => {
    if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.key === "Escape" && !stepBack()) pause(true);
    if ((e.key === "m" || e.key === "M") && !(e.target instanceof HTMLInputElement && e.target.type === "text")) {
      desk.mute(!sound.muted);
      menu.refresh();
      if (playing && !paused) hud.toast(sound.muted ? "Sound off. Press M to turn it on." : "Sound on.", true);
    }
  });

  addEventListener("keydown", (e) => {
    if (!playing || paused) return;
    if (e.target instanceof HTMLElement && e.target.closest(e.key.startsWith("Arrow") ? "input, [role=tablist]" : "input")) return;
    const step = 1.4;
    if (e.key === "ArrowLeft") stage.nudge(-step, step * 0.7);
    else if (e.key === "ArrowRight") stage.nudge(step, -step * 0.7);
    else if (e.key === "ArrowUp") stage.nudge(-step * 0.7, -step);
    else if (e.key === "ArrowDown") stage.nudge(step * 0.7, step);
    else if (e.key === "+" || e.key === "=") stage.nudge(0, 0, -0.1);
    else if (e.key === "-") stage.nudge(0, 0, 0.1);
    else if (e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
    else if (e.key === "h" || e.key === "H") hurry();
    else if (e.key >= "1" && e.key <= "3") hud.turnTo(Number(e.key));
  });

  // ---- Coming and going ---------------------------------------------------

  /** Nothing is saved from here any more. */
  let leaving = rehearsal;
  let warned = false;

  /** Save the office. False if it is no longer this tab's to save. */
  function keep(): boolean {
    if (leaving) return true;
    const how = store.save(game);
    if (how === "elsewhere") stepAside();
    if (how === "failed" && !warned) {
      warned = true;
      hud.toast("This browser is not saving your office. Pause and use Save file to keep it.");
    }
    return how !== "elsewhere";
  }

  /** Another tab has the office. Saving from here would undo whatever was done there. */
  function stepAside(): void {
    if (leaving) return;
    leaving = true;
    if (playing) {
      paused = stage.veiled = true;
      sound.hush(true);
    }
    menu.show(playing ? "pause" : "title", elsewherePage(() => void curtain.change(carryOn)));
  }
  /** During the film there is nothing to save, and `enter` looks again at the end of it. */
  function lookAround(): void {
    if (!film && !leaving && !store.isOurs()) stepAside();
  }
  addEventListener("storage", lookAround);

  /** When the office last moved. */
  let seen = Date.now();
  /** Keeps the tab's title going while nothing else is. */
  let absence = 0;
  function welcomeBack(seconds: number): void {
    if (waiting) return;
    const { overtime, report } = game.absent(seconds);
    if (report) {
      // Whole days have gone by, so everybody is somewhere else.
      world.reset(game);
      stage.setHour(world.hour);
      hud.setGame(game);
      if (game.state.visit) world.on({ type: "visit", stage: game.state.visit.stage });
      metFor = met() ? nextVisit() : "";
      keep();
      return openBoard(reportPage(floor, report, overtime));
    }
    if (overtime >= 1 && seconds > 60) hud.toast(`While you were out the flock laid ${eggs(overtime)} eggs. Payroll releases them after the farmer's visit.`);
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
    clearInterval(absence);
    if (document.hidden) {
      if (playing) keep();
      absence = window.setInterval(retitle, 1000);
    } else {
      lookAround();
      catchUp();
    }
    retitle();
  });
  // The browser took the graphics card away and gave it back. The floors and signs
  // were drawn on canvases that went with it, so open the office again from the save.
  canvas.addEventListener("webglcontextrestored", () => {
    if (playing && !leaving && keep()) store.resumeNext();
    leaving = true;
    location.reload();
  });
  addEventListener("pagehide", () => {
    if (playing) keep();
  });

  // ---- The loop -----------------------------------------------------------

  // Development only: ?speed=10 runs the clock faster.
  const speed = import.meta.env.DEV ? Number(new URLSearchParams(location.search).get("speed") ?? 1) : 1;
  const frames = new Frames();
  let hudWait = 0;
  let titleWait = 0;
  let saveWait = 5;

  /** Whatever has happened in the rules, shown and heard. */
  function tell(): void {
    const short = (game.state.visit?.shortfall ?? 0) > 0;
    for (const e of game.events.splice(0)) {
      const hen = "hen" in e ? game.hen(e.hen) : undefined;
      heard.add(e.type);
      world.on(e);
      hud.on(e);
      sound.on(e, short, hen && { trait: hen.trait, rank: hen.rank, first: game.isFirst(hen) });
      // A line about what she is like takes longer to read.
      if (e.type === "hire" && hen) fresh = { id: e.hen, words: `New today. ${about(game, hen)}`.trim(), left: hen.trait ? 5 : 2.4 };
      if (e.type === "promote") fresh = { id: e.hen, words: hen && game.isFirst(hen) ? "The first one here" : "Just promoted", left: hen && game.isFirst(hen) ? 4 : 2 };
      if (e.type === "visit") fresh = null;
      // The first 5:00 that was nobody's.
      if (e.type === "newDay" && game.state.truck && game.state.days.at(-1)?.day === game.state.day - 2) openBoard(endPage(floor));
    }
  }

  function tick(dt: number): void {
    if (film) return film.update(dt * speed);
    stage.settle(dt);
    if (front.on) {
      front.update(dt);
      // Only the strings. The rest of the band comes in with the player.
      return sound.mix({ ambient: 0.9, base: 0, momentum: 0, pressure: 0, review: 0 }, false, 0.6, game.state.day + game.state.company.office);
    }
    // The film has ended and the title screen is about to come up.
    if (!playing) return world.update(dt);
    if (paused) {
      tell();
      // Nothing moves, but the picture behind the menu still has to be drawn.
      return world.update(0);
    }
    if (!waiting) game.step(dt * speed);
    tell();
    const short = (game.state.visit?.shortfall ?? 0) > 0;
    if (game.state.visit?.stage === "gone") void relocate();
    if (seating !== null && (!game.canReseat || !game.hen(seating))) seat(null);
    // Once for each visit, when the tank first holds what he wants.
    if (met() && metFor !== nextVisit()) {
      metFor = nextVisit();
      world.cheer();
      hud.cheer();
      sound.enough();
    }
    world.update(Math.min(dt, 0.1) * Math.max(1, Math.min(speed, 4)));

    if ((hudWait -= dt) <= 0) {
      hudWait = 0.1;
      review();
      hud.update();
      const s = game.state;
      const { amount, left } = game.due;
      const late = s.visit ? (short ? 1 : 0) : game.projected < amount ? Math.max(0, 1 - left / (TRUCK_SEEN * 1.6)) : 0;
      sound.mix(
        s.visit
          ? { ambient: 0.4, base: 0, momentum: 0, pressure: short ? 0.7 : 0, review: 1 }
          : { ambient: 0.7, base: 0.9, momentum: Math.min(0.7, s.hens.length / 30), pressure: late, review: 0 },
        s.phone > 0,
        0.6,
        s.day + s.company.office,
      );
    }
    if ((titleWait -= dt) <= 0) {
      titleWait = 1;
      retitle();
    }
    if (fresh && (fresh.left -= dt) <= 0) fresh = null;
    const who = seating ?? hud.pointed ?? hover ?? fresh?.id;
    const hen = who === undefined ? undefined : game.hen(who);
    const covers = hen && game.state.visit?.stage === "choose" && hen !== game.state.manager;
    const words = seating !== null ? "Where to?" : fresh?.id === who ? fresh?.words
      : covers ? `${traitOf(hen) ? `${traitOf(hen)!.name}. ` : ""}Covers ${eggs(game.covers(hen))}` : hen ? (game.state.today.stop > 0 && hen.desk >= 0 ? "Having cake" : world.breaks.says(hen.id)) : "";
    hud.nameTag(hen ?? null, hen ? world.tagPosition(hen.id) : null, words);
    if (waiting) curtain.overMabel(world.tagPosition(first()));
    if ((saveWait -= dt) <= 0) {
      saveWait = 5;
      keep();
    }
  }

  /** The game has broken. Stop before it can save whatever is left of the office over the good one. */
  function giveUp(error: unknown): void {
    console.error(error);
    stage.renderer.setAnimationLoop(null);
    leaving = true;
    playing = false;
    sound.sleep(true);
    curtain.controls(false);
    curtain.cut();
    menu.alone(broken());
  }

  if (straightIn) enter(0);
  else home();

  let padded = performance.now();
  function frame(now: number): void {
    catchUp();
    pad.update(Math.min(0.1, (now - padded) / 1000));
    padded = now;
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
  }
  stage.renderer.setAnimationLoop((now) => {
    try {
      frame(now);
    } catch (error) {
      giveUp(error);
    }
  });

  if (import.meta.env.DEV) {
    Object.assign(window, { dev: { game: () => game, film: () => film, front, menu, desk, stage, world, hud, sound, tick, render: () => stage.render() } });
  }
}

// Playing without a connection. Only the built game has the file for it, and it is no loss if it fails.
if (import.meta.env.PROD) navigator.serviceWorker?.register(`${import.meta.env.BASE_URL}sw.js`).catch(() => {});

boot().catch((error: unknown) => {
  console.error(error);
  new Menu().alone(arrived ? broken() : (error instanceof NoGraphics ? noGraphicsPage : notLoadedPage)(reload, rescue()));
});
