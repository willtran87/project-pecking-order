// Every menu in the game is one lobby directory: white letters pressed into
// black felt, with what you get on the right. An egg marks the line you are on.

import { PICTURES } from "./pictures.ts";

const $ = <T extends HTMLElement>(selector: string): T => document.querySelector<T>(selector)!;

export interface Line {
  label: string;
  /** A second line under it, smaller. A function is read again whenever something changes. */
  note?: string | (() => string);
  /** A small picture in front, by its name in `PICTURES`. */
  thumb?: string;
  /** The right-hand column. Read again whenever something changes. */
  value?: () => string;
  run?: () => void;
  /** A level from 0 to 1 instead of a button. */
  level?: { get: () => number; set: (value: number) => void };
  /** Something to write on instead of a button. Enter does what the next line does. */
  text?: { get: () => string; set: (value: string) => void; most: number; enter: () => void };
  danger?: boolean;
  /** Listed, but not to be had right now. */
  off?: boolean | (() => boolean);
  /** One of several to choose from, and whether it is chosen. */
  on?: () => boolean;
  /** Stays in sight at the bottom of a long list. */
  stick?: boolean;
}

export interface Page {
  /** Left out on the title screen, where the name of the game is the heading. */
  head?: string;
  say?: string;
  /** Anything longer than a sentence. */
  body?: () => HTMLElement;
  lines: Line[];
  /** For a question: the way back, in words, and first in the list. */
  keep?: string;
  /** What Escape does on the first page. */
  leave?: () => void;
  /** The same thing in words, as the last line of the first page. */
  out?: string;
}

/** A function is asked again every time the page comes up, for boards about something that changes. */
export type Board = Page | (() => Page);

export type Place = "title" | "pause";

export class Menu {
  /** Called when the marker moves or a line is pressed, for the sound of it. */
  felt: (kind: "move" | "press") => void = () => {};
  private root = $(".menu");
  private head = $(".menu .head");
  private words = $(".menu .say");
  private list = $(".menu .entries");
  private board = $(".menu .board");
  private pages: { board: Board; page: Page; at: number }[] = [];
  private values: (() => void)[] = [];
  private returnTo: HTMLElement | null = null;

  constructor() {
    this.root.addEventListener("keydown", (e) => {
      const step = e.key === "ArrowDown" ? 1 : e.key === "ArrowUp" ? -1 : 0;
      if (!step) return;
      e.preventDefault();
      const all = this.stops;
      // A page with nothing to choose between is only there to be read.
      if (all.length === 1) return this.list.scrollBy({ top: step * 70 });
      const now = all.indexOf(document.activeElement as HTMLElement);
      all[(now + step + all.length) % all.length]?.focus();
    });
    new ResizeObserver(() => this.mark()).observe(this.list);
    this.list.addEventListener("scroll", () => this.mark(), { passive: true });
  }

  get open(): boolean {
    return !this.root.hidden;
  }

  /** Start from this page. The game behind cannot be reached until it closes. */
  show(place: Place, board: Board): void {
    if (!this.open || !this.pages.length) this.returnTo = document.activeElement as HTMLElement | null;
    this.root.hidden = false;
    this.root.dataset.at = place;
    this.shut(true);
    this.pages = [entry(board)];
    this.draw();
  }

  close(): void {
    this.root.hidden = true;
    this.pages = [];
    this.shut(false);
    if (this.returnTo?.isConnected) this.returnTo.focus({ preventScroll: true });
    this.returnTo = null;
  }

  go(board: Board): void {
    const here = this.pages.at(-1);
    if (here) here.at = Math.max(0, this.stops.indexOf(document.activeElement as HTMLElement));
    this.pages.push(entry(board));
    this.draw();
  }

  back(): void {
    if (this.pages.length > 1) {
      this.pages.pop();
      const now = this.pages.at(-1)!;
      this.pages[this.pages.length - 1] = { ...entry(now.board), at: now.at };
      this.draw();
    } else this.pages[0]?.page.leave?.();
  }

  /** Something changed: read the right-hand column again. */
  refresh(): void {
    for (const read of this.values) read();
  }

  /** So much changed that the page has to be written again. */
  redraw(): void {
    const now = this.pages.at(-1);
    if (!now) return;
    const at = Math.max(0, this.stops.indexOf(document.activeElement as HTMLElement));
    this.pages[this.pages.length - 1] = { ...entry(now.board), at };
    this.draw(false);
  }

  /** How much of the office has arrived, from 0 to 1. */
  loading(share: number): void {
    const row = this.list.querySelector<HTMLElement>(".loading");
    if (!row) return;
    const done = Math.min(1, share);
    row.style.setProperty("--done", String(done));
    row.querySelector(".room")!.textContent = `${Math.round(done * 100)}%`;
  }

  /** With no office behind it, because it did not load or cannot be opened. */
  alone(page: Page): void {
    this.root.classList.add("alone");
    this.show("title", page);
  }

  private get stops(): HTMLElement[] {
    return [...this.list.querySelectorAll<HTMLElement>("button, input")];
  }

  private shut(on: boolean): void {
    for (const node of document.body.children) {
      if (node !== this.root && node instanceof HTMLElement) node.inert = on;
    }
  }

