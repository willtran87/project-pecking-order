// The HUD. Plain DOM: real buttons, real focus, updated in place so nothing
// jumps under a pointer or loses keyboard focus.

import * as B from "../sim/balance.ts";
import type { DayRecord, Game, GameEvent, Hen, PayStyle, Visit } from "../sim/game.ts";
import { goals } from "../sim/goals.ts";
import { AWARDS, type AwardDef } from "../sim/awards.ts";
import { clockTime, daysUntil, dueAt, eggs, holdOn, offers, outlook, rate, type Offer, type Question } from "../sim/offers.ts";
import { traitOf } from "../sim/traits.ts";
import { byUse, heldStill } from "./order.ts";
import { PLACES, outcome, read } from "./memo.ts";
import { about, count, names } from "./people.ts";
import { PICTURES } from "./pictures.ts";

export interface HudActions {
  buy(offer: Offer): void;
  /** Open the board this row is about. */
  ask(question: Question | "people" | "company" | "awards"): void;
  /** Show something the office already has. */
  look(id: B.AssetId): void;
  wakeOne(): void;
  answerPhone(): void;
  /** The phone on a hen's desk that has rung the longest. */
  takeCall(): void;
  /** The memo on the desk. */
  readMemo(): void;
  /** Never mind about the desk. */
  stopSeating(): void;
  letItGo(): void;
  catchGolden(): void;
  handOver(ids: number[]): void;
  /** They know about holding a button in the shop now. */
  learnedHolding(): void;
  pause(): void;
  inset(right: number, bottom: number): void;
}

const TABS = ["flock", "office", "records"] as const;
type Tab = (typeof TABS)[number];

interface Row {
  root: HTMLButtonElement;
  title: HTMLElement;
  owned: HTMLElement;
  detail: HTMLElement;
  note: HTMLElement;
  price: HTMLElement;
  offer: Offer;
}

const $ = <T extends HTMLElement>(selector: string): T => document.querySelector<T>(selector)!;

function el<K extends keyof HTMLElementTagNameMap>(tag: K, className = "", text = ""): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

/** Only touch the DOM when the words change. */
function say(node: HTMLElement, text: string): void {
  if (node.textContent !== text) node.textContent = text;
}

/** Start a CSS animation again, even if it is still running. */
function replay(node: HTMLElement, name: string): void {
  node.classList.remove(name);
  void node.offsetWidth;
  node.classList.add(name);
}

export class Hud {
  private game: Game;
  private actions: HudActions;
  private tab: Tab = "flock";
  private rows = new Map<string, Row>();
  private seen = new Set<string>();
  private chosen = new Set<number>();
  private boxes = new Map<number, HTMLInputElement>();
  /** The hen under the pointer or the focus in the farmer's list. */
  pointed: number | null = null;
  private visitKey = "";
  private toastTimer = 0;
  /** Lines that came in while another was up. */
  private toasts: string[] = [];
  /** Choices and goals the player knows about already. Null until the first look round an office. */
  private known: Set<string> | null = null;
  /** What the big number reads. It rolls to the truth instead of jumping. */
  private reading = -1;
  /** A mouse is over the shop, or something in it was tapped just now. */
  private over = false;
  private touched = -Infinity;
  /** How much of the window the shop takes, on the right and at the bottom. */
  private inset = { right: 0, bottom: 0 };
  private tagWidth = 0;
  private facts: { out: HTMLElement; value: () => string }[] = [];
  private morning = $(".morning");
  private sheet = $(".morning .sheet");
  private hours: HTMLElement[] = [];
  private hour = -1;

  private eggsOut = $(".eggs");
  private of = $(".of");
  private pace = $(".pace");
  private gauge = $(".gauge");
  private fill = $(".gauge .fill");
  private forecast = $(".gauge .forecast");
  private overtime = $(".overtime");
  private truck = $(".workday .truck");
  private panel = $(".panel");
  private visit = $(".visit");
  private tag = $(".tag");
  private toastBox = $(".toast");
  private floor = $(".floor");
  private news = $(".news");
  private wake = $<HTMLButtonElement>(".wake");
  private call = $<HTMLButtonElement>(".call");
  private gold = $<HTMLButtonElement>(".gold");
  private ring = $<HTMLButtonElement>(".ring");
  private seat = $<HTMLButtonElement>(".seat");
  private memo = $<HTMLButtonElement>(".chip.memo");
  /** Who the player is finding a desk for. */
  seating: Hen | null = null;
  /** How many of the service awards the player has. */
  awards = 0;
  knowsHolding = false;
  /** The row that was tapped last, and when the last few times were. */
  private taps: { key: string; at: number[] } = { key: "", at: [] };

