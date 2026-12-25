// Renderer, camera and daylight. The sun is the clock: it crosses the sky once
// per workday and sets, red, as the farmer pulls in.

import * as THREE from "three";
import { Lens } from "./lens.ts";
import { Pace, type Habit } from "./pace.ts";

interface Light {
  at: number;
  sun: string;
  power: number;
  sky: string;
  ground: string;
  fill: number;
  haze: string;
  from: [number, number, number];
  lamps: number;
  /** How far the last of the daylight has given way to light from the windows. */
  dusk: number;
}

// 0 = 9:00, 1 = 5:00, 1.25 = while the farmer is here.
const DAY: Light[] = [
  { at: 0.0, sun: "#ffd3a0", power: 3.7, sky: "#bcd8ee", ground: "#8b8f98", fill: 0.95, haze: "#cfe0ea", from: [0.85, 0.6, 0.42], lamps: 0.15, dusk: 0 },
  { at: 0.35, sun: "#ffefd6", power: 4.1, sky: "#c3dff5", ground: "#9a9da3", fill: 1.05, haze: "#c4ddee", from: [0.55, 0.92, 0.5], lamps: 0, dusk: 0 },
  { at: 0.68, sun: "#ffd18a", power: 3.9, sky: "#cfd8e2", ground: "#8f8a88", fill: 0.95, haze: "#e0dac8", from: [-0.5, 0.66, 0.6], lamps: 0.15, dusk: 0 },
  { at: 0.9, sun: "#ff9148", power: 3.5, sky: "#c49ba6", ground: "#695c66", fill: 0.85, haze: "#e0a07a", from: [-0.72, 0.38, 0.6], lamps: 0.7, dusk: 0 },
  { at: 1.0, sun: "#ff5f30", power: 2.8, sky: "#96688f", ground: "#6e5a68", fill: 1.0, haze: "#ad5f62", from: [-0.78, 0.27, 0.58], lamps: 1, dusk: 0.07 },
  { at: 1.25, sun: "#b9b0dc", power: 1.35, sky: "#7d84b2", ground: "#75698a", fill: 1.45, haze: "#2e3560", from: [-0.6, 0.55, 0.6], lamps: 1.25, dusk: 1 },
];

// 0 = 9:00 at night, 1 = 5:00 in the morning. The sun comes up on the farmer.
const NIGHT_SHIFT: Light[] = [
  { at: 0.0, sun: "#a9b4e6", power: 1.35, sky: "#6f7db8", ground: "#625c80", fill: 1.35, haze: "#2a3263", from: [0.7, 0.6, 0.5], lamps: 1.2, dusk: 1 },
  { at: 0.375, sun: "#9fb0e8", power: 1.2, sky: "#6371ab", ground: "#5a5577", fill: 1.3, haze: "#1f274f", from: [0.2, 0.92, 0.5], lamps: 1.25, dusk: 1 },
  { at: 0.8, sun: "#a3aee0", power: 1.2, sky: "#6876b0", ground: "#5e597a", fill: 1.3, haze: "#262e5b", from: [-0.5, 0.62, 0.6], lamps: 1.2, dusk: 1 },
  { at: 1.0, sun: "#d2a9cf", power: 1.5, sky: "#8488bd", ground: "#6d6485", fill: 1.35, haze: "#5a5388", from: [0.86, 0.3, 0.4], lamps: 1.05, dusk: 0.9 },
  { at: 1.25, sun: "#ffb27e", power: 2.7, sky: "#b7a3c6", ground: "#83717f", fill: 1.15, haze: "#d59a8c", from: [0.88, 0.34, 0.36], lamps: 0.6, dusk: 0.4 },
];

/** A film camera. Unlike the player's view it can be anywhere, looking anywhere. */
export interface Cut {
  from: readonly [number, number, number];
  to: readonly [number, number, number];
  fov: number;
  /** Where the haze starts and ends. */
  fog?: readonly [number, number];
  exposure?: number;
  /** Move the subject off centre, as shares of the screen: right, then down. */
  shift?: readonly [number, number];
}

/** On the way from a film camera to the player's own view. */
interface Sweep {
  t: number;
  seconds: number;
  eye: THREE.Vector3;
  aim: THREE.Vector3;
  cut: Cut;
}

export type Picture = "auto" | "best" | "fast";
const FILM_FOG = [60, 170] as const;
const AIM = new THREE.Vector3();

const NIGHT = new THREE.Color().setRGB(0.42, 0.4, 0.5);

