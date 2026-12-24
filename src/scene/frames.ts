/** Frames a second while someone is playing. */
export const FULL = 60;
/** In sight but not in use, as on a second screen. */
export const ASIDE = 30;
/** Behind the pause menu, where nothing moves. */
export const STILL = 5;

/** A screen this much faster than asked for is still drawn at every refresh. */
const SLACK = 1.28;

/**
 * Leaves out frames nobody needs, because the game is meant to be left open all
 * day. It only ever counts whole refreshes of the screen, so that each frame
 * stays up equally long: 144 Hz gets 72 a second, since 60 would stutter.
 */
export class Frames {
  private last: number | null = null;

  /** Seconds since the last frame, or null if it is too soon for another. Times are in milliseconds. */
  next(now: number, rate: number): number | null {
    const gap = this.last === null ? 0 : Math.max(0, now - this.last);
    if (this.last !== null && gap < 1000 / (rate * SLACK)) return null;
    this.last = now;
    return gap / 1000;
  }
}