  constructor(game: Game, actions: HudActions) {
    this.game = game;
    this.actions = actions;

    const hours = $(".hours");
    for (let h = B.DAY_OPENS_AT; h <= B.DAY_CLOSES_AT; h++) this.hours.push(el("li", "", String(((h + 11) % 12) + 1)));
    hours.append(...this.hours);

    for (const button of document.querySelectorAll<HTMLButtonElement>(".tabs button")) {
      button.addEventListener("click", () => this.show(button.dataset.tab as Tab));
      button.addEventListener("keydown", (e) => {
        if (e.key !== "ArrowRight" && e.key !== "ArrowLeft") return;
        const all = [...document.querySelectorAll<HTMLButtonElement>(".tabs button")];
        const next = all[(all.indexOf(button) + (e.key === "ArrowRight" ? 1 : all.length - 1)) % all.length]!;
        next.focus();
        next.click();
      });
    }
    this.wake.addEventListener("click", () => this.actions.wakeOne());
    this.call.addEventListener("click", () => this.actions.answerPhone());
    this.gold.addEventListener("click", () => this.actions.catchGolden());
    this.ring.addEventListener("click", () => this.actions.takeCall());
    this.seat.addEventListener("click", () => this.actions.stopSeating());
    this.memo.addEventListener("click", () => this.actions.readMemo());
    $(".pause").addEventListener("click", () => this.actions.pause());
    this.sheet.addEventListener("animationend", (e) => {
      if (e.target === this.sheet) this.morning.hidden = true;
    });

    this.panel.addEventListener("pointerenter", (e) => (this.over = e.pointerType === "mouse"));
    this.panel.addEventListener("pointerleave", () => (this.over = false));
    // Down until it is up again, which may be somewhere else.
    this.panel.addEventListener("pointerdown", () => (this.touched = Infinity));
    for (const type of ["pointerup", "pointercancel"]) {
      addEventListener(type, () => (this.touched = Math.min(this.touched, performance.now())));
    }

    const measure = () => {
      // Offsets ignore transforms, so this holds while the shop is sliding in.
      const shop = $(".shop");
      const across = shop.offsetWidth >= innerWidth;
      this.inset = across ? { right: 0, bottom: shop.offsetHeight } : { right: shop.offsetWidth, bottom: 0 };
      this.actions.inset(this.inset.right, this.inset.bottom);
    };
    new ResizeObserver(measure).observe($(".shop"));
    addEventListener("resize", measure);
    measure();
    // On a phone all three share the strip above the shop, and a line of news must not sit on a button.
    const strip = new ResizeObserver(() => {
      const note = this.visit.classList.contains("note") && !this.visit.hidden ? this.visit.offsetHeight + 8 : 0;
      this.toastBox.style.setProperty("--over", `${Math.max(this.floor.offsetHeight, note)}px`);
    });
    strip.observe(this.floor);
    strip.observe(this.visit);
    this.show("flock");
  }

  setGame(game: Game): void {
    this.game = game;
    this.visitKey = "";
    this.visit.hidden = true;
    this.morning.hidden = true;
    this.hush();
    this.known = null;
    this.seen.clear();
    this.reading = -1;
    this.seating = null;
    this.markVisit();
    this.show("flock");
  }

  /** He comes for half of it earlier on, in some offices. */
  private markVisit(): void {
    const { place, state, firstVisit } = this.game;
    const at = (B.DAY_SECONDS - firstVisit) / (B.DAY_SECONDS / (B.DAY_CLOSES_AT - B.DAY_OPENS_AT));
    this.hours.forEach((li, i) => li.classList.toggle("visit-too", place.twice === true && !state.truck && i === at));
  }

  // ---- Shop ---------------------------------------------------------------

  /** The first, second or third of them, from the keyboard. */
  turnTo(n: number): void {
    const tab = TABS[n - 1];
    if (tab && tab !== this.tab) this.show(tab);
  }

  /** The next one along, or the one before. */
  turn(by: 1 | -1): void {
    this.show(TABS[(TABS.indexOf(this.tab) + by + TABS.length) % TABS.length]!);
  }

  private show(tab: Tab): void {
    this.tab = tab;
    for (const b of document.querySelectorAll<HTMLButtonElement>(".tabs button")) {
      const on = b.dataset.tab === tab;
      b.setAttribute("aria-selected", String(on));
      b.tabIndex = on ? 0 : -1;
    }
    this.panel.setAttribute("aria-labelledby", `tab-${tab}`);
    this.panel.replaceChildren();
    this.panel.scrollTop = 0;
    this.rows.clear();
    this.facts = [];
    if (tab === "records") this.records();
    else this.updateShop();
  }