const FOV = 25;
/** Milliseconds before a tap is a question. */
const HOLD = 480;
const NEAR = 1;
const EXPOSURE = 0.92;
const AZIMUTH = THREE.MathUtils.degToRad(36);
const ELEVATION = THREE.MathUtils.degToRad(37);
const A = new THREE.Color();
const B = new THREE.Color();

/** This browser has no 3D graphics to offer, and trying again will not help. */
export class NoGraphics extends Error {}

export class Stage {
  readonly renderer: THREE.WebGLRenderer;
  readonly scene = new THREE.Scene();
  readonly camera = new THREE.PerspectiveCamera(FOV, 1, NEAR, 220);
  /** Less motion: cuts where there would be a sweep, and nothing that sways. */
  calm = false;
  /** 0..1+, drives lamps and headlights. */
  lamps = 0;

  private lens: Lens;
  private pacing = new Pace();
  private touch = matchMedia("(pointer: coarse)").matches;
  private sun = new THREE.DirectionalLight("#fff", 3);
  private sky = new THREE.HemisphereLight("#fff", "#888", 1);
  private fog = new THREE.Fog("#ccdde6", 60, 150);
  private hour = 0;
  private sky24 = DAY;

  private home = { x: 0, z: 6, distance: 34 };
  private look = new THREE.Vector3(0, 0, 6);
  private distance = 34;
  private pan = new THREE.Vector2();
  private zoom = 1;
  private shot: { x: number; z: number; distance: number } | null = null;
  private cut: Cut | null = null;
  private sweep: Sweep | null = null;
  private veil = 0;
  /** Puts everything out of focus, behind a menu. */
  veiled = false;
  private wanted: Picture = "auto";
  private inset = { right: 0, bottom: 0 };
  /** The canvas has been emptied or reframed since it was last drawn. */
  stale = true;
  private onTap: (x: number, y: number) => void = () => {};
  private onAsk: (x: number, y: number) => void = () => {};

