// Music is five loops mixed by how the day is going. Effects are synthesised.

import type { GameEvent } from "./sim/game.ts";

const LOOPS = ["ambient", "base", "momentum", "pressure", "review"] as const;
type Loop = (typeof LOOPS)[number];

export class Sound {
  muted: boolean;
  private ctx: AudioContext | null = null;
  private master!: GainNode;
  private loops = new Map<Loop, GainNode>();
  private lastLay = 0;
  private ringing = 0;

  constructor(muted: boolean) {
    this.muted = muted;
  }

  /** Browsers only allow sound after a tap or key press. */
  async start(): Promise<void> {
    if (this.ctx) return void this.ctx.resume();
    const ctx = (this.ctx = new AudioContext());
    this.master = ctx.createGain();
    this.master.gain.value = this.muted ? 0 : 0.8;
    this.master.connect(ctx.destination);
    await Promise.all(
      LOOPS.map(async (name) => {
        try {
          const data = await (await fetch(`${import.meta.env.BASE_URL}audio/${name}.ogg`)).arrayBuffer();
          const source = ctx.createBufferSource();
          source.buffer = await ctx.decodeAudioData(data);
          source.loop = true;
          const gain = ctx.createGain();
          gain.gain.value = 0;
          source.connect(gain).connect(this.master);
          source.start();
          this.loops.set(name, gain);
        } catch {
          // The game is fine without this layer of music.
        }
      }),
    );
  }

  mute(muted: boolean): void {
    this.muted = muted;
    if (this.ctx) this.master.gain.setTargetAtTime(muted ? 0 : 0.8, this.ctx.currentTime, 0.05);
  }

  sleep(asleep: boolean): void {
    if (asleep) void this.ctx?.suspend();
    else void this.ctx?.resume();
  }

  mix(levels: Record<Loop, number>, ringing: boolean): void {
    if (!this.ctx) return;
    const now = this.ctx.currentTime;
    for (const [name, gain] of this.loops) gain.gain.setTargetAtTime(levels[name] * 0.42, now, 0.6);
    if (ringing && now > this.ringing) {
      this.ringing = now + 1.6;
      for (let i = 0; i < 14; i++) this.tone(i % 2 ? 1180 : 1480, 0.05, 0.05, "square", now + i * 0.05);
    }
  }

  on(e: GameEvent, short: boolean): void {
    if (!this.ctx || this.ctx.state !== "running") return;
    const now = this.ctx.currentTime;
    switch (e.type) {
      case "lay":
        if (e.poked) return this.cluck();
        // A full office would be a drum roll, so thin it out.
        if (now - this.lastLay < 0.09) return;
        this.lastLay = now;
        return this.tone(420 + Math.random() * 240, 0.05, 0.05, "sine", now, 1.7);
      case "hire":
        this.cluck(1.5);
        return this.till();
      case "promote":
        [523, 659, 784].forEach((f, i) => this.tone(f, 0.12, 0.07, "triangle", now + i * 0.07));
        return;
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
      case "newDay":
        return this.crow();
      case "visit":
        if (e.stage === "arrive") {
          for (const t of [0, 0.32]) for (const f of [311, 392]) this.tone(f, t ? 0.5 : 0.2, 0.09, "sawtooth", now + t, 1, 900);
        }
        if (e.stage === "count") for (let i = 0; i < 12; i++) this.tone(500 + i * 30, 0.04, 0.05, "sine", now + i * 0.12);
        if (e.stage === "choose") [220, 207, 196, 147].forEach((f, i) => this.tone(f, i === 3 ? 0.9 : 0.28, 0.12, "sawtooth", now + i * 0.3, 1, 700));
        if (e.stage === "load") for (let i = 0; i < 5; i++) this.cluck(0.8 + Math.random() * 0.5, now + i * 0.6);
        if (e.stage === "leave") {
          this.thud(now + 1);
          if (!short) [523, 659, 784, 1046].forEach((f, i) => this.tone(f, 0.22, 0.07, "triangle", now + i * 0.1));
        }
        return;
    }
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
    tail.connect(gain).connect(this.master);
    osc.start(at);
    osc.stop(at + seconds + 0.1);
  }

  private cluck(pitch = 1, at = this.ctx!.currentTime): void {
    const f = (560 + Math.random() * 160) * pitch;
    this.tone(f, 0.05, 0.09, "sawtooth", at, 0.7, 1900);
    this.tone(f * 1.25, 0.11, 0.1, "sawtooth", at + 0.085, 0.55, 2200);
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
