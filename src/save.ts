import type { Habit } from "./scene/pace.ts";
import type { Picture } from "./scene/stage.ts";
import { LAST_OFFICE } from "./sim/company.ts";
import { Game, SAVE_VERSION, type GameState } from "./sim/game.ts";
import { readState, type Problem } from "./sim/saved.ts";

const KEY = "pecking-order.idle";
/** The office as it was up to a day ago, in case the save itself is damaged. */
const BACKUP = "pecking-order.idle.backup";
/** The last save as it was before a new version changed it, in case that went wrong. */
const BEFORE = "pecking-order.idle.before";
/** A save nobody could read. It is never used, but never thrown away either. */
const DAMAGED = "pecking-order.idle.damaged";
const MUTE = "pecking-order.muted";
const SETTINGS = "pecking-order.settings";
const PACE = "pecking-order.pace";
const RESUME = "pecking-order.resume";
const BROKE = "pecking-order.broke";
/** Not part of any office, so a new one does not take them away. */
const AWARDS = "pecking-order.awards";
const HOLDS = "pecking-order.holds";

/** After this long the full picture gets another chance. Machines are sometimes just busy. */
const HABIT_LASTS = 7 * 24 * 60 * 60 * 1000;

interface Saved {
  at: number;
  state: GameState;
  /** In files only. */
  awards?: Record<string, Given>;
}

/** Where and when an award was given. Null if it was due already the first time anybody looked. */
export type Given = { office: number; day: number } | null;
/** By the id of the award. */
export type Awards = ReadonlyMap<string, Given>;

export interface Office {
  game: Game;
  /** When somebody was last there. */
  at: number;
  /** The ones that came in the same file. */
  awards: Awards;
}

/** An office as text, for the browser or a file. A file has the awards in it as well. */
export function write(game: Game, at = Date.now(), awards?: Awards): string {
  return JSON.stringify({ at, state: game.state, ...(awards?.size ? { awards: Object.fromEntries(awards) } : {}) } satisfies Saved);
}

export function read(text: string): Office | Problem {
  let saved: Partial<Saved> | null;
  try {
    saved = JSON.parse(text) as Partial<Saved> | null;
  } catch {
    return "unreadable";
  }
  const state = readState(saved?.state);
  if (typeof state === "string") return state;
  const at = Number.isFinite(saved!.at) ? Math.min(saved!.at!, Date.now()) : Date.now();
  return { game: new Game(state), at, awards: readAwards(saved!.awards) };
}

/** Whatever makes sense in there. One this version has never heard of is kept, for the version that has. */
function readAwards(x: unknown): Map<string, Given> {
  const awards = new Map<string, Given>();
  if (typeof x !== "object" || x === null || Array.isArray(x)) return awards;
  const whole = (n: unknown, min: number, max: number): n is number => Number.isSafeInteger(n) && (n as number) >= min && (n as number) <= max;
  for (const [id, given] of Object.entries(x).slice(0, 200)) {
    if (!/^[a-z]{1,20}$/.test(id)) continue;
    const { office, day } = (given ?? {}) as Partial<NonNullable<Given>>;
    awards.set(id, whole(office, 0, LAST_OFFICE) && whole(day, 1, Number.MAX_SAFE_INTEGER) ? { office, day } : null);
  }
  return awards;
}

/** What this tab last read or wrote. Anything else in there was put there by another tab. */
let known: string | null = null;
/** The day of the office when the backup was made. */
let backedUp = 0;

export type Found = { office: Office; fromBackup: boolean } | Problem | null;

/** The office this browser is keeping. null = there is none. */
export function load(): Found {
  try {
    known = localStorage.getItem(KEY);
    backedUp = 0;
    if (known === null) return null;
    const office = read(known);
    // Leave it alone. The version that wrote it can still open it.
    if (office === "newer") return office;
    if (office !== "unreadable") {
      if (versionOf(known) !== SAVE_VERSION) putAside(BEFORE, known);
      // Coming back is not a new day, so yesterday's copy stays yesterday's.
      if (spareDay() !== null) backedUp = office.game.state.day;
      return { office, fromBackup: false };
    }
    putAside(DAMAGED, known);
    const text = localStorage.getItem(BACKUP);
    const backup = text === null ? "unreadable" : read(text);
    if (typeof backup === "string") return "unreadable";
    localStorage.setItem(KEY, text!);
    known = text;
    return { office: backup, fromBackup: true };
  } catch {
    // Storage is switched off.
    return null;
  }
}

/** The spare copies. If there is no room for one, the save itself still matters more. */
function putAside(key: string, text: string): void {
  try {
    localStorage.setItem(key, text);
  } catch {
    // No spare this time.
  }
}

function versionOf(text: string): number {
  return (JSON.parse(text) as Saved).state.version;
}

/** Whether the office in the browser is still the one this tab knows. */
export function isOurs(): boolean {
  try {
    return localStorage.getItem(KEY) === known;
  } catch {
    return true;
  }
}

/** The office exactly as this browser has it, for when the game itself cannot be trusted with it. */
export function asSaved(): string | null {
  try {
    return localStorage.getItem(KEY);
  } catch {
    return null;
  }
}

/** The day of the copy that could be opened instead. Null if there is none from an earlier day: one from today is as broken as today. */
export function spareDay(): number | null {
  try {
    const [spare, now] = [BACKUP, KEY].map((key) => read(localStorage.getItem(key) ?? ""));
    if (typeof spare !== "object" || typeof now !== "object") return null;
    const [a, b] = [spare.game.state, now.game.state];
    return a.company.office < b.company.office || (a.company.office === b.company.office && a.day < b.day) ? a.day : null;
  } catch {
    return null;
  }
}

