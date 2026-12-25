// Turns a line of sheet music into what every player does in that bar. No sound
// here, so the tests can read it.

import type { Feel, Tune } from "./tunes.ts";
import type { VoiceName } from "./voices.ts";

/** The five faders the game moves. See Sound.mix. */
export const LAYERS = ["ambient", "base", "momentum", "pressure", "review"] as const;
export type Layer = (typeof LAYERS)[number];

export interface Part {
  layer: Layer;
  gain: number;
  /** -1 is left, 1 is right. */
  pan: number;
  /** Joins once the office is this full, from 0 to 1. */
  from?: number;
}

export const PARTS = {
  strings: { layer: "ambient", gain: 0.2, pan: 0 },

  keys: { layer: "base", gain: 0.14, pan: 0 },
  bass: { layer: "base", gain: 0.38, pan: 0 },
  kick: { layer: "base", gain: 0.34, pan: 0 },
  snare: { layer: "base", gain: 0.26, pan: 0.12 },
  lead: { layer: "base", gain: 0.72, pan: -0.06 },

  // The band grows with the office.
  top: { layer: "momentum", gain: 0.42, pan: 0.38, from: 0.25 },
  guitar: { layer: "momentum", gain: 0.36, pan: -0.5, from: 0.4 },
  answer: { layer: "momentum", gain: 0.3, pan: 0.45, from: 0.6 },
  second: { layer: "momentum", gain: 0.42, pan: 0.28, from: 0.85 },

  // The farmer, still some way off.
  clock: { layer: "pressure", gain: 0.65, pan: 0.2 },
  roll: { layer: "pressure", gain: 0.5, pan: -0.35 },
  call: { layer: "pressure", gain: 0.55, pan: 0.15 },
  drone: { layer: "pressure", gain: 0.4, pan: 0 },

  // The farmer.
  boot: { layer: "review", gain: 0.75, pan: 0 },
  low: { layer: "review", gain: 0.5, pan: 0 },
  banjo: { layer: "review", gain: 0.5, pan: -0.3 },
  harp: { layer: "review", gain: 0.38, pan: 0.08 },
} satisfies Record<string, Part>;
export type PartName = keyof typeof PARTS;

export interface Hit {
  part: PartName;
  voice: VoiceName;
  /** MIDI note. For drums, semitones up or down from the drum's own pitch. */
  note: number;
  /** Seconds from the start of the bar. */
  at: number;
  /** Seconds. */
  length: number;
  /** 0 to 1. */
  loud: number;
}

export interface Mood {
  /** How full the office is, 0 to 1. */
  crowd: number;
  /** How close the farmer is while the target is not covered, 0 to 1. */
  late: number;
}

// ---- Reading the sheet ------------------------------------------------------

const NAMES: Record<string, number> = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const pitchClass = (name: string): number => (NAMES[name[0]!]! + (name[1] === "#" ? 1 : name[1] === "b" ? 11 : 0)) % 12;

/** Semitones above the root. The first four are what the keyboard player's hand holds. */
const QUALITIES: Record<string, readonly number[]> = {
  maj9: [4, 7, 11, 2, 0, 9],
  "69": [4, 7, 9, 2, 0],
  m9: [3, 7, 10, 2, 0, 5],
  m7: [3, 7, 10, 0, 2, 5],
  m69: [3, 7, 9, 2, 0],
  m7b5: [3, 6, 10, 0, 5],
  "7": [4, 7, 10, 0, 2],
  "9": [4, 7, 10, 2, 0, 9],
  "13": [4, 9, 10, 2, 0, 7],
  "9sus": [5, 7, 10, 2, 0, 9],
  "7b9": [4, 7, 10, 1, 0],
  "7#9": [4, 7, 10, 3, 0],
  "7b13": [4, 8, 10, 0, 7],
  "": [4, 7, 0, 0, 2, 9],
  m: [3, 7, 0, 0, 2],
};

export interface Chord {
  name: string;
  root: number;
  /** Every pitch class that belongs, in the order above. */
  tones: readonly number[];
}

