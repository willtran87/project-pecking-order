import { Game, SAVE_VERSION, type GameState } from "./sim/game.ts";

const KEY = "pecking-order.idle";
const MUTE = "pecking-order.muted";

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
