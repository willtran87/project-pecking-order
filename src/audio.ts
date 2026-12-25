// Everything you hear. The band is in music/; the effects are made here.

import { Band, type Levels } from "./music/band.ts";
import type { Learned, Rehearsed } from "./music/rehearse.ts";
import type { Noise } from "./scene/breaks.ts";
import type { GameEvent } from "./sim/game.ts";
import type { TraitId } from "./sim/traits.ts";

/** What there is to hear about a hen: her voice, how far up she is, and whether anybody was there before her. */
export interface Heard {
  trait: TraitId | null;
  rank: number;
  first: boolean;
}

/** Each rank is a step up the scale from the one below. */
const STEPS = [0, 0, 2, 4, 5, 7, 9, 11, 12, 14, 16];

export class Sound {
  muted: boolean;
  private ctx: AudioContext | null = null;
  /** This browser has no sound to give, so nobody asks again. */
  private silent = false;
  private master!: GainNode;
  private music!: GainNode;
  private effects!: GainNode;
  private volumes = { music: 1, effects: 1 };
  private hushed = false;
  private band: Band | null = null;
  private lastLay = 0;
  private ringing = 0;
  private wanted: { levels: Levels; ease: number } | null = null;
  private motor: GainNode | null = null;
  private air: AudioBuffer | null = null;
  private rehearsal: Worker | null = null;
  /** Samples that were ready before sound was allowed. */
  private learned: Learned[] = [];
  private rehearsed = false;

  constructor(muted: boolean) {
    this.muted = muted;
  }

  /** The band works out its instruments early, to be ready when sound is allowed. */
  load(): void {
    if (this.rehearsal) return;
    try {
      this.rehearsal = new Worker(new URL("./music/rehearse.ts", import.meta.url), { type: "module" });
    } catch {
      return; // The game is fine without music.
    }
    this.rehearsal.onmessage = ({ data }: MessageEvent<Rehearsed>) => {
      if (data === "done") this.rehearsal!.terminate();
      else if (data === "enough") {
        this.rehearsed = true;
        this.conduct();
      } else if (this.band) this.band.learn(data.voice, data.note, data.data);
      else this.learned.push(data);
    };
  }

  /** Browsers only allow sound after a tap or key press. */
  start(): void {
    if (this.ctx) return void this.ctx.resume().catch(() => {});
    if (this.silent) return;
    let ctx: AudioContext;
    try {
      ctx = this.ctx = new AudioContext();
    } catch {
      this.silent = true;
      return;
    }
    this.master = ctx.createGain();
    this.master.gain.value = this.muted ? 0 : 0.8;
    this.master.connect(ctx.destination);
    this.music = ctx.createGain();
    this.effects = ctx.createGain();
    this.music.connect(this.master);
    this.effects.connect(this.master);
    this.volume(this.volumes.music, this.volumes.effects);
    this.load();
    const band = (this.band = new Band(ctx, this.music));
    for (const { voice, note, data } of this.learned.splice(0)) band.learn(voice, note, data);
    setInterval(() => band.pump(), 200);
    this.conduct();
  }

  mute(muted: boolean): void {
    this.muted = muted;
    if (this.ctx) this.master.gain.setTargetAtTime(muted ? 0 : 0.8, this.ctx.currentTime, 0.05);
  }

  /** Both from 0 to 1. The ear hears the square of it as even steps. */
  volume(music: number, effects: number): void {
    this.volumes = { music, effects };
    if (!this.ctx) return;
    this.music.gain.setTargetAtTime(music ** 2 * (this.hushed ? 0.3 : 1), this.ctx.currentTime, 0.08);
    this.effects.gain.setTargetAtTime(effects ** 2, this.ctx.currentTime, 0.04);
  }

  /** Behind the pause menu the band plays on, but quietly. Mixing it out would lose its place in the tune. */
  hush(on: boolean): void {
    this.hushed = on;
    this.volume(this.volumes.music, this.volumes.effects);
  }

  sleep(asleep: boolean): void {
    void (asleep ? this.ctx?.suspend() : this.ctx?.resume())?.catch(() => {});
  }

  /** `ease` is how long a change takes, roughly, in seconds. `day` picks the tune, counted on from the number of the office. */
  mix(levels: Levels, ringing: boolean, ease = 0.6, day = 1): void {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    // Remembered, because the band may not be ready yet.
    this.wanted = { levels, ease };
    this.band!.day = day;
    this.conduct();
    if (ringing && now > this.ringing) {
      this.ringing = now + 1.6;
      for (let i = 0; i < 14; i++) this.tone(i % 2 ? 1180 : 1480, 0.05, 0.05, "square", now + i * 0.05);
    }
  }

