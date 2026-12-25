// What a memo says, and the board it is read on. `sim/memos.ts` decides which one
// comes, and `sim/game.ts` what an answer does.

import * as B from "../sim/balance.ts";
import { podOf, type Game, type Hen } from "../sim/game.ts";
import { COURSES, HIS, type Memo } from "../sim/memos.ts";
import { dueAt, eggs, halfway, rate, where } from "../sim/offers.ts";
import { traitOf, type TraitId } from "../sim/traits.ts";
import type { Page } from "./menu.ts";
import type { Floor } from "./people.ts";

/** Where somebody has gone who did not go with the farmer. */
export const PLACES = { fox: "Fox and Partners", agency: "Perch Staffing" } as const;

interface Words {
  from: string;
  about: string;
  text: string;
  /** What to say, and what comes of it. */
  yes: string;
  effect: string;
  no: string;
}

const less = (k: number): string => (k < 1 ? `${Math.round((1 - k) * 100)}% less` : `${Math.round((k - 1) * 100)}% more`);
const lower = (text: string): string => text.charAt(0).toLowerCase() + text.slice(1);

const department = (g: Game, hen: Hen): string => (g.place.open ? "the floor" : B.DEPARTMENTS[podOf(hen)]!);

/** What she would be like, in the middle of a sentence. */
function like(g: Game, trait: TraitId, hen: Hen | null): string {
  return lower(traitOf({ trait })!.effect(where(g, hen ? B.DEPARTMENTS[podOf(hen)]! : "her department")));
}

export function read(g: Game, memo: Memo): Words {
  const s = g.state;
  const hen = memo.hen === null ? null : g.hen(memo.hen)!;
  const her = hen?.name ?? "";
  const stranger = memo.name ?? "";
  const at = dueAt(g);
  switch (memo.id) {
    case "fox": {
      const quiet = hen!.trait === "liked" ? ` ${department(g, hen!).replace(/^t/, "T")} lays nothing until ${halfway(g)}${s.clock > B.NOON ? "" : " tomorrow"}.` : "";
      return {
        from: `${PLACES.fox}, recruitment`,
        about: her,
        text: `We have followed ${her}'s work with interest, and we have an opening for somebody like her. She would not need to work out her notice.`,
        yes: "Let her go",
        effect: `They pay ${eggs(memo.eggs)} eggs, and she leaves now. She lays ${rate(g.henRate(hen!))}.${quiet}`,
        no: `${her} is not available`,
      };
    }
    case "agency": {
      const { name } = B.RANKS[memo.rank]!;
      // What she lays has her trait in it already. Only the catch is left to say.
      const effect = traitOf(memo)!.effect(where(g, hen ? B.DEPARTMENTS[podOf(hen)]! : "her department"));
      const [, but] = effect.split(", but ");
      const lays = `lays about ${rate(B.RANKS[memo.rank]!.rate * g.multiplier * (traitOf(memo)!.lays ?? 1))}${but ? `, but ${but}` : `. ${effect}`}.`;
      return {
        from: PLACES.agency,
        about: stranger,
        text: `${stranger} is on our books. She has been ${/^[AEIOU]/.test(name) ? "an" : "a"} ${name.toLowerCase()} for some years, and she can start today. Her last office asked us to mention that she is ${lower(traitOf(memo)!.name)}.${hen ? ` I understand every desk is taken. We could find something else for ${hen.name}.` : ""}`,
        yes: hen ? `Give ${stranger} the desk` : `Take ${stranger} on`,
        effect: hen ? `${hen.name}, who lays ${rate(g.henRate(hen))}, leaves now. ${stranger} ${lays}` : `She ${lays}`,
        no: hen ? `${hen.name} is staying` : "Not at the moment",
      };
    }
    case "course":
      return {
        from: "Training",
        about: "A place on a course",
        text: `There is one place left on "${COURSES[memo.trait!]}", and ${her} has been put forward. It takes an hour. Lunch is not included.`,
        yes: `Send ${her}`,
        effect: `From then on: ${like(g, memo.trait!, hen)}.`,
        no: "Give the place away",
      };
    case "cake":
      return {
        from: stranger,
        about: `${her}'s birthday`,
        text: `It is ${her}'s birthday today, and there is a cake. We could all stop for it. Otherwise there is a card going round.`,
        yes: "Stop for cake",
        effect: `Nobody lays for ${B.CAKE_STOPS} seconds. After that nobody dozes off before 5:00.`,
        no: "Sign the card",
      };
    case "noise":
      return {
        from: stranger,
        about: "The noise",
        text: `I do not like to say anything, but it is ${her}. I am sure she does not know she is doing it.`,
        yes: `Have a word with ${her}`,
        effect: `She stops being loud. She lays ${rate(g.henRate(hen!) / traitOf(hen!)!.lays!)}, down from ${rate(g.henRate(hen!))}, and ${g.has("noise") ? "the hens beside her doze" : `${department(g, hen!)} dozes`} off half as often.`,
        no: "Say nothing",
      };
    case "late":
      return {
        from: "Payroll",
        about: "Staying late",
        text: "Everybody could stay on for a while after 5:00. It would help the figures. They would be tired tomorrow.",
        yes: "Ask them to stay",
        effect: `${eggs(memo.eggs)} overtime eggs when tomorrow starts. All that day hens doze off twice as often.`,
        no: "Send them home on time",
      };
    case "sooner":
      return {
        from: "The farmer",
        about: "Today's eggs",
        text: "I could use more than we said today. I would go easy on you tomorrow.",
        yes: "Agree to it",
        effect: `He wants ${eggs(memo.eggs)} today instead of ${eggs(s.quota)}, and ${less(B.SOONER.tomorrow)} tomorrow.`,
        no: "Keep to what we said",
      };
    case "later":
      return {
        from: "The farmer",
        about: "Today's eggs",
        text: "The truck is making a noise, so I would sooner not load it full today. You can make it up to me tomorrow.",
        yes: "Agree to it",
        effect: `He wants ${eggs(memo.eggs)} today instead of ${eggs(s.quota)}, and ${less(B.LATER.tomorrow)} tomorrow.`,
        no: "Keep to what we said",
      };
    case "bet":
      return {
        from: "The farmer",
        about: "A bet",
        text: `I say you will not have ${eggs(memo.eggs)} in that tank when I get there. If you do, I go easy on you tomorrow. If you do not, I do not.`,
        yes: "Take the bet",
        effect: `Have ${eggs(memo.eggs)} at ${at}, and he wants ${less(B.BET.won)} tomorrow. Otherwise it is ${less(B.BET.lost)}.`,
        no: "No bets at work",
      };
  }
}

