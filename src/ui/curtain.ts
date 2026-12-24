// What comes between the title screen and the working day: the fade to black,
// the way out of the cold open, its title card, and the first thing to tap.

import type { Screen } from "../scene/coldopen.ts";

const $ = <T extends HTMLElement>(selector: string): T => document.querySelector<T>(selector)!;

export class Curtain implements Screen {
  private dark = $(".dark");
  private skip = $<HTMLButtonElement>(".skip");
  private card = $(".title");
  private first = $<HTMLButtonElement>(".start");
  private target = $(".target");
  /** Read out, never shown. */
  private aside = $(".aside");
  private leave: () => void = () => {};

  constructor() {
    this.skip.addEventListener("click", () => this.leave());
  }

  /** Fade to black, do something nobody should see, and fade back. */
  async change(act: () => void): Promise<void> {
    if (this.dark.classList.contains("on")) return;
    this.dark.classList.add("on");
    await new Promise((done) => setTimeout(done, 380));
    act();
    // Two frames, so the new scene has been drawn before anyone sees it.
    requestAnimationFrame(() => requestAnimationFrame(() => this.dark.classList.remove("on")));
  }

  /** The controls are put away for the title screen and the film. */
  controls(on: boolean): void {
    document.body.classList.toggle("film", !on);
  }

  /** The film is running, and this is how to leave it. */
  rolling(leave: () => void): void {
    this.leave = leave;
    this.skip.hidden = false;
    this.aside.textContent = "A 50 second opening is playing. It is 5:00, the farmer is short, and he takes every hen but Mabel. Press Escape to skip it.";
  }

  cut(): void {
    this.skip.hidden = true;
    this.aside.textContent = "";
  }

  title(on: boolean): void {
    this.card.hidden = !on;
  }

  /** The day does not start until the player taps Mabel, or whoever came first to a later office. This button is her. */
  waitForMabel(name: string, start: () => void): void {
    this.first.textContent = `Tap ${name} to start the day`;
    this.first.hidden = false;
    this.first.focus({ preventScroll: true });
    this.first.onclick = start;
  }

  /** The player went back to the title screen without tapping her. */
  dismissMabel(): void {
    this.first.hidden = true;
  }

  overMabel(at: { x: number; y: number } | null): void {
    if (!at) return;
    const { offsetWidth: w, offsetHeight: h } = this.first;
    const x = Math.max(w / 2 + 8, at.x);
    // On a phone the target panel is right above her, so point up from below.
    const panel = this.target;
    const clash = at.y - h - 16 < panel.offsetTop + panel.offsetHeight && x - w / 2 < panel.offsetLeft + panel.offsetWidth;
    this.first.classList.toggle("under", clash);
    this.first.style.transform = `translate(${Math.round(x)}px, ${Math.round(clash ? at.y + 74 : at.y)}px) translate(-50%, ${clash ? 0 : -100}%)`;
  }

  started(): void {
    // Hand the keyboard on to the shop instead of dropping it.
    if (document.activeElement === this.first) $("#tab-flock").focus();
    this.first.hidden = true;
  }
}
