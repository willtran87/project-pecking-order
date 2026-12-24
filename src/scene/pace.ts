/** Frames looked at together, */
const WINDOW = 90;
/** or as many as come in this many seconds, so that the slowest machines do not wait longest. */
const SPAN = 2.5;
/** Slower than this is slow, */
const SLOW = 1 / 36;
/** and it has to stay slow for this many windows in a row. */
const PATIENCE = 3;
/** A simpler picture has to cut the frame time by this much to be worth having. */
const WORTH = 0.8;
/** Seconds to leave a machine alone when a simpler picture did not help it. */
const REST = 60;

/** 2 = everything, 1 = without the lens, 0 = and with fewer pixels. */
export type Quality = 0 | 1 | 2;

/** What a machine settled on, for its next visit. */
export interface Habit {
  quality: Quality;
  /** The frame time that made it step down. */
  before: number;
}

/**
 * Decides how much picture a machine can keep up with. It steps down when the
 * machine is plainly struggling, and goes back to the full picture if that made
 * no difference, because then something else is keeping the machine busy.
 */
export class Pace {
  quality: Quality = 2;
  private gaps: number[] = [];
  private span = 0;
  private slow = 0;
  private before = 0;
  private restUntil = 0;

  constructor(habit?: Habit) {
    if (habit) ({ quality: this.quality, before: this.before } = habit);
  }

  get habit(): Habit {
    return { quality: this.quality, before: this.before };
  }

  /** Tell it how long a frame took. True when the quality has changed. */
  frame(seconds: number, now: number): boolean {
    // Half a second is a tab waking up or something loading, not a slow machine.
    if (seconds > 0.5 || now < this.restUntil) return false;
    this.span += seconds;
    if (this.gaps.push(seconds) < WINDOW && this.span < SPAN) return false;
    const middle = this.gaps.sort((a, b) => a - b)[this.gaps.length >> 1]!;
    this.gaps = [];
    this.span = 0;

    this.slow = middle > SLOW ? this.slow + 1 : 0;
    if (this.slow < PATIENCE) return false;
    this.slow = 0;
    if (this.quality === 2) this.before = middle;
    if (this.quality > 0) {
      this.quality--;
      return true;
    }
    if (middle < this.before * WORTH) return false;
    this.quality = 2;
    this.restUntil = now + REST;
    return true;
  }
}
