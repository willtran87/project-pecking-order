// The sheet music. One company tune per working day, then round again, and two
// for the farmer.
//
// Each line is a bar: its chords, then its melody. The melody is cut into equal
// steps. A note name starts a note, "-" holds it and "." is silence. Two chords
// share the bar equally. `tests/music.test.ts` counts the steps and checks every
// long note against its chord.
//
// Everything the company plays is in C, F, G or A minor, because the sounds for
// promotions, golden eggs and the till are notes of a C chord. The farmer is in D.

import type { VoiceName } from "./voices.ts";

export type Line = readonly [chords: string, melody: string];

/** How the rhythm section plays. The patterns are in arrange.ts. */
export type Feel = "bossa" | "soft" | "waltz" | "groove" | "walk" | "stomp";

export interface Tune {
  name: string;
  feel: Feel;
  /** Quarter notes a minute. */
  bpm: number;
  /** Quarter notes in a bar. */
  beats: number;
  /** Melody steps in a bar. */
  steps: number;
  /** How late the off-beats are: 0.5 is dead even, 0.67 is a full swing. */
  swing: number;
  parts: Record<string, readonly Line[]>;
  /** What is played, and who has the melody. */
  order: readonly (readonly [part: string, lead: VoiceName | null])[];
}

const PLEASE_HOLD: Tune = {
  name: "Please Hold",
  feel: "bossa",
  bpm: 112,
  beats: 4,
  steps: 8,
  swing: 0.5,
  parts: {
    a: [
      ["Cmaj9", ".   G4  C5  D5  E5  -   -   G5"],
      ["Cmaj9", "-   -   E5  -   D5  -   C5  - "],
      ["Dm9", "  .   A4  D5  E5  F5  -   -   A5"],
      ["G13", "  -   -   E5  -   D5  -   B4  - "],
      ["Em7", "  .   B4  D5  E5  G5  -   -   B5"],
      ["A7b9", " -   -   A5  -   G5  -   E5  C#5"],
      ["Dm9", "  D5  -   -   F5  -   E5  D5  - "],
      ["G13", "  B4  -   D5  -   -   -   .   . "],
    ],
    end: [
      ["Cmaj9", ".   G4  C5  D5  E5  -   -   G5"],
      ["Cmaj9", "-   -   E5  -   D5  -   C5  - "],
      ["Dm9", "  .   A4  D5  E5  F5  -   -   A5"],
      ["G13", "  -   -   E5  -   D5  -   B4  - "],
      ["Em7", "  .   B4  D5  E5  G5  -   -   B5"],
      ["A7b9", " -   -   A5  -   G5  -   E5  C#5"],
      ["Dm9 G13", "D5 -  -   F5  -   A5  G5  - "],
      ["C69", "  E5  -   -   -   -   -   .   . "],
    ],
    b: [
      ["Fmaj9", "A5  -   -   -   G5  -   E5  - "],
      ["Bb13", " F5  -   -   -   .   F5  G5  Ab5"],
      ["Em7", "  G5  -   -   -   E5  -   D5  - "],
      ["A7", "   C#5 -   -   -   .   E5  G5  - "],
      ["Dm9", "  F5  -   -   E5  -   -   D5  - "],
      ["D9", "   F#5 -   -   E5  -   -   A4  - "],
      ["G9sus", "A5  -   G5  -   F5  -   D5  - "],
      ["G13", "  E5  -   D5  -   B4  -   -   - "],
    ],
    // A guitar player who has been told to keep it tasteful.
    solo: [
      ["Cmaj9", "E5  G5  B5  -   A5  G5  E5  - "],
      ["Cmaj9", ".   D5  E5  G5  D5  -   -   . "],
      ["Dm9", "  F5  A5  C6  -   B5  A5  F5  - "],
      ["G13", "  .   E5  F5  A5  E5  -   -   . "],
      ["Em7", "  G5  -   F#5 G5  B5  -   G5  E5"],
      ["A7b9", " C#5 -   E5  G5  Bb5 -   A5  G5"],
      ["Dm9", "  F5  -   E5  D5  C5  -   A4  - "],
      ["G13", "  B4  D5  F5  A5  G5  -   -   - "],
    ],
  },
  order: [["a", "nylon"], ["a", "vibes"], ["b", "flute"], ["end", "nylon"], ["solo", "nylon"], ["b", "vibes"], ["end", "flute"]],
};

