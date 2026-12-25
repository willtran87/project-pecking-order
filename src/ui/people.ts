// The boards about hens and the company: her file, who sits where, who runs the
// days, moving day, and what it all came to.

import * as B from "../sim/balance.ts";
import * as C from "../sim/company.ts";
import { NAME_LENGTH, beside, podOf, tidyName, type Game, type Hen, type Report } from "../sim/game.ts";
import { eggs, halfway, rate, where } from "../sim/offers.ts";
import { traitOf } from "../sim/traits.ts";
import type { Line, Menu, Page } from "./menu.ts";
import { PICTURES } from "./pictures.ts";

export interface Floor {
  menu: Menu;
  game(): Game;
  /** Close the board and get on with the day. */
  leave(): void;
  /** Close it, and let the player point at a desk for her. */
  point(id: number): void;
  /** To the memo on the desk. */
  answer(yes: boolean): void;
  moveOut(keep: number[], policy: C.PolicyId): void;
  saveFile(): void;
}

const BACK = "Back to work";

export const count = (n: number, one: string, many = `${one}s`): string => `${n.toLocaleString("en-US")} ${n === 1 ? one : many}`;

/** "Mabel", "Mabel and Clover", "Mabel, Clover and Agnes". */
export function names(all: readonly string[]): string {
  return all.length < 2 ? (all[0] ?? "") : `${all.slice(0, -1).join(", ")} and ${all.at(-1)}`;
}

const lower = (text: string): string => text.charAt(0).toLowerCase() + text.slice(1);

/** "Loud: lays 40% more, but Claims dozes off twice as often." Or nothing, for most hens. */
export function about(g: Game, hen: Hen): string {
  const trait = traitOf(hen);
  if (!trait) return "";
  return `${trait.name}: ${lower(trait.effect(where(g, hen.desk < 0 ? "her department" : B.DEPARTMENTS[podOf(hen)]!)))}.`;
}

function facts(rows: readonly (readonly [string, string])[], thumb?: string): HTMLElement {
  const card = document.createElement("div");
  card.className = "card";
  if (thumb) {
    const img = document.createElement("img");
    img.src = PICTURES.get(thumb) ?? "";
    img.alt = "";
    card.append(img);
  }
  const list = document.createElement("dl");
  for (const [name, value] of rows) {
    const row = document.createElement("div");
    const dt = document.createElement("dt");
    const dd = document.createElement("dd");
    dt.textContent = name;
    dd.textContent = value;
    row.append(dt, dd);
    list.append(row);
  }
  card.append(list);
  return card;
}

/** One line for one hen, wherever hens are listed. */
function person(hen: Hen, value: string, run: () => void): Line {
  const trait = traitOf(hen);
  return {
    label: hen.name,
    note: `${B.RANKS[hen.rank]!.name}${trait ? `. ${trait.name}` : ""}`,
    thumb: `rank-${hen.rank}`,
    value: () => value,
    run,
  };
}

const everybody = (g: Game): Hen[] => (g.state.manager ? [g.state.manager, ...g.state.hens] : [...g.state.hens]);
const seniorFirst = (a: Hen, b: Hen): number => b.rank - a.rank || a.id - b.id;

// ---- Personnel ------------------------------------------------------------

export function peoplePage(f: Floor): Page {
  const g = f.game();
  const all = everybody(g).sort(seniorFirst);
  return {
    head: "Personnel files",
    say: `${count(all.length, "hen")}. Open a file to promote her, or to change her desk or her name.`,
    lines: all.map((hen) => person(hen, hen.desk < 0 ? "By the door" : B.DEPARTMENTS[podOf(hen)]!, () => f.menu.go(() => cardPage(f, hen.id)))),
    out: BACK,
    leave: f.leave,
  };
}