  constructor(canvas: HTMLCanvasElement) {
    try {
      this.renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: "high-performance" });
    } catch (cause) {
      throw new NoGraphics("No WebGL 2", { cause });
    }
    this.lens = new Lens(this.renderer);
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = EXPOSURE;
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(surroundings(), 0.03).texture;
    pmrem.dispose();

    this.scene.fog = this.fog;
    this.sun.castShadow = true;
    this.sun.shadow.mapSize.set(4096, 4096);
    this.sun.shadow.bias = -0.0004;
    this.sun.shadow.normalBias = 0.045;
    this.sun.shadow.radius = 4;
    const cam = this.sun.shadow.camera;
    cam.left = -24;
    cam.right = 24;
    cam.top = 22;
    cam.bottom = -22;
    cam.near = 1;
    cam.far = 110;
    this.scene.add(this.sun, this.sun.target, this.sky);
    this.sun.target.position.set(0, 0, 2);
    this.bindPointer(canvas);
  }

  /** Screen pixels covered by the HUD, so the office is centred in what is left. */
  setInset(right: number, bottom: number): void {
    this.inset = { right, bottom };
    this.resize();
  }

  resize(): void {
    const w = innerWidth;
    const h = innerHeight;
    const sharp = Math.min(devicePixelRatio, this.touch ? 1.5 : 2);
    this.renderer.setPixelRatio(this.pacing.quality === 0 ? Math.max(0.75, sharp * 0.6) : sharp);
    this.renderer.setSize(w, h, false);
    this.lens.setSize(this.renderer.domElement.width, this.renderer.domElement.height);
    this.stale = true;
    this.compose();
  }

  /** The film has the whole screen; the game shares it with the HUD. */
  private compose(): void {
    const w = innerWidth;
    const h = innerHeight;
    const cut = this.cut ?? this.sweep?.cut;
    const k = this.cut ? 0 : this.sweep ? glide(this.sweep.t) : 1;
    const mix = (film: number, game: number) => film + (game - film) * k;
    const [right, down] = cut?.shift ?? [0, 0];
    this.camera.aspect = w / h;
    this.camera.fov = mix(cut?.fov ?? FOV, FOV);
    this.camera.near = mix(0.2, NEAR);
    this.camera.setViewOffset(w, h, mix(-right * w, this.inset.right / 2), mix(-down * h, this.inset.bottom / 2), w, h);
    this.lens.frame.x = mix(0.5, (w - this.inset.right) / 2 / w);
    this.lens.frame.y = mix(0.5, (h + this.inset.bottom) / 2 / h);
    this.renderer.toneMappingExposure = mix(cut?.exposure ?? EXPOSURE, EXPOSURE);
    this.camera.updateProjectionMatrix();
  }

  /** The resting view. It widens as departments open. */
  setHome(x: number, z: number, distance: number): void {
    this.home = { x, z, distance };
  }

  /** A temporary camera move; null goes back to the player's view. */
  setShot(shot: { x: number; z: number; distance: number } | null): void {
    this.shot = shot;
  }

  /** Point the film camera. null hands the view back to the player, already in
   *  place, or after a sweep of this many seconds. */
  setCut(cut: Cut | null, seconds = 0): void {
    const last = this.cut;
    this.cut = cut;
    this.sweep = !cut && last && seconds > 0 && !this.calm
      ? { t: 0, seconds, eye: this.camera.position.clone(), aim: new THREE.Vector3(...last.to), cut: last }
      : null;
    this.compose();
    if (cut) return;
    this.shot = null;
    this.look.set(this.home.x + this.pan.x, 0, this.home.z + this.pan.y);
    this.distance = this.home.distance * this.zoom * this.narrow;
  }

  /** Jump the sun to an hour instead of easing it there. */
  setHour(hour: number): void {
    this.hour = hour;
  }

  /** Whether the working day here is a night. */
  setNight(on: boolean): void {
    this.sky24 = on ? NIGHT_SHIFT : DAY;
  }

  /** Asked about: the right button, or held down. */
  set askedAbout(fn: (x: number, y: number) => void) {
    this.onAsk = fn;
  }

  set tapped(fn: (x: number, y: number) => void) {
    this.onTap = fn;
  }

  nudge(dx: number, dz: number, zoom = 0): void {
    if (this.cut) return;
    this.pan.x = THREE.MathUtils.clamp(this.pan.x + dx, -16, 16);
    this.pan.y = THREE.MathUtils.clamp(this.pan.y + dz, -14, 12);
    this.zoom = THREE.MathUtils.clamp(this.zoom * (1 + zoom), 0.45, 1.7);
  }

  /** hour: 0 = 9:00, 1 = 5:00, 1.25 = collection. */
  update(dt: number, hour: number): void {
    // The new morning arrives quickly instead of snapping.
    const back = hour < this.hour - 0.1;
    this.hour = back ? Math.max(hour, this.hour - dt * 0.9) : this.hour + (hour - this.hour) * Math.min(1, dt * 2.5);
    this.applyLight(this.hour);

    if (this.cut) {
      const { from, to, fog = FILM_FOG } = this.cut;
      this.camera.position.set(...from);
      this.camera.lookAt(...to);
      [this.fog.near, this.fog.far] = fog;
      const subject = Math.hypot(to[0] - from[0], to[1] - from[1], to[2] - from[2]);
      this.lens.focus.copy(filmFocus(subject));
      this.veil = 0;
      return;
    }

    const narrow = this.narrow;
    const want = this.shot
      ? { x: this.shot.x, z: this.shot.z, d: this.shot.distance * narrow }
      : { x: this.home.x + this.pan.x, z: this.home.z + this.pan.y, d: this.home.distance * this.zoom * narrow };
    const ease = this.calm ? 1 : 1 - Math.exp(-dt * 3.2);
    this.look.x += (want.x - this.look.x) * ease;
    this.look.z += (want.z - this.look.z) * ease;
    this.distance += (want.d - this.distance) * ease;
    const flat = Math.cos(ELEVATION) * this.distance;
    this.camera.position.set(
      this.look.x + Math.sin(AZIMUTH) * flat,
      0.6 + Math.sin(ELEVATION) * this.distance,
      this.look.z + Math.cos(AZIMUTH) * flat,
    );
    AIM.set(this.look.x, 0.6, this.look.z);
    this.fog.near = this.distance + 16;
    this.fog.far = this.distance + 95;
    let k = 1;
    if (this.sweep) {
      this.sweep.t = Math.min(1, this.sweep.t + dt / this.sweep.seconds);
      k = glide(this.sweep.t);
      const [near, far] = this.sweep.cut.fog ?? FILM_FOG;
      this.camera.position.lerpVectors(this.sweep.eye, this.camera.position, k);
      AIM.lerpVectors(this.sweep.aim, AIM, k);
      this.fog.near = THREE.MathUtils.lerp(near, this.fog.near, k);
      this.fog.far = THREE.MathUtils.lerp(far, this.fog.far, k);
      this.compose();
      if (this.sweep.t >= 1) this.sweep = null;
    }
    this.camera.lookAt(AIM);
    // The office is sharp from corner to corner; the city behind it is not.
    const d = this.camera.position.distanceTo(AIM);
    const fade = 8 + d * 0.5;
    this.lens.focus.set(d, THREE.MathUtils.lerp(3 + d * 0.22, -fade, this.veil), fade, 1);
    if (k < 1) this.lens.focus.lerp(filmFocus(d), 1 - k);
  }

  /** Ease the focus towards the menu or away from it. Runs even while the game is paused. */
  settle(dt: number): void {
    this.veil += (Number(this.veiled) - this.veil) * (this.calm ? 1 : 1 - Math.exp(-dt * 9));
  }

  /** The next frame would look just like the last one, as long as the game is paused. */
  get still(): boolean {
    return !this.stale && Math.abs(Number(this.veiled) - this.veil) < 0.002;
  }

  /**
   * How good a picture the player wants. "auto" goes by what the machine can do,
   * starting from what it managed last time.
   */
  setPicture(wanted: Picture, habit?: Habit): void {
    this.wanted = wanted;
    this.pacing = new Pace(wanted === "auto" ? habit : { quality: wanted === "fast" ? 0 : 2, before: 0 });
    this.lens.full = this.pacing.quality === 2;
    this.resize();
  }

  /** Width over height of the picture, the space the HUD leaves. */
  get shape(): number {
    return (innerWidth - this.inset.right) / Math.max(1, innerHeight - this.inset.bottom);
  }

  /** True when the panel is under the picture, as on a phone held upright. */
  get stacked(): boolean {
    return this.inset.bottom > 0;
  }

  /** How much further back to stand when the picture is narrow. */
  private get narrow(): number {
    return Math.max(1, 1.25 / this.shape);
  }

  /**
   * Tell the stage how long the last frame took, so it can go easy on a slow
   * machine. When that changes the picture, it returns what to remember.
   */
  pace(seconds: number): Habit | null {
    const now = performance.now() / 1000;
    // The first seconds are loading, and always slow.
    if (this.wanted !== "auto" || now < 5 || !this.pacing.frame(seconds, now)) return null;
    this.lens.full = this.pacing.quality === 2;
    this.resize();
    return this.pacing.habit;
  }

  /** Build every material now, hidden ones too, so nothing stalls on first sight. */
  warm(): void {
    this.lens.compile(this.scene, this.camera);
  }

  render(): void {
    this.lens.render(this.scene, this.camera);
    this.stale = false;
  }

  /** World position to CSS pixels. */
  project(p: THREE.Vector3): { x: number; y: number } {
    const v = PROJECT.copy(p).project(this.camera);
    return { x: ((v.x + 1) / 2) * innerWidth, y: ((1 - v.y) / 2) * innerHeight };
  }

  /** CSS pixels per world unit near the middle of the view. */
  get pixelsPerUnit(): number {
    return innerHeight / (2 * Math.tan(THREE.MathUtils.degToRad(this.camera.fov / 2)) * this.distance);
  }

  private applyLight(hour: number): void {
    const day = this.sky24;
    let i = 0;
    while (i < day.length - 2 && hour > day[i + 1]!.at) i++;
    const a = day[i]!;
    const b = day[i + 1]!;
    const t = THREE.MathUtils.clamp((hour - a.at) / (b.at - a.at), 0, 1);
    const mix = (x: number, y: number) => x + (y - x) * t;
    const blend = (x: string, y: string) => A.set(x).lerp(B.set(y), t);
    this.sun.color.copy(blend(a.sun, b.sun));
    this.sun.intensity = mix(a.power, b.power);
    this.sky.color.copy(blend(a.sky, b.sky));
    this.sky.groundColor.copy(blend(a.ground, b.ground));
    this.sky.intensity = mix(a.fill, b.fill);
    // Reflections fade with the daylight that makes them.
    this.scene.environmentIntensity = 0.1 + 0.32 * THREE.MathUtils.clamp(mix(a.power, b.power) / 4, 0, 1);
    this.fog.color.copy(blend(a.haze, b.haze));
    // Exposure does not reach the haze or the backdrop, so a dark shot dims them by hand.
    if (this.cut) this.fog.color.multiplyScalar((this.cut.exposure ?? EXPOSURE) / EXPOSURE);
    this.scene.background = this.fog.color;
    this.sun.position
      .set(mix(a.from[0], b.from[0]), mix(a.from[1], b.from[1]), mix(a.from[2], b.from[2]))
      .normalize()
      .multiplyScalar(50)
      .add(this.sun.target.position);
    this.lamps = mix(a.lamps, b.lamps);
    // By night the light comes from every window, so nothing sits in black.
    this.lens.dusk.setRGB(0.1, 0.13, 0.2).lerp(NIGHT, mix(a.dusk, b.dusk));
  }

  private bindPointer(canvas: HTMLCanvasElement): void {
    const active = new Map<number, { x: number; y: number }>();
    let moved = 0;
    let pinch = 0;
    /** A finger or a button that stays down, or the right button, asks about something instead of doing it. */
    let asking = 0;
    let asked = false;
    canvas.addEventListener("contextmenu", (e) => e.preventDefault());
    canvas.addEventListener("pointerdown", (e) => {
      canvas.setPointerCapture(e.pointerId);
      clearTimeout(asking);
      asked = false;
      if (e.button === 0 && active.size === 0) {
        asking = window.setTimeout(() => {
          if (moved > 6 || active.size !== 1) return;
          asked = true;
          this.onAsk(e.clientX, e.clientY);
        }, HOLD);
      }
      active.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (active.size === 1) moved = 0;
      pinch = 0;
    });
    canvas.addEventListener("pointermove", (e) => {
      const last = active.get(e.pointerId);
      if (!last) return;
      const dx = e.clientX - last.x;
      const dy = e.clientY - last.y;
      active.set(e.pointerId, { x: e.clientX, y: e.clientY });
      moved += Math.abs(dx) + Math.abs(dy);
      if (active.size === 2) {
        const [p, q] = [...active.values()];
        const gap = Math.hypot(p!.x - q!.x, p!.y - q!.y);
        if (pinch > 0) this.nudge(0, 0, pinch / gap - 1);
        pinch = gap;
      } else if (moved > 6) {
        // Drag the ground under the pointer.
        const k = 1 / this.pixelsPerUnit;
        const right = -dx * k;
        const up = (-dy * k) / Math.sin(ELEVATION);
        this.nudge(
          Math.cos(AZIMUTH) * right + Math.sin(AZIMUTH) * up,
          -Math.sin(AZIMUTH) * right + Math.cos(AZIMUTH) * up,
        );
      }
    });
    const release = (e: PointerEvent) => {
      const known = active.delete(e.pointerId);
      clearTimeout(asking);
      if (!known || active.size > 0 || moved > 6 || asked || e.type !== "pointerup") return;
      if (e.button === 2) this.onAsk(e.clientX, e.clientY);
      else this.onTap(e.clientX, e.clientY);
    };
    canvas.addEventListener("pointerup", release);
    canvas.addEventListener("pointercancel", release);
    canvas.addEventListener("wheel", (e) => {
      e.preventDefault();
      this.nudge(0, 0, THREE.MathUtils.clamp(e.deltaY, -100, 100) * 0.0012);
    }, { passive: false });
  }
}