const CASUAL_FRIDAY: Tune = {
  name: "Casual Friday",
  feel: "soft",
  bpm: 90,
  beats: 4,
  steps: 16,
  swing: 0.56,
  parts: {
    intro: [
      ["Bbmaj9", ". . . . . . . . . . . . . . . ."],
      ["C9sus", " . . . . . . . . . . . . . . . ."],
    ],
    a: [
      ["Bbmaj9", " .  . D5 .  F5 - -  A5 -  -  G5  -  F5 - D5 -"],
      ["A7b13", "  E5 - -  -  -  - .  .  .  .  C#5 .  E5 - G5 -"],
      ["Dm9", "    F5 - -  E5 -  - D5 -  -  -  A4  -  C5 - D5 -"],
      ["Cm9 F13", "Eb5 - -  -  D5 - C5 -  A4 -  -   -  -  - .  ."],
      ["Bbmaj9", " .  . D5 .  F5 - -  A5 -  -  G5  -  F5 - D5 -"],
      ["C9sus", "  G5 - -  F5 -  - D5 -  -  -  .   .  C5 - D5 -"],
      ["Fmaj9", "  E5 - -  C5 -  - A4 -  -  -  -   -  -  - -  -"],
      ["Fmaj9", "  .  . .  .  C5 . D5 .  F5 -  D5  -  C5 - A4 -"],
    ],
    b: [
      ["Gm9", "    Bb5 - - - A5  - - - F5 - -   - D5  - -  -"],
      ["C13", "    E5  - - - -   - . . .  . D5  . E5  - G5 -"],
      ["Am7", "    A5  - - - G5  - - - E5 - -   - C5  - -  -"],
      ["D7b9", "   D5  - - - -   - . . .  . F#5 . A5  - C6 -"],
      ["Gm9", "    Bb5 - - A5 -  - F5 - - - D5  - F5  - G5 -"],
      ["C9sus", "  A5  - - G5 -  - F5 - - - D5  - C5  - D5 -"],
      ["Fmaj9", "  E5  - - - -   - - - -  - C5  - A4  - -  -"],
      ["Cm9 F13", "Eb5 - - - D5  - - - C5 - -   - A4  - -  -"],
    ],
  },
  order: [["intro", null], ["a", "vibes"], ["a", "flute"], ["b", "nylon"], ["a", "vibes"], ["b", "flute"], ["a", "nylon"]],
};