export function cardPage(f: Floor, id: number): Page {
  const g = f.game();
  const s = g.state;
  const hen = g.hen(id)!;
  const boss = s.manager?.id === id;
  const near = beside(hen.desk).map((desk) => s.hens.find((h) => h.desk === desk)?.name).filter((n) => n !== undefined);
  const rows: [string, string][] = [
    ["Desk", boss ? "By the door" : `${B.DEPARTMENTS[podOf(hen)]!}${near.length ? `, beside ${names(near)}` : ""}`],
    ["Here for", count(hen.days, "day")],
  ];
  if (s.company.past.length) rows.push(["Hired at", C.OFFICES[hen.from]!.name]);
  rows.push(["Laid", count(Math.floor(hen.laid), "egg").replace(/^[\d,]+/, eggs(hen.laid))]);
  if (!boss) rows.push(["Lays now", rate(g.henRate(hen))]);
  if (!boss && !s.truck) rows.push(["Stands in for", hen.dawnRank < 0 ? "Nothing yet. She is new" : `${eggs(g.covers(hen))} eggs`]);

  const lines: Line[] = [];
  const to = hen.rank + 1;
  if (!boss && to <= g.topRank) {
    const price = g.promotePrice(to, hen);
    lines.push({
      label: `Promote to ${B.RANKS[to]!.name.toLowerCase()}`,
      note: `Lays ${rate(g.henRate(hen, to))}`,
      value: () => `${eggs(price)} eggs`,
      off: s.visit !== null || s.eggs < price,
      run: () => {
        g.promote(to, id);
        f.menu.redraw();
      },
    });
  }
  if (!boss && s.hens.length + s.pods > 2) {
    lines.push({
      label: "Change desks",
      value: () => (g.agreed("door") ? "Any time" : g.canReseat ? `Until ${halfway(g)}` : "In the morning"),
      off: !g.canReseat,
      run: () => f.menu.go(() => seatPage(f, id)),
    });
  }
  if (boss) lines.push({ label: "Who runs the days", value: () => (s.handed ? hen.name : "You"), run: () => f.menu.go(() => managerPage(f)) });
  else if (g.canHaveManager) {
    lines.push({
      label: "Make her office manager",
      value: () => (g.canAppoint ? "" : "In the morning"),
      off: !g.canAppoint,
      run: () => {
        g.appoint(id);
        f.leave();
      },
    });
  }
  lines.push({ label: "Change her name", run: () => f.menu.go(namePage(f, id)) });
  const known = about(g, hen);
  return {
    head: hen.name,
    say: `${boss ? "Office manager" : B.RANKS[hen.rank]!.name}. ${known || "Nothing out of the ordinary."}`,
    body: () => facts(rows, `rank-${hen.rank}`),
    lines,
    out: BACK,
    leave: f.leave,
  };
}

function namePage(f: Floor, id: number): () => Page {
  const g = f.game();
  const hen = g.hen(id)!;
  let typed = hen.name;
  const wrong = () => {
    const name = tidyName(typed);
    const other = g.nameTaken(id, name);
    return !name ? "She needs a name" : other ? `There is a ${other} here already` : "";
  };
  const change = () => {
    if (wrong()) return;
    g.rename(id, typed);
    f.menu.back();
  };
  return () => ({
    head: `What is ${hen.name} called?`,
    say: "It goes on her file, and wherever else she turns up.",
    lines: [
      { label: "Name", text: { get: () => typed, set: (value) => (typed = value), most: NAME_LENGTH, enter: change } },
      { label: "Put it on file", note: wrong, off: () => wrong() !== "", run: change },
    ],
  });
}

function seatPage(f: Floor, id: number): Page {
  const g = f.game();
  const s = g.state;
  const hen = g.hen(id)!;
  const lines: Line[] = [{ label: "Point at a desk", value: () => "On the floor", run: () => f.point(id) }];
  for (let pod = 0; pod < s.pods; pod++) {
    const there = s.hens.filter((h) => podOf(h) === pod);
    const traits = [...new Set(there.map((h) => traitOf(h)?.name).filter((n) => n !== undefined))];
    lines.push({
      label: B.DEPARTMENTS[pod]!,
      note: traits.length ? names(traits.map((t, i) => (i ? lower(t) : t))) : undefined,
      value: () => (podOf(hen) === pod ? "Here now" : there.length === B.DESKS_PER_POD ? "Full" : `${B.DESKS_PER_POD - there.length} free`),
      run: () => f.menu.go(() => desksPage(f, id, pod)),
    });
  }
  return { head: `Where should ${hen.name} sit?`, say: "If the desk is taken, the two of them swap.", lines };
}

function desksPage(f: Floor, id: number, pod: number): Page {
  const g = f.game();
  const lines: Line[] = [];
  for (let desk = pod * B.DESKS_PER_POD; desk < (pod + 1) * B.DESKS_PER_POD; desk++) {
    const there = g.state.hens.find((h) => h.desk === desk);
    const sit = () => {
      g.reseat(id, desk);
      f.leave();
    };
    if (there) lines.push({ ...person(there, there.id === id ? "Here now" : "Swap", sit), off: there.id === id });
    else {
      const near = beside(desk).map((d) => g.state.hens.find((h) => h.desk === d)?.name).filter((n) => n !== undefined);
      lines.push({ label: "Empty desk", note: near.length ? `Beside ${names(near)}` : "Nobody beside it", thumb: "lease", run: sit });
    }
  }
  return { head: B.DEPARTMENTS[pod]!, say: g.place.open ? "Without partitions, it only matters who sits right beside her." : undefined, lines };
}

// ---- The manager ----------------------------------------------------------