  private makeRow(offer: Offer): Row {
    const root = el("button", "row");
    root.type = "button";
    const img = el("img");
    img.alt = "";
    img.width = img.height = 60;
    const src = PICTURES.get(offer.asset ?? (offer.rank !== undefined ? `rank-${offer.rank}` : offer.key));
    if (src) img.src = src;
    const text = el("span", "text");
    const title = el("span", "name");
    const detail = el("span", "detail");
    const note = el("span", "note");
    text.append(title, detail, note);
    const deal = el("span", "deal");
    const price = el("span", "price");
    const owned = el("span", "owned");
    deal.append(price, owned);
    root.append(img, text, deal);
    const row: Row = { root, title, owned, detail, note, price, offer };

    const buy = (what: Offer): boolean => {
      const before = this.game.state.eggs;
      this.actions.buy(what);
      if (this.game.state.eggs >= before) return false;
      replay(root, "bought");
      return true;
    };
    // Hold to keep buying, with a mouse, a finger or Enter. What it buys next is worked
    // out fresh each time, because the row may not have caught up with the last one.
    let hold = 0;
    /** How many this press has bought. */
    let bought = 0;
    const stop = () => clearTimeout(hold);
    const again = () => {
      hold = window.setTimeout(() => {
        const next = root.isConnected ? holdOn(this.game, offer.key) : null;
        // If it was tight to begin with, letting go still buys the one that was tapped.
        if (next === "tight") this.toast(bought ? `Stopped there. One more would cut it fine for ${dueAt(this.game)}.` : `It is tight for ${dueAt(this.game)}. One at a time from here.`, true);
        if (next === null || next === "tight" || !buy(next)) return;
        bought++;
        if (bought > 1) this.knowNow();
        again();
      }, 130);
    };
    const press = (already: number) => {
      stop();
      bought = already;
      hold = window.setTimeout(again, 420);
    };
    root.addEventListener("click", (e) => {
      // Letting go after a hold is a click too, but nobody means it as one more.
      if (bought && e.detail > 0) return;
      const what = row.offer;
      if (what.asks) return this.game.state.visit ? undefined : this.actions.ask(what.asks);
      if (what.price === null) return what.asset && this.actions.look(what.asset);
      if (buy(what)) this.tapped(what.key);
    });
    root.addEventListener("pointerdown", (e) => {
      if (e.button !== 0) return;
      // A browser ties a finger to what it first touched, so sliding off would go on buying.
      const under = e.target as Element;
      if (under.hasPointerCapture(e.pointerId)) under.releasePointerCapture(e.pointerId);
      press(0);
    });
    for (const type of ["pointerup", "pointerleave", "pointercancel", "keyup", "blur"] as const) root.addEventListener(type, stop);
    root.addEventListener("keydown", (e) => {
      if (e.key !== "Enter") return;
      // By itself a held key clicks thirty times a second.
      if (e.repeat) e.preventDefault();
      else press(1);
    });
    // On a phone, holding a picture offers to save it.
    root.addEventListener("contextmenu", (e) => e.preventDefault());
    for (const name of ["fresh", "bought"]) root.addEventListener("animationend", () => root.classList.remove(name));
    return row;
  }

  private knowNow(): void {
    if (this.knowsHolding) return;
    this.knowsHolding = true;
    this.actions.learnedHolding();
  }

  /** Somebody buying the same thing one tap at a time has not heard that there is another way. */
  private tapped(key: string): void {
    if (this.knowsHolding) return;
    const now = performance.now();
    this.taps = { key, at: [...(this.taps.key === key ? this.taps.at : []), now].filter((at) => now - at < 6000) };
    const next = this.taps.at.length < 3 ? null : holdOn(this.game, key);
    if (next === null || next === "tight") return;
    this.knowNow();
    this.toast("Hold the button to keep buying. It stops before you run short.");
  }

  private updateShop(): void {
    const all = offers(this.game);
    for (const tab of ["flock", "office"] as const) {
      // A choice that can wait for ever is not news. One that has just opened up is.
      $(`#tab-${tab}`).toggleAttribute("data-news", all.some((o) => o.group === tab && this.affordable(o) && !this.seen.has(`${o.key} opened`)));
    }
    this.look(all);
    if (this.tab === "records") return;
    const list = all.filter((o) => o.group === this.tab);
    // Assets show up a little before they can be afforded, not all at once.
    const reach = Math.max(400, this.game.state.totals.laid * 1.5);
    const shown = list.filter((o) => {
      if (!o.asset || o.price === null || this.seen.has(o.key) || o.price <= reach) {
        this.seen.add(o.key);
        return true;
      }
      return false;
    });
    const listed = shown.map((o) => ({ key: o.key, sold: o.price === null, blocked: o.blocked !== null }));
    const busy = this.over || performance.now() - this.touched < 1500 || this.panel.querySelector(":focus-visible, :root[data-pad] :focus") !== null;
    const order = busy ? heldStill([...this.rows.keys()], listed) : byUse(listed);
    shown.sort((a, b) => order.indexOf(a.key) - order.indexOf(b.key));
    shown.forEach((offer, i) => {
      let row = this.rows.get(offer.key);
      if (!row) {
        row = this.makeRow(offer);
        this.rows.set(offer.key, row);
      }
      if (this.panel.children[i] !== row.root) this.panel.insertBefore(row.root, this.panel.children[i] ?? null);
      // It gets shorter for the same reasons it sinks, and so not under a hand either.
      if (!busy || !row.root.isConnected || row.root.dataset.size === undefined) {
        row.root.dataset.size = offer.price === null || (offer.blocked && !offer.asks) ? "small" : "full";
      }
      this.fillRow(row, offer);
      if (offer.asks && !offer.blocked) this.seen.add(`${offer.key} opened`);
    });
    for (const [key, row] of this.rows) {
      if (shown.some((o) => o.key === key)) continue;
      row.root.remove();
      this.rows.delete(key);
    }
    // The map remembers the order on screen, for the next time it has to hold still.
    this.rows = new Map(shown.map((o) => [o.key, this.rows.get(o.key)!]));
  }

  /** Something for the wall. `late` ones were due before anybody looked. */
  award(given: readonly AwardDef[], late: boolean): void {
    // It is the same news as the goal, so once is enough.
    for (const { goal } of given) if (goal) this.known?.add(goal);
    if (late && given.length > 1) this.toast(`${given.length} service awards were waiting for you. They are under Records.`);
    else for (const { name, what } of given) this.toast(`Service award: ${name}. ${what}.`);
  }

