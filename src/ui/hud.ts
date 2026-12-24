// The HUD. Plain DOM: real buttons, real focus, updated in place so nothing
// jumps under a pointer or loses keyboard focus.

import * as B from "../sim/balance.ts";
import type { Game, GameEvent, PayStyle } from "../sim/game.ts";
import { eggs, offers, outlook, rate, type Offer } from "../sim/offers.ts";

export interface HudActions {
  buy(offer: Offer): void;
  wakeOne(): void;
  answerPhone(): void;
  catchGolden(): void;
  handOver(ids: number[]): void;
  mute(muted: boolean): void;
  startOver(): void;
  inset(right: number, bottom: number): void;
}

type Tab = "flock" | "office" | "records";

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
  private thumbs: Map<string, string>;
  private tab: Tab = "flock";
  private rows = new Map<string, Row>();
  private seen = new Set<string>();
  private chosen = new Set<number>();
  private visitKey = "";
  private toastTimer = 0;
  private muted: boolean;
  private confirming = false;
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
  private wake = $<HTMLButtonElement>(".wake");
  private call = $<HTMLButtonElement>(".call");
  private gold = $<HTMLButtonElement>(".gold");

  constructor(game: Game, thumbs: Map<string, string>, muted: boolean, actions: HudActions) {
    this.game = game;
    this.thumbs = thumbs;
    this.actions = actions;
    this.muted = muted;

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

    const measure = () => {
      // Offsets ignore transforms, so this holds while the shop is sliding in.
      const shop = $(".shop");
      if (shop.offsetWidth >= innerWidth) this.actions.inset(0, shop.offsetHeight);
      else this.actions.inset(shop.offsetWidth, 0);
    };
    new ResizeObserver(measure).observe($(".shop"));
    addEventListener("resize", measure);
    measure();
    this.show("flock");
  }

  setGame(game: Game): void {
    this.game = game;
    this.visitKey = "";
    this.confirming = false;
    this.show("flock");
  }

  // ---- Shop ---------------------------------------------------------------

  private show(tab: Tab): void {
    this.tab = tab;
    this.confirming = false;
    for (const b of document.querySelectorAll<HTMLButtonElement>(".tabs button")) {
      const on = b.dataset.tab === tab;
      b.setAttribute("aria-selected", String(on));
      b.tabIndex = on ? 0 : -1;
    }
    this.panel.setAttribute("aria-labelledby", `tab-${tab}`);
    this.panel.replaceChildren();
    this.panel.scrollTop = 0;
    this.rows.clear();
    if (tab === "records") this.records();
    else this.updateShop();
  }

  private makeRow(offer: Offer): Row {
    const root = el("button", "row");
    root.type = "button";
    const img = el("img");
    img.alt = "";
    img.width = img.height = 60;
    const src = this.thumbs.get(offer.asset ?? (offer.rank !== undefined ? `rank-${offer.rank}` : offer.key));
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

    // Hold to keep buying.
    let hold = 0;
    const stop = () => {
      clearTimeout(hold);
      hold = 0;
    };
    const again = () => {
      hold = window.setTimeout(() => {
        if (root.getAttribute("aria-disabled") === "true") return stop();
        buy();
        again();
      }, 130);
    };
    const buy = () => {
      const before = this.game.state.eggs;
      this.actions.buy(row.offer);
      if (this.game.state.eggs < before) replay(root, "bought");
    };
    for (const name of ["fresh", "bought"]) root.addEventListener("animationend", () => root.classList.remove(name));
    root.addEventListener("click", buy);
    root.addEventListener("pointerdown", () => {
      stop();
      hold = window.setTimeout(again, 420);
    });
    for (const type of ["pointerup", "pointerleave", "pointercancel"] as const) root.addEventListener(type, stop);
    return row;
  }

  private updateShop(): void {
    const all = offers(this.game);
    for (const tab of ["flock", "office"] as const) {
      $(`#tab-${tab}`).toggleAttribute("data-news", all.some((o) => o.group === tab && this.affordable(o)));
    }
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
    // Things already bought sink to the bottom.
    shown.sort((a, b) => Number(a.price === null) - Number(b.price === null));
    shown.forEach((offer, i) => {
      let row = this.rows.get(offer.key);
      if (!row) {
        row = this.makeRow(offer);
        this.rows.set(offer.key, row);
      }
      if (this.panel.children[i] !== row.root) this.panel.insertBefore(row.root, this.panel.children[i] ?? null);
      this.fillRow(row, offer);
    });
    for (const [key, row] of this.rows) {
      if (shown.some((o) => o.key === key)) continue;
      row.root.remove();
      this.rows.delete(key);
    }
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
    row.root.setAttribute("aria-disabled", String(!canBuy));
    row.root.classList.toggle("sold", sold);
    say(row.price, sold ? (offer.asset ? "In the office" : offer.key === "lease" ? "All open" : "All hired") : eggs(offer.price!));
    row.price.style.setProperty("--have", sold ? "0" : String(Math.min(1, s.eggs / offer.price!)));

    let note = "";
    let tone = "";
    if (offer.blocked) note = offer.blocked;
    else if (canBuy) {
      const o = outlook(this.game, offer);
      if (o.kind === "short") {
        note = `Leaves you ${eggs(Math.max(1, o.by))} short`;
        tone = "bad";
      } else if (o.kind === "pays") {
        note = "Pays for itself today";
        tone = "good";
      }
    }
    say(row.note, note);
    row.note.dataset.tone = tone;
  }

  // ---- Records ------------------------------------------------------------

  private records(): void {
    const s = this.game.state;
    const facts = el("dl", "facts");
    const fact = (name: string, value: string) => {
      const div = el("div");
      div.append(el("dt", "", name), el("dd", "", value));
      facts.append(div);
    };
    fact("Eggs laid", eggs(s.totals.laid));
    fact("Targets met", `${s.totals.met} of ${s.totals.met + s.totals.missed}`);
    fact("Best streak", `${s.totals.bestStreak} ${s.totals.bestStreak === 1 ? "day" : "days"}`);
    fact("Hens taken", String(s.totals.lost));
    this.panel.append(facts);

    this.panel.append(el("h2", "", "Gone with the farmer"));
    if (s.departed.length === 0) {
      this.panel.append(el("p", "empty", "Nobody yet. Meet the target by 5:00."));
    } else {
      const list = el("ul", "gone");
      for (const d of s.departed) {
        const li = el("li");
        li.append(el("span", "", d.name), el("span", "", `${B.RANKS[d.rank]!.name}, day ${d.day}`));
        list.append(li);
      }
      this.panel.append(list);
    }

    const tools = el("div", "tools");
    const mute = el("button", "plain", this.muted ? "Turn sound on" : "Turn sound off");
    mute.type = "button";
    mute.addEventListener("click", () => {
      this.muted = !this.muted;
      this.actions.mute(this.muted);
      mute.textContent = this.muted ? "Turn sound on" : "Turn sound off";
    });
    const again = el("button", "plain", "Start over");
    again.type = "button";
    again.addEventListener("click", () => {
      if (!this.confirming) {
        this.confirming = true;
        again.textContent = "Close this office for good?";
        again.classList.add("danger");
        return;
      }
      this.actions.startOver();
    });
    tools.append(mute, again);
    this.panel.append(tools);
  }

  // ---- Every frame or so --------------------------------------------------

  update(): void {
    const s = this.game.state;
    const quota = s.visit?.quota ?? s.quota;
    const held = Math.floor(s.eggs);
    say(this.eggsOut, eggs(held));
    say(this.of, `of ${eggs(quota)} due at 5:00`);
    say($(".day"), `Day ${s.day}`);
    say($(".time"), s.visit ? "5:00" : clockTime(s.clock));

    const projected = Math.floor(this.game.projected);
    const spare = projected - quota;
    this.fill.style.transform = `scaleX(${Math.min(1, held / quota)})`;
    this.forecast.style.transform = `scaleX(${Math.min(1, projected / quota)})`;
    this.gauge.setAttribute("aria-label", `${eggs(held)} of ${eggs(quota)} eggs`);
    const box = $(".target");
    box.dataset.mood = s.visit ? "visit" : held >= quota ? "ready" : spare >= 0 ? "pace" : "short";
    if (s.visit) say(this.pace, s.visit.shortfall > 0 ? `The farmer is ${eggs(s.visit.shortfall)} short` : "The farmer has his eggs");
    else if (held >= quota) say(this.pace, `Ready. ${eggs(held - quota)} spare, laying ${rate(this.game.rate)}`);
    else if (spare >= 0) say(this.pace, `On pace for ${eggs(projected)}, laying ${rate(this.game.rate)}`);
    else say(this.pace, `On pace to be ${eggs(Math.max(1, -spare))} short`);

    const extras: string[] = [];
    if (s.streak > 0) extras.push(`${s.streak}-day streak: hens lay ${Math.round(this.game.streakBonus * 100)}% more`);
    if (s.overtime >= 1) extras.push(`${eggs(s.overtime)} overtime eggs arrive after the farmer's visit`);
    this.overtime.hidden = extras.length === 0;
    say(this.overtime, extras.join(". "));

    const done = s.visit ? 1 : 1 - s.clock / B.DAY_SECONDS;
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
    this.gold.hidden = s.golden <= 0;

    this.updateShop();
    this.updateVisit();
  }

  // ---- The farmer ---------------------------------------------------------

  private updateVisit(): void {
    const v = this.game.state.visit;
    const key = v ? v.stage : "";
    if (key !== this.visitKey) {
      this.visitKey = key;
      this.visit.hidden = true;
      if (v?.stage === "choose") this.askWho();
      if (v?.stage === "leave") this.farewell();
    }
    if (v?.stage === "choose") {
      const bar = this.visit.querySelector<HTMLElement>(".patience span");
      if (bar) bar.style.transform = `scaleX(${v.left / B.VISIT.choose})`;
    }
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
    const boxes = new Map<number, HTMLInputElement>();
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
      img.src = this.thumbs.get(`rank-${hen.rank}`) ?? "";
      const who = el("span", "who");
      who.append(el("b", "", hen.name), el("span", "", `${B.RANKS[hen.rank]!.name}, ${hen.days} ${hen.days === 1 ? "day" : "days"} here`));
      label.append(box, img, who, el("span", "covers", covers > 0 ? eggs(covers) : "New today, covers 0"));
      li.append(label);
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

  private farewell(): void {
    const v = this.game.state.visit!;
    const met = v.shortfall === 0;
    this.visit.className = `visit note ${met ? "met" : "missed"}`;
    this.visit.hidden = false;
    const gone = v.taken.length;
    const news = met
      ? "Target met"
      : gone === 0
        ? `The farmer leaves you ${this.game.state.hens[0]!.name}`
        : gone === 1
          ? `${v.taken[0]!.name} has left the company`
          : `${gone} hens have left the company`;
    const title = el("h2", "", news);
    title.id = "visit-title";
    const next = el("p", "", `Tomorrow the farmer wants ${eggs(v.nextQuota)}.`);
    this.visit.replaceChildren(title, next);
  }

  // ---- Bits and pieces ----------------------------------------------------

  on(e: GameEvent): void {
    if (e.type === "phone") this.toast("The front desk phone is ringing. It's the farmer.");
    if (e.type === "phoneAnswered") this.toast("You kept the farmer talking for 15 seconds.");
    if (e.type === "golden") this.toast("A golden egg rolled out of the nest.");
    if (e.type === "goldenCaught") this.toast(`Golden egg: ${eggs(e.amount)} eggs`);
    if (e.type === "newDay" && e.overtime > 0) this.toast(`Payroll released ${eggs(e.overtime)} overtime eggs.`);
    if (e.type === "newDay" && this.tab === "records") this.show("records");
  }

  toast(text: string): void {
    this.toastBox.textContent = text;
    this.toastBox.classList.add("on");
    clearTimeout(this.toastTimer);
    this.toastTimer = window.setTimeout(() => this.toastBox.classList.remove("on"), 4200);
  }

  /** "+12" over a hen the player tapped. */
  floater(x: number, y: number, amount: number): void {
    const node = el("span", "", `+${eggs(Math.max(1, amount))}`);
    node.style.left = `${x}px`;
    node.style.top = `${y}px`;
    node.addEventListener("animationend", () => node.remove());
    $(".floaters").append(node);
  }

  nameTag(hen: { name: string; rank: number; laid: number; nap: number } | null, at: { x: number; y: number } | null): void {
    this.tag.hidden = !hen || !at;
    if (!hen || !at) return;
    say(this.tag, `${hen.name}, ${B.RANKS[hen.rank]!.name.toLowerCase()}. ${hen.nap > 0 ? "Asleep" : `${eggs(hen.laid)} laid`}`);
    this.tag.style.transform = `translate(${Math.round(at.x)}px, ${Math.round(at.y)}px) translate(-50%, -100%)`;
  }
}

function clockTime(left: number): string {
  const hours = B.DAY_CLOSES_AT - (left / B.DAY_SECONDS) * (B.DAY_CLOSES_AT - B.DAY_OPENS_AT);
  const minutes = Math.floor((hours * 60) / 5) * 5;
  const h = Math.floor(minutes / 60);
  return `${((h + 11) % 12) + 1}:${String(minutes % 60).padStart(2, "0")}`;
}
