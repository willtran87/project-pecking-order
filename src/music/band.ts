// Plays the score with Web Audio. The game says how things are going and the band
// follows, always from the top of a bar.

import { LAYERS, PARTS, arrange, barSeconds, type Hit, type Layer, type PartName } from "./arrange.ts";
import { FARMER_PAID, FARMER_SHORT, PROGRAMME, type Tune } from "./tunes.ts";
import { RATE, VOICES, type VoiceName } from "./voices.ts";

export type Levels = Record<Layer, number>;

/** What Sound.mix sends for a full office. */
const FULL_HOUSE = 0.7;
/** How far ahead notes are booked, so that a slow frame is never heard. */
const AHEAD = 0.9;

/** How long a note takes to die once it is let go. Voices not listed just ring. */
const LET_GO: Partial<Record<VoiceName, number>> = {
  keys: 0.09,
  bass: 0.03,
  nylon: 0.16,
  vibes: 0.3,
  flute: 0.06,
  strings: 0.32,
  harp: 0.07,
};

/** Evens out the instruments, so that PARTS only has to deal with the mix. */
const TRIM: Partial<Record<VoiceName, number>> = { vibes: 0.42, flute: 0.6, harp: 0.62, nylon: 1.15, muted: 1.2, rim: 2, hat: 1.4 };

/** Under the clucks and the till, which are what the player is listening for. */
const VOLUME = 0.36;

interface Playing {
  source: AudioBufferSourceNode;
  at: number;
  rate: number;
}

export class Band {
  /** Picks the tune. Day 1 gets the first one. */
  day = 1;
  private ctx: BaseAudioContext;
  private samples = new Map<string, AudioBuffer>();
  private faders = {} as Record<Layer, GainNode>;
  private strips = {} as Record<PartName, AudioNode>;
  /** The company's music is piped in. This is the wall it goes through when the farmer is near. */
  private wall: BiquadFilterNode;
  private pipe: GainNode;
  private levels: Levels = { ambient: 0, base: 0, momentum: 0, pressure: 0, review: 0 };
  private tune: Tune | null = null;
  private bar = 0;
  private next = 0;
  private playing = new Set<Playing>();

  constructor(ctx: BaseAudioContext, speaker: AudioNode) {
    this.ctx = ctx;
    const out = this.gain(VOLUME);
    out.connect(speaker);
    const room = ctx.createConvolver();
    room.buffer = lobby(ctx);
    const thin = ctx.createBiquadFilter();
    thin.type = "highpass";
    thin.frequency.value = 260;
    thin.connect(room).connect(out);

    this.wall = ctx.createBiquadFilter();
    this.wall.type = "lowpass";
    this.wall.frequency.value = 18_000;
    this.wall.Q.value = 0.5;
    this.pipe = ctx.createGain();
    this.wall.connect(this.pipe);
    this.pipe.connect(out);
    this.pipe.connect(this.gain(0.2)).connect(thin);
    const yard = ctx.createGain();
    yard.connect(out);
    // The farmer is standing further away, in a bigger room.
    yard.connect(this.gain(0.34)).connect(thin);

    for (const layer of LAYERS) {
      const fader = (this.faders[layer] = this.gain(0));
      fader.connect(layer === "pressure" || layer === "review" ? yard : this.wall);
    }
    for (const [name, part] of Object.entries(PARTS)) {
      const strip = this.gain(part.gain);
      const pan = ctx.createStereoPanner();
      pan.pan.value = part.pan;
      strip.connect(pan).connect(this.faders[part.layer]);
      this.strips[name as PartName] = strip;
      if (name === "keys") this.chorus(strip, this.faders[part.layer]);
    }
  }

  /** One finished sample from voices.ts. */
  learn(voice: VoiceName, note: number, data: Float32Array<ArrayBuffer>): void {
    const buffer = this.ctx.createBuffer(1, data.length, RATE);
    buffer.copyToChannel(data, 0);
    this.samples.set(`${voice}${note}`, buffer);
  }

  /** `ease` is roughly how long the change takes, in seconds. */
  mix(levels: Levels, ease: number): void {
    const before = this.levels;
    if (LAYERS.every((l) => before[l] === levels[l])) return;
    this.levels = { ...levels };
    const now = this.ctx.currentTime;
    for (const l of LAYERS) if (before[l] !== levels[l]) this.faders[l].gain.setTargetAtTime(levels[l], now, ease);

    if (!levels.review) {
      const late = levels.pressure;
      this.wall.frequency.setTargetAtTime(18_000 * (1_100 / 18_000) ** (late ** 1.2), now, ease);
      this.pipe.gain.setTargetAtTime(1 - 0.35 * late, now, ease);
    }

    if (LAYERS.every((l) => levels[l] === 0)) return this.stop();
    if (levels.review > 0) {
      const his = levels.pressure > 0 ? FARMER_SHORT : FARMER_PAID;
      // Let the horn finish first.
      if (this.tune !== his) this.begin(his, before.review ? 0.05 : 0.7);
    } else if (this.tune === null || before.review > 0 || (before.base === 0 && levels.base > 0)) {
      // When the band comes in, it comes in at the top of a tune.
      this.begin(PROGRAMME[(this.day - 1) % PROGRAMME.length]!, 0.04);
    }
  }