  /** Says it once when a choice opens up or a goal is reached, but not about how things already were. */
  private look(all: readonly Offer[]): void {
    const now = new Map<string, string>();
    for (const o of all) {
      if (!o.asks || o.blocked) continue;
      now.set(o.asks, o.asks === "manager" ? "One of your hens can be office manager now. Look under Flock." : "You can move to a bigger office. Look under Office.");
    }
    for (const goal of goals(this.game)) if (goal.at >= goal.of) now.set(goal.id, goal.said);
    if (this.known) for (const [id, said] of now) if (!this.known.has(id)) this.toast(said);
    this.known = new Set([...(this.known ?? []), ...now.keys()]);
  }

  private affordable(offer: Offer): boolean {
    const s = this.game.state;
    return offer.price !== null && !offer.blocked && !s.visit && s.eggs >= offer.price;
  }

  private fillRow(row: Row, offer: Offer): void {
    const s = this.game.state;
    row.offer = offer;
    say(row.title, offer.title);
    say(row.owned, offer.owned);
    say(row.detail, offer.detail);
    const sold = offer.price === null;
    const canBuy = this.affordable(offer);
    if (canBuy && row.root.getAttribute("aria-disabled") === "true") replay(row.root, "fresh");
    // What is here already can still be looked at.
    row.root.setAttribute("aria-disabled", String(!canBuy && !(sold && offer.asset && !s.visit) && !(offer.asks && !s.visit)));
    row.root.classList.toggle("sold", sold);
    row.root.classList.toggle("asks", offer.asks !== undefined);
    say(row.price, offer.word ?? (sold ? (offer.asset ? "In the office" : offer.key === "lease" ? "All open" : offer.key === "truck" ? "Yours" : "All hired") : eggs(offer.price!)));
    row.price.style.setProperty("--have", sold || offer.asks ? "0" : String(Math.min(1, s.eggs / offer.price!)));

    let note = "";
    let tone = "";
    if (offer.blocked) note = offer.blocked;
    else if (canBuy) {
      const o = outlook(this.game, offer);
      if (o.kind === "short") {
        note = o.more === null ? `Leaves you ${eggs(Math.max(1, o.by))} short` : `Puts you ${eggs(Math.max(1, o.more))} further behind`;
        tone = "bad";
      } else if (o.kind === "pays") {
        note = "Pays for itself today";
        tone = "good";
      }
    } else if (offer.key === "truck" && !sold) {
      const days = daysUntil(this.game, offer.price!);
      // Before that it is only a number to be sad about.
      if (days !== null && days < 100) note = days === 1 ? "You could have it tomorrow" : `${days} days away at this rate`;
    }
    say(row.note, note);
    row.note.dataset.tone = tone;
  }

  // ---- Records ------------------------------------------------------------

  private records(): void {
    const s = this.game.state;
    if (s.days.length > 0) this.panel.append(this.daysChart(s.days));
    const files = (label: string, value: () => string, ask: "people" | "company" | "awards") => {
      const button = el("button", "files");
      button.type = "button";
      const out = el("span", "", value());
      button.append(el("span", "", label), out);
      this.facts.push({ out, value });
      button.addEventListener("click", () => this.actions.ask(ask));
      this.panel.append(button);
    };
    files("Personnel files", () => count(s.hens.length + (s.manager ? 1 : 0), "hen"), "people");
    files("Service awards", () => `${this.awards} of ${AWARDS.length}`, "awards");
    if (s.company.past.length) files("The company", () => `Office ${s.company.office + 1}`, "company");
    const facts = el("dl", "facts");
    const fact = (name: string, value: () => string) => {
      const div = el("div");
      const out = el("dd", "", value());
      div.append(el("dt", "", name), out);
      facts.append(div);
      this.facts.push({ out, value });
    };
    const days = (n: number) => count(n, "day");
    fact("Eggs laid", () => eggs(s.totals.laid));
    fact("Targets met", () => `${s.totals.met} of ${s.totals.met + s.totals.missed}`);
    fact("Best streak", () => days(s.totals.bestStreak));
    fact("Best layer", () => {
      const hen = s.hens.reduce((a, b) => (b.laid > a.laid ? b : a));
      return `${hen.name}, ${eggs(hen.laid)}`;
    });
    fact("Longest here", () => {
      const hen = s.hens.reduce((a, b) => (b.days > a.days ? b : a));
      return `${hen.name}, ${days(hen.days)}`;
    });
    fact("Hens taken", () => String(s.totals.lost));
    this.panel.append(el("h2", "", "Goals for this office"));
    const aims = el("dl", "facts goals");
    for (const { id, name } of goals(this.game)) {
      const div = el("div");
      const out = el("dd");
      div.append(el("dt", "", name), out);
      aims.append(div);
      this.facts.push({ out, value: () => {
        const goal = goals(this.game).find((other) => other.id === id)!;
        const done = goal.at >= goal.of;
        div.classList.toggle("done", done);
        return done ? "Done" : `${goal.at} of ${goal.of}`;
      } });
    }
    for (const { out, value } of this.facts) say(out, value());
    this.panel.append(aims);
    this.panel.append(el("h2", "", "So far"), facts);

    // Some of them went of their own accord.
    this.panel.append(el("h2", "", s.departed.some((d) => d.to) ? "No longer with us" : "Gone with the farmer"));
    if (s.departed.length === 0) {
      this.panel.append(el("p", "empty", "Nobody yet. Meet the target by 5:00."));
    } else {
      const list = el("ul", "gone");
      for (const d of s.departed) {
        const li = el("li");
        li.append(el("span", "", d.name), el("span", "", `${B.RANKS[d.rank]!.name}, day ${d.day}${d.to ? `, to ${PLACES[d.to]}` : ""}`));
        list.append(li);
      }
      this.panel.append(list);
    }
  }