const CARPET_TILE: Tune = {
  name: "Carpet Tile",
  feel: "waltz",
  bpm: 138,
  beats: 3,
  steps: 6,
  swing: 0.62,
  parts: {
    intro: [
      ["Gmaj9", ". . . . . ."],
      ["Em7", "  . . . . . ."],
      ["Am9", "  . . . . . ."],
      ["D13", "  . . . . . ."],
    ],
    a: [
      ["Gmaj9", "D5  - -  -  B4  - "],
      ["Em7", "  G4  - B4 -  D5  - "],
      ["Am9", "  E5  - -  -  C5  - "],
      ["D13", "  A4  - C5 -  E5  - "],
      ["Bm7", "  F#5 - -  -  D5  - "],
      ["E7b9", " G#4 - B4 -  D5  - "],
      ["Am9", "  C5  - -  E5 -   G5"],
      ["D13", "  F#5 - -  -  -   - "],
      ["Gmaj9", "D5  - -  -  B4  - "],
      ["G13", "  F5  - -  -  D5  - "],
      ["Cmaj9", "E5  - G5 -  B5  - "],
      ["Cm69", " A5  - -  G5 -   Eb5"],
      ["Bm7", "  D5  - -  -  F#5 - "],
      ["E7b9", " F5  - -  E5 -   D5"],
      ["Am9 D13", "C5 - B4 -  A4  - "],
      ["G69", "  G4  - -  -  .   . "],
    ],
    b: [
      ["Cmaj9", "G5  - -  E5  -   D5"],
      ["Cmaj9", "B4  - -  -   -   - "],
      ["F13", "  G5  - -  Eb5 -   D5"],
      ["F13", "  A4  - -  -   -   - "],
      ["Bm7", "  F#5 - -  D5  -   A4"],
      ["E7b9", " G#4 - -  B4  -   D5"],
      ["Am9", "  C5  - -  -   E5  - "],
      ["Am9", "  G5  - -  -   -   - "],
      ["C#m7b5", "E5 - -  G5  -   B5"],
      ["Cm69", " A5  - -  G5  -   Eb5"],
      ["Bm7", "  D5  - -  F#5 -   A5"],
      ["E7b9", " G#5 - -  F5  -   D5"],
      ["Am9", "  E5  - C5 -   B4  - "],
      ["Am9", "  C5  - E5 -   G5  - "],
      ["D9sus", "E5  - -  -   -   - "],
      ["D7b9", " Eb5 - -  D5  -   C5"],
    ],
  },
  order: [["intro", null], ["a", "vibes"], ["b", "flute"], ["a", "nylon"], ["b", "vibes"], ["a", "flute"], ["intro", null]],
};

const OUT_OF_OFFICE: Tune = {
  name: "Out of Office",
  feel: "groove",
  bpm: 102,
  beats: 4,
  steps: 16,
  swing: 0.53,
  parts: {
    intro: [
      ["Am9", ". . . . . . . . . . . . . . . ."],
      ["D13", ". . . . . . . . . . . . . . . ."],
    ],
    a: [
      ["Am9", "  .  . E5 . G5 - E5 - D5  . C5 . A4 - -  -"],
      ["D13", "  .  . .  . B4 . C5 . D5  - -  E5 - - -  -"],
      ["Am9", "  .  . E5 . G5 - A5 - G5  . E5 . D5 - C5 -"],
      ["D13", "  D5 - -  - -  - .  . .   . E5 . F#5 - A5 -"],
      ["Fmaj9", "G5 - -  - E5 - -  - C5  - -  - E5 - -  -"],
      ["E7#9", " D5 - -  - B4 - -  - G#4 - -  - B4 - D5 -"],
      ["Am9", "  C5 - -  A4 -  - E5 - -  - -  - -  - -  -"],
      ["E7b13", ".  . .  . .  . .  . E4  . G#4 . B4 . D5 ."],
    ],
    b: [
      ["Fmaj9", "A5 - - - -  - G5 - E5  - -  - C5 - -  -"],
      ["G13", "  B4 - - - -  - .  . D5  - -  - E5 - -  -"],
      ["Em7", "  G5 - - - -  - E5 - D5  - -  - B4 - -  -"],
      ["Am9", "  C5 - - - -  - .  . .   . A4 . C5 . E5 ."],
      ["Dm9", "  F5 - - - -  - E5 - D5  - -  - A4 - -  -"],
      ["G13", "  B4 - - - D5 - -  - F5  - -  - E5 - -  -"],
      ["Cmaj9", "E5 - - - -  - D5 - G4  - -  - B4 - -  -"],
      ["Bm7b5 E7b9", "A4 - - - D5 - - - G#4 - - - B4 - - -"],
    ],
  },
  order: [["intro", null], ["a", "flute"], ["a", "vibes"], ["b", "nylon"], ["a", "flute"], ["b", "vibes"], ["a", "nylon"]],
};

