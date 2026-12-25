// What is written on the boards.

import type { Awards, Motion, Settings, TextSize } from "../save.ts";
import { PROGRAMME } from "../music/tunes.ts";
import type { Picture } from "../scene/stage.ts";
import { FIRST_QUOTA } from "../sim/balance.ts";
import { eggs } from "../sim/offers.ts";
import { AWARDS } from "../sim/awards.ts";
import type { Problem } from "../sim/saved.ts";
import { awardsPage, held } from "./awards.ts";
import type { Line, Menu, Page } from "./menu.ts";
import type { Names } from "./pad.ts";
import { PICTURES } from "./pictures.ts";

export interface Desk {
  menu: Menu;
  /** The office on the books, or null before the first one. */
  office(): { place: string; day: number; time: string; hens: number; held: number; quota: number; past: number; free: boolean } | null;
  enter(): void;
  open(): void;
  watch(): void;
  resume(): void;
  goHome(): void;
  saveFile(): void;
  openFile(): void;
  awards(): Awards;
  settings: Settings;
  /** The volume has changed: hear it, keep it. */
  apply(): void;
  /** So has the picture: see it, keep it. */
  applyPicture(): void;
  /** And the words. */
  applyText(): void;
  /** And how much moves. */
  applyMotion(): void;
  muted(): boolean;
  /** The buttons of the controller somebody is using, if they are. */
  pad(): Names | null;
  mute(on: boolean): void;
}

const QUALITIES: Record<Picture, string> = { auto: "Automatic", best: "Best", fast: "Fast" };
const TEXTS: Record<TextSize, string> = { normal: "Normal", large: "Large", largest: "Largest" };
const MOTIONS: Record<Motion, string> = { auto: "Automatic", full: "Full", less: "Less" };
const after = <T extends string>(all: Record<T, string>, now: T): T => {
  const keys = Object.keys(all) as T[];
  return keys[(keys.indexOf(now) + 1) % keys.length]!;
};

/** `news` is something the player has to know about their office before they go in. */
export function titlePage(d: Desk, news?: string): Page {
  const office = d.office();
  const lines: Line[] = office
    ? [
        { label: "Continue", value: () => (office.past ? `${office.place}, day ${office.day}` : `Day ${office.day}`), run: d.enter },
        { label: "New office", value: () => "Day 1", run: () => d.menu.go(startOver(d)) },
        { label: "Watch the opening", value: () => "50 seconds", run: d.watch },
      ]
    : [{ label: "Clock in", value: () => "Day 1", run: d.open }];
  const n = held(d.awards());
  if (n) lines.push({ label: "Service awards", value: () => `${n} of ${AWARDS.length}`, run: () => d.menu.go(awardsPage(d.awards())) });
  return { say: news, lines: [...lines, ...common(d), { label: "Credits", run: () => d.menu.go(creditsPage()) }] };
}

export function pausePage(d: Desk): Page {
  const office = d.office()!;
  return {
    head: "Paused",
    say: `${office.past ? `${office.place}. ` : ""}Day ${office.day}, ${office.time}. ${office.free ? `${eggs(office.held)} eggs, and nothing due.` : `${eggs(office.held)} of ${eggs(office.quota)} eggs.`}`,
    lines: [
      { label: "Back to work", run: d.resume },
      ...common(d),
      { label: "Title screen", value: () => "Saves first", run: d.goHome },
    ],
    leave: d.resume,
  };
}

const common = (d: Desk): Line[] => [
  { label: "How to play", run: () => d.menu.go(howTo(d.pad())) },
  { label: "Settings", run: () => d.menu.go(settingsPage(d)) },
  { label: "Save file", run: () => d.menu.go(filePage(d)) },
];

function filePage(d: Desk): Page {
  const office = d.office();
  return {
    head: "Save file",
    say: "This browser keeps your office by itself. A file is a spare copy, and opens on any computer.",
    lines: [
      ...(office ? [{ label: "Save to a file", value: () => `Day ${office.day}`, run: d.saveFile }] : []),
      { label: "Open a file", run: d.openFile },
    ],
  };
}

/** The file is good, but there is already an office here. */
export function replacePage(d: Desk, theirs: { day: number; hens: number }, open: () => void): Page {
  const ours = d.office()!;
  return {
    head: "Open this office?",
    say: `Day ${theirs.day} with ${flock(theirs.hens)} takes the place of day ${ours.day} with ${flock(ours.hens)}, which goes for good.`,
    keep: "Keep the one I have",
    lines: [
      { label: "Save mine to a file first", run: d.saveFile },
      { label: "Open the file", run: open, danger: true },
    ],
  };
}