  /**
   * How full the tank was at 5:00, each day against its own target. The targets
   * grow a thousandfold in a month, so eggs themselves would not fit one scale.
   */
  private daysChart(days: readonly DayRecord[]): HTMLElement {
    const chart = el("section", "days");
    const share = (d: DayRecord) => d.held / d.quota;
    const top = Math.min(3, Math.max(1.3, ...days.map(share)));
    const head = el("h2", "", "In the tank at 5:00");
    const out = el("p", "readout");
    const plot = el("div", "plot");
    plot.style.setProperty("--line", String(1 / top));
    plot.append(el("span", "due", "Target"));
    const words = (d: DayRecord) => {
      const went = d.taken === 0 ? "" : d.taken === 1 ? ". 1 hen went" : `. ${d.taken} hens went`;
      return `Day ${d.day}: ${eggs(d.held)} of ${eggs(d.quota)}${went}`;
    };
    const bars = days.map((d) => {
      const bar = el("button", d.held >= d.quota ? "bar" : "bar short");
      bar.type = "button";
      bar.setAttribute("aria-label", words(d));
      bar.style.setProperty("--tall", String(Math.min(share(d), top) / top));
      bar.append(el("span"));
      return bar;
    });
    const read = (i: number) => {
      say(out, words(days[i]!));
      bars.forEach((b, j) => {
        b.classList.toggle("on", i === j);
        b.tabIndex = i === j ? 0 : -1;
      });
    };
    bars.forEach((bar, i) => {
      bar.addEventListener("pointerenter", () => read(i));
      bar.addEventListener("focus", () => read(i));
      bar.addEventListener("click", () => read(i));
      bar.addEventListener("keydown", (e) => {
        const to = e.key === "ArrowLeft" ? i - 1 : e.key === "ArrowRight" ? i + 1 : -1;
        if (e.key === "ArrowLeft" || e.key === "ArrowRight") e.stopPropagation();
        if (!bars[to]) return;
        read(to);
        bars[to].focus();
      });
    });
    plot.addEventListener("pointerleave", () => read(days.length - 1));
    plot.append(...bars);
    read(days.length - 1);
    chart.append(head, plot);
    if (days.some((d) => d.held < d.quota)) {
      const key = el("p", "key");
      key.append(el("span", "met", "Met"), el("span", "short", "Short"));
      chart.append(key);
    }
    chart.append(out);
    return chart;
  }

  // ---- Every frame or so --------------------------------------------------

  update(): void {
    const s = this.game.state;
    const due = this.game.due;
    const quota = due.amount;
    const calm = s.truck || s.moving !== null;
    const held = Math.floor(s.eggs);
    say(this.eggsOut, eggs(this.roll(held)));
    // Once he has been paid, what is in the tank is the player's.
    const collected = s.visit !== null && s.visit.stage !== "arrive" && s.visit.stage !== "wait";
    say(this.of, calm ? "in the tank" : collected ? "left in the tank" : s.visit ? `of ${eggs(quota)} due now` : `of ${eggs(quota)} due at ${dueAt(this.game)}`);
    say($(".day"), `Day ${s.day}`);
    say($(".time"), clockTime(s.clock));

    const projected = Math.floor(this.game.projected);
    const spare = projected - quota;
    const towards = s.visit?.paid ?? held;
    const laying = s.today.stop > 0 ? "nobody laying" : `laying ${rate(this.game.rate)}`;
    this.gauge.hidden = calm;
    this.fill.style.transform = `scaleX(${Math.min(1, towards / Math.max(1, quota))})`;
    this.forecast.style.transform = `scaleX(${s.visit ? 0 : Math.min(1, projected / Math.max(1, quota))})`;
    this.gauge.setAttribute("aria-label", `${eggs(towards)} of ${eggs(quota)} eggs`);
    const box = $(".target");
    box.dataset.mood = calm ? "pace" : s.visit ? "visit" : held >= quota ? "ready" : spare >= 0 ? "pace" : "short";
    if (s.moving) say(this.pace, "Moving day");
    else if (s.truck) say(this.pace, `Nothing is due, ${laying}`);
    else if (s.visit) say(this.pace, settled(s.visit, s.letGo));
    else if (held >= quota) say(this.pace, `Ready. ${eggs(held - quota)} spare, ${laying}`);
    else if (spare >= 0) say(this.pace, `On pace for ${eggs(projected)}, ${laying}`);
    else say(this.pace, `On pace to be ${eggs(Math.max(1, -spare))} short`);

    const extras: string[] = [];
    if (s.managed && s.manager && !s.moving) extras.push(`${s.manager.name} runs today`);
    if (!s.visit) {
      if (s.today.stop > 0) extras.push("Everybody has stopped for cake");
      else if (s.today.awake) extras.push("Nobody dozes off today");
      if (s.today.tired) extras.push("They stayed late, and doze off twice as often today");
      if (s.today.bet > 0) extras.push(`The bet is ${eggs(s.today.bet)} by ${dueAt(this.game)}`);
    }
    // Short today, so it is over. No need to go on about it.
    if (s.streak > 0 && !s.visit?.shortfall) extras.push(`${s.streak}-day streak: hens lay ${Math.round(this.game.streakBonus * 100)}% more`);
    if (s.overtime >= 1 && !s.moving) extras.push(`${eggs(s.overtime)} overtime eggs arrive ${s.truck || this.game.place.twice ? "after 5:00" : "after the farmer's visit"}`);
    this.overtime.hidden = extras.length === 0;
    say(this.overtime, extras.join(". "));

    const done = 1 - s.clock / B.DAY_SECONDS;
    this.truck.style.left = `${done * 100}%`;
    const now = Math.floor(done * (this.hours.length - 1));
    if (now !== this.hour) {
      this.hour = now;
      this.hours.forEach((li, i) => {
        li.classList.toggle("past", i < now);
        li.classList.toggle("now", i === now);
      });
    }

    const asleep = s.hens.filter((h) => h.nap > 0).length;
    this.wake.hidden = asleep === 0 || s.visit !== null;
    say(this.wake, asleep === 1 ? "1 hen asleep. Wake her" : `${asleep} hens asleep. Wake one`);
    this.call.hidden = s.phone <= 0;
    const calls = s.calls.length;
    this.ring.hidden = calls === 0 || s.visit !== null;
    if (calls) say(this.ring, calls === 1 ? `Take ${this.game.hen(s.calls[0]!.hen)?.name ?? "her"}'s call` : `${calls} calls waiting. Take one`);
    this.seat.hidden = this.seating === null;
    if (this.seating) say(this.seat, `Choose a desk for ${this.seating.name}, or cancel`);
    this.gold.hidden = s.golden <= 0;
    this.memo.hidden = s.memo === null || s.visit !== null;
    if (s.memo) say(this.memo, `Memo: ${read(this.game, s.memo).about}`);

    for (const fact of this.facts) say(fact.out, fact.value());
    this.updateShop();
    this.updateVisit();
  }