/** How saying yes sits with what is due today. */
function warning(g: Game, memo: Memo): string {
  const { amount, left } = g.due;
  if (g.memoBlocked === "desks") return "Every desk is taken. Open a department first.";
  if (g.memoBlocked === "eggs") return `You have ${eggs(g.state.eggs)}.`;
  if (g.state.truck) return "";
  if (memo.id === "sooner" || memo.id === "later" || memo.id === "bet") {
    // What he asks for is for the whole day, but where he comes twice the pace is only up to noon.
    const pace = `on pace for ${eggs(g.projected)}`;
    return memo.id !== "bet" && g.due.noon ? `Half of that is due at ${dueAt(g)}, and you are ${pace}.` : `You are ${pace}.`;
  }
  // Paid now, and earned back over the rest of the day at best.
  const hen = memo.hen === null ? undefined : g.hen(memo.hen);
  const brings = memo.id === "course" ? Math.max(0, g.rateIf(hen!, memo.trait) - g.rate) * left
    : memo.id === "agency" ? B.RANKS[memo.rank]!.rate * g.multiplier * left * 0.8 : 0;
  const short = amount - (g.projected - g.memoPrice + brings);
  return g.memoPrice > 0 && short > 0 ? `Leaves you about ${eggs(short)} short at ${dueAt(g)}.` : "";
}

function sheet(memo: Memo, words: Words, day: number): HTMLElement {
  const paper = document.createElement("div");
  paper.className = "paper";
  paper.dataset.from = HIS.has(memo.id) ? "farmer" : memo.id === "fox" ? "fox" : "office";
  const top = document.createElement("dl");
  for (const [name, value] of [["From", words.from], ["Date", `Day ${day}`]] as const) {
    const row = document.createElement("div");
    const dt = document.createElement("dt");
    const dd = document.createElement("dd");
    dt.textContent = name;
    dd.textContent = value;
    row.append(dt, dd);
    top.append(row);
  }
  const text = document.createElement("p");
  text.textContent = words.text;
  paper.append(top, text);
  return paper;
}

export function memoPage(f: Floor): Page {
  const g = f.game();
  const memo = g.state.memo!;
  const words = read(g, memo);
  const price = g.memoPrice;
  return {
    head: words.about,
    body: () => sheet(memo, words, g.state.day),
    lines: [
      // The one that changes nothing is first, where Enter would land by accident.
      { label: words.no, note: "Everything stays as it is.", run: () => f.answer(false) },
      {
        label: words.yes,
        note: `${words.effect} ${warning(g, memo)}`.trim(),
        value: price > 0 ? () => `${eggs(price)} eggs` : undefined,
        off: g.memoBlocked !== null,
        run: () => f.answer(true),
      },
    ],
    out: `Decide later, before ${dueAt(g)}`,
    leave: f.leave,
  };
}

/** What has come of it, in one line, once it has been agreed to. */
export function outcome(g: Game, memo: Memo): string {
  const her = memo.hen === null ? memo.name! : (g.hen(memo.hen)?.name ?? "");
  switch (memo.id) {
    case "fox": return "";
    case "agency": return "";
    case "course": return `${her} is back from "${COURSES[memo.trait!]}".`;
    case "cake": return "There is cake.";
    case "noise": return `Somebody has had a word with ${her}.`;
    case "late": return `Payroll will have ${eggs(memo.eggs)} overtime eggs for you tomorrow.`;
    case "sooner":
    case "later": return `The farmer comes for ${eggs(memo.eggs)} today.`;
    case "bet": return `The bet is on: ${eggs(memo.eggs)} at ${dueAt(g)}.`;
  }
}