const flock = (hens: number): string => (hens === 1 ? "1 hen" : `${hens} hens`);

export function badFilePage(problem: Problem): Page {
  return {
    head: "That file did not open",
    say: problem === "newer"
      ? "It comes from a newer version of the game. Reload the page, then open it again. Nothing here has changed."
      : "It is damaged, or it is not a Pecking Order office. Nothing here has changed.",
    lines: [],
  };
}

/** The browser holds an office that only a newer version can open. */
export function newerPage(reload: () => void): Page {
  return {
    say: "Your office was saved by a newer version of the game. It is safe, and reloading should open it.",
    lines: [{ label: "Reload", run: reload }],
  };
}

/** What to do about an office that is on this computer when the game is not running. */
const rescue = (save: (() => void) | null): Line[] => (save ? [{ label: "Save my office to a file", run: save }] : []);

/** `save` is null if there is no office in this browser. */
export function noGraphicsPage(again: () => void, save: (() => void) | null): Page {
  return {
    say: `The office is drawn in 3D, and this browser has no 3D graphics to draw it with. Try another browser, or look for "graphics acceleration" in this one's settings and turn it on.${save ? " Your office is safe, and a file of it opens anywhere." : ""}`,
    lines: [{ label: "Try again", run: again }, ...rescue(save)],
  };
}

export function notLoadedPage(again: () => void, save: (() => void) | null): Page {
  return {
    say: `Part of the office did not arrive. It is usually the connection.${save ? " Your own office is safe." : ""}`,
    lines: [{ label: "Try again", run: again }, ...rescue(save)],
  };
}

/** What else there is to open, for an office that breaks the game every time. */
export interface WaysOut {
  /** The copy from before, if there is one. */
  spare: { day: number; open: () => void } | null;
  fresh: () => void;
}

/** Something broke in the middle of the day. `ways` is null the first time, when it may well have been bad luck. */
export function brokenPage(again: () => void, save: (() => void) | null, ways: WaysOut | null): Page {
  const lines: Line[] = [{ label: save ? "Go back in" : "Start again", run: again }, ...rescue(save)];
  if (!save || !ways) return { say: `Something in the game broke, so it has stopped. ${save ? "Your office was saved a few seconds before." : ""}`.trim(), lines };
  if (ways.spare) lines.push({ label: "Open yesterday's copy", value: () => `Day ${ways.spare!.day}`, run: ways.spare.open });
  else lines.push({ label: "Close it and open a new office", run: ways.fresh, danger: true });
  return {
    say: `The game broke again, so it is probably something in this office. Save it to a file first, and then ${ways.spare ? "try the copy from before" : "you can open a new one. This one goes for good"}.`,
    lines,
  };
}

/** Two tabs, one office. The other one has it now. */
export function elsewherePage(carryOn: () => void): Page {
  return {
    head: "Open in another tab",
    say: "Your office is being run from another tab or window, so this one has stopped.",
    lines: [{ label: "Carry on here", run: carryOn }],
  };
}

function startOver(d: Desk): Page {
  const office = d.office()!;
  return {
    head: "Close this office?",
    say: `${office.past ? `The ${office.past === 1 ? "office" : `${office.past} offices`} before it, your shares and policies, day` : "Day"} ${office.day} and ${office.hens === 1 ? "its one hen" : `all ${office.hens} hens`} go for good.${held(d.awards()) ? " Your service awards stay yours." : ""} You start again with ${eggs(FIRST_QUOTA)} eggs due.`,
    keep: "Keep this office",
    lines: [
      { label: "Save it to a file first", run: d.saveFile },
      { label: "Close it and start again", run: d.open, danger: true },
    ],
  };
}