  /** Big changes roll past; what the hens lay just ticks up. */
  private roll(held: number): number {
    const gap = held - this.reading;
    if (this.reading < 0 || Math.abs(gap) <= Math.max(12, held * 0.02)) this.reading = held;
    else this.reading += Math.trunc(gap * 0.5);
    return this.reading;
  }

  // ---- The farmer ---------------------------------------------------------

  private updateVisit(): void {
    const v = this.game.state.visit;
    const key = v ? v.stage : "";
    if (key !== this.visitKey) {
      this.visitKey = key;
      this.visit.hidden = true;
      this.visit.replaceChildren();
      this.pointed = null;
      this.boxes.clear();
      if (v?.stage === "arrive" && !this.game.state.moving && !this.game.state.truck) this.tell("The farmer is here.");
      if (v?.stage === "choose") this.askWho();
      if (v?.stage === "leave") this.farewell();
      if (v?.stage === "wait") this.note("The farmer is in the chair by the door", `He is ${eggs(v.shortfall)} eggs short. He says there is no hurry.`);
      if (v?.stage === "nobody") this.note("5:00", "Nobody came.");
      const { moving } = this.game.state;
      if (moving && v?.stage === "arrive") this.note("Moving day", "The farmer has borrowed a bigger truck.");
      if (moving && v?.stage === "load") this.note(`${count(v.taken.length, "hen")} ${v.taken.length === 1 ? "goes" : "go"} with the farmer`, `${names(this.game.state.hens.map((h) => h.name))} stay with you.`);
    }
    if (v?.stage === "choose") {
      const bar = this.visit.querySelector<HTMLElement>(".patience span");
      if (bar) bar.style.transform = `scaleX(${v.left / B.VISIT.choose})`;
    }
  }

  /** A slip of paper with something on it to know, and nothing to do. */
  private note(head: string, words: string, tone = "met"): void {
    this.visit.className = `visit note ${tone}`;
    this.visit.hidden = false;
    const title = el("h2", "", head);
    title.id = "visit-title";
    this.visit.replaceChildren(title, el("p", "", words));
    this.tell(`${head}. ${words}`);
  }

  /** What anybody can see, for those who listen instead. */
  private tell(words: string): void {
    this.news.textContent = words;
  }