  /** Book everything that starts before `until`. Call it a few times a second. */
  pump(until = this.ctx.currentTime + AHEAD): void {
    const { tune } = this;
    if (!tune) return;
    // The page was frozen for a while. Carry on from here instead of catching up.
    if (this.next < this.ctx.currentTime - 0.1) this.next = this.ctx.currentTime + 0.05;
    while (this.next < until) {
      const mood = { crowd: Math.min(1, this.levels.momentum / FULL_HOUSE), late: this.levels.pressure };
      for (const hit of arrange(tune, this.bar, mood)) {
        if (this.levels[PARTS[hit.part].layer] > 0) this.play(hit, this.next + hit.at);
      }
      this.next += barSeconds(tune);
      this.bar++;
    }
  }

  private begin(tune: Tune, wait: number): void {
    const winding = this.tune !== null && tune.feel === "stomp" && this.tune.feel !== "stomp";
    this.stop(winding);
    this.tune = tune;
    this.bar = 0;
    this.next = this.ctx.currentTime + wait;
    this.pump();
  }

  /** Drops what is booked. What is already sounding is left to the faders. */
  private stop(windDown = false): void {
    const now = this.ctx.currentTime;
    this.tune = null;
    for (const p of this.playing) {
      if (p.at > now) p.source.stop();
      // Somebody has switched off the tape machine.
      else if (windDown) p.source.playbackRate.setTargetAtTime(p.rate * 0.35, now, 0.3);
    }
  }

  private play(hit: Hit, at: number): void {
    const { ctx } = this;
    const voice = VOICES[hit.voice];
    const drum = voice.notes[0] === 0;
    const nearest = voice.notes.reduce((a, b) => (Math.abs(b - hit.note) < Math.abs(a - hit.note) ? b : a));
    const buffer = this.samples.get(`${hit.voice}${nearest}`);
    if (!buffer) return;
    const rate = 2 ** ((hit.note - (drum ? 0 : nearest)) / 12);
    const letGo = LET_GO[hit.voice];
    const end = letGo ? at + hit.length + letGo * 6 : at + buffer.duration / rate;
    const loud = hit.loud ** 1.4 * (TRIM[hit.voice] ?? 1);

    const gain = ctx.createGain();
    gain.gain.value = 0;
    if (voice.loops) {
      gain.gain.setValueAtTime(0, at);
      gain.gain.linearRampToValueAtTime(loud, at + Math.min(0.4, hit.length * 0.5));
    } else gain.gain.setValueAtTime(loud, at);
    if (letGo) gain.gain.setTargetAtTime(0, at + hit.length, letGo);

    // Two copies from different places in the loop make one player into a section.
    for (const side of voice.loops ? [-0.8, 0.8] : [0]) {
      const source = ctx.createBufferSource();
      source.buffer = buffer;
      source.playbackRate.value = rate;
      if (voice.loops) {
        source.loop = true;
        const pan = ctx.createStereoPanner();
        pan.pan.value = side;
        source.connect(pan).connect(gain);
      } else source.connect(gain);
      source.start(at, voice.loops ? buffer.duration * (0.25 + side * 0.3) : 0);
      source.stop(end);
      const entry: Playing = { source, at, rate };
      this.playing.add(entry);
      source.onended = () => {
        this.playing.delete(entry);
        gain.disconnect();
      };
    }
    gain.connect(this.strips[hit.part]);
  }

  private gain(value: number): GainNode {
    const gain = this.ctx.createGain();
    gain.gain.value = value;
    return gain;
  }

  /** The keyboard's built-in chorus: two copies, each drifting in and out of tune. */
  private chorus(from: AudioNode, to: AudioNode): void {
    for (const side of [-1, 1]) {
      const delay = this.ctx.createDelay(0.05);
      delay.delayTime.value = 0.011 + side * 0.002;
      const drift = this.ctx.createOscillator();
      drift.frequency.value = 0.62 + side * 0.07;
      const depth = this.gain(0.0016 * side);
      drift.connect(depth).connect(delay.delayTime);
      drift.start();
      const pan = this.ctx.createStereoPanner();
      pan.pan.value = side * 0.85;
      from.connect(delay).connect(pan).connect(this.gain(0.6)).connect(to);
    }
  }
}

/** The echo of a lobby with a hard floor and a low ceiling. */
function lobby(ctx: BaseAudioContext): AudioBuffer {
  const seconds = 1.5;
  const buffer = ctx.createBuffer(2, Math.ceil(seconds * ctx.sampleRate), ctx.sampleRate);
  for (let side = 0; side < 2; side++) {
    const data = buffer.getChannelData(side);
    let soft = 0;
    for (let i = 0; i < data.length; i++) {
      const t = i / ctx.sampleRate;
      // The high end is soaked up first.
      soft += (Math.random() * 2 - 1 - soft) * (0.75 * Math.exp(-t / 0.5) + 0.08);
      data[i] = t < 0.012 ? 0 : soft * Math.exp(-t / 0.27);
    }
  }
  return buffer;
}
