// The instruments. Every note the band plays is worked out here, sample by
// sample, so there are no recordings to download or license.
//
// The company has what an office had in 1990: FM electric piano, fretless bass,
// nylon guitar, vibraphone, flute, and strings that are plainly not strings.
// The farmer has a harmonica, a banjo and his boots.

export const RATE = 44_100;

const TAU = Math.PI * 2;

export const hz = (note: number): number => 440 * 2 ** ((note - 69) / 12);

export type VoiceName =
  | "keys"
  | "bass"
  | "nylon"
  | "muted"
  | "vibes"
  | "flute"
  | "strings"
  | "harp"
  | "banjo"
  | "kick"
  | "rim"
  | "brush"
  | "shaker"
  | "hat"
  | "ride"
  | "tick"
  | "boot";

export interface Voice {
  /** Notes worked out in full. The ones between are played a little fast or slow. */
  notes: readonly number[];
  /** Held notes stop when the score says so. The rest ring out by themselves. */
  held?: boolean;
  /** The sample repeats without a seam. */
  loops?: boolean;
  render: (note: number) => Float32Array<ArrayBuffer>;
}

/** The last voice the first tune needs. */
export const ENOUGH: VoiceName = "strings";

const every = (from: number, to: number, step: number): number[] => {
  const notes: number[] = [];
  for (let n = from; n <= to; n += step) notes.push(n);
  return notes;
};

/** Drums have one pitch, written as 0. */
const DRUM = [0];

/** In the order they are first needed. The first tune can start after "strings". */
export const VOICES: Record<VoiceName, Voice> = {
  keys: { notes: every(48, 80, 4), render: keys },
  bass: { notes: every(28, 52, 4), held: true, render: bass },
  kick: { notes: DRUM, render: kick },
  rim: { notes: DRUM, render: rim },
  shaker: { notes: DRUM, render: () => grain(0.12, 6_000, 0.016, 0.028) },
  nylon: { notes: every(48, 88, 4), render: (n) => pluck(n, NYLON) },
  vibes: { notes: every(56, 92, 4), render: vibes },
  flute: { notes: every(58, 90, 4), held: true, render: flute },
  strings: { notes: every(36, 84, 6), held: true, loops: true, render: strings },
  harp: { notes: every(60, 84, 4), held: true, render: harp },
  banjo: { notes: every(48, 84, 4), render: (n) => pluck(n, BANJO) },
  boot: { notes: DRUM, render: boot },
  tick: { notes: DRUM, render: tick },
  brush: { notes: DRUM, render: brush },
  hat: { notes: DRUM, render: () => grain(0.12, 8_500, 0.001, 0.022) },
  muted: { notes: every(48, 80, 4), render: (n) => pluck(n, MUTED) },
  ride: { notes: DRUM, render: ride },
};

// ---- Tools ------------------------------------------------------------------

function random(seed: number): () => number {
  let a = seed * 7_919 + 17;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4_294_967_296;
  };
}

function make(seconds: number, sample: (t: number, i: number) => number): Float32Array<ArrayBuffer> {
  const out = new Float32Array(Math.ceil(seconds * RATE));
  for (let i = 0; i < out.length; i++) out[i] = sample(i / RATE, i);
  return out;
}

/** Same loudness for every sample, and no click at either end. */
function finish(out: Float32Array<ArrayBuffer>, peak = 0.9, fadeOut = 0.03): Float32Array<ArrayBuffer> {
  let top = 0;
  for (const v of out) top = Math.max(top, Math.abs(v));
  const gain = top ? peak / top : 0;
  const tail = Math.min(out.length, Math.round(fadeOut * RATE));
  for (let i = 0; i < out.length; i++) out[i] = out[i]! * gain * Math.min(1, (out.length - 1 - i) / tail);
  return out;
}

const WAVE = Float64Array.from({ length: 4_097 }, (_, i) => Math.sin((TAU * i) / 4_096));

/** Math.sin from a table. Millions of these are needed before the first bar. */
function sin(x: number): number {
  const p = x * (4_096 / TAU);
  const i = Math.floor(p);
  const a = WAVE[i & 4_095]!;
  return a + (WAVE[(i & 4_095) + 1]! - a) * (p - i);
}