/** For whoever is still here. Mostly gaps. */
const OVERTIME: Tune = {
  name: "Overtime",
  feel: "soft",
  bpm: 76,
  beats: 4,
  steps: 16,
  swing: 0.54,
  parts: {
    intro: [
      ["Am9", "  . . . . . . . . . . . . . . . ."],
      ["Fmaj9", ". . . . . . . . . . . . . . . ."],
    ],
    a: [
      ["Am9", "  E5 - - - - - D5 - C5 - - - - - B4 -"],
      ["Fmaj9", "A4 - - - - - - - . . . . C5 - D5 -"],
      ["Dm9", "  F5 - - - - - E5 - D5 - - - - - A4 -"],
      ["G13", "  B4 - - - - - - - . . . . D5 - E5 -"],
      ["Cmaj9", "G5 - - - - - E5 - D5 - - - - - B4 -"],
      ["Fmaj9", "C5 - - - - - A4 - - - - - . . . ."],
      ["Bm7b5 E7b9", "D5 - - - F5 - E5 - G#4 - - - B4 - - -"],
      ["Am9", "  A4 - - - - - - - - - - - . . . ."],
    ],
    b: [
      ["Fmaj9", "A5 - - - - - G5 - E5 - - - - - C5 -"],
      ["G13", "  D5 - - - - - E5 - B4 - - - - - - -"],
      ["Em7", "  G5 - - - - - F#5 - D5 - - - - - B4 -"],
      ["Am9", "  C5 - - - - - E5 - A4 - - - - - - -"],
      ["Dm9", "  F5 - - - - - E5 - A4 - - - - - C5 -"],
      ["G9sus", "D5 - - - - - C5 - G4 - - - - - A4 -"],
      ["Cmaj9", "E5 - - - - - D5 - B4 - - - - - G4 -"],
      ["E7b13", "C5 - - - B4 - - - G#4 - - - - - - -"],
    ],
  },
  order: [["intro", null], ["a", "vibes"], ["b", "nylon"], ["a", "flute"], ["b", "vibes"], ["a", "nylon"]],
};

const ANY_OTHER_BUSINESS: Tune = {
  name: "Any Other Business",
  feel: "groove",
  bpm: 108,
  beats: 4,
  steps: 16,
  swing: 0.52,
  parts: {
    intro: [
      ["Gmaj9", ". . . . . . . . . . . . . . . ."],
      ["C9", "   . . . . . . . . . . . . . . . ."],
    ],
    a: [
      ["Gmaj9", ".  . B4 .  D5 - .  B4 D5 - E5 - D5 - B4 -"],
      ["Em7", "  G5 - -  E5 -  - D5 -  -  - -  - .  . B4 -"],
      ["Am9", "  .  . C5 .  E5 - .  C5 E5 - G5 - E5 - C5 -"],
      ["D13", "  F#5 - - E5 -  - A4 -  -  - -  - .  . .  ."],
      ["Gmaj9", ".  . B4 .  D5 - .  E5 F#5 - - - D5 - B4 -"],
      ["C9", "   E5 - -  G5 -  - A5 -  -  - G5 - E5 - D5 -"],
      ["Am9 D13", "C5 - - E5 - - G5 - F#5 - - D5 - - C5 -"],
      ["G69", "  B4 - -  -  G4 - -  -  -  - -  - .  . .  ."],
    ],
    b: [
      ["Cmaj9", "G5 - - - - - E5 - D5 - -  - B4 - -   -"],
      ["Bm7", "  A4 - - - - - -  - .  . B4 . D5 . F#5 ."],
      ["Am9", "  E5 - - - - - D5 - C5 - -  - B4 - -   -"],
      ["Gmaj9", "D5 - - - - - -  - .  . B4 . D5 . G5  ."],
      ["F#m7b5", "A5 - - - - - G5 - E5 - - - C5 - - -"],
      ["B7b13", " D#5 - - - - - F#5 - B4 - - - A4 - - -"],
      ["Em7", "  G5 - - F#5 - - E5 - - - - - . . B4 -"],
      ["Am9 D9sus", "C5 - - - E5 - - - A5 - - - G5 - - -"],
    ],
  },
  order: [["intro", null], ["a", "vibes"], ["a", "flute"], ["b", "nylon"], ["a", "flute"], ["b", "vibes"], ["a", "nylon"]],
};