  private askWho(): void {
    const g = this.game;
    const v = g.state.visit!;
    this.visit.className = "visit choose";
    this.visit.hidden = false;
    const title = el("h2", "", `The farmer is ${eggs(v.shortfall)} eggs short. Who goes?`);
    title.id = "visit-title";
    const help = el("p", "", "Each hen covers what she lays in half a day. Juniors are cheap to replace. Seniors keep your desks full.");
    const presets = el("div", "presets");
    const list = el("ul", "line");
    const { boxes } = this;
    const line = [...g.state.hens].sort((a, b) => a.rank - b.rank || a.id - b.id);
    for (const hen of line) {
      const li = el("li");
      const label = el("label");
      const box = el("input");
      box.type = "checkbox";
      boxes.set(hen.id, box);
      const covers = g.covers(hen);
      box.addEventListener("change", () => {
        if (box.checked) this.chosen.add(hen.id);
        else this.chosen.delete(hen.id);
        refresh();
      });
      const img = el("img");
      img.alt = "";
      img.src = PICTURES.get(`rank-${hen.rank}`) ?? "";
      const who = el("span", "who");
      who.append(el("b", "", hen.name), el("span", "", `${B.RANKS[hen.rank]!.name}, ${traitOf(hen)?.name.toLowerCase() ?? `${count(hen.days, "day")} here`}`));
      const known = about(g, hen);
      if (known) label.title = known;
      label.append(box, img, who, el("span", "covers", covers > 0 ? eggs(covers) : "New today, covers 0"));
      li.append(label);
      label.addEventListener("pointerenter", (e) => e.pointerType === "mouse" && (this.pointed = hen.id));
      label.addEventListener("pointerleave", () => (this.pointed = null));
      box.addEventListener("focus", () => box.matches(":focus-visible, :root[data-pad] :focus") && (this.pointed = hen.id));
      box.addEventListener("blur", () => (this.pointed = null));
      list.append(li);
    }
    const foot = el("div", "foot");
    const sum = el("p", "sum");
    const go = el("button", "go", "Hand them over");
    go.type = "button";
    go.addEventListener("click", () => this.actions.handOver([...this.chosen]));
    const patience = el("div", "patience");
    patience.append(el("span"));
    foot.append(sum, go);
    const choose = (style: PayStyle) => {
      this.chosen = new Set(g.suggestPayment(style));
      for (const [id, box] of boxes) box.checked = this.chosen.has(id);
      refresh();
      const first = line.find((h) => this.chosen.has(h.id));
      const row = first && boxes.get(first.id)!.closest("li");
      if (row) list.scrollTop = row.offsetTop - list.offsetTop - 4;
    };
    for (const [style, words] of [["juniors", "Juniors first"], ["seniors", "As few as possible"]] as const) {
      const n = g.suggestPayment(style).length;
      const button = el("button", "preset", `${words} (${n})`);
      button.type = "button";
      button.addEventListener("click", () => choose(style));
      presets.append(button);
    }
    if (g.canLetGo) {
      const button = el("button", "preset", "Ask him to let it go");
      button.type = "button";
      button.addEventListener("click", () => this.actions.letItGo());
      presets.append(button);
    }
    this.visit.replaceChildren(title, help, presets, list, foot, patience);

    const refresh = () => {
      const ids = [...this.chosen];
      g.pick(ids);
      const value = g.valueOf(ids);
      const ok = g.settles(ids);
      go.disabled = !ok;
      go.textContent = ids.length === 1 ? "Hand her over" : "Hand them over";
      const all = ids.length === g.mostHeTakes && value < v.shortfall;
      if (ids.length > g.mostHeTakes) sum.textContent = "He always leaves you one. Keep somebody.";
      else if (all) sum.textContent = "It does not cover it, but he will call it even.";
      else if (ok) sum.textContent = `Covers ${eggs(value)} of ${eggs(v.shortfall)}`;
      else sum.textContent = `Covers ${eggs(value)} of ${eggs(v.shortfall)}. Pick ${eggs(v.shortfall - value)} more`;
    };
    choose("juniors");
    go.focus({ preventScroll: true });
  }

  /** She was tapped at her desk instead of in the list. */
  toggle(id: number): void {
    const box = this.boxes.get(id);
    if (!box) return;
    box.click();
    box.closest("li")!.scrollIntoView({ block: "nearest" });
  }

  private farewell(): void {
    const s = this.game.state;
    const v = s.visit!;
    const met = v.shortfall === 0;
    const gone = v.taken.length;
    const news = met
      ? s.clock > 0 ? "He has the first half" : "Target met"
      : gone === 0
        ? s.hens.length > 1 ? "The farmer lets it go, this once" : `The farmer leaves you ${s.hens[0]!.name}`
        : gone === 1
          ? `${v.taken[0]!.name} has left the company`
          : `${gone} hens have left the company`;
    const spare = Math.floor(s.eggs);
    // The other half is still to come, and so is most of the day.
    const next = s.clock > 0
      ? `He is back at 5:00 for ${eggs(this.otherHalf)}.`
      : `Tomorrow the farmer wants ${eggs(v.nextQuota)}.${met && spare > 0 ? ` You start with ${eggs(spare)}.` : ""}`;
    this.note(news, next, met || gone === 0 && s.hens.length > 1 ? "met" : "missed");
  }

  private get otherHalf(): number {
    const { quota } = this.game.state;
    return quota - Math.ceil(quota / 2);
  }

  // ---- Bits and pieces ----------------------------------------------------

