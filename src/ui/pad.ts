// Playing with a controller. It works the same buttons as the keyboard: the stick
// or the cross moves the yellow outline to the next thing on the screen in that
// direction, and one button presses it. `tests/pad.test.ts` checks both halves.

export type Way = "up" | "down" | "left" | "right";
export type Deed = "press" | "back" | "hurry" | "answer" | "before" | "after" | "pause";
export interface Moves {
  /** One step this way. */
  way: Way | null;
  /** Pushed this frame. */
  deeds: Deed[];
  /** The main button was let go. */
  letGo: boolean;
  /** The view, from -1 to 1 each. */
  look: { x: number; y: number; zoom: number };
}
/** The part of a Gamepad that is looked at. */
export interface Held {
  axes: readonly number[];
  buttons: readonly { pressed: boolean; value: number }[];
}

// By the "standard" layout, which browsers turn nearly every controller into.
const DEEDS: readonly (readonly [button: number, deed: Deed])[] = [
  [0, "press"], [1, "back"], [2, "hurry"], [3, "answer"], [4, "before"], [5, "after"], [9, "pause"],
];
const CROSS: readonly (readonly [button: number, way: Way])[] = [[12, "up"], [13, "down"], [14, "left"], [15, "right"]];
/** A stick at rest is never quite at rest. */
const DEAD = 0.2;
const PUSHED = 0.55;
/** Seconds before a held direction repeats, and between repeats. */
const WAIT = 0.38;
const AGAIN = 0.11;

/** What the hands on a controller mean, from how it stands in each frame. */
export class Hands {
  private down = new Set<number>();
  private way: Way | null = null;
  private wait = 0;

  read(pad: Held, dt: number): Moves {
    const held = (i: number) => pad.buttons[i]?.pressed === true;
    const axis = (i: number) => {
      const v = pad.axes[i] ?? 0;
      return Math.abs(v) < DEAD ? 0 : (v - Math.sign(v) * DEAD) / (1 - DEAD);
    };
    const deeds = DEEDS.filter(([i]) => held(i) && !this.down.has(i)).map(([, deed]) => deed);
    const letGo = this.down.has(0) && !held(0);
    this.down = new Set(DEEDS.filter(([i]) => held(i)).map(([i]) => i));

    const [x = 0, y = 0] = pad.axes;
    const leant: Way | null = Math.max(Math.abs(x), Math.abs(y)) < PUSHED ? null : Math.abs(x) > Math.abs(y) ? (x > 0 ? "right" : "left") : y > 0 ? "down" : "up";
    const now = CROSS.find(([i]) => held(i))?.[1] ?? leant;
    let way: Way | null = null;
    if (now !== this.way) {
      way = now;
      this.wait = WAIT;
    } else if (now && (this.wait -= dt) <= 0) {
      way = now;
      this.wait = AGAIN;
    }
    this.way = now;
    return { way, deeds, letGo, look: { x: axis(2), y: axis(3), zoom: (pad.buttons[7]?.value ?? 0) - (pad.buttons[6]?.value ?? 0) } };
  }
}

export interface Box {
  left: number;
  top: number;
  right: number;
  bottom: number;
}

/** The nearest box in a direction, or -1. Straight ahead counts for more than close by. */
export function nearest(from: Box, boxes: readonly Box[], way: Way): number {
  let best = -1;
  let least = Infinity;
  const middle = (b: Box) => ({ x: (b.left + b.right) / 2, y: (b.top + b.bottom) / 2 });
  const here = middle(from);
  boxes.forEach((b, i) => {
    const there = middle(b);
    const across = way === "left" || way === "right";
    const sign = way === "right" || way === "down" ? 1 : -1;
    // Its middle has to be that way, and so does the edge that faces us, give or take an overlap.
    const ahead = sign * (across ? there.x - here.x : there.y - here.y);
    if (ahead <= 1) return;
    const gap = way === "right" ? b.left - from.right : way === "left" ? from.left - b.right : way === "down" ? b.top - from.bottom : from.top - b.bottom;
    if (gap < -ahead) return;
    // How far off to the side it is. Nothing, if the two overlap that way.
    const aside = across ? Math.max(0, b.top - from.bottom, from.top - b.bottom) : Math.max(0, b.left - from.right, from.left - b.right);
    const away = Math.max(0, gap) + aside * 2.5 + ahead * 0.05;
    if (away < least) {
      least = away;
      best = i;
    }
  });
  return best;
}

export interface Doings {
  /** Somebody has picked one up. */
  met(names: Names): void;
  back(): void;
  pause(): void;
  hurry(): void;
  /** The next tab of the shop, or the one before. */
  turn(by: 1 | -1): void;
  look(x: number, y: number, zoom: number): void;
}

/** What the four buttons are called on this one. */
export interface Names {
  press: string;
  back: string;
  hurry: string;
  answer: string;
}

export function namesFor(id: string): Names {
  // Sony's have shapes on them. Everybody else's are close enough to these letters.
  if (/054c|sony|dual(shock|sense)|playstation|^wireless controller/i.test(id)) return { press: "Cross", back: "Circle", hurry: "Square", answer: "Triangle" };
  if (/057e|nintendo|joy-con|switch/i.test(id)) return { press: "B", back: "A", hurry: "Y", answer: "X" };
  return { press: "A", back: "B", hurry: "X", answer: "Y" };
}

