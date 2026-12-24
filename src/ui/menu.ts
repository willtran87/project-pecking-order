// Every menu in the game is one lobby directory: white letters pressed into
// black felt, with what you get on the right. An egg marks the line you are on.

const $ = <T extends HTMLElement>(selector: string): T => document.querySelector<T>(selector)!;

export interface Line {
  label: string;
  /** The right-hand column. Read again whenever something changes. */
  value?: () => string;
  run?: () => void;
  /** A level from 0 to 1 instead of a button. */
  level?: { get: () => number; set: (value: number) => void };
  danger?: boolean;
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
}

export type Place = "title" | "pause";

export class Menu {
  /** Called when the marker moves or a line is pressed, for the sound of it. */
  felt: (kind: "move" | "press") => void = () => {};
  private root = $(".menu");
  private head = $(".menu .head");
  private words = $(".menu .say");
  private list = $(".menu .entries");
  private board = $(".menu .board");
  private pages: { page: Page; at: number }[] = [];
  private values: { node: HTMLElement; read: () => string }[] = [];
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
  }

  get open(): boolean {
    return !this.root.hidden;
  }

  /** Start from this page. The game behind cannot be reached until it closes. */
  show(place: Place, page: Page): void {
    if (!this.open || !this.pages.length) this.returnTo = document.activeElement as HTMLElement | null;
    this.root.hidden = false;
    this.root.dataset.at = place;
    if (place === "title") this.root.setAttribute("aria-describedby", "menu-about");
    else this.root.removeAttribute("aria-describedby");
    this.shut(true);
    this.pages = [{ page, at: 0 }];
    this.draw();
  }

  close(): void {
    this.root.hidden = true;
    this.pages = [];
    this.shut(false);
    if (this.returnTo?.isConnected) this.returnTo.focus({ preventScroll: true });
    this.returnTo = null;
  }

  go(page: Page): void {
    const here = this.pages.at(-1);
    if (here) here.at = Math.max(0, this.stops.indexOf(document.activeElement as HTMLElement));
    this.pages.push({ page, at: 0 });
    this.draw();
  }

  back(): void {
    if (this.pages.length > 1) {
      this.pages.pop();
      this.draw();
    } else this.pages[0]?.page.leave?.();
  }

  /** Something changed: read the right-hand column again. */
  refresh(): void {
    for (const { node, read } of this.values) node.textContent = read();
  }

  /** The one line on the board when the office did not load. */
  failed(retry: () => void): void {
    this.show("title", { lines: [{ label: "The office did not load. Try again", run: retry }] });
  }

  private get stops(): HTMLElement[] {
    return [...this.list.querySelectorAll<HTMLElement>("button, input")];
  }

  private shut(on: boolean): void {
    for (const node of document.body.children) {
      if (node !== this.root && node instanceof HTMLElement) node.inert = on;
    }
  }

  private draw(): void {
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
    for (const line of lines) nodes.push(line.level ? this.slider(line, line.level) : this.button(line));
    this.list.replaceChildren(...nodes);
    this.refresh();
    this.list.scrollTop = 0;
    // The board is changed letter by letter, but quickly.
    this.board.classList.remove("changed");
    void this.board.offsetWidth;
    this.board.classList.add("changed");
    this.stops[at]?.focus({ preventScroll: true });
    this.mark();
  }

  private button(line: Line): HTMLElement {
    const node = document.createElement("button");
    node.type = "button";
    node.className = "entry";
    if (line.danger) node.classList.add("danger");
    node.append(this.text(line.label));
    if (line.value) node.append(this.room(line.value));
    node.addEventListener("click", () => {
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

  /** The egg follows the keyboard and the mouse alike. */
  private stop(row: HTMLElement, focus: HTMLElement): HTMLElement {
    row.addEventListener("pointermove", (e) => {
      if (e.pointerType === "mouse" && document.activeElement !== focus && !e.buttons) focus.focus({ preventScroll: true });
    });
    focus.addEventListener("focus", () => {
      this.mark();
      this.felt("move");
    });
    return row;
  }

  private text(words: string): HTMLElement {
    const node = document.createElement("span");
    node.textContent = words;
    return node;
  }

  private room(read: () => string): HTMLElement {
    const node = document.createElement("span");
    node.className = "room";
    this.values.push({ node, read });
    return node;
  }

  private mark(): void {
    const row = document.activeElement?.closest<HTMLElement>(".menu .entry");
    this.list.classList.toggle("marked", !!row);
    if (row) this.list.style.setProperty("--at", `${row.offsetTop + row.offsetHeight / 2}px`);
  }
}
