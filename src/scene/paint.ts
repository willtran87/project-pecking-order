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

export function planks(): THREE.CanvasTexture {
  const t = canvas(512, 512, (c, w, h) => {
    const r = dice(11);
    const rows = 8;
    c.fillStyle = "#54452f";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < rows; i++) {
      let x = -r() * 200;
      while (x < w) {
        const len = 180 + r() * 170;
        const l = 40 + r() * 3.5;
        c.fillStyle = `hsl(${29 + r() * 3} 22% ${l}%)`;
        c.fillRect(x, (i * h) / rows, len - 3, h / rows - 3);
        c.strokeStyle = `hsl(26 34% ${l - 7}% / .5)`;
        for (let g = 0; g < 3; g++) {
          const y = (i * h) / rows + 8 + r() * (h / rows - 18);
          c.beginPath();
          c.moveTo(x + 4, y);
          c.bezierCurveTo(x + len * 0.3, y + r() * 8 - 4, x + len * 0.6, y + r() * 8 - 4, x + len - 6, y);
          c.stroke();
        }
        x += len;
      }
    }
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}

export function carpet(color: string): THREE.CanvasTexture {
  return canvas(512, 384, (c, w, h) => {
    const base = new THREE.Color(color);
    const tone = (k: number) => `#${base.clone().multiplyScalar(k).getHexString()}`;
    c.fillStyle = tone(1);
    c.fillRect(0, 0, w, h);
    // 1970s contract carpet: rounded squares in two close tones.
    for (let y = 0; y < 12; y++) {
      for (let x = 0; x < 16; x++) {
        c.fillStyle = tone((x + y) % 2 ? 1.22 : 0.84);
        c.beginPath();
        c.roundRect(x * 32 + 5, y * 32 + 5, 22, 22, 8);
        c.fill();
      }
    }
    c.strokeStyle = tone(1.7);
    c.lineWidth = 5;
    c.strokeRect(9, 9, w - 18, h - 18);
  });
}

export function grass(): THREE.CanvasTexture {
  const t = canvas(512, 512, (c, w, h) => {
    const r = dice(5);
    c.fillStyle = "#7d9150";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 1500; i++) {
      c.fillStyle = ["#758a49", "#869a57", "#6f8545", "#8c9e5c"][i % 4]!;
      c.globalAlpha = 0.5;
      const x = r() * w;
      const y = r() * h;
      c.beginPath();
      c.ellipse(x, y, 3 + r() * 9, 2 + r() * 4, r() * 3, 0, 7);
      c.fill();
    }
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(26, 26);
  return t;
}

export function dirt(): THREE.CanvasTexture {
  const t = canvas(512, 256, (c, w, h) => {
    const r = dice(9);
    c.fillStyle = "#b08e62";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 420; i++) {
      c.fillStyle = i % 2 ? "#a58259" : "#bb9a6e";
      c.globalAlpha = 0.55;
      c.beginPath();
      c.ellipse(r() * w, r() * h, 4 + r() * 16, 2 + r() * 4, 0, 0, 7);
      c.fill();
    }
    c.globalAlpha = 0.35;
    c.fillStyle = "#87683f";
    c.fillRect(0, h * 0.24, w, h * 0.12);
    c.fillRect(0, h * 0.64, w, h * 0.12);
  });
  t.wrapS = THREE.RepeatWrapping;
  t.repeat.set(16, 1);
  return t;
}

/** Masking tape on the floor where something could go. */
export function tape(w: number, d: number): THREE.CanvasTexture {
  const k = 64;
  return canvas(Math.round(w * k), Math.round(d * k), (c, cw, ch) => {
    c.strokeStyle = "#f3e7c4";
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

export function posterArt(): THREE.CanvasTexture {
  return canvas(512, 640, (c, w, h) => {
    const sky = c.createLinearGradient(0, 0, 0, h * 0.7);
    sky.addColorStop(0, "#e8593a");
    sky.addColorStop(1, "#f6b83f");
    c.fillStyle = sky;
    c.fillRect(0, 0, w, h);
    c.fillStyle = "#fbe3a0";
    c.beginPath();
    c.arc(w / 2, 250, 118, 0, 7);
    c.fill();
    c.fillStyle = "#26323d";
    c.beginPath();
    c.moveTo(0, 470);
    c.lineTo(130, 330);
    c.lineTo(250, 400);
    c.lineTo(350, 300);
    c.lineTo(w, 460);
    c.lineTo(w, 520);
    c.lineTo(0, 520);
    c.fill();
    hen(c, 350, 246, 0.95, "#fbf6ea");
    c.fillStyle = "#26323d";
    c.fillRect(0, 470, w, h - 470);
    c.fillStyle = "#f7f0de";
    c.textAlign = "center";
    c.font = "64px Caprasimo";
    c.fillText("Teamwork", w / 2, 542);
    c.font = "500 27px 'Barlow Semi Condensed'";
    c.fillText("Every egg counts. We count every egg.", w / 2, 592);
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