/** Which of several to listen to: the one in hand until a button is pushed on another. */
export function inHand<P extends Held & { index: number }>(pads: readonly P[], using: number): P | undefined {
  return pads.find((p) => p.index !== using && p.buttons.some((b) => b.pressed)) ?? pads.find((p) => p.index === using) ?? pads[0];
}

const STOPS = ".start, .skip, .shop button, .shop [tabindex='0'], .floor button, .visit button, .visit input";

export class Pad {
  /** Null until a controller has been used. */
  names: Names | null = null;
  private hands = new Hands();
  private using = -1;
  private doings: Doings;
  /** What the main button is holding down. */
  private holding: HTMLElement | null = null;

  constructor(doings: Doings) {
    this.doings = doings;
    // The outline is for whoever cannot point. It goes when somebody can.
    for (const type of ["pointerdown", "pointermove"] as const) {
      addEventListener(type, (e) => {
        // A page that moves under a mouse lying still is not somebody pointing.
        if (e.isTrusted && (type === "pointerdown" || e.movementX || e.movementY)) delete document.documentElement.dataset.pad;
      }, { passive: true });
    }
  }

  /** Every frame, whatever the game is doing. */
  update(dt: number): void {
    const pads = navigator.getGamepads?.().filter((p): p is Gamepad => !!p?.connected && p.mapping === "standard") ?? [];
    const pad = inHand(pads, this.using);
    if (!pad || !document.hasFocus()) return this.release();
    if (pad.index !== this.using) {
      this.release();
      this.using = pad.index;
      this.hands = new Hands();
      this.names = null;
    }
    const { way, deeds, letGo, look } = this.hands.read(pad, dt);
    if (letGo) this.release();
    if (way || deeds.length) {
      document.documentElement.dataset.pad = "";
      if (!this.names) this.doings.met((this.names = namesFor(pad.id)));
    }
    if (look.x || look.y || look.zoom) this.doings.look(look.x * dt, look.y * dt, look.zoom * dt);
    if (way) this.move(way);
    for (const deed of deeds) {
      if (deed === "press") this.press();
      else if (deed === "answer") this.menu || document.querySelector<HTMLElement>(".floor button:not([hidden])")?.click();
      else if (deed === "before" || deed === "after") {
        this.doings.turn(deed === "after" ? 1 : -1);
        // What the outline was on has just been cleared away.
        if (!this.menu && !this.here) this.go(this.first());
      }
      else this.doings[deed]();
    }
  }

  private get menu(): HTMLElement | null {
    return document.querySelector<HTMLElement>(".menu:not([hidden])");
  }

  /** Where the outline is, if it is anywhere that can still be seen. */
  private get here(): HTMLElement | null {
    const at = document.activeElement;
    return at instanceof HTMLElement && at !== document.body && at.matches("button, input, [tabindex='0']") && at.checkVisibility() && !at.closest("[inert]") ? at : null;
  }

  private stops(): HTMLElement[] {
    return [...document.querySelectorAll<HTMLElement>(STOPS)].filter((n) => n.checkVisibility() && !n.closest("[inert]") && !(n as HTMLButtonElement).disabled);
  }

  /** Where to begin: with whatever cannot wait, or else at the top of the shop. */
  private first(): HTMLElement | undefined {
    const all = this.stops();
    for (const what of [".start, .skip", ".visit *", ".panel *"]) {
      const found = all.find((n) => n.matches(what));
      if (found) return found;
    }
    return all[0];
  }

  private move(way: Way): void {
    this.release();
    const at = this.here;
    if (this.menu) {
      if (at instanceof HTMLInputElement && at.type === "range" && (way === "left" || way === "right")) {
        if (way === "left") at.stepDown();
        else at.stepUp();
        at.dispatchEvent(new Event("input", { bubbles: true }));
      } else if (way === "up" || way === "down") {
        (at ?? this.menu).dispatchEvent(new KeyboardEvent("keydown", { key: way === "up" ? "ArrowUp" : "ArrowDown", bubbles: true }));
      }
      return;
    }
    if (!at) return this.go(this.first());
    const others = this.stops().filter((n) => n !== at);
    this.go(others[nearest(at.getBoundingClientRect(), others.map((n) => n.getBoundingClientRect()), way)]);
  }

  private go(node: HTMLElement | undefined): void {
    if (!node) return;
    node.focus({ preventScroll: true });
    node.scrollIntoView({ block: "nearest" });
  }

  /** The same as Enter, so that holding it down in the shop keeps buying. */
  private press(): void {
    const at = this.here;
    if (!at) return this.go(this.menu ? undefined : this.first());
    this.holding = at;
    at.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", bubbles: true }));
    if (!(at instanceof HTMLInputElement) || at.type === "checkbox" || at.type === "radio") at.click();
  }

  private release(): void {
    this.holding?.dispatchEvent(new KeyboardEvent("keyup", { key: "Enter", bubbles: true }));
    this.holding = null;
  }
}