  private draw(fresh = true): void {
    // What the game is about is on the wall beside the first page, and is read out with that one only.
    if (this.root.dataset.at === "title" && this.pages.length === 1) this.root.setAttribute("aria-describedby", "menu-about");
    else this.root.removeAttribute("aria-describedby");
    const { page, at } = this.pages.at(-1)!;
    this.values = [];
    this.head.textContent = page.head ?? "";
    this.head.hidden = !page.head;
    this.words.textContent = page.say ?? "";
    this.words.hidden = !page.say;
    this.root.setAttribute("aria-labelledby", page.head ? "menu-head" : "menu-name");
    const nodes: HTMLElement[] = page.body ? [page.body()] : [];
    const lines = [...page.lines];
    const back = { label: page.keep ?? "Back", run: () => this.back() };
    if (page.keep) lines.unshift(back);
    else if (this.pages.length > 1) lines.push(back);
    else if (page.out) lines.push({ label: page.out, run: () => this.back() });
    // Whatever stays in sight has to be last to do it.
    lines.sort((a, b) => Number(a.stick ?? false) - Number(b.stick ?? false));
    this.list.classList.toggle("long", lines.some((l) => l.thumb));
    for (const line of lines) nodes.push(line.level ? this.slider(line, line.level) : line.text ? this.writing(line, line.text) : this.button(line));
    this.list.replaceChildren(...nodes);
    this.refresh();
    this.list.scrollTop = 0;
    // The board is changed letter by letter, but quickly.
    this.board.classList.remove("changed");
    void this.board.offsetWidth;
    this.board.classList.toggle("changed", fresh);
    const stop = this.stops[Math.min(at, this.stops.length - 1)];
    stop?.focus({ preventScroll: true });
    if (at > 0) stop?.scrollIntoView({ block: "nearest" });
    this.mark();
  }

  private button(line: Line): HTMLElement {
    const node = document.createElement("button");
    node.type = "button";
    node.className = "entry";
    if (line.danger) node.classList.add("danger");
    if (line.stick) node.classList.add("stick");
    if (line.thumb) {
      const img = document.createElement("img");
      img.src = PICTURES.get(line.thumb) ?? "";
      img.alt = "";
      node.append(img);
    }
    node.append(this.text(line.label, line.note));
    if (line.value) node.append(this.room(line.value));
    const off = () => (typeof line.off === "function" ? line.off() : line.off === true);
    if (line.off !== undefined) this.values.push(() => node.setAttribute("aria-disabled", String(off())));
    if (line.on) this.values.push(() => node.setAttribute("aria-pressed", String(line.on!())));
    node.addEventListener("click", () => {
      if (off()) return;
      this.felt("press");
      line.run?.();
      this.refresh();
    });
    return this.stop(node, node);
  }

  private slider(line: Line, level: NonNullable<Line["level"]>): HTMLElement {
    const node = document.createElement("label");
    node.className = "entry";
    const input = document.createElement("input");
    Object.assign(input, { type: "range", min: "0", max: "10", step: "1", value: String(Math.round(level.get() * 10)) });
    const paint = () => {
      input.style.setProperty("--level", `${Number(input.value) * 10}%`);
      input.setAttribute("aria-valuetext", input.value === "0" ? "Off" : `${input.value} of 10`);
    };
    paint();
    input.addEventListener("input", () => {
      level.set(Number(input.value) / 10);
      paint();
      this.felt("press");
      this.refresh();
    });
    node.append(this.text(line.label), input);
    return this.stop(node, input);
  }

  private writing(line: Line, text: NonNullable<Line["text"]>): HTMLElement {
    const node = document.createElement("label");
    node.className = "entry write";
    const input = document.createElement("input");
    Object.assign(input, { type: "text", value: text.get(), maxLength: text.most, autocomplete: "off", spellcheck: false, enterKeyHint: "done" });
    input.setAttribute("autocapitalize", "words");
    input.addEventListener("input", () => {
      text.set(input.value);
      this.refresh();
    });
    input.addEventListener("keydown", (e) => {
      if (e.key === "Enter" && !e.isComposing) {
        e.preventDefault();
        text.enter();
      }
    });
    // Ready to be typed over.
    input.addEventListener("focus", () => input.select());
    node.append(this.text(line.label), input);
    return this.stop(node, input);
  }

  /** The egg follows the keyboard and the mouse alike. */
  private stop(row: HTMLElement, focus: HTMLElement): HTMLElement {
    row.addEventListener("pointermove", (e) => {
      if (e.pointerType !== "mouse" || document.activeElement === focus || e.buttons) return;
      // Not out from under somebody who is writing.
      if (document.activeElement instanceof HTMLInputElement && document.activeElement.type === "text") return;
      focus.focus({ preventScroll: true });
    });
    focus.addEventListener("focus", () => {
      this.mark();
      this.felt("move");
    });
    return row;
  }

  private text(words: string, note?: string | (() => string)): HTMLElement {
    const node = document.createElement("span");
    node.className = "words";
    node.textContent = words;
    if (note) {
      const small = document.createElement("small");
      if (typeof note === "string") small.textContent = note;
      else {
        small.setAttribute("aria-live", "polite");
        this.values.push(() => {
          const now = note();
          if (small.textContent !== now) small.textContent = now;
        });
      }
      node.append(small);
    }
    return node;
  }

  private room(read: () => string): HTMLElement {
    const node = document.createElement("span");
    node.className = "room";
    this.values.push(() => (node.textContent = read()));
    return node;
  }

  private mark(): void {
    const row = document.activeElement?.closest<HTMLElement>(".menu .entry");
    this.list.classList.toggle("marked", !!row);
    if (row) this.list.style.setProperty("--at", `${row.offsetTop + row.offsetHeight / 2}px`);
  }
}

function entry(board: Board): { board: Board; page: Page; at: number } {
  return { board, page: typeof board === "function" ? board() : board, at: 0 };
}