export function chord(name: string): Chord {
  const [, root, quality] = /^([A-G][#b]?)(.*)$/.exec(name) ?? [];
  const tones = QUALITIES[quality ?? "?"];
  if (!root || !tones) throw new Error(`Unknown chord ${name}`);
  return { name, root: pitchClass(root), tones: tones.map((t) => (pitchClass(root) + t) % 12) };
}

export interface Sung {
  note: number;
  /** In melody steps. */
  step: number;
  steps: number;
}

export function melody(line: string): { count: number; notes: Sung[]; carries: boolean } {
  const cells = line.trim().split(/\s+/);
  const notes: Sung[] = [];
  let held = false;
  cells.forEach((cell, step) => {
    if (cell === "-") {
      if (held && notes.length) notes.at(-1)!.steps++;
      return;
    }
    held = cell !== ".";
    if (!held) return;
    const [, name, octave] = /^([A-G][#b]?)(\d)$/.exec(cell) ?? [];
    if (!name) throw new Error(`Unknown note ${cell}`);
    notes.push({ note: pitchClass(name) + 12 * (Number(octave) + 1), step, steps: 1 });
  });
  // A bar that opens with "-" is holding the last note of the bar before.
  return { count: cells.length, notes, carries: cells[0] === "-" };
}

export interface Bar {
  chords: Chord[];
  notes: Sung[];
  carries: boolean;
  lead: VoiceName | null;
  /** Place in its section, and whether it is the last one. */
  index: number;
  last: boolean;
}

const books = new WeakMap<Tune, Bar[]>();

/** Every bar of a tune in playing order. */
export function pages(tune: Tune): Bar[] {
  let book = books.get(tune);
  if (!book) {
    book = tune.order.flatMap(([part, lead]) =>
      tune.parts[part]!.map(([chords, line], index, lines) => {
        const { notes, carries } = melody(line);
        return { chords: chords.trim().split(/\s+/).map(chord), notes, carries, lead, index, last: index === lines.length - 1 };
      }),
    );
    books.set(tune, book);
  }
  return book;
}

export const barSeconds = (tune: Tune): number => (tune.beats * 60) / tune.bpm;

// ---- Hands ------------------------------------------------------------------

/** The notes of a chord as one hand would take them, as near `centre` as they go. */
export function hand(c: Chord, centre: number, fingers = 4): number[] {
  const wanted = [...new Set(c.tones.slice(0, 4))];
  let best: number[] = [];
  let distance = Infinity;
  for (const lowest of wanted) {
    for (let base = lowest + 24; base < 96; base += 12) {
      const notes = wanted.map((t) => base + ((t - lowest + 12) % 12)).sort((a, b) => a - b);
      const off = Math.abs(notes.reduce((n, x) => n + x, 0) / notes.length - centre);
      if (off < distance) [best, distance] = [notes, off];
    }
  }
  return best.slice(-fingers);
}

/** The note of this pitch class nearest to `centre`. */
const near = (pc: number, centre: number): number => centre + ((((pc - centre) % 12) + 18) % 12) - 6;

// ---- Habits -----------------------------------------------------------------

type Strum = readonly [step: number, steps: number, loud: number];
type Step = readonly [step: number, what: "root" | "fifth" | "octave" | "lead-in", steps: number, loud: number];

/** What each player does by habit. Two bars, taken in turn, in sixteenths. */
interface Habits {
  kick: readonly [string, string];
  snare: readonly [string, string];
  fill: string;
  snareVoice: VoiceName;
  top: readonly [string, string];
  topVoice: VoiceName;
  keys: readonly [readonly Strum[], readonly Strum[]];
  guitar: readonly [readonly Strum[], readonly Strum[]];
  guitarVoice: VoiceName;
  bass: readonly [readonly Step[], readonly Step[]];
}

const HABITS: Record<Exclude<Feel, "stomp">, Habits> = {
  bossa: {
    kick: ["8.....5.7.....5.", "8.....5.7.....5."],
    snare: ["7.....6.....7...", "....7.....6....."],
    fill: "....7.....6.6.7.",
    snareVoice: "rim",
    top: ["6.4.7.4.6.4.7.43", "6.4.7.4.6.4.7.4."],
    topVoice: "shaker",
    keys: [[[0, 10, 0.75], [10, 6, 0.5]], [[4, 6, 0.6], [10, 5, 0.55]]],
    guitar: [[[0, 5, 0.7], [6, 5, 0.6], [12, 4, 0.75]], [[4, 5, 0.75], [10, 6, 0.65]]],
    guitarVoice: "nylon",
    bass: [
      [[0, "root", 6, 0.9], [6, "fifth", 2, 0.6], [8, "fifth", 6, 0.8], [14, "lead-in", 2, 0.6]],
      [[0, "root", 6, 0.9], [6, "octave", 2, 0.5], [8, "fifth", 6, 0.8], [14, "lead-in", 2, 0.6]],
    ],
  },
  soft: {
    kick: ["9......4..7.....", "9......4..7..3.."],
    snare: ["....8.......8...", "....8..2....8..."],
    fill: "....8.....4.7.46",
    snareVoice: "brush",
    top: ["6.4.7.4.6.4.7.4.", "6.4.7.4.6.4.7.43"],
    topVoice: "hat",
    keys: [[[0, 7, 0.75], [7, 3, 0.45], [10, 6, 0.6]], [[0, 10, 0.7], [11, 5, 0.5]]],
    guitar: [[[2, 1, 0.5], [6, 1, 0.6], [10, 1, 0.5], [13, 1, 0.7]], [[2, 1, 0.5], [6, 1, 0.6], [9, 1, 0.45], [14, 1, 0.6]]],
    guitarVoice: "muted",
    bass: [
      [[0, "root", 6, 0.95], [7, "octave", 2, 0.5], [10, "root", 4, 0.8], [14, "lead-in", 2, 0.6]],
      [[0, "root", 6, 0.95], [7, "root", 2, 0.5], [10, "fifth", 4, 0.8], [14, "lead-in", 2, 0.6]],
    ],
  },
  waltz: {
    kick: ["7...........", "6..........."],
    snare: ["........5...", "....4...5..."],
    fill: "....5...6.5.",
    snareVoice: "brush",
    top: ["7...5.4.6...", "7...5...6.4."],
    topVoice: "ride",
    keys: [[[0, 7, 0.7], [8, 4, 0.45]], [[4, 7, 0.6]]],
    guitar: [[[4, 3, 0.6], [8, 3, 0.5]], [[4, 3, 0.6], [8, 3, 0.5]]],
    guitarVoice: "nylon",
    bass: [[[0, "root", 8, 0.9], [8, "fifth", 4, 0.6]], [[0, "root", 9, 0.9], [10, "lead-in", 2, 0.5]]],
  },
  // Four to the bar from the bass and the guitar, and hardly any drums.
  walk: {
    kick: ["4.......4.......", "4.......4....3.."],
    snare: ["....6.......6...", "....6.......6..3"],
    fill: "....6...4.4.6.6.",
    snareVoice: "brush",
    top: ["7...7.5.7...7.5.", "7...7.5.7...7.4."],
    topVoice: "ride",
    keys: [[[0, 3, 0.7], [6, 5, 0.6]], [[6, 3, 0.6], [14, 2, 0.5]]],
    guitar: [[[0, 2, 0.45], [4, 2, 0.6], [8, 2, 0.45], [12, 2, 0.6]], [[0, 2, 0.45], [4, 2, 0.6], [8, 2, 0.45], [12, 2, 0.6]]],
    guitarVoice: "nylon",
    bass: [
      [[0, "root", 4, 0.95], [4, "fifth", 4, 0.8], [8, "octave", 4, 0.85], [12, "lead-in", 4, 0.8]],
      [[0, "root", 4, 0.95], [4, "octave", 4, 0.8], [8, "fifth", 4, 0.85], [12, "lead-in", 4, 0.8]],
    ],
  },
  groove: {
    kick: ["9..4......8.....", "9..4......8..3.."],
    snare: ["....8..2.2..8...", "....8..2....8..2"],
    fill: "....8..2.4.68.46",
    snareVoice: "brush",
    top: ["6353735363537353", "6353735363537354"],
    topVoice: "hat",
    keys: [[[0, 3, 0.75], [3, 3, 0.5], [6, 7, 0.65]], [[2, 4, 0.6], [6, 4, 0.6], [10, 5, 0.55]]],
    guitar: [[[0, 1, 0.6], [3, 1, 0.5], [6, 1, 0.65], [10, 1, 0.5], [12, 1, 0.65], [15, 1, 0.5]], [[2, 1, 0.6], [4, 1, 0.5], [7, 1, 0.6], [11, 1, 0.55], [14, 1, 0.6]]],
    guitarVoice: "muted",
    bass: [
      [[0, "root", 3, 0.95], [3, "root", 2, 0.6], [6, "octave", 2, 0.7], [10, "fifth", 3, 0.8], [14, "lead-in", 2, 0.65]],
      [[0, "root", 5, 0.95], [6, "octave", 2, 0.6], [8, "fifth", 2, 0.7], [10, "root", 3, 0.8], [14, "lead-in", 2, 0.65]],
    ],
  },
};

// ---- Playing a bar ----------------------------------------------------------

function random(seed: number): () => number {
  let a = seed | 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4_294_967_296;
  };
}

/**
 * Everything played in one bar. `bar` counts up for as long as the tune is
 * playing, so a tune that comes round again is not played quite the same way.
 */
export function arrange(tune: Tune, bar: number, mood: Mood): Hit[] {
  const book = pages(tune);
  const now = book[bar % book.length]!;
  const next = book[(bar + 1) % book.length]!;
  const width = tune.beats * 4;
  const sixteenth = 60 / tune.bpm / 4;
  const chance = random(bar * 101 + tune.bpm);
  const hits: Hit[] = [];

  // Swing moves whichever off-beat the tune is counted in.
  const time = (step: number): number => {
    const pair = tune.steps === width ? 2 : 4;
    const whole = Math.floor(step / pair) * pair;
    const part = (step - whole) / pair;
    const bent = part <= 0.5 ? part * 2 * tune.swing : tune.swing + (part - 0.5) * 2 * (1 - tune.swing);
    return (whole + bent * pair) * sixteenth;
  };
  const chordAt = (step: number): Chord => now.chords[Math.min(now.chords.length - 1, Math.floor((step / width) * now.chords.length))]!;
  const play = (part: PartName, voice: VoiceName, note: number, step: number, steps: number, loud: number, after = 0): void => {
    // Nobody is exactly on the beat, or exactly as loud twice.
    const at = Math.max(0, time(step) + after + (chance() - 0.5) * 0.009);
    hits.push({ part, voice, note, at, length: time(step + steps) - time(step), loud: Math.min(1, loud * (0.93 + chance() * 0.14)) });
  };
  const drum = (part: PartName, voice: VoiceName, pattern: string, note = 0): void => {
    [...pattern].forEach((c, step) => c !== "." && play(part, voice, note, step, 1, Number(c) / 9));
  };
  const chordsFrom = (each: (c: Chord, step: number, steps: number) => void): void => {
    const steps = width / now.chords.length;
    now.chords.forEach((c, i) => each(c, i * steps, steps));
  };
  const scale = width / tune.steps;

  if (tune.feel === "stomp") {
    const short = tune.parts["a"]![0]![0].includes("m");
    drum("boot", "boot", short ? "9.......6......." : "9.......7.....3.");
    chordsFrom((c, step) => {
      const root = near(c.root, 36);
      play("low", "bass", root, step, 7, 0.9);
      if (!short) play("low", "bass", root + (root > 38 ? -5 : 7), step + 8, 6, 0.7);
      const grip = hand(c, 62, 3);
      if (short) {
        // One string, over and over, a little faster than is comfortable.
        for (let s = 0; s < 16; s += 2) play("banjo", "banjo", near(c.root, 50), s, 2, s % 8 ? 0.3 : 0.5);
        for (const [i, n] of grip.entries()) play("banjo", "banjo", n + 12, 12 + i, 3, 0.45);
      } else {
        for (const s of [4, 12]) grip.forEach((n, i) => play("banjo", "banjo", n, s, 3, 0.7, i * 0.011));
        [grip[2]!, grip[1]!, grip[0]! + 12].forEach((n, i) => play("banjo", "banjo", n + 12, (bar % 2 ? 8 : 6) + i * 2, 2, 0.42));
      }
      for (const n of [38, 45]) play("drone", "strings", n, step, 16, 0.7);
    });
    for (let s = 0; s < 16; s += 4) play("clock", "tick", s % 8 ? -5 : 0, s, 1, 0.8);
    for (const n of now.notes) play("harp", "harp", n.note, n.step * scale, n.steps * scale, n.steps * scale > 4 ? 0.9 : 0.75);
    return hits;
  }

  const habits = HABITS[tune.feel];
  const turn = bar % 2 ? 1 : 0;

  // ---- Strings: one long chord at a time ----
  chordsFrom((c, step, steps) => {
    play("strings", "strings", near(c.root, 48), step, steps, 0.55);
    for (const n of hand(c, 64, 3)) play("strings", "strings", n, step, steps, 0.6);
  });

  // ---- Keys, bass and drums ----
  const comp = [...habits.keys[turn]];
  if (now.chords.length > 1 && !comp.some(([s]) => s === width / 2)) comp.push([width / 2, width / 2, 0.6]);
  for (const [step, steps, loud] of comp) {
    // Let go in time for the next chord.
    const end = now.chords.length > 1 && step < width / 2 ? width / 2 : width;
    hand(chordAt(step), 61).forEach((n, i) => play("keys", "keys", n, step, Math.min(steps, end - step), loud, i * 0.004));
  }

  let under: Chord | null = null;
  for (const [step, what, steps, loud] of habits.bass[turn]) {
    const c = chordAt(step);
    const root = near(c.root, 34);
    const fifth = c.name.includes("b5") ? 6 : 7;
    const target = near(next.chords[0]!.root, 34);
    const note =
      what === "lead-in"
        ? target === root ? root : target + (target > root ? -1 : 1)
        : c !== under || what === "root" ? root
        : what === "octave" ? root + 12
        : root + (root + fifth > 43 ? fifth - 12 : fifth);
    play("bass", "bass", note, step, steps * 0.94, loud);
    under = c;
  }

  drum("kick", "kick", habits.kick[turn]);
  drum("snare", habits.snareVoice, now.last ? habits.fill : habits.snare[turn]);

  // ---- The tune, and whoever is free to help with it ----
  const lead = now.lead;
  if (lead) {
    for (const n of now.notes) {
      const step = n.step * scale;
      // The last note of a bar can be held over into the next.
      const over = n === now.notes.at(-1) && step + n.steps * scale === width && next.carries ? 2 * scale : 0;
      const steps = n.steps * scale + over;
      play("lead", lead, n.note, step, steps * 0.96, step % 4 ? 0.74 : 0.86);

      if (mood.crowd >= PARTS.second.from && steps >= 4) {
        const c = chordAt(step);
        const under = c.tones.map((t) => near(t, n.note - 6)).filter((x) => n.note - x >= 3 && n.note - x <= 9);
        if (under.length) play("second", lead === "flute" ? "strings" : "flute", Math.max(...under), step, steps * 0.96, 0.6);
      }
    }
  }

  if (mood.crowd >= PARTS.top.from) drum("top", habits.topVoice, habits.top[turn]);

  if (mood.crowd >= PARTS.guitar.from) {
    for (const [step, steps, loud] of habits.guitar[turn]) {
      const grip = hand(chordAt(step), 59, 3);
      if (habits.guitarVoice === "muted") {
        // Single notes, wandering about inside the chord.
        play("guitar", "muted", grip[Math.floor(chance() * grip.length)]! + (chance() < 0.3 ? 12 : 0), step, steps, loud);
      } else grip.forEach((n, i) => play("guitar", "nylon", n, step, steps, loud, i * 0.012));
    }
  }

  if (mood.crowd >= PARTS.answer.from) {
    // Three notes in the space the tune leaves, and not every time.
    const from = now.notes.length ? now.notes.at(-1)!.step * scale + 4 : 4;
    const start = Math.ceil(from / 2) * 2;
    if (width - start >= 6 && chance() < 0.75) {
      const grip = hand(chordAt(start), 76, 3);
      if (chance() < 0.4) grip.reverse();
      grip.forEach((n, i) => play("answer", lead === "vibes" ? "keys" : "vibes", n, start + i * 2, 4, 0.7 - i * 0.08));
    }
  }

  // ---- The farmer, on his way ----
  if (mood.late > 0) {
    const gap = mood.late > 0.65 ? 2 : 4;
    for (let s = 0; s < width; s += gap) play("clock", "tick", s % 8 >= 4 ? -5 : 0, s, 1, s % 4 ? 0.45 : 0.85);
    if (bar % (mood.late > 0.5 ? 2 : 4) === 0) {
      const c = chordAt(0);
      const call = c.tones.slice(0, 3).map((t) => near(t, 73)).sort((a, b) => Math.abs(a - 73) - Math.abs(b - 73))[0]!;
      play("call", "harp", call, 0, width * 0.9, 0.85);
    }
    if (mood.late > 0.35) {
      for (let s = 0; s < width; s += 2) {
        const grip = hand(chordAt(s), 62, 3);
        play("roll", "banjo", grip[(s / 2) % 3]!, s, 2, s % 6 ? 0.45 : 0.7);
      }
    }
  }
  return hits;
}