/** Starts at 1 and dies away, one sample at a time. `tau` is seconds to 37%. */
function fading(tau: number): () => number {
  const keep = Math.exp(-1 / (tau * RATE));
  let v = 1 / keep;
  return () => (v = v < 1e-9 ? 0 : v * keep);
}

/** Plucked strings start from noise, so their peaks vary. Even them out by power. */
function level(out: Float32Array<ArrayBuffer>, target = 0.16): Float32Array<ArrayBuffer> {
  const heard = out.subarray(0, Math.round(0.35 * RATE));
  let sum = 0;
  for (const v of heard) sum += v * v;
  const gain = target / Math.sqrt(sum / heard.length);
  // Noise can start anywhere, so ease the first millisecond in.
  const nail = Math.round(0.001 * RATE);
  for (let i = 0; i < out.length; i++) out[i]! *= gain * Math.min(1, i / nail);
  return out;
}

type Filter = (x: number) => number;

function biquad(b0: number, b1: number, b2: number, a0: number, a1: number, a2: number): Filter {
  let x1 = 0;
  let x2 = 0;
  let y1 = 0;
  let y2 = 0;
  return (x) => {
    const y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0;
    x2 = x1;
    x1 = x;
    y2 = y1;
    y1 = y;
    return y;
  };
}

function bandpass(freq: number, q: number): Filter {
  const w = (TAU * freq) / RATE;
  const a = Math.sin(w) / (2 * q);
  return biquad(a, 0, -a, 1 + a, -2 * Math.cos(w), 1 - a);
}

function highpass(freq: number, q = 0.7): Filter {
  const w = (TAU * freq) / RATE;
  const a = Math.sin(w) / (2 * q);
  const c = Math.cos(w);
  return biquad((1 + c) / 2, -(1 + c), (1 + c) / 2, 1 + a, -2 * c, 1 - a);
}

function lowpass(freq: number, q = 0.7): Filter {
  const w = (TAU * freq) / RATE;
  const a = Math.sin(w) / (2 * q);
  const c = Math.cos(w);
  return biquad((1 - c) / 2, 1 - c, (1 - c) / 2, 1 + a, -2 * c, 1 - a);
}

// ---- The company ------------------------------------------------------------

/** Two FM pairs, slightly out of tune with each other: the body and the tine. */
function keys(note: number): Float32Array<ArrayBuffer> {
  const w = TAU * hz(note);
  const decay = 1.5 * 2 ** ((60 - note) / 26);
  const body = 1.4 * 2 ** ((60 - note) / 30);
  const tine = 0.62 * 2 ** ((60 - note) / 18);
  const ring = fading(decay);
  const strike = fading(0.0012);
  const warm = fading(decay * 0.5);
  const ping = fading(0.32);
  return finish(
    make(Math.min(4, decay * 3), (t) => {
      const low = sin(w * 1.0006 * t + body * warm() * sin(w * t));
      const high = sin(w * 0.9994 * t + tine * ping() * sin(14 * w * t));
      return ring() * (1 - strike()) * (0.55 * low + 0.45 * high);
    }),
    0.9,
    0.2,
  );
}

/** Fretless: slides up to the note, and the overtones open after the finger lets go. */
function bass(note: number): Float32Array<ArrayBuffer> {
  const f = hz(note);
  const noise = random(note);
  const finger = lowpass(700);
  const slide = fading(0.028);
  const opening = fading(0.07);
  const strike = fading(0.004);
  const thumb = fading(0.012);
  const body = fading(1.5);
  const overtones = [2, 3, 4, 5, 6, 7, 8, 9].map((n) => ({ n, level: 1.25 / n ** 1.05, dies: fading(1 / (0.5 + 0.42 * n)) }));
  let phase = 0;
  return finish(
    make(2.6, () => {
      phase += (TAU * f * (1 - 0.014 * slide())) / RATE;
      const open = 1 - 0.45 * opening();
      let y = sin(phase) * body();
      for (const o of overtones) y += o.level * open * sin(o.n * phase + o.n * 0.4) * o.dies();
      return y * (1 - strike()) + finger(noise() - 0.5) * 0.5 * thumb();
    }),
    0.9,
    0.15,
  );
}