  private conduct(): void {
    if (this.band && this.rehearsed && this.wanted) this.band.mix(this.wanted.levels, this.wanted.ease);
  }

  /** `hen` is there if the event is about one. */
  on(e: GameEvent, short: boolean, hen?: Heard): void {
    if (!this.ctx || this.ctx.state !== "running") return;
    const now = this.ctx.currentTime;
    switch (e.type) {
      case "lay":
        if (e.poked) {
          this.puff();
          return this.voice(hen?.trait ?? null);
        }
        // A full office would be a drum roll, so thin it out.
        if (now - this.lastLay < 0.09) return;
        this.lastLay = now;
        this.puff(0.35);
        return this.tone(420 + Math.random() * 240, 0.05, 0.05, "sine", now, 1.7);
      case "hire":
        this.cluck(1.5);
        return this.till();
      case "promote": {
        const root = 392 * 2 ** ((STEPS[hen?.rank ?? 0] ?? 16) / 12);
        [1, 1.26, 1.5].forEach((k, i) => this.tone(root * k, 0.12, 0.07, "triangle", now + i * 0.07));
        if (hen?.first) [1.26, 1.5, 2].forEach((k) => this.tone(root * k, 0.7, 0.045, "triangle", now + 0.24));
        return;
      }
      case "lease":
      case "asset":
        this.thud(now + 0.2);
        return this.till();
      case "rooster":
        return this.crow();
      case "golden":
        [1318, 1568, 2093].forEach((f, i) => this.tone(f, 0.25, 0.05, "sine", now + i * 0.08));
        return;
      case "goldenCaught":
        [1046, 1318, 1568, 2093].forEach((f, i) => this.tone(f, 0.2, 0.07, "triangle", now + i * 0.05));
        return;
      case "phoneAnswered":
        this.tone(300, 0.05, 0.12, "square", now);
        return;
      case "call":
        for (let i = 0; i < 6; i++) this.tone(i % 2 ? 1560 : 1960, 0.04, 0.032, "square", now + i * 0.045);
        return;
      case "callTaken":
        this.tone(340, 0.04, 0.1, "square", now);
        this.cluck(1.3, now + 0.06);
        return;
      case "callPassed":
        // A plug going in, some way off.
        [880, 1174].forEach((f, i) => this.tone(f, 0.05, 0.035, "square", now + i * 0.07, 1, 1400));
        return;
      case "goldenSwept":
        [1046, 1318, 1568].forEach((f, i) => this.tone(f, 0.2, 0.035, "triangle", now + i * 0.05));
        return;
      case "callMissed":
        [392, 330].forEach((f, i) => this.tone(f, 0.16, 0.05, "triangle", now + i * 0.14));
        return;
      case "memo":
        // Up the tube, and into the tray.
        this.puff(0.7);
        [660, 520].forEach((f, i) => this.tone(f, 0.05, 0.06, "triangle", now + 0.16 + i * 0.09, 0.7, 1800));
        return;
      case "memoAnswered":
        // A rubber stamp.
        this.tone(170, 0.07, 0.2, "sine", now, 0.5);
        this.tone(900, 0.02, 0.04, "square", now, 0.6, 1600);
        if (e.yes && e.memo.id === "cake") [523, 523, 587, 523, 698, 659].forEach((f, i) => this.tone(f, i > 3 ? 0.5 : 0.18, 0.06, "triangle", now + 0.5 + [0, 0.22, 0.34, 0.68, 1.02, 1.36][i]!));
        return;
      case "trait":
        this.voice(hen?.trait ?? null);
        return;
      case "left":
        [392, 330, 294].forEach((f, i) => this.tone(f, 0.5, 0.045, "triangle", now + 0.3 + i * 0.3));
        return;
      case "betWon":
        [784, 988, 1175, 1568].forEach((f, i) => this.tone(f, 0.22, 0.06, "triangle", now + i * 0.07));
        return;
      case "betLost":
        [220, 175].forEach((f, i) => this.tone(f, 0.4, 0.09, "sawtooth", now + i * 0.3, 1, 700));
        return;
      case "seat":
        for (let i = 0; i < 5; i++) this.tone(210 + Math.random() * 110, 0.02, 0.05, "triangle", now + i * 0.11, 0.6, 900);
        return;
      case "manager":
        [2093, 4186].forEach((f, i) => this.tone(f, 0.9, i ? 0.018 : 0.06, "sine", now));
        return;
      case "truck":
        [311, 392].forEach((f) => this.tone(f, 0.22, 0.09, "sawtooth", now + 3.6, 1, 900));
        [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.3, 0.07, "triangle", now + i * 0.12));
        return;
      case "newDay":
        return this.crow();
      case "visit":
        if (e.stage === "arrive") {
          for (const t of [0, 0.32]) for (const f of [311, 392]) this.tone(f, t ? 0.5 : 0.2, 0.09, "sawtooth", now + t, 1, 900);
        }
        if (e.stage === "count") for (let i = 0; i < 12; i++) this.tone(500 + i * 30, 0.04, 0.05, "sine", now + i * 0.12);
        if (e.stage === "choose") [220, 207, 196, 147].forEach((f, i) => this.tone(f, i === 3 ? 0.9 : 0.28, 0.12, "sawtooth", now + i * 0.3, 1, 700));
        if (e.stage === "load") for (let i = 0; i < 5; i++) this.cluck(0.8 + Math.random() * 0.5, now + i * 0.6);
        // A clock that nobody is waiting for any more.
        if (e.stage === "nobody") for (let i = 0; i < 5; i++) this.tone(392, 1.1, 0.05, "sine", now + i * 0.8);
        if (e.stage === "wait") [220, 196].forEach((f, i) => this.tone(f, 0.6, 0.08, "sawtooth", now + i * 0.5, 1, 600));
        if (e.stage === "leave") {
          this.thud(now + 1);
          if (!short) [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.22, 0.07, "triangle", now + i * 0.1));
        }
        return;
    }
  }

  // ---- Foley for the cold open ----

  private get ready(): boolean {
    return this.ctx?.state === "running";
  }

  /** An egg going into a pneumatic tube: a short breath, falling away. */
  puff(volume = 1): void {
    if (!this.ready) return;
    const ctx = this.ctx!;
    const now = ctx.currentTime;
    if (!this.air) {
      this.air = ctx.createBuffer(1, ctx.sampleRate / 2, ctx.sampleRate);
      const data = this.air.getChannelData(0);
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
    }
    const source = ctx.createBufferSource();
    source.buffer = this.air;
    const filter = ctx.createBiquadFilter();
    filter.type = "bandpass";
    filter.Q.value = 1.4;
    filter.frequency.setValueAtTime(1500, now);
    filter.frequency.exponentialRampToValueAtTime(420, now + 0.2);
    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0, now);
    gain.gain.linearRampToValueAtTime(0.09 * volume, now + 0.02);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.24);
    source.connect(filter).connect(gain).connect(this.effects);
    source.start(now, Math.random() * 0.2, 0.26);
  }

  /** One key on one keyboard. */
  key(volume = 0.05): void {
    if (!this.ready) return;
    const now = this.ctx!.currentTime;
    this.tone(1500 + Math.random() * 900, 0.012, volume, "square", now, 0.6, 3200);
    this.tone(320 + Math.random() * 80, 0.02, volume, "triangle", now + 0.004, 0.7);
  }

  /** A foot on boards. Hens are light, the farmer is not. */
  step(heavy: boolean): void {
    if (!this.ready) return;
    const now = this.ctx!.currentTime;
    if (heavy) {
      this.tone(92, 0.09, 0.22, "sine", now, 0.55);
      // The heel. Phone speakers cannot play the thud under it.
      this.tone(620, 0.03, 0.09, "triangle", now, 0.5, 1800);
    } else this.tone(210 + Math.random() * 110, 0.02, 0.05, "triangle", now, 0.6, 900);
  }

  /** Somebody on her break. All of it is some way off. */
  idle(what: Noise): void {
    if (!this.ready) return;
    const now = this.ctx!.currentTime;
    const soft = (freq: number, seconds: number, volume: number, wait = 0, bend = 1, lowpass = 1500) => this.tone(freq, seconds, volume, "triangle", now + wait, bend, lowpass);
    if (what === "bat") {
      soft(1050 + Math.random() * 120, 0.02, 0.035, 0, 0.8, 2600);
      soft(780, 0.018, 0.022, 0.48, 0.8, 2200);
    } else if (what === "putt") soft(900, 0.03, 0.045, 0, 0.7, 2200);
    else if (what === "in") [0, 0.09, 0.15].forEach((wait, i) => soft(620 - i * 60, 0.03, 0.05 - i * 0.012, wait, 0.8));
    else if (what === "clunk") {
      soft(150, 0.1, 0.12, 0, 0.5, 700);
      soft(320, 0.05, 0.04, 0.09, 0.7);
    } else [0, 0.11, 0.22].forEach((wait) => soft(380 + Math.random() * 90, 0.04, 0.03, wait, 1.5));
  }

  tick(pitch = 0): void {
    if (this.ready) this.tone(500 + pitch * 30, 0.04, 0.06, "sine", this.ctx!.currentTime);
  }

  /** Every screen going off at once. */
  powerDown(): void {
    if (this.ready) this.tone(260, 0.5, 0.09, "sawtooth", this.ctx!.currentTime, 0.12, 600);
  }

  /** The farmer's truck, from 0 (not there) to 1 (right here). */
  engine(level: number, ease = 0.4): void {
    if (!this.ready) return;
    const ctx = this.ctx!;
    if (!this.motor) {
      if (level === 0) return;
      const chug = ctx.createGain();
      const wobble = ctx.createOscillator();
      const depth = ctx.createGain();
      wobble.frequency.value = 11;
      depth.gain.value = 0.35;
      chug.gain.value = 0.65;
      wobble.connect(depth).connect(chug.gain);
      const filter = ctx.createBiquadFilter();
      filter.type = "lowpass";
      filter.frequency.value = 420;
      this.motor = ctx.createGain();
      this.motor.gain.value = 0;
      for (const f of [46, 69.5]) {
        const osc = ctx.createOscillator();
        osc.type = "sawtooth";
        osc.frequency.value = f;
        osc.connect(filter);
        osc.start();
      }
      wobble.start();
      filter.connect(chug).connect(this.motor).connect(this.effects);
    }
    this.motor.gain.setTargetAtTime(level * 0.11, ctx.currentTime, ease);
  }

  /** Today's target is in the tank. */
  enough(): void {
    if (this.ready) [784, 988, 1175, 1568].forEach((f, i) => this.tone(f, 0.26, 0.07, "triangle", this.ctx!.currentTime + i * 0.09));
  }

  /** A service award: the bell on the manager's desk, and a chord under it. */
  award(): void {
    if (!this.ready) return;
    const now = this.ctx!.currentTime;
    [2093, 4186].forEach((f, i) => this.tone(f, 0.9, i ? 0.016 : 0.05, "sine", now));
    [523, 659, 784].forEach((f) => this.tone(f, 0.8, 0.045, "triangle", now + 0.16));
  }

  refuse(): void {
    if (this.ctx) this.tone(170, 0.09, 0.06, "square", this.ctx.currentTime, 0.8, 700);
  }

  private tone(freq: number, seconds: number, volume: number, type: OscillatorType, at: number, bend = 1, lowpass = 0): void {
    const ctx = this.ctx!;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, at);
    if (bend !== 1) osc.frequency.exponentialRampToValueAtTime(freq * bend, at + seconds);
    gain.gain.setValueAtTime(0, at);
    gain.gain.linearRampToValueAtTime(volume, at + 0.008);
    gain.gain.exponentialRampToValueAtTime(0.0001, at + seconds + 0.05);
    let tail: AudioNode = osc;
    if (lowpass) {
      const filter = ctx.createBiquadFilter();
      filter.type = "lowpass";
      filter.frequency.value = lowpass;
      tail = osc.connect(filter);
    }
    tail.connect(gain).connect(this.effects);
    osc.start(at);
    osc.stop(at + seconds + 0.1);
  }

  private cluck(pitch = 1, at = this.ctx!.currentTime): void {
    const f = (560 + Math.random() * 160) * pitch;
    this.tone(f, 0.05, 0.09, "sawtooth", at, 0.7, 1900);
    this.tone(f * 1.25, 0.11, 0.1, "sawtooth", at + 0.085, 0.55, 2200);
  }

  /** You can hear what she is like, too. */
  private voice(trait: TraitId | null): void {
    const now = this.ctx!.currentTime;
    switch (trait) {
      case "loud":
        for (let i = 0; i < 3; i++) this.cluck(0.82 + i * 0.12, now + i * 0.13);
        return;
      case "learner":
        this.cluck(1.35);
        return this.cluck(1.5, now + 0.1);
      case "stubborn":
        return this.cluck(0.68);
      case "company":
        this.cluck(1.05);
        return this.cluck(1.25, now + 0.24);
      case "light":
        return this.cluck(1.6);
      case "favourite":
        this.cluck(1.1);
        return this.tone(1240, 0.12, 0.03, "sine", now + 0.2, 1.2);
      case "hard":
        return this.cluck(0.8 + Math.random() * 0.7);
      default:
        return this.cluck();
    }
  }

  private crow(): void {
    const now = this.ctx!.currentTime;
    [[500, 0.14, 1.2], [640, 0.14, 1.15], [820, 0.2, 1.1], [900, 0.55, 0.6]].reduce((t, [f, d, b]) => {
      this.tone(f!, d!, 0.06, "sawtooth", now + t, b!, 2400);
      return t + d! + 0.03;
    }, 0);
  }

  private till(): void {
    const now = this.ctx!.currentTime;
    this.tone(1760, 0.07, 0.05, "square", now, 1, 4000);
    this.tone(2350, 0.18, 0.05, "square", now + 0.07, 1, 4500);
  }

  private thud(at: number): void {
    this.tone(150, 0.16, 0.25, "sine", at, 0.35);
  }
}
