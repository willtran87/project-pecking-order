// Everything flat: floors, posters and signs, drawn on canvases at start-up.

import * as THREE from "three";

type Draw = (c: CanvasRenderingContext2D, w: number, h: number) => void;

function canvas(w: number, h: number, draw: Draw): THREE.CanvasTexture {
  const el = document.createElement("canvas");
  el.width = w;
  el.height = h;
  draw(el.getContext("2d")!, w, h);
  const t = new THREE.CanvasTexture(el);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  return t;
}

/** Repeatable noise, so the floor looks the same every time. */
function dice(seed: number): () => number {
  return () => {
    seed = (seed * 16807) % 2147483647;
    return seed / 2147483647;
  };
}

const REPEAT = (t: THREE.CanvasTexture): THREE.CanvasTexture => {
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
};

/** Contract carpet tile, laid quarter-turned so the pile catches the light. */
function tiles(c: CanvasRenderingContext2D, w: number, h: number, size: number, color: string, contrast: number, seed: number): void {
  const r = dice(seed);
  const base = new THREE.Color(color);
  const tone = (k: number) => `#${base.clone().multiplyScalar(k).getHexString()}`;
  for (let y = 0; y < h / size; y++) {
    for (let x = 0; x < w / size; x++) {
      const turned = (x + y) % 2 === 1;
      c.fillStyle = tone(1 + (turned ? contrast : -contrast) + (r() - 0.5) * 0.05);
      c.fillRect(x * size, y * size, size, size);
      c.fillStyle = tone(turned ? 1 + contrast * 2.2 : 1 - contrast * 2.4);
      c.globalAlpha = 0.5;
      for (let i = 4; i < size; i += 8) {
        if (turned) c.fillRect(x * size + i, y * size + 1, 2, size - 2);
        else c.fillRect(x * size + 1, y * size + i, size - 2, 2);
      }
      c.globalAlpha = 1;
    }
  }
}

export function floorTiles(): THREE.CanvasTexture {
  return REPEAT(canvas(512, 512, (c, w, h) => tiles(c, w, h, 64, "#68757e", 0.05, 11)));
}

/** A department's own carpet, with a border so it reads as a place. */
export function carpet(color: string): THREE.CanvasTexture {
  return canvas(768, 540, (c, w, h) => {
    tiles(c, w, h, 60, color, 0.07, 3);
    c.strokeStyle = `#${new THREE.Color(color).multiplyScalar(1.7).getHexString()}`;
    c.lineWidth = 7;
    c.strokeRect(14, 14, w - 28, h - 28);
  });
}

/** Pavement: big square slabs. */
export function paving(): THREE.CanvasTexture {
  return REPEAT(canvas(512, 512, (c, w, h) => {
    const r = dice(5);
    c.fillStyle = "#7b8182";
    c.fillRect(0, 0, w, h);
    for (let y = 0; y < 4; y++) {
      for (let x = 0; x < 4; x++) {
        c.fillStyle = `hsl(190 4% ${55 + r() * 5}%)`;
        c.fillRect(x * 128 + 2, y * 128 + 2, 124, 124);
      }
    }
  }));
}

export function asphalt(): THREE.CanvasTexture {
  const t = REPEAT(canvas(512, 512, (c, w, h) => {
    const r = dice(9);
    c.fillStyle = "#5a6167";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 2600; i++) {
      c.fillStyle = i % 2 ? "#646b71" : "#50575d";
      c.globalAlpha = 0.5;
      c.fillRect(r() * w, r() * h, 1 + r() * 3, 1 + r() * 3);
    }
  }));
  t.repeat.set(36, 36);
  return t;
}

/** Polished stone for the forecourt. */
export function terrazzo(): THREE.CanvasTexture {
  return canvas(1024, 384, (c, w, h) => {
    const r = dice(21);
    c.fillStyle = "#b3b8b6";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 2600; i++) {
      c.fillStyle = ["#9ba2a2", "#cdd1ce", "#7f8b8f", "#a3968a"][i % 4]!;
      const s = 1.5 + r() * 4;
      c.save();
      c.translate(r() * w, r() * h);
      c.rotate(r() * 6);
      c.fillRect(-s, -s / 2, s * 2, s);
      c.restore();
    }
    // Brass strips between the slabs.
    c.fillStyle = "#b99a55";
    for (let x = 1; x < 4; x++) c.fillRect((x * w) / 4 - 1.5, 0, 3, h);
    c.fillRect(0, h / 2 - 1.5, w, 3);
  });
}