interface Strung {
  seconds: number;
  /** Time to fall by 60 dB at middle C. */
  rings: number;
  /** 0 is a thumb, 1 is a fingerpick. */
  bright: number;
  /** Where it is plucked, as a share of the string. */
  at: number;
  /** How fast the overtones die, 0 to 0.5. */
  damp: number;
  /** The box it is mounted on: frequency, sharpness, amount. */
  body: readonly (readonly [number, number, number])[];
}

const NYLON: Strung = {
  seconds: 2.8,
  rings: 3.2,
  bright: 0.3,
  at: 0.22,
  damp: 0.42,
  body: [[108, 3, 0.8], [215, 3, 0.7], [420, 2, 0.35]],
};
const MUTED: Strung = { ...NYLON, seconds: 0.45, rings: 0.32, bright: 0.45, at: 0.12 };
const BANJO: Strung = {
  seconds: 1.3,
  rings: 1.2,
  bright: 0.85,
  at: 0.09,
  damp: 0.2,
  body: [[310, 2.5, 0.8], [720, 2, 1], [1_500, 1.6, 0.6]],
};

/** A plucked string: a burst of noise going round a loop the length of the note. */
function pluck(note: number, s: Strung): Float32Array<ArrayBuffer> {
  const noise = random(note + Math.round(s.at * 1_000));
  const period = RATE / hz(note);
  // The damping filter holds the sound back by `damp` samples. The allpass makes
  // up the fraction that is left, or high notes would be audibly out of tune.
  let length = Math.floor(period - s.damp);
  let rest = period - s.damp - length;
  if (rest < 0.2) {
    length--;
    rest++;
  }
  const allpass = (1 - rest) / (1 + rest);
  const keep = 10 ** ((-3 * period) / (RATE * s.rings * 2 ** ((60 - note) / 30)));

  const burst = new Float32Array(length);
  let soft = 0;
  let mean = 0;
  for (let i = 0; i < length; i++) {
    soft += (noise() * 2 - 1 - soft) * s.bright;
    burst[i] = soft;
    mean += soft / length;
  }
  const line = new Float32Array(length);
  const gap = Math.max(1, Math.round(s.at * length));
  for (let i = 0; i < length; i++) line[i] = burst[i]! - mean - (burst[(i - gap + length) % length]! - mean);

  const box = s.body.map(([f, q, amount]) => ({ ring: bandpass(f, q), amount }));
  let at = 0;
  let before = 0;
  let apIn = 0;
  let apOut = 0;
  const out = finish(
    make(s.seconds, () => {
      const y = line[at]!;
      const damped = ((1 - s.damp) * y + s.damp * before) * keep;
      before = y;
      apOut = allpass * damped + apIn - allpass * apOut;
      apIn = damped;
      line[at] = apOut;
      at = (at + 1) % length;
      return y * 0.6 + box.reduce((n, b) => n + b.ring(y) * b.amount, 0);
    }),
    0.9,
    s.seconds * 0.2,
  );
  return level(out);
}

/** Bars are tuned so the second overtone is two octaves up. The motor is on slow. */
function vibes(note: number): Float32Array<ArrayBuffer> {
  const w = TAU * hz(note);
  const start = random(note)() * TAU;
  const decay = 1.3 * 2 ** ((72 - note) / 30);
  const strike = fading(0.0015);
  const bar = fading(decay);
  const second = fading(decay * 0.22);
  const third = fading(0.05);
  // The third overtone of the top notes is too high to record.
  const top = 10 * w < Math.PI * RATE ? 0.07 : 0;
  return finish(
    make(Math.min(3.6, decay * 2.6), (t) => {
      const motor = 1 - 0.16 * (1 + sin(TAU * 4.6 * t + start));
      return motor * (1 - strike()) * (sin(w * t) * bar() + 0.22 * sin(3.99 * w * t) * second() + top * sin(9.9 * w * t) * third());
    }),
    0.9,
    0.3,
  );
}

