// What sits in front of the office before Day 1: the button to clock in, the
// way out of the cold open, the title card, and the first thing to tap.

import type { Screen } from "../scene/coldopen.ts";

const $ = <T extends HTMLElement>(selector: string): T => document.querySelector<T>(selector)!;

export class Curtain implements Screen {
  private gate = $(".gate");
  private button = $<HTMLButtonElement>(".gate .open");
  private skip = $<HTMLButtonElement>(".skip");
  private card = $(".title");
  private tag = $(".tag");
  private first = $<HTMLButtonElement>(".start");
  private target = $(".target");
  /** Read out, never shown. */
  private aside = $(".aside");

  /** New players only. Hides the HUD and covers the loading. */
  drop(): void {
    this.gate.hidden = false;
    document.body.classList.add("film");
  }

  /** Loaded. Browsers allow sound only after a tap, so the film waits for one. */
  ready(play: () => void, skip: () => void): void {
    this.gate.classList.add("lit");
    this.button.disabled = false;
    this.button.textContent = "Clock in";
    this.button.focus();
    this.button.addEventListener("click", () => {
      this.gate.hidden = true;
      this.skip.hidden = false;
      this.aside.textContent = "A 50 second opening is playing. Press Escape to skip it.";
      play();
    }, { once: true });

    const leave = () => {
      if (!this.skip.hidden) skip();
    };
    this.skip.addEventListener("click", leave);
    addEventListener("keydown", (e) => e.key === "Escape" && leave());
  }

  /** The film is over and the controls slide in. */
  lift(): void {
    this.skip.hidden = true;
    this.aside.textContent = "";
    document.body.classList.remove("film");
  }

  label(text: string, at: { x: number; y: number } | null): void {
    this.tag.hidden = !at;
    if (!at) return;
    if (this.tag.textContent !== text) this.tag.textContent = text;
    // Keep it on screen on a narrow phone.
    const half = this.tag.offsetWidth / 2 + 8;
    const x = Math.min(innerWidth - half, Math.max(half, at.x));
    this.tag.style.transform = `translate(${Math.round(x)}px, ${Math.round(at.y)}px) translate(-50%, -100%)`;
  }

  title(on: boolean): void {
    this.card.hidden = !on;
  }

  /** The day does not start until the player taps Mabel. This button is her. */
  waitForMabel(start: () => void): void {
    this.first.hidden = false;
    this.first.focus({ preventScroll: true });
    this.first.addEventListener("click", start, { once: true });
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