/** What shiny things reflect: open sky, a pale street, and the long windows opposite. */
function surroundings(): THREE.Scene {
  const scene = new THREE.Scene();
  const dome = new THREE.SphereGeometry(50, 32, 16);
  const at = dome.getAttribute("position");
  const colors = new Float32Array(at.count * 3);
  for (let i = 0; i < at.count; i++) {
    const up = at.getY(i) / 50;
    A.set("#8d949b").lerp(B.set("#f4efe6"), THREE.MathUtils.smoothstep(up, -0.35, 0.06)).lerp(B.set("#7fb2dc"), THREE.MathUtils.smoothstep(up, 0.08, 0.75));
    A.toArray(colors, i * 3);
  }
  dome.setAttribute("color", new THREE.BufferAttribute(colors, 3));
  scene.add(new THREE.Mesh(dome, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide })));
  const pane = new THREE.MeshBasicMaterial({ color: new THREE.Color(7, 6.6, 6), side: THREE.DoubleSide });
  for (const [turn, up, wide] of [[0.5, 16, 12], [0.95, 20, 7], [-0.9, 14, 10], [2.7, 18, 9], [-2.3, 24, 14]] as const) {
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(wide, 15), pane);
    mesh.position.set(Math.sin(turn) * 34, up, Math.cos(turn) * 34);
    mesh.lookAt(0, 0, 0);
    scene.add(mesh);
  }
  return scene;
}

const PROJECT = new THREE.Vector3();

/** Sharp around the subject, and gently soft a long way behind it. */
const FOCUS = new THREE.Vector4();
function filmFocus(subject: number): THREE.Vector4 {
  return FOCUS.set(subject, subject * 0.8 + 4, subject * 2 + 30, 0.8);
}

/** Slow away, slow to arrive. */
function glide(t: number): number {
  return t * t * t * (t * (t * 6 - 15) + 10);
}
