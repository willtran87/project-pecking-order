// Renderer, camera and daylight. The sun is the clock: it crosses the sky once
// per workday and sets, red, as the farmer pulls in.

import * as THREE from "three";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";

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
}

// 0 = 9:00, 1 = 5:00, 1.25 = while the farmer is here.
const DAY: Light[] = [
  { at: 0.0, sun: "#ffdcb4", power: 2.5, sky: "#d3e6f2", ground: "#8d9296", fill: 1.35, haze: "#ccdde6", from: [0.85, 0.62, 0.5], lamps: 0.15 },
  { at: 0.35, sun: "#fff5e4", power: 3.1, sky: "#d6eaf7", ground: "#969b9d", fill: 1.5, haze: "#c6dcea", from: [0.35, 1.0, 0.55], lamps: 0 },
  { at: 0.68, sun: "#ffdb9c", power: 3.0, sky: "#e4e3d8", ground: "#8f8c86", fill: 1.3, haze: "#dcd9c8", from: [-0.45, 0.68, 0.62], lamps: 0.15 },
  { at: 0.9, sun: "#ff9a55", power: 2.7, sky: "#dca792", ground: "#6a5f62", fill: 1.0, haze: "#dba07f", from: [-0.72, 0.38, 0.6], lamps: 0.7 },
  { at: 1.0, sun: "#ff6436", power: 2.2, sky: "#a26a86", ground: "#4a3f4f", fill: 0.9, haze: "#a95f62", from: [-0.78, 0.27, 0.58], lamps: 1 },
  { at: 1.25, sun: "#9a8fd0", power: 1.1, sky: "#6a70b0", ground: "#363a55", fill: 1.2, haze: "#343a5e", from: [-0.6, 0.55, 0.6], lamps: 1.25 },
];

/** A film camera. Unlike the player's view it can be anywhere, looking anywhere. */
export interface Cut {
  from: readonly [number, number, number];
  to: readonly [number, number, number];
  fov: number;
  /** Where the haze starts and ends. */
  fog?: readonly [number, number];
  exposure?: number;
}

const FOV = 25;
const NEAR = 1;
const EXPOSURE = 0.92;
const AZIMUTH = THREE.MathUtils.degToRad(36);
const ELEVATION = THREE.MathUtils.degToRad(37);
const A = new THREE.Color();
const B = new THREE.Color();

export class Stage {
  readonly renderer: THREE.WebGLRenderer;
  readonly scene = new THREE.Scene();
  readonly camera = new THREE.PerspectiveCamera(FOV, 1, NEAR, 220);
  readonly calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  /** 0..1+, drives lamps and headlights. */
  lamps = 0;

  private sun = new THREE.DirectionalLight("#fff", 3);
  private sky = new THREE.HemisphereLight("#fff", "#888", 1);
  private fog = new THREE.Fog("#ccdde6", 60, 150);
  private hour = 0;

  private home = { x: 0, z: 6, distance: 34 };
  private look = new THREE.Vector3(0, 0, 6);
  private distance = 34;
  private pan = new THREE.Vector2();
  private zoom = 1;
  private shot: { x: number; z: number; distance: number } | null = null;
  private cut: Cut | null = null;
  private inset = { right: 0, bottom: 0 };
  private onTap: (x: number, y: number) => void = () => {};

  constructor(canvas: HTMLCanvasElement) {
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: "high-performance" });
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = EXPOSURE;
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
    this.scene.environmentIntensity = 0.22;
    pmrem.dispose();

    this.scene.fog = this.fog;
    this.sun.castShadow = true;
    this.sun.shadow.mapSize.set(2048, 2048);
    this.sun.shadow.bias = -0.0004;
    this.sun.shadow.normalBias = 0.035;
    this.sun.shadow.radius = 2.5;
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
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    this.renderer.setSize(w, h, false);
    this.camera.aspect = w / h;
    // The film has the whole screen; the game shares it with the HUD.
    if (this.cut) this.camera.clearViewOffset();
    else this.camera.setViewOffset(w, h, this.inset.right / 2, this.inset.bottom / 2, w, h);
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

  /** Point the film camera. null hands the view back to the player, already in place. */
  setCut(cut: Cut | null): void {
    const changed = (cut === null) !== (this.cut === null);
    this.cut = cut;
    this.camera.fov = cut?.fov ?? FOV;
    this.camera.near = cut ? 0.2 : NEAR;
    this.renderer.toneMappingExposure = cut?.exposure ?? EXPOSURE;
    if (changed) this.resize();
    else this.camera.updateProjectionMatrix();
    if (cut) return;
    this.shot = null;
    this.look.set(this.home.x + this.pan.x, 0, this.home.z + this.pan.y);
    this.distance = this.home.distance * this.zoom * this.narrow;
  }

  /** Jump the sun to an hour instead of easing it there. */
  setHour(hour: number): void {
    this.hour = hour;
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
      const { from, to, fog = [60, 170] } = this.cut;
      this.camera.position.set(...from);
      this.camera.lookAt(...to);
      [this.fog.near, this.fog.far] = fog;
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
    this.camera.lookAt(this.look.x, 0.6, this.look.z);
    this.fog.near = this.distance + 16;
    this.fog.far = this.distance + 95;
  }

  /** How much further back to stand when the space left by the HUD is narrow. */
  private get narrow(): number {
    return Math.max(1, 1.25 / ((innerWidth - this.inset.right) / Math.max(1, innerHeight - this.inset.bottom)));
  }

  /** Build every material now, hidden ones too, so nothing stalls on first sight. */
  warm(): void {
    this.renderer.compile(this.scene, this.camera);
  }

  render(): void {
    this.renderer.render(this.scene, this.camera);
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
    let i = 0;
    while (i < DAY.length - 2 && hour > DAY[i + 1]!.at) i++;
    const a = DAY[i]!;
    const b = DAY[i + 1]!;
    const t = THREE.MathUtils.clamp((hour - a.at) / (b.at - a.at), 0, 1);
    const mix = (x: number, y: number) => x + (y - x) * t;
    const blend = (x: string, y: string) => A.set(x).lerp(B.set(y), t);
    this.sun.color.copy(blend(a.sun, b.sun));
    this.sun.intensity = mix(a.power, b.power);
    this.sky.color.copy(blend(a.sky, b.sky));
    this.sky.groundColor.copy(blend(a.ground, b.ground));
    this.sky.intensity = mix(a.fill, b.fill);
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
  }

  private bindPointer(canvas: HTMLCanvasElement): void {
    const active = new Map<number, { x: number; y: number }>();
    let moved = 0;
    let pinch = 0;
    canvas.addEventListener("pointerdown", (e) => {
      canvas.setPointerCapture(e.pointerId);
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
      if (known && active.size === 0 && moved <= 6 && e.type === "pointerup") this.onTap(e.clientX, e.clientY);
    };
    canvas.addEventListener("pointerup", release);
    canvas.addEventListener("pointercancel", release);
    canvas.addEventListener("wheel", (e) => {
      e.preventDefault();
      this.nudge(0, 0, THREE.MathUtils.clamp(e.deltaY, -100, 100) * 0.0012);
    }, { passive: false });
  }
}

const PROJECT = new THREE.Vector3();