export function managerPage(f: Floor): Page {
  const g = f.game();
  const s = g.state;
  const her = s.manager;
  if (!her) return { ...choosePage(f), out: BACK, leave: f.leave };
  return {
    head: `${her.name}, office manager`,
    say: `She hires and promotes, and leaves the rest to you. When you are out for more than two hours she works real days, up to ${B.MANAGER_CAP_SECONDS / 3600} hours of them, and the farmer asks for a little less.`,
    lines: [
      {
        label: "Who runs tomorrow",
        note: "You can still do everything yourself on her days",
        value: () => (s.handed ? her.name : "You"),
        run: () => g.handOverDays(!s.handed),
      },
      {
        label: "Give the desk to somebody else",
        value: () => (g.canAppoint ? "" : "In the morning"),
        off: !g.canAppoint,
        run: () => f.menu.go(() => choosePage(f)),
      },
      { label: "Her file", run: () => f.menu.go(() => cardPage(f, her.id)) },
    ],
    out: BACK,
    leave: f.leave,
  };
}

function choosePage(f: Floor): Page {
  const g = f.game();
  const last = g.state.manager;
  return {
    head: last ? `Who takes over from ${last.name}?` : "Choose an office manager",
    say: last
      ? `${last.name} goes back to laying, at the desk this one leaves.`
      : "She runs the office while you are out, from the desk by the door. She lays nothing there, and the farmer cannot take her.",
    lines: [...g.state.hens].sort((a, b) => g.henRate(a) - g.henRate(b) || a.id - b.id).map((hen) =>
      person(hen, `Lays ${rate(g.henRate(hen))}`, () => {
        g.appoint(hen.id);
        f.leave();
      })),
  };
}

export function reportPage(f: Floor, report: Report, overtime: number): Page {
  const g = f.game();
  const s = g.state;
  const boss = s.manager!.name;
  const rows: [string, string][] = [["Days worked", String(report.days)]];
  rows.push(["Hired", report.hired.length ? (report.hired.length > 6 ? count(report.hired.length, "hen") : names(report.hired)) : "Nobody"]);
  // Only where each of them ended up. Some went up more than once.
  const ranks = new Map(report.promoted.map((p) => [p.name, p.rank]));
  const up = [...ranks].map(([name, rank]) => `${name} to ${B.RANKS[rank]!.name.toLowerCase()}`);
  rows.push(["Promoted", up.length ? (up.length > 5 ? `${count(up.length, "hen")}, ${count(report.promoted.length, "time")} between them` : names(up)) : "Nobody"]);
  if (overtime >= 1) rows.push(["Overtime", `${eggs(overtime)} eggs, after the farmer's next visit`]);
  return {
    head: `${boss}'s report`,
    say: report.waiting
      ? `We are ${eggs(s.visit!.shortfall)} short on day ${s.day}, so I stopped the clock. The farmer is in the chair by the door. I gave him the good coffee.`
      : s.truck
        ? "Nothing came up."
        : `The farmer had his eggs every day, and nobody has gone. It is day ${s.day}, and ${eggs(g.due.amount)} is next.`,
    body: () => facts(rows, `rank-${s.manager!.rank}`),
    lines: [{ label: report.waiting ? "See him" : BACK, run: f.leave }],
    leave: f.leave,
  };
}

// ---- Moving day -----------------------------------------------------------

/** What shares do, in words. */
const shares = (n: number, each = C.SHARE_BONUS): string => `${count(n, "share")}: every hen lays ${Math.round(n * each * 100)}% more`;

export function movePage(f: Floor): Page {
  const g = f.game();
  const { company, totals } = g.state;
  const there = C.OFFICES[company.office + 1]!;
  const plural = B.RANKS[g.topRank]!.plural.toLowerCase();
  const more = Math.ceil((g.sharesHere + 1) ** 3 * C.EGGS_PER_SHARE - totals.laid);
  return {
    head: "Move to a bigger office",
    say: `The ${there.name.toLowerCase()} is next. ${there.rule}`,
    body: () => facts([
      ["You leave with", shares(company.shares + g.sharesHere)],
      ["One more share", `${eggs(more)} more eggs laid here`],
      ["Who comes", `${g.brings} hens of your choice, as interns again`],
      ["Who does not", "Everybody else goes with the farmer"],
      ["At the top there", `${B.RANKS[g.topRank + 1]!.name}, one above ${lower(B.RANKS[g.topRank]!.name)}`],
    ]),
    keep: "Stay for now",
    lines: [{
      label: "Choose who comes",
      note: g.canMove ? undefined : `Needs ${g.place.tops} ${plural} and every department open`,
      value: () => (g.canMove ? `${g.brings} hens` : `${g.atTheTop} of ${g.place.tops}`),
      off: !g.canMove,
      run: () => f.menu.go(whoComes(f)),
    }],
    leave: f.leave,
  };
}