/** The company mark: an egg, drawn in bars like every serious logo of 1990. */
export function mark(c: CanvasRenderingContext2D, x: number, y: number, size: number, color: string): void {
  c.save();
  c.translate(x, y);
  c.scale(size / 100, size / 100);
  c.beginPath();
  c.moveTo(50, 2);
  c.bezierCurveTo(72, 2, 88, 38, 88, 60);
  c.bezierCurveTo(88, 84, 70, 98, 50, 98);
  c.bezierCurveTo(30, 98, 12, 84, 12, 60);
  c.bezierCurveTo(12, 38, 28, 2, 50, 2);
  c.clip();
  c.fillStyle = color;
  for (let i = 0; i < 9; i++) c.fillRect(0, 2 + i * 11, 100, 3 + i * 0.9);
  c.restore();
}

/** The name in raised letters, for the wall behind the front desk. */
export function nameplate(): THREE.CanvasTexture {
  return canvas(1024, 192, (c, _w, h) => {
    mark(c, 40, 16, 160, "#f7b92e");
    c.fillStyle = "#eef2f1";
    c.textBaseline = "middle";
    c.font = "118px Caprasimo";
    c.fillText("Pecking Order", 214, h / 2 + 6, 780);
  });
}

export function doormat(): THREE.CanvasTexture {
  return canvas(768, 320, (c, w, h) => {
    c.fillStyle = "#26343c";
    c.fillRect(0, 0, w, h);
    c.strokeStyle = "#4b606b";
    c.lineWidth = 8;
    c.strokeRect(18, 18, w - 36, h - 36);
    mark(c, w / 2 - 100, 60, 200, "#9db3bd");
  });
}

export const FACADE_BAYS = 8;

/** Eight bays by eight storeys of somebody else's office, and its lights at night. */
export function facade(style: number): { map: THREE.CanvasTexture; lights: THREE.CanvasTexture } {
  const k = 64;
  const panes: [x: number, y: number, w: number, h: number][] = [];
  for (let y = 0; y < FACADE_BAYS; y++) {
    for (let x = 0; x < FACADE_BAYS; x++) {
      if (style === 0) panes.push([x * k + 3, y * k + 4, k - 6, k - 20]);
      else if (style === 1) panes.push([x * k + 1.5, y * k + 14, k - 3, 32]);
      else panes.push([x * k + 14, y * k + 12, k - 28, 40]);
    }
  }
  const size = FACADE_BAYS * k;
  const map = canvas(size, size, (c, w, h) => {
    const r = dice(31 + style);
    c.fillStyle = ["#4f6875", "#c0c1bb", "#a49a97"][style]!;
    c.fillRect(0, 0, w, h);
    if (style === 0) {
      c.fillStyle = "#3f5561";
      for (let y = 0; y < FACADE_BAYS; y++) c.fillRect(0, y * k + k - 14, w, 11);
    }
    for (const [x, y, pw, ph] of panes) {
      const l = r() * 9;
      c.fillStyle = [`hsl(198 26% ${56 + l}%)`, `hsl(203 24% ${33 + l * 0.7}%)`, `hsl(205 18% ${33 + l}%)`][style]!;
      c.fillRect(x, y, pw, ph);
      // The sky, reflected in the top of the glass.
      c.fillStyle = "rgba(225,240,246,.2)";
      c.fillRect(x, y, pw, ph * 0.3);
    }
  });
  const lights = canvas(size, size, (c, w, h) => {
    const r = dice(77 + style * 5);
    c.fillStyle = "#000";
    c.fillRect(0, 0, w, h);
    for (const [x, y, pw, ph] of panes) {
      if (r() > 0.42) continue;
      c.fillStyle = r() < 0.7 ? "#ffe3b0" : "#cfe4f2";
      c.globalAlpha = 0.45 + r() * 0.55;
      c.fillRect(x, y, pw, ph);
    }
  });
  return { map: REPEAT(map), lights: REPEAT(lights) };
}

/** Masking tape on the floor where something could go. */
export function tape(w: number, d: number): THREE.CanvasTexture {
  const k = 64;
  return canvas(Math.round(w * k), Math.round(d * k), (c, cw, ch) => {
    c.strokeStyle = "#eef0ea";
    c.lineWidth = 7;
    c.setLineDash([26, 13]);
    c.strokeRect(5, 5, cw - 10, ch - 10);
  });
}