function flute(note: number): Float32Array<ArrayBuffer> {
  const f = hz(note);
  const noise = random(note);
  const air = bandpass(Math.min(f * 2, 3_600), 1.2);
  const scoop = fading(0.03);
  const tongue = fading(0.035);
  const chiff = fading(0.04);
  let phase = 0;
  return finish(
    make(3.2, (t) => {
      const shake = sin(TAU * 4.9 * t) * Math.min(1, Math.max(0, t - 0.22) / 0.5);
      phase += (TAU * f * (1 + 0.0042 * shake - 0.012 * scoop())) / RATE;
      const tone = sin(phase) + 0.34 * sin(2 * phase + 0.6) + 0.16 * sin(3 * phase + 1.1) + 0.04 * sin(4 * phase);
      const breath = air(noise() - 0.5) * (0.22 + 0.9 * chiff());
      return (1 - tongue()) * (1 + 0.09 * shake) * (tone + breath);
    }),
    0.9,
    0.2,
  );
}

/** A choir of sines with random phases, which repeats without a seam. */
function strings(note: number): Float32Array<ArrayBuffer> {
  const size = 1 << 17;
  const re = new Float64Array(size);
  const im = new Float64Array(size);
  const chance = random(note);
  const f = hz(note);
  for (let n = 1; n * f < 7_000; n++) {
    const centre = (n * f * size) / RATE;
    // Wider for the higher overtones, as when many players nearly agree.
    const width = Math.max(1.5, centre * 0.0065);
    const level = (n % 2 ? 1 : 0.8) / n ** 1.15 / (1 + (n * f) / 1_900) ** 1.5;
    for (let bin = Math.floor(centre - width * 3); bin <= centre + width * 3; bin++) {
      if (bin < 1) continue;
      const amount = (level * Math.exp(-(((bin - centre) / width) ** 2))) / Math.sqrt(width);
      const angle = chance() * TAU;
      re[bin]! += amount * Math.cos(angle);
      im[bin]! += amount * Math.sin(angle);
    }
  }
  transform(re, im);
  const out = new Float32Array(size);
  let sum = 0;
  for (let i = 0; i < size; i++) sum += re[i]! ** 2;
  // Levelled by power: random phases make the peak a matter of luck.
  const gain = 0.22 / Math.sqrt(sum / size);
  for (let i = 0; i < size; i++) out[i] = re[i]! * gain;
  return out;
}

/** Fast Fourier transform, in place. */
function transform(re: Float64Array, im: Float64Array): void {
  const size = re.length;
  for (let i = 1, j = 0; i < size; i++) {
    let bit = size >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) {
      [re[i], re[j]] = [re[j]!, re[i]!];
      [im[i], im[j]] = [im[j]!, im[i]!];
    }
  }
  for (let span = 2; span <= size; span <<= 1) {
    const half = span >> 1;
    const cos = Math.cos(TAU / span);
    const sin = Math.sin(TAU / span);
    for (let start = 0; start < size; start += span) {
      let wr = 1;
      let wi = 0;
      for (let k = start; k < start + half; k++) {
        const r = re[k + half]! * wr - im[k + half]! * wi;
        const i = re[k + half]! * wi + im[k + half]! * wr;
        re[k + half] = re[k]! - r;
        im[k + half] = im[k]! - i;
        re[k]! += r;
        im[k]! += i;
        const next = wr * cos - wi * sin;
        wi = wr * sin + wi * cos;
        wr = next;
      }
    }
  }
}

// ---- The farmer -------------------------------------------------------------------

/** Reeds, bent up into the note, with a hand opening and closing over them. */
function harp(note: number): Float32Array<ArrayBuffer> {
  const f = hz(note);
  const table = new Float32Array(2_048);
  for (let n = 1; n * f < 8_000; n++) {
    const cup = 1 + 1.6 * Math.exp(-(((n * f - 1_700) / 650) ** 2));
    const level = (cup / n) * (n % 2 ? 1 : 0.7);
    for (let i = 0; i < table.length; i++) table[i]! += level * Math.sin((TAU * n * i) / table.length + n * n * 0.7);
  }
  const reed = (phase: number): number => {
    const x = (phase % 1) * table.length;
    const i = Math.floor(x);
    return table[i]! + (table[(i + 1) % table.length]! - table[i]!) * (x - i);
  };
  const noise = random(note);
  const air = bandpass(2_400, 0.8);
  const bending = fading(0.07);
  const blown = fading(0.03);
  let a = 0;
  let b = 0;
  return finish(
    make(3.6, (t) => {
      const bend = 2 ** ((-0.85 * bending()) / 12);
      a += (f * bend) / RATE;
      b += (f * bend * 1.0021) / RATE;
      const hand = 1 - 0.17 * (1 - sin(TAU * (5.1 * t + 0.25))) * Math.min(1, Math.max(0, t - 0.3) / 0.6);
      return (1 - blown()) * hand * (reed(a) + 0.7 * reed(b) + air(noise() - 0.5) * 0.7);
    }),
    0.9,
    0.3,
  );
}

