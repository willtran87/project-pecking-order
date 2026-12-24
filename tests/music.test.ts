// Nobody can hear a typing mistake in a list of note names, so this reads the
// score the way a copyist would: bars add up, notes fit their chords, and
// everything can be played on the instrument it is given to.

import assert from "node:assert/strict";
import { test } from "node:test";
import { PARTS, arrange, barSeconds, chord, hand, melody, pages } from "../src/music/arrange.ts";
import { FARMER_PAID, FARMER_SHORT, PROGRAMME, type Tune } from "../src/music/tunes.ts";
import { RATE, VOICES, hz } from "../src/music/voices.ts";
import { DAY_SECONDS } from "../src/sim/balance.ts";

const ALL: readonly Tune[] = [...PROGRAMME, FARMER_PAID, FARMER_SHORT];
const BUSY = { crowd: 1, late: 1 };

test("every bar has the right number of steps", () => {
  for (const tune of ALL) {
    for (const [part, lines] of Object.entries(tune.parts)) {
      lines.forEach(([, line], i) => assert.equal(melody(line).count, tune.steps, `${tune.name}, ${part}, bar ${i + 1}`));
    }
  }
});

test("long notes belong to their chords", () => {
  for (const tune of ALL) {
    for (const [part, lines] of Object.entries(tune.parts)) {
      lines.forEach(([chords, line], i) => {
        const names = chords.trim().split(/\s+/);
        for (const n of melody(line).notes) {
          // Shorter than a quarter note and it is only passing through.
          if (n.steps < tune.steps / tune.beats) continue;
          const c = chord(names[Math.floor((n.step / tune.steps) * names.length)]!);
          assert.ok(c.tones.includes(n.note % 12), `${tune.name}, ${part}, bar ${i + 1}: note ${n.note} over ${c.name}`);
        }
      });
    }
  }
});

test("nobody is given a note their instrument does not have", () => {
  for (const tune of ALL) {
    for (let bar = 0; bar < pages(tune).length * 2; bar++) {
      for (const h of arrange(tune, bar, BUSY)) {
        assert.ok(h.at >= 0 && h.length > 0 && h.loud > 0 && h.loud <= 1, `${tune.name}, bar ${bar + 1}, ${h.part}`);
        const { notes } = VOICES[h.voice];
        if (notes[0] === 0) continue;
        // Further than this from a real sample and it stops sounding like the instrument.
        const off = Math.min(...notes.map((n) => Math.abs(n - h.note)));
        assert.ok(off <= 3, `${tune.name}, bar ${bar + 1}: ${h.part} plays ${h.note} on ${h.voice}`);
      }
    }
  }
});

test("chords are held in one hand, clear of the bass", () => {
  for (const tune of ALL) {
    for (const bar of pages(tune)) {
      for (const c of bar.chords) {
        const notes = hand(c, 61);
        assert.ok(notes[0]! >= 50 && notes.at(-1)! - notes[0]! <= 12, `${tune.name}: ${c.name} is ${notes}`);
      }
    }
  }
});

test("a tune lasts most of a working day, and players join as the office fills", () => {
  for (const tune of PROGRAMME) {
    const seconds = pages(tune).length * barSeconds(tune);
    assert.ok(seconds > DAY_SECONDS * 0.8, `${tune.name} is ${Math.round(seconds)} s`);
  }
  const players = (crowd: number): number => {
    const heard = new Set<string>();
    for (let bar = 0; bar < 16; bar++) for (const h of arrange(PROGRAMME[0]!, bar, { crowd, late: 0 })) heard.add(h.part);
    return heard.size;
  };
  const band = [0.14, 0.3, 0.5, 0.7, 1].map(players);
  assert.deepEqual([...band].sort((a, b) => a - b), band);
  assert.equal(new Set(band).size, band.length);
  assert.ok(Object.values(PARTS).length > band.at(-1)!);
});

test("the farmer is only heard over the company's music when the target is not covered", () => {
  const farmer = (late: number): number => arrange(PROGRAMME[1]!, 0, { crowd: 1, late }).filter((h) => PARTS[h.part].layer === "pressure").length;
  assert.equal(farmer(0), 0);
  assert.ok(farmer(0.2) > 0);
  assert.ok(farmer(0.9) > farmer(0.2));
});

test("instruments are in tune and make no clicks", () => {
  for (const [name, voice] of Object.entries(VOICES)) {
    for (const note of [voice.notes[0]!, voice.notes.at(-1)!]) {
      const data = voice.render(note);
      assert.ok(data.every(Number.isFinite), `${name} ${note}`);
      if (!voice.loops) assert.ok(Math.abs(data[0]!) < 0.35 && Math.abs(data.at(-1)!) < 0.01, `${name} ${note} starts or ends with a click`);
      if (note === 0 || voice.loops) continue;
      // Slide the sound along itself until it matches, about 20 cycles later.
      const start = Math.round(0.1 * RATE);
      const cycles = Math.max(4, Math.round((hz(note) * 0.02)));
      const exact = (RATE / hz(note)) * cycles;
      let best = 0;
      let match = -Infinity;
      for (let lag = Math.floor(exact * 0.985); lag <= Math.ceil(exact * 1.015); lag++) {
        let same = 0;
        let power = 0;
        for (let i = start; i < start + 6_000; i++) {
          same += data[i]! * data[i + lag]!;
          power += data[i + lag]! ** 2;
        }
        const score = same / Math.sqrt(power);
        if (score > match) [best, match] = [lag, score];
      }
      const cents = 1_200 * Math.log2(exact / best);
      assert.ok(Math.abs(cents) < 8, `${name} ${note} is ${cents.toFixed(1)} cents out`);
    }
  }
});
