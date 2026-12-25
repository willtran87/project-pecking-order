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

/** Polished vinyl in the aisles: pale, cool, and waxed every Friday. */
export function floorTiles(hue = 202, depth = 11, light = 60): THREE.CanvasTexture {
  return REPEAT(canvas(1024, 1024, (c, w, h) => {
    const r = dice(11);
    const k = 128;
    for (let y = 0; y < h / k; y++) {
      for (let x = 0; x < w / k; x++) {
        const l = light + ((x + y) % 2 ? 1.5 : -1) + (r() - 0.5) * 2.4;
        c.fillStyle = `hsl(${hue} ${depth}% ${l}%)`;
        c.fillRect(x * k, y * k, k, k);
        // Marbling, one direction to a tile.
        for (let i = 0; i < 46; i++) {
          c.fillStyle = r() < 0.5 ? "#ffffff" : "#5f7078";
          c.globalAlpha = 0.05 + r() * 0.09;
          const long = 5 + r() * 24;
          const [px, py] = [r() * (k - 6), r() * (k - 6)];
          if ((x + y) % 2) c.fillRect(x * k + px, y * k + py, 1 + r() * 2, Math.min(long, k - py));
          else c.fillRect(x * k + px, y * k + py, Math.min(long, k - px), 1 + r() * 2);
        }
        c.globalAlpha = 1;
      }
    }
    c.fillStyle = "rgba(70,88,97,.34)";
    for (let i = 0; i < w / k; i++) {
      c.fillRect(i * k - 1, 0, 2, h);
      c.fillRect(0, i * k - 1, w, 2);
    }
  }));
}

/** A department's own carpet, with a border so it reads as a place. */
/** Old floorboards, for a building that used to be something else. */
export function floorBoards(hue: number, depth: number, light: number): THREE.CanvasTexture {
  return REPEAT(canvas(1024, 1024, (c, w, h) => {
    const r = dice(29);
    const wide = 64;
    for (let y = 0; y < h; y += wide) {
      let x = -r() * 300;
      while (x < w) {
        const long = 260 + r() * 260;
        const l = light + (r() - 0.5) * 9;
        // The ends that run over come back in on the other side, so it repeats without a seam.
        for (const at of [x, x - w]) {
          c.fillStyle = `hsl(${hue + (r() - 0.5) * 5} ${depth}% ${l}%)`;
          c.fillRect(at, y, long, wide);
          c.fillStyle = "rgba(40,24,12,.55)";
          c.fillRect(at, y, 2, wide);
        }
        x += long;
      }
      for (let i = 0; i < 70; i++) {
        c.fillStyle = r() < 0.5 ? "rgba(60,36,18,.10)" : "rgba(255,236,206,.09)";
        c.fillRect(r() * w, y + r() * wide, 60 + r() * 200, 1 + r() * 1.5);
      }
      c.fillStyle = "rgba(40,24,12,.5)";
      c.fillRect(0, y, w, 2);
    }
  }));
}

export function lawn(): THREE.CanvasTexture {
  return REPEAT(canvas(512, 512, (c, w, h) => {
    const r = dice(41);
    c.fillStyle = "#7f9a5b";
    c.fillRect(0, 0, w, h);
    for (let i = 0; i < 9000; i++) {
      c.fillStyle = r() < 0.5 ? "rgba(60,92,42,.28)" : "rgba(176,196,120,.24)";
      c.fillRect(r() * w, r() * h, 1 + r() * 2, 2 + r() * 5);
    }
  }));
}