/**
 * The office breaks the game every time, so it goes aside, for the copy from before or
 * for nothing. This tab still thinks it has the old one, so it cannot write it back.
 */
export function replaceBroken(by: "spare" | "nothing"): void {
  try {
    const text = localStorage.getItem(KEY);
    if (text !== null) putAside(DAMAGED, text);
    const spare = by === "spare" ? localStorage.getItem(BACKUP) : null;
    if (spare === null) localStorage.removeItem(KEY);
    else localStorage.setItem(KEY, spare);
    localStorage.removeItem(BACKUP);
  } catch {
    // Then nothing was saved, and there is nothing to replace.
  }
}

/** The game has just broken. True if it did so not long ago as well, which makes it the office and not bad luck. */
export function brokeAgain(now = Date.now()): boolean {
  try {
    const last = Number(sessionStorage.getItem(BROKE) ?? 0);
    sessionStorage.setItem(BROKE, String(now));
    return now - last < 15 * 60 * 1000;
  } catch {
    return false;
  }
}

/** "elsewhere": another tab has written since, so nothing was saved over it. */
export function save(game: Game): "saved" | "elsewhere" | "failed" {
  try {
    if (!isOurs()) return "elsewhere";
    const text = write(game);
    if (known !== null && backedUp !== game.state.day) {
      putAside(BACKUP, known);
      backedUp = game.state.day;
    }
    localStorage.setItem(KEY, text);
    known = text;
    return "saved";
  } catch {
    // Private browsing, or storage is full. Play on without saving.
    return "failed";
  }
}

/** The office is closed for good. */
export function clear(): void {
  known = null;
  backedUp = 0;
  try {
    localStorage.removeItem(KEY);
    localStorage.removeItem(BACKUP);
  } catch {
    // Nothing was saved.
  }
}

export function loadAwards(): Awards {
  try {
    return readAwards(JSON.parse(localStorage.getItem(AWARDS) ?? "{}"));
  } catch {
    return new Map();
  }
}

/** Adds these to the ones that are there already, which may have come from another tab. Nothing is ever taken off. */
export function keepAwards(had: Awards, more: Awards): Awards {
  const all = new Map([...more, ...had, ...loadAwards()]);
  try {
    localStorage.setItem(AWARDS, JSON.stringify(Object.fromEntries(all)));
  } catch {
    // They last as long as the page does.
  }
  return all;
}

/** Whether the player knows that holding a button in the shop keeps buying. */
export function knowsHolding(): boolean {
  try {
    return localStorage.getItem(HOLDS) === "1";
  } catch {
    return false;
  }
}

export function learnedHolding(): void {
  try {
    localStorage.setItem(HOLDS, "1");
  } catch {
    // Then they may hear it again.
  }
}

export function isMuted(): boolean {
  try {
    return localStorage.getItem(MUTE) === "1";
  } catch {
    return false;
  }
}

export function setMuted(muted: boolean): void {
  try {
    localStorage.setItem(MUTE, muted ? "1" : "0");
  } catch {
    // Fine, it just will not be remembered.
  }
}

export interface Settings {
  /** Both from 0 to 1. */
  music: number;
  effects: number;
  picture: Picture;
  text: TextSize;
  motion: Motion;
}

/** "auto" goes by what the computer has been told. */
export type Motion = "auto" | "full" | "less";

/** How much bigger than drawn the words are. */
export const TEXT_SIZES = { normal: 1, large: 1.15, largest: 1.3 } as const;
export type TextSize = keyof typeof TEXT_SIZES;

export function loadSettings(): Settings {
  const settings: Settings = { music: 1, effects: 1, picture: "auto", text: "normal", motion: "auto" };
  try {
    const saved = JSON.parse(localStorage.getItem(SETTINGS) ?? "{}") as Partial<Settings>;
    const level = (n: unknown) => (typeof n === "number" && n >= 0 && n <= 1 ? n : 1);
    settings.music = level(saved.music);
    settings.effects = level(saved.effects);
    if (saved.picture === "best" || saved.picture === "fast") settings.picture = saved.picture;
    if (saved.text === "large" || saved.text === "largest") settings.text = saved.text;
    if (saved.motion === "full" || saved.motion === "less") settings.motion = saved.motion;
  } catch {
    // Nothing saved, or not by us.
  }
  return settings;
}

export function saveSettings(settings: Settings): void {
  try {
    localStorage.setItem(SETTINGS, JSON.stringify(settings));
  } catch {
    // Fine, they just will not be remembered.
  }
}

/** The picture this machine could keep up with last time, if that is worth knowing. */
export function loadHabit(): Habit | undefined {
  try {
    const { quality, before, at } = JSON.parse(localStorage.getItem(PACE) ?? "{}") as Partial<Habit & { at: number }>;
    if ((quality !== 0 && quality !== 1) || !Number.isFinite(before) || !(Date.now() - at! < HABIT_LASTS)) return undefined;
    return { quality, before: before! };
  } catch {
    return undefined;
  }
}

/** null forgets it. */
export function saveHabit(habit: Habit | null): void {
  try {
    if (habit) localStorage.setItem(PACE, JSON.stringify({ ...habit, at: Date.now() }));
    else localStorage.removeItem(PACE);
  } catch {
    // Fine, it will find out again.
  }
}

/** The page is about to reload by itself, so skip the title screen this once. */
export function resumeNext(): void {
  try {
    sessionStorage.setItem(RESUME, "1");
  } catch {
    // The title screen it is.
  }
}

export function resuming(): boolean {
  try {
    const yes = sessionStorage.getItem(RESUME) === "1";
    sessionStorage.removeItem(RESUME);
    return yes;
  } catch {
    return false;
  }
}