function settingsPage(d: Desk): Page {
  const { settings } = d;
  const lines: Line[] = [
    { label: "Sound", value: () => (d.muted() ? "Off" : "On"), run: () => d.mute(!d.muted()) },
    level("Music", "music"),
    level("Effects", "effects"),
    {
      label: "Picture",
      value: () => QUALITIES[settings.picture],
      run: () => {
        settings.picture = after(QUALITIES, settings.picture);
        d.applyPicture();
      },
    },
    {
      label: "Text",
      value: () => TEXTS[settings.text],
      run: () => {
        settings.text = after(TEXTS, settings.text);
        d.applyText();
      },
    },
  ];
  lines.push({
    label: "Motion",
    value: () => MOTIONS[settings.motion],
    run: () => {
      settings.motion = after(MOTIONS, settings.motion);
      d.applyMotion();
    },
  });
  if (document.fullscreenEnabled) {
    lines.push({
      label: "Full screen",
      value: () => (document.fullscreenElement ? "On" : "Off"),
      run: () => {
        const change = document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen();
        change.then(() => d.menu.refresh(), () => {});
      },
    });
  }
  return { head: "Settings", lines };

  function level(label: string, key: "music" | "effects"): Line {
    return {
      label,
      level: {
        get: () => settings[key],
        set: (value) => {
          settings[key] = value;
          if (value > 0 && d.muted()) d.mute(false);
          d.apply();
        },
      },
    };
  }
}

function creditsPage(): Page {
  return {
    head: "Credits",
    say: `Pecking Order, version ${__VERSION__}. No hens were restructured in the making of this game.`,
    body: () => {
      const list = document.createElement("dl");
      list.className = "credits";
      for (const [what, who] of [
        ["Music", `${PROGRAMME.map((t) => t.name).join(", ")}, and two for the farmer. Written for the game and played live by the company band, which is your browser.`],
        ["Models", "Built in Blender, one hen at a time."],
        ["Lettering", "Caprasimo, by The Caprasimo Project Authors. Barlow Semi Condensed, by The Barlow Project Authors."],
        ["3D", "three.js, by the three.js authors."],
      ] as const) {
        const row = document.createElement("div");
        const dt = document.createElement("dt");
        const dd = document.createElement("dd");
        dt.textContent = what;
        dd.textContent = who;
        row.append(dt, dd);
        list.append(row);
      }
      return list;
    },
    lines: [{ label: "Licences", value: () => "Opens a new tab", run: () => void open(`${import.meta.env.BASE_URL}licences.txt`, "_blank", "noopener") }],
  };
}

const KEYS = [["Drag or arrow keys", "Look around"], ["H", "Hurry an egg, or wake a hen"], ["Right click or hold a hen", "Her file"], ["1, 2, 3", "Flock, Office, Records"], ["Wheel, + and −", "Closer or further"], ["Esc", "Pause"], ["M", "Sound on or off"]] as const;
const buttons = (n: Names) => [["Left stick or D-pad", "Move the outline"], [n.press, "Press. Hold it to keep buying"], [n.back, "Back"], [n.hurry, "Hurry an egg, or wake a hen"], [n.answer, "See to whatever has come up"], ["Shoulder buttons", "Flock, Office, Records"], ["Right stick, triggers", "Look around, closer or further"], ["Start", "Pause"]] as const;

function howTo(pad: Names | null): Page {
  return {
    head: "How to play",
    body: () => {
      const body = document.createElement("div");
      body.className = "how";
      const list = document.createElement("ol");
      for (const [thumb, words] of [
        ["rank-0", "Hens lay eggs. Spend them on more hens, promotions and things for the office. Hold a button in the shop to keep buying."],
        ["farmer", "At 5:00 the farmer collects. The panel at the top shows his target and your pace."],
        ["rank-4", "If you are short, you pay the rest in hens. You choose who goes, in the list or at their desks."],
        ["golden", "Tap a hen to hurry an egg or wake her up. Tap a golden egg before it is gone."],
        ["rank-2", "One hen in three is different. Hold her, or right click, to open her file: promote her there, or change her desk."],
        ["rank-5", "With four departments you can have an office manager for the days you are out. Later there is a bigger office to move to."],
      ] as const) {
        const item = document.createElement("li");
        const img = document.createElement("img");
        img.src = PICTURES.get(thumb) ?? "";
        img.alt = "";
        const text = document.createElement("p");
        text.textContent = words;
        item.append(img, text);
        list.append(item);
      }
      body.append(list);
      if (pad || matchMedia("(hover: hover)").matches) {
        const keys = document.createElement("dl");
        for (const [key, does] of pad ? buttons(pad) : KEYS) {
          const row = document.createElement("div");
          const dt = document.createElement("dt");
          const dd = document.createElement("dd");
          dt.textContent = key;
          dd.textContent = does;
          row.append(dt, dd);
          keys.append(row);
        }
        body.append(keys);
      }
      return body;
    },
    lines: [],
  };
}