const LAST_MEETING: Tune = {
  name: "Minutes of the Last Meeting",
  feel: "walk",
  bpm: 126,
  beats: 4,
  steps: 8,
  swing: 0.64,
  parts: {
    a: [
      ["Fmaj9", "C5  -  A4 C5  -  D5 C5 - "],
      ["Dm9", "  A4  -  -  -   .  A4 C5 D5"],
      ["Gm9", "  F5  -  D5 F5  -  G5 F5 - "],
      ["C13", "  E5  -  -  -   .  C5 D5 E5"],
      ["Am7", "  G5  -  E5 G5  -  A5 G5 - "],
      ["D7b9", " F#5 -  -  D5  -  C5 A4 - "],
      ["Gm9 C13", "Bb4 - D5 - E5 - C5 -"],
      ["F69", "  A4  -  -  -   .  .  .  . "],
    ],
    b: [
      ["Bbmaj9", "D5 - - F5 - - A5 -"],
      ["Eb9", "   G5 - - F5 - Eb5 - -"],
      ["Fmaj9", " C5 - - E5 - - G5 -"],
      ["D7b9", "  F#5 - - Eb5 - - C5 -"],
      ["Gm9", "   Bb4 - - D5 - - F5 -"],
      ["Em7b5 A7b13", "E5 - D5 - C#5 - F5 -"],
      ["Dm9 G13", "E5 - D5 - B4 - D5 -"],
      ["Gm9 C13", "D5 - Bb4 - A4 - G4 -"],
    ],
  },
  order: [["a", "vibes"], ["a", "nylon"], ["b", "flute"], ["a", "vibes"], ["a", "flute"], ["b", "nylon"], ["a", "vibes"]],
};

/** One a day. Each office starts one further on, which puts "Overtime" first on the night shift. */
export const PROGRAMME: readonly Tune[] = [PLEASE_HOLD, CASUAL_FRIDAY, CARPET_TILE, OUT_OF_OFFICE, OVERTIME, ANY_OTHER_BUSINESS, LAST_MEETING];

const FARMER = { feel: "stomp", bpm: 84, beats: 4, steps: 8, swing: 0.62, order: [["a", "harp"]] } as const;

/** You met the target. He is in a good mood, for him. */
export const FARMER_PAID: Tune = {
  ...FARMER,
  name: "The Farmer, Paid",
  parts: {
    a: [
      ["D", " A4  - -  D5 - -  F#5 -"],
      ["D", " E5  - D5 -  - -  .   ."],
      ["G", " B4  - -  D5 - -  G5  -"],
      ["D", " F#5 - -  -  - -  .   ."],
      ["D", " A5  - -  F#5 - - D5  -"],
      ["G", " E5  - D5 -  B4 - -   -"],
      ["A7", "C#5 - -  E5 - -  A4  -"],
      ["D", " D5  - -  -  - -  -   -"],
    ],
  },
};

/** The same tune with the thirds lowered. He has brought the cages. */
export const FARMER_SHORT: Tune = {
  ...FARMER,
  name: "The Farmer, Short",
  bpm: 72,
  parts: {
    a: [
      ["Dm", "A4  - -  D5 - -  F5 -"],
      ["Dm", "E5  - D5 -  - -  .  ."],
      ["Gm", "Bb4 - -  D5 - -  G5 -"],
      ["Dm", "F5  - -  -  - -  .  ."],
      ["Bb", "F5  - -  D5 - -  Bb4 -"],
      ["Gm", "G4  - Bb4 - D5 - -  -"],
      ["A7", "C#5 - -  E5 - -  A4 -"],
      ["Dm", "D5  - -  -  - -  -  -"],
    ],
  },
};