export function carpet(color: string): THREE.CanvasTexture {
  return canvas(768, 540, (c, w, h) => {
    tiles(c, w, h, 60, color, 0.07, 3);
    const r = dice(17);
    for (let i = 0; i < 5200; i++) {
      c.fillStyle = i % 2 ? "rgba(255,255,255,.07)" : "rgba(10,16,22,.09)";
      c.fillRect(r() * w, r() * h, 1 + r() * 2, 1 + r() * 2);
    }
    const edge = new THREE.Color(color);
    c.strokeStyle = `#${edge.clone().multiplyScalar(0.62).getHexString()}`;
    c.lineWidth = 22;
    c.strokeRect(11, 11, w - 22, h - 22);
    c.strokeStyle = `#${edge.clone().multiplyScalar(2.1).getHexString()}`;
    c.lineWidth = 5;
    c.strokeRect(24, 24, w - 48, h - 48);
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
        c.fillStyle = `hsl(200 5% ${57 + r() * 7}%)`;
        c.fillRect(x * 128 + 2, y * 128 + 2, 124, 124);
        for (let i = 0; i < 90; i++) {
          c.fillStyle = r() < 0.5 ? "rgba(255,255,255,.09)" : "rgba(40,48,54,.09)";
          c.fillRect(x * 128 + 2 + r() * 121, y * 128 + 2 + r() * 121, 1 + r() * 3, 1 + r() * 3);
        }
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
    // Worn patches, soft enough not to show where the picture repeats.
    for (let i = 0; i < 9; i++) {
      const [x, y, s] = [60 + r() * (w - 120), 60 + r() * (h - 120), 40 + r() * 60];
      const g = c.createRadialGradient(x, y, 0, x, y, s);
      g.addColorStop(0, i % 2 ? "rgba(76,83,89,.35)" : "rgba(107,114,120,.35)");
      g.addColorStop(1, "rgba(90,97,103,0)");
      c.fillStyle = g;
      c.fillRect(x - s, y - s, s * 2, s * 2);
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
/** `branch` is which office it is, once there has been more than one. */
export function nameplate(branch = "", ink = "#eef2f1"): THREE.CanvasTexture {
  return canvas(1024, 192, (c, _w, h) => {
    mark(c, 40, 16, 160, "#f7b92e");
    c.fillStyle = ink;
    c.textBaseline = "middle";
    c.font = `${branch ? 98 : 118}px Caprasimo`;
    c.fillText("Pecking Order", 214, h / 2 + (branch ? -26 : 6), 780);
    if (!branch) return;
    c.font = "600 58px 'Barlow Semi Condensed'";
    c.fillText(branch, 220, h / 2 + 56, 780);
  });
}

/** Engraved, for the front of the manager's desk. */
export function deskPlate(name: string): THREE.CanvasTexture {
  return canvas(512, 112, (c, w, h) => {
    c.fillStyle = "#1c3b48";
    c.fillRect(0, 0, w, h);
    c.fillStyle = "#ffe6a8";
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.font = "58px Caprasimo";
    c.fillText(name, w / 2, 44, w - 40);
    c.font = "600 27px 'Barlow Semi Condensed'";
    c.fillText("Office manager", w / 2, 88);
  });
}

/** On the manager's screen: a column of figures that adds up. */
export function ledger(): THREE.CanvasTexture {
  return canvas(256, 192, (c, w, h) => {
    c.fillStyle = "#0f2c33";
    c.fillRect(0, 0, w, h);
    c.fillStyle = "#8fe0b4";
    const r = dice(5);
    for (let y = 0; y < 7; y++) {
      c.fillRect(18, 22 + y * 20, 50 + r() * 60, 7);
      c.fillRect(170 + r() * 24, 22 + y * 20, 40, 7);
    }
    c.fillRect(160, 164, 78, 3);
    c.fillStyle = "#f7b92e";
    c.fillRect(176, 172, 60, 9);
  });
}

/** Over a hen whose telephone is ringing: a receiver, and the noise it makes. */
export function ringing(): THREE.CanvasTexture {
  return canvas(128, 128, (c) => {
    c.fillStyle = "#f7b92e";
    c.beginPath();
    c.arc(64, 64, 50, 0, Math.PI * 2);
    c.fill();
    c.strokeStyle = "#16242c";
    c.lineCap = "round";
    c.translate(64, 66);
    c.rotate(-0.6);
    c.lineWidth = 11;
    c.beginPath();
    c.arc(0, 16, 30, Math.PI * 1.18, Math.PI * 1.82);
    c.stroke();
    c.lineWidth = 17;
    for (const s of [-1, 1]) {
      c.beginPath();
      c.moveTo(s * 25, 4);
      c.lineTo(s * 27, 12);
      c.stroke();
    }
  });
}

/** Over whoever a memo is about: the memo, with a corner turned down. */
export function slip(): THREE.CanvasTexture {
  return canvas(128, 128, (c) => {
    c.shadowColor = "rgb(9 24 32 / 0.5)";
    c.shadowBlur = 8;
    c.shadowOffsetY = 3;
    c.fillStyle = "#f4f5f1";
    c.beginPath();
    c.moveTo(28, 14);
    c.lineTo(80, 14);
    c.lineTo(102, 36);
    c.lineTo(102, 114);
    c.lineTo(28, 114);
    c.closePath();
    c.fill();
    c.shadowColor = "transparent";
    c.fillStyle = "#a9bcc4";
    c.beginPath();
    c.moveTo(80, 14);
    c.lineTo(80, 36);
    c.lineTo(102, 36);
    c.closePath();
    c.fill();
    c.fillStyle = "#274e5d";
    c.fillRect(39, 30, 30, 10);
    for (const [y, w] of [[54, 52], [70, 52], [86, 34]] as const) c.fillRect(39, y, w, 6);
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
    c.strokeStyle = "#2f6072";
    c.lineWidth = 6;
    c.setLineDash([26, 13]);
    c.strokeRect(5, 5, cw - 10, ch - 10);
  });
}

/** What the flock is looking at: four programs, two by two. */
export function screens(): THREE.CanvasTexture {
  const [w, h] = [256, 192];
  return canvas(w * 2, h * 2, (c) => {
    const r = dice(41);
    const ink = "#1f4b5c";
    const page = (x: number, title: string) => {
      c.fillStyle = title;
      c.fillRect(0, 0, w, h);
      c.fillStyle = "#e6f6fa";
      c.fillRect(6, 30, w - 12, h - 36);
      mark(c, 8, 4, 22, "#f7b92e");
      c.fillStyle = "rgba(255,255,255,.75)";
      c.fillRect(38, 11, 70 + x * 30, 8);
      for (let i = 0; i < 3; i++) c.fillRect(w - 20 - i * 16, 10, 10, 10);
    };
    const at = (x: number, y: number, draw: () => void) => {
      c.save();
      c.translate(x * w, y * h);
      c.beginPath();
      c.rect(0, 0, w, h);
      c.clip();
      draw();
      c.restore();
    };
    at(0, 0, () => {
      // The ledger.
      page(0, "#2f7f98");
      for (let row = 0; row < 8; row++) {
        c.fillStyle = row === 0 ? "#8cc3d3" : row % 2 ? "#d2ebf2" : "#e6f6fa";
        c.fillRect(6, 30 + row * 20, w - 12, 20);
        for (let col = 0; col < 5; col++) {
          c.fillStyle = row === 5 && col === 4 ? "#f7a81e" : ink;
          c.globalAlpha = 0.8;
          c.fillRect(16 + col * 48, 37 + row * 20, 14 + r() * 24, 7);
          c.globalAlpha = 1;
        }
      }
    });
    at(1, 0, () => {
      // Eggs by quarter.
      page(1, "#276278");
      for (let i = 0; i < 7; i++) {
        const tall = 26 + i * 11 + r() * 22;
        c.fillStyle = i === 6 ? "#f7a81e" : i % 2 ? "#3d94ad" : "#66b3c8";
        c.fillRect(24 + i * 30, h - 22 - tall, 21, tall);
      }
      c.fillStyle = ink;
      c.fillRect(16, h - 22, w - 32, 3);
      c.fillRect(16, 42, 3, h - 62);
    });
    at(0, 1, () => {
      // A letter to a policyholder.
      page(0, "#3b8fa8");
      c.fillStyle = "#ffffff";
      c.fillRect(48, 38, w - 96, h);
      c.fillStyle = ink;
      c.fillRect(64, 52, 62, 9);
      c.globalAlpha = 0.65;
      for (let i = 0; i < 8; i++) c.fillRect(64, 72 + i * 13, i % 4 === 3 ? 60 : 108 + r() * 20, 5);
      c.globalAlpha = 1;
    });
    at(1, 1, () => {
      // A claim form.
      page(1, "#2a7188");
      for (let i = 0; i < 4; i++) {
        c.fillStyle = ink;
        c.globalAlpha = 0.75;
        c.fillRect(18, 44 + i * 27, 42, 7);
        c.globalAlpha = 1;
        c.strokeStyle = "#5aa5bb";
        c.lineWidth = 3;
        c.strokeRect(74, 38 + i * 27, w - 94, 19);
        c.fillStyle = "#7fbccd";
        c.fillRect(80, 44 + i * 27, 30 + r() * 90, 7);
      }
      c.fillStyle = "#f7a81e";
      c.fillRect(w - 76, h - 34, 56, 20);
    });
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
/** What the wallboard says: three things to know, and what each of them is. */
export function wallboard(): Sign {
  return new Sign(1024, 208, (c, w, h, words) => {
    c.fillStyle = "#12181b";
    c.fillRect(0, 0, w, h);
    c.textAlign = "center";
    for (let i = 0; i < 3; i++) {
      const x = (w * (i + 0.5)) / 3;
      c.fillStyle = "#9fb6bd";
      c.font = "600 38px 'Barlow Semi Condensed'";
      c.fillText(words[i * 2]!, x, 56);
      c.fillStyle = ["#7be08c", "#ffd166", "#8fd3e6"][i]!;
      c.font = "600 104px 'Barlow Semi Condensed'";
      c.fillText(words[i * 2 + 1]!, x, 162, w / 3 - 30);
      if (i) {
        c.fillStyle = "#2c393f";
        c.fillRect((w * i) / 3 - 2, 26, 4, h - 52);
      }
    }
  });
}

export function reserved(): THREE.CanvasTexture {
  return canvas(512, 330, (c, w, h) => {
    c.fillStyle = "#f6f2e6";
    c.fillRect(0, 0, w, h);
    c.fillStyle = "#1c3b48";
    c.fillRect(0, 0, w, 132);
    c.textAlign = "center";
    c.fillStyle = "#ffe6a8";
    c.font = "88px Caprasimo";
    c.fillText("Reserved", w / 2, 96, w - 40);
    c.fillStyle = "#26323d";
    c.font = "600 62px 'Barlow Semi Condensed'";
    c.fillText("The farmer", w / 2, 212);
    c.font = "500 50px 'Barlow Semi Condensed'";
    c.fillText("From 1:00", w / 2, 280);
  });
}

/** The space itself, as painted on the road. `k` is pixels to a unit. */
export function bay(w: number, d: number): THREE.CanvasTexture {
  const k = 72;
  return canvas(Math.round(w * k), Math.round(d * k), (c, cw, ch) => {
    c.strokeStyle = "#e4e2d6";
    c.lineWidth = 11;
    c.beginPath();
    c.moveTo(6, 0);
    c.lineTo(6, ch - 6);
    c.lineTo(cw - 6, ch - 6);
    c.lineTo(cw - 6, 0);
    c.stroke();
    c.fillStyle = "#e4e2d6";
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.font = "600 128px 'Barlow Semi Condensed'";
    c.fillText("RESERVED", cw / 2, ch / 2, cw - 80);
    // A good many tyres have been over it.
    c.globalCompositeOperation = "destination-out";
    for (let i = 0; i < 260; i++) {
      c.globalAlpha = 0.25 + ((i * 37) % 50) / 100;
      c.fillRect((i * 263) % cw, (i * 149) % ch, 4 + ((i * 7) % 22), 2 + (i % 4));
    }
  });
}

/** Under the bronze hen. */
export function plaque(): THREE.CanvasTexture {
  return canvas(512, 268, (c, w, h) => {
    c.fillStyle = "#b98322";
    c.fillRect(0, 0, w, h);
    c.textAlign = "center";
    c.fillStyle = "#33230a";
    c.font = "82px Caprasimo";
    c.fillText("Everybody", w / 2, 118, w - 50);
    c.font = "600 37px 'Barlow Semi Condensed'";
    c.fillText("With the thanks of", w / 2, 178);
    c.fillText("the management", w / 2, 222);
  });
}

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