function whoComes(f: Floor): () => Page {
  const g = f.game();
  const chosen = new Set<number>();
  return () => ({
    head: "Who comes with you?",
    say: `Choose ${g.brings}. They start again as interns, and stay the way they are.`,
    lines: [
      ...everybody(g).sort((a, b) => Number(b.trait !== null) - Number(a.trait !== null) || b.days - a.days || a.id - b.id).map((hen): Line => ({
        ...person(hen, "", () => {
          if (chosen.delete(hen.id)) return;
          if (chosen.size < g.brings) chosen.add(hen.id);
        }),
        value: () => (chosen.has(hen.id) ? "Comes" : count(hen.days, "day")),
        on: () => chosen.has(hen.id),
      })),
      {
        label: "These come",
        value: () => `${chosen.size} of ${g.brings}`,
        off: () => chosen.size !== g.brings,
        stick: true,
        run: () => f.menu.go(policyPage(f, [...chosen])),
      },
    ],
  });
}

function policyPage(f: Floor, keep: number[]): Page {
  const g = f.game();
  return {
    head: "One thing in writing",
    say: "The company agrees to one of these. It holds in every office after this.",
    lines: g.policiesOffered.map((p) => ({ label: p.name, note: p.effect, run: () => f.menu.go(leavePage(f, keep, p)) })),
  };
}

function leavePage(f: Floor, keep: number[], policy: C.PolicyDef): Page {
  const g = f.game();
  const staying = keep.map((id) => g.hen(id)!.name);
  const rest = everybody(g).length - keep.length;
  return {
    head: `Leave ${g.place.name === "Downtown" ? "Downtown" : `the ${g.place.name.toLowerCase()}`}?`,
    say: `${names(staying)} come with you. The other ${rest} go with the farmer today, and there is no coming back here.`,
    keep: "Not yet",
    lines: [
      { label: "Save it to a file first", run: f.saveFile },
      { label: "Move out", note: `With ${policy.name.toLowerCase()} agreed`, danger: true, run: () => f.moveOut(keep, policy.id) },
    ],
  };
}

export function arrivalPage(f: Floor): Page {
  const g = f.game();
  const { company, hens } = g.state;
  const fresh = C.newIn(company.office);
  const rows: [string, string][] = [
    ["With you", names(hens.map((h) => h.name))],
    ["Shares", shares(company.shares)],
    ["Agreed", names(company.policies.map((id, i) => (i ? lower : String)(C.POLICIES.find((p) => p.id === id)!.name)))],
    ["At the top here", B.RANKS[g.topRank]!.name],
    ["New in the shop", names(fresh.map((a, i) => (i ? lower : String)(a.name)))],
  ];
  return { head: g.place.name, say: g.place.rule, body: () => facts(rows), lines: [{ label: "Clock in", run: f.leave }], leave: f.leave };
}

// ---- What it came to ------------------------------------------------------

function history(g: Game): [string, string][] {
  const { company, totals, day } = g.state;
  const all = [...company.past, { office: company.office, days: day, laid: totals.laid }];
  return all.map((p) => [C.OFFICES[p.office]!.name, `${count(p.days, "day")}, ${eggs(p.laid)} eggs`]);
}

export function companyPage(f: Floor): Page {
  const g = f.game();
  const { company } = g.state;
  return {
    head: "The company",
    say: `${g.place.name}, office ${company.office + 1} of ${C.OFFICES.length}. ${g.place.rule}`,
    body: () => facts([
      ...history(g),
      ["Shares", shares(company.shares, g.shareBonus)],
      ...company.policies.map((id): [string, string] => {
        const p = C.POLICIES.find((policy) => policy.id === id)!;
        return [p.name, p.effect];
      }),
    ]),
    lines: g.state.truck ? [{ label: "The day nobody came", run: () => f.menu.go(endPage(f)) }] : [],
    out: BACK,
    leave: f.leave,
  };
}

/** 5:00, the first time after the truck changed hands. */
export function endPage(f: Floor): Page {
  const g = f.game();
  const { company, totals } = g.state;
  const lost = company.past.reduce((n, p) => n + p.lost, totals.lost);
  const laid = company.past.reduce((n, p) => n + p.laid, totals.laid);
  const first = everybody(g).filter((h) => h.from === 0).map((h) => h.name);
  return {
    head: "5:00",
    say: "Nobody came. The truck is outside, and it is yours. He left his hat on the chair.",
    body: () => facts([
      ...history(g),
      ["Eggs in all", eggs(laid)],
      ["Went with the farmer", count(lost, "hen")],
      ["With you since Downtown", first.length ? names(first) : "Nobody"],
    ]),
    lines: [{ label: "Carry on", value: () => "Nothing is due", run: f.leave }],
    leave: f.leave,
  };
}
