import type { Habit } from "./scene/pace.ts";
import type { Picture } from "./scene/stage.ts";
import { Game, SAVE_VERSION, type GameState } from "./sim/game.ts";

const KEY = "pecking-order.idle";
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

export function load(): { game: Game; away: number } | null {
  try {
    const raw = localStorage.getItem(KEY);
    if (!raw) return null;
    const saved = JSON.parse(raw) as Saved;
    if (saved.state?.version !== SAVE_VERSION || !saved.state.hens?.length) return null;
    return { game: new Game(saved.state), away: Math.max(0, (Date.now() - saved.at) / 1000) };
  } catch {
    return null;
  }
}

export function save(game: Game): void {
  try {
    localStorage.setItem(KEY, JSON.stringify({ at: Date.now(), state: game.state } satisfies Saved));
  } catch {
    // Private browsing, or storage is full. Play on without saving.
  }
}

export function clear(): void {
  try {
    localStorage.removeItem(KEY);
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
}

export function loadSettings(): Settings {
  const settings: Settings = { music: 1, effects: 1, picture: "auto" };
  try {
    const saved = JSON.parse(localStorage.getItem(SETTINGS) ?? "{}") as Partial<Settings>;
    const level = (n: unknown) => (typeof n === "number" && n >= 0 && n <= 1 ? n : 1);
    settings.music = level(saved.music);
    settings.effects = level(saved.effects);
    if (saved.picture === "best" || saved.picture === "fast") settings.picture = saved.picture;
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