function hen(c: CanvasRenderingContext2D, x: number, y: number, s: number, color: string): void {
  c.save();
  c.translate(x, y);
  c.scale(s, s);
  c.fillStyle = "#d8402f";
  for (const [cx, cy, cr] of [[-8, -58, 8], [2, -63, 10], [13, -58, 8]] as const) {
    c.beginPath();
    c.arc(cx, cy, cr, 0, 7);
    c.fill();
  }
  c.fillStyle = color;
  c.beginPath();
  c.arc(2, -34, 25, 0, 7);
  c.ellipse(-4, 18, 46, 40, 0, 0, 7);
  c.fill();
  c.beginPath();
  c.moveTo(-40, 10);
  c.lineTo(-68, -26);
  c.lineTo(-26, -8);
  c.fill();
  c.fillStyle = "#f09a2a";
  c.beginPath();
  c.moveTo(24, -40);
  c.lineTo(45, -31);
  c.lineTo(24, -24);
  c.fill();
  c.fillStyle = "#14181c";
  c.beginPath();
  c.arc(12, -40, 4, 0, 7);
  c.fill();
  c.restore();
}

/** Black border, sunrise, one large word. Every office had one. */
export function posterArt(): THREE.CanvasTexture {
  return canvas(512, 640, (c, w, h) => {
    c.fillStyle = "#14181c";
    c.fillRect(0, 0, w, h);
    c.save();
    c.beginPath();
    c.rect(44, 44, w - 88, 390);
    c.clip();
    const sky = c.createLinearGradient(0, 40, 0, 400);
    sky.addColorStop(0, "#3f6f92");
    sky.addColorStop(0.6, "#e7a25f");
    sky.addColorStop(1, "#f8d58a");
    c.fillStyle = sky;
    c.fillRect(0, 0, w, h);
    c.fillStyle = "#fbe9b8";
    c.beginPath();
    c.arc(w / 2 - 40, 280, 70, 0, 7);
    c.fill();
    for (const [color, top] of [["#6d7f93", 300], ["#3d5063", 345]] as const) {
      c.fillStyle = color;
      c.beginPath();
      c.moveTo(0, top + 90);
      c.lineTo(110, top - 10);
      c.lineTo(210, top + 50);
      c.lineTo(350, top - 60);
      c.lineTo(w, top + 60);
      c.lineTo(w, 470);
      c.lineTo(0, 470);
      c.fill();
    }
    hen(c, 350, 232, 0.8, "#fbf6ea");
    c.restore();
    c.strokeStyle = "#f7f0de";
    c.lineWidth = 3;
    c.strokeRect(38, 38, w - 76, 402);
    c.fillStyle = "#f7f0de";
    c.textAlign = "center";
    c.font = "66px Caprasimo";
    c.fillText("Teamwork", w / 2, 524);
    c.font = "500 27px 'Barlow Semi Condensed'";
    c.fillText("Every egg counts. We count every egg.", w / 2, 576);
  });
}

export function starArt(name: string, color: string): THREE.CanvasTexture {
  return canvas(256, 320, (c, w, h) => {
    c.fillStyle = "#cfe0d2";
    c.fillRect(0, 0, w, h);
    hen(c, 128, 156, 1.35, color);
    c.fillStyle = "#26323d";
    c.fillRect(0, 238, w, 82);
    c.fillStyle = "#f7f0de";
    c.textAlign = "center";
    c.font = "34px Caprasimo";
    c.fillText(name, w / 2, 290, w - 20);
  });
}

/** A sign whose words can change. */
export class Sign {
  readonly texture: THREE.CanvasTexture;
  private c: CanvasRenderingContext2D;
  private last = "";
  private w: number;
  private h: number;
  private paint: (c: CanvasRenderingContext2D, w: number, h: number, words: string[]) => void;

  constructor(w: number, h: number, paint: (c: CanvasRenderingContext2D, w: number, h: number, words: string[]) => void) {
    this.w = w;
    this.h = h;
    this.paint = paint;
    this.texture = canvas(w, h, () => {});
    this.c = (this.texture.image as HTMLCanvasElement).getContext("2d")!;
  }

  write(...words: string[]): void {
    const key = words.join("|");
    if (key === this.last) return;
    this.last = key;
    this.c.clearRect(0, 0, this.w, this.h);
    this.paint(this.c, this.w, this.h, words);
    this.texture.needsUpdate = true;
  }
}

export function letter(text: string, color: string): THREE.CanvasTexture {
  return canvas(64, 64, (c) => {
    c.font = "50px Caprasimo";
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.lineWidth = 9;
    c.lineJoin = "round";
    c.strokeStyle = "#26323d";
    c.strokeText(text, 32, 34);
    c.fillStyle = color;
    c.fillText(text, 32, 34);
  });
}

export function halo(): THREE.CanvasTexture {
  return canvas(128, 128, (c) => {
    const g = c.createRadialGradient(64, 64, 0, 64, 64, 64);
    g.addColorStop(0, "rgba(255,255,255,1)");
    g.addColorStop(0.35, "rgba(255,255,255,.35)");
    g.addColorStop(1, "rgba(255,255,255,0)");
    c.fillStyle = g;
    c.fillRect(0, 0, 128, 128);
  });
}
