import type { Habit } from "./scene/pace.ts";
import type { Picture } from "./scene/stage.ts";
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

/** After this long the full picture gets another chance. Machines are sometimes just busy. */
const HABIT_LASTS = 7 * 24 * 60 * 60 * 1000;

interface Saved {
  at: number;
  state: GameState;
}

export interface Office {
  game: Game;
  /** When somebody was last there. */
  at: number;
}

/** An office as text, for the browser or a file. */
export function write(game: Game, at = Date.now()): string {
  return JSON.stringify({ at, state: game.state } satisfies Saved);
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
  return { game: new Game(state), at };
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
}

/** How much bigger than drawn the words are. */
export const TEXT_SIZES = { normal: 1, large: 1.15, largest: 1.3 } as const;
export type TextSize = keyof typeof TEXT_SIZES;

export function loadSettings(): Settings {
  const settings: Settings = { music: 1, effects: 1, picture: "auto", text: "normal" };
  try {
    const saved = JSON.parse(localStorage.getItem(SETTINGS) ?? "{}") as Partial<Settings>;
    const level = (n: unknown) => (typeof n === "number" && n >= 0 && n <= 1 ? n : 1);
    settings.music = level(saved.music);
    settings.effects = level(saved.effects);
    if (saved.picture === "best" || saved.picture === "fast") settings.picture = saved.picture;
    if (saved.text === "large" || saved.text === "largest") settings.text = saved.text;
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