/** A heel on carpet tile, over concrete. */
function boot(): Float32Array<ArrayBuffer> {
  const noise = random(3);
  const slap = lowpass(1_400);
  let phase = 0;
  return finish(
    make(0.5, (t) => {
      phase += (TAU * (48 + 70 * Math.exp(-t / 0.018))) / RATE;
      return Math.sin(phase) * Math.exp(-t / 0.11) + slap(noise() - 0.5) * 1.5 * Math.exp(-t / 0.016);
    }),
  );
}

/** The wall clock. */
function tick(): Float32Array<ArrayBuffer> {
  const noise = random(5);
  return finish(
    make(0.12, (t) => 0.8 * Math.sin(TAU * 1_180 * t) * Math.exp(-t / 0.009) + 0.6 * Math.sin(TAU * 2_730 * t) * Math.exp(-t / 0.006) + (noise() - 0.5) * Math.exp(-t / 0.002)),
  );
}

// ---- Drums ------------------------------------------------------------------

function kick(): Float32Array<ArrayBuffer> {
  let phase = 0;
  return finish(
    make(0.4, (t) => {
      phase += (TAU * (52 + 75 * Math.exp(-t / 0.022))) / RATE;
      return Math.sin(phase) * Math.exp(-t / 0.095) * (1 - Math.exp(-t / 0.0015));
    }),
  );
}

/** A stick laid across the drum and knocked on its rim. */
function rim(): Float32Array<ArrayBuffer> {
  const noise = random(7);
  const crack = bandpass(3_200, 1);
  return finish(
    make(0.16, (t) =>
      Math.sin(TAU * 480 * t) * Math.exp(-t / 0.016) * 0.7 +
      Math.sin(TAU * 1_690 * t) * Math.exp(-t / 0.013) +
      Math.sin(TAU * 2_480 * t) * Math.exp(-t / 0.007) * 0.4 +
      crack(noise() - 0.5) * Math.exp(-t / 0.004) * 2,
    ),
  );
}

function brush(): Float32Array<ArrayBuffer> {
  const noise = random(11);
  const top = highpass(900);
  const soft = lowpass(6_500);
  return finish(
    make(0.32, (t) => {
      const sweep = (1 - Math.exp(-t / 0.004)) * Math.exp(-t / 0.062);
      return soft(top(noise() - 0.5)) * sweep + 0.22 * Math.sin(TAU * 192 * t) * Math.exp(-t / 0.04);
    }),
  );
}

/** Shakers and closed hats are both short, high noise. */
function grain(seconds: number, above: number, rise: number, fall: number): Float32Array<ArrayBuffer> {
  const noise = random(above);
  const top = highpass(above);
  return finish(make(seconds, (t) => top(noise() - 0.5) * (1 - Math.exp(-t / rise)) * Math.exp(-t / fall)));
}

function ride(): Float32Array<ArrayBuffer> {
  const noise = random(13);
  const top = highpass(5_200);
  const partials = [2_113, 3_171, 4_219, 5_407, 6_733, 8_011, 9_377];
  return finish(
    make(1.1, (t) => {
      let y = 0;
      partials.forEach((f, i) => (y += Math.sin(TAU * f * t + i) * Math.exp(-t / (0.34 - i * 0.03))));
      return y * 0.12 + top(noise() - 0.5) * (0.5 * Math.exp(-t / 0.02) + 0.13 * Math.exp(-t / 0.3));
    }),
    0.9,
    0.2,
  );
}