  on(e: GameEvent): void {
    if (e.type === "phone") this.toast("The phone is ringing. It's the farmer.");
    if (e.type === "phoneAnswered") this.toast("You kept the farmer talking for 15 seconds.");
    if (e.type === "golden") this.toast("A golden egg rolled out of the nest.");
    if (e.type === "goldenCaught") this.toast(`Golden egg: ${eggs(e.amount)} eggs`);
    if (e.type === "goldenSwept") this.toast(`The floor polisher brought in a golden egg: ${eggs(e.amount)} eggs`);
    if (e.type === "asset") this.markVisit();
    if (e.type === "memo") {
      const { memo, filed } = this.game.state;
      if (filed.length === 1) this.toast(`Your first memo. It can wait until ${dueAt(this.game)}, and nothing happens if you leave it.`);
      if (memo) this.tell(`A memo has come: ${read(this.game, memo).about}.`);
    }
    if (e.type === "memoAnswered" && e.yes) {
      const news = outcome(this.game, e.memo);
      if (news) this.toast(news, true);
    }
    if (e.type === "left") this.toast(`${e.name} has gone to ${PLACES[e.to]}.`, true);
    if (e.type === "betWon") this.toast(`You won the bet. The farmer wants ${Math.round((1 - B.BET.won) * 100)}% less tomorrow.`, true);
    if (e.type === "betLost") this.toast(`You lost the bet. The farmer wants ${Math.round((B.BET.lost - 1) * 100)}% more tomorrow.`, true);
    if (e.type === "newDay") {
      const { quiet, pods } = this.game.state;
      const news: string[] = [];
      if (quiet.length) news.push(quiet.length === pods && pods > 1 ? "The office is quiet this morning." : `${names(quiet.map((pod) => B.DEPARTMENTS[pod]!))} ${quiet.length === 1 ? "is" : "are"} quiet this morning.`);
      if (e.overtime > 0) news.push(`Payroll released ${eggs(e.overtime)} overtime eggs.`);
      if (news.length) this.toast(news.join(" "));
    }
    if (e.type === "manager") this.toast(`${this.game.hen(e.hen)!.name} has the desk by the door.`);
    if (e.type === "truck") {
      this.markVisit();
      this.toast("The truck is yours. The farmer walked home.");
    }
    if (e.type === "newDay" && this.tab === "records") this.show("records");
    if (e.type === "newDay") this.turnPage();
  }

  /** A new day: the page on the desk calendar, torn off once it has been read. */
  private turnPage(): void {
    const s = this.game.state;
    say($(".morning b"), "Day");
    say($(".morning i"), String(s.day));
    const due = s.truck ? "Nothing due" : `${eggs(this.game.due.amount)} due at ${dueAt(this.game)}`;
    say($(".morning small"), due);
    this.tell(`Day ${s.day}. ${due}.`);
    this.morning.hidden = false;
    replay(this.sheet, "torn");
  }

  /** Something is about to cover the middle of the picture. */
  clearTheWay(): void {
    this.morning.hidden = true;
  }

  /** The target is met, with the day still running. */
  cheer(): void {
    replay($(".target"), "cheer");
    this.tell(`You have the ${eggs(this.game.due.amount)} he wants.`);
  }

  /** A line about something that has just happened. Two at once take turns, unless it cannot wait. */
  toast(text: string, now = false): void {
    if (now) this.hush();
    if (!this.toastTimer) this.read(text);
    else if (this.toastBox.textContent !== text && !this.toasts.includes(text)) this.toasts.push(text);
  }

  private read(text: string): void {
    this.toastBox.textContent = text;
    this.toastBox.classList.add("on");
    const next = () => {
      const waiting = this.toasts.shift();
      if (waiting !== undefined) this.read(waiting);
      return waiting !== undefined;
    };
    // Long enough to be read, and longer if nobody is waiting.
    this.toastTimer = window.setTimeout(() => {
      if (!next()) this.toastTimer = window.setTimeout(() => next() || this.hush(), 1500);
    }, 2700);
  }

  private hush(): void {
    clearTimeout(this.toastTimer);
    this.toastTimer = 0;
    this.toasts = [];
    this.toastBox.classList.remove("on");
  }

  /** The words have changed size. */
  resized(): void {
    this.tagWidth = 0;
  }

  /** "+12" over a hen the player tapped. */
  floater(x: number, y: number, amount: number): void {
    const node = el("span", "", `+${eggs(Math.max(1, amount))}`);
    node.style.left = `${x}px`;
    node.style.top = `${y}px`;
    node.addEventListener("animationend", () => node.remove());
    $(".floaters").append(node);
  }

  nameTag(hen: Hen | null, at: { x: number; y: number } | null, news = ""): void {
    const width = innerWidth - this.inset.right;
    // She may be out of the picture, or behind the shop.
    const seen = hen && at && at.x > 0 && at.x < width && at.y > 0 && at.y < innerHeight - this.inset.bottom;
    this.tag.hidden = !seen;
    if (!seen) return;
    const before = this.tag.textContent;
    const boss = hen.id === this.game.state.manager?.id;
    const trait = traitOf(hen);
    const now = news || (boss ? (this.game.state.managed ? "Runs today" : "Off the floor") : hen.nap > 0 ? "Asleep" : `${eggs(hen.laid)} laid`);
    say(this.tag, `${hen.name}, ${boss ? "office manager" : B.RANKS[hen.rank]!.name.toLowerCase()}. ${trait && !news ? `${trait.name}. ` : ""}${now}`);
    if (this.tag.textContent !== before || !this.tagWidth) this.tagWidth = this.tag.offsetWidth;
    const half = this.tagWidth / 2 + 8;
    const x = Math.min(Math.max(at.x, half), width - half);
    this.tag.style.transform = `translate(${Math.round(x)}px, ${Math.round(at.y)}px) translate(-50%, -100%)`;
  }
}

/** Where things stand with the farmer. */
function settled(v: Visit, letGo: boolean): string {
  if (v.shortfall === 0) return "The farmer has his eggs";
  if (v.stage === "leave" && v.taken.length === 0 && letGo) return "The farmer lets it go";
  if (v.taken.length === 0) return `The farmer is ${eggs(v.shortfall)} short`;
  return `He takes ${v.taken.length === 1 ? v.taken[0]!.name : `${v.taken.length} hens`} instead`;
}
