// What happens between the scene and the screen, as if a camera had taken it:
// shade where things touch, a background slightly out of focus, a little glow
// round bright things, and the final grade.
//
// The scene is drawn once. Everything here works from that picture and its depth.

import * as THREE from "three";
import { FullScreenQuad } from "three/addons/postprocessing/Pass.js";

const VERTEX = /* glsl */ `
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = vec4(position.xy, 0.0, 1.0);
  }
`;

/** Back from the depth buffer to camera space. The game's camera is off-centre. */
const DEPTH = /* glsl */ `
  uniform sampler2D depth;
  uniform vec4 lens; // projection: x scale, y scale, x shift, y shift
  uniform vec2 range; // near, far
  float viewZ(vec2 uv) {
    float d = texture2D(depth, uv).x;
    return (range.x * range.y) / ((range.y - range.x) * d - range.y);
  }
  vec3 viewAt(vec2 uv, float z) {
    return vec3(-z * (uv * 2.0 - 1.0 + lens.zw) / lens.xy, z);
  }
`;

const NOISE = /* glsl */ `
  float grain(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  }
`;

const SHADE = /* glsl */ `
  varying vec2 vUv;
  uniform vec2 texel;
  uniform float reach;
  uniform float strength;
  ${DEPTH}
  ${NOISE}
  void main() {
    float z = viewZ(vUv);
    if (-z > range.y * 0.7) {
      gl_FragColor = vec4(1.0, z, 0.0, 1.0);
      return;
    }
    vec3 p = viewAt(vUv, z);
    // Take the flatter side of each neighbour pair, so edges keep their own normal.
    vec2 dx = vec2(texel.x, 0.0);
    vec2 dy = vec2(0.0, texel.y);
    float l = viewZ(vUv - dx), r = viewZ(vUv + dx), b = viewZ(vUv - dy), t = viewZ(vUv + dy);
    vec3 h = abs(l - z) < abs(r - z) ? p - viewAt(vUv - dx, l) : viewAt(vUv + dx, r) - p;
    vec3 v = abs(b - z) < abs(t - z) ? p - viewAt(vUv - dy, b) : viewAt(vUv + dy, t) - p;
    vec3 n = normalize(cross(h, v));

    float disc = min(0.12, reach * lens.y * 0.5 / -z);
    float aspect = texel.x / texel.y;
    float turn = grain(gl_FragCoord.xy) * 6.2832;
    float sum = 0.0;
    float r2 = reach * reach;
    for (int i = 0; i < SAMPLES; i++) {
      float k = (float(i) + 0.5) / float(SAMPLES);
      float a = turn + float(i) * 2.399963;
      vec2 at = vUv + vec2(cos(a) * aspect, sin(a)) * disc * k;
      vec3 d = viewAt(at, viewZ(at)) - p;
      float dd = dot(d, d);
      float f = max(r2 - dd, 0.0) / r2;
      sum += f * f * f * max(dot(d, n) - 0.012 - 0.0006 * -z, 0.0) / (dd + 0.012);
    }
    float shade = max(0.0, 1.0 - sum * reach * strength / float(SAMPLES));
    // Nothing touches anything in the distance.
    gl_FragColor = vec4(mix(shade, 1.0, smoothstep(0.35, 0.65, -z / range.y)), z, 0.0, 1.0);
  }
`;

const SMOOTH = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform vec2 along;
  void main() {
    vec2 c = texture2D(map, vUv).xy;
    float sum = c.x;
    float weight = 1.0;
    for (int i = -4; i <= 4; i++) {
      if (i == 0) continue;
      vec2 s = texture2D(map, vUv + along * float(i)).xy;
      float w = exp(-float(i * i) / 9.0) * max(0.0, 1.0 - abs(s.y - c.y) * 2.2);
      sum += s.x * w;
      weight += w;
    }
    gl_FragColor = vec4(sum / weight, c.y, 0.0, 1.0);
  }
`;

/** How far out of focus, 0..1. */
const FOCUS = /* glsl */ `
  uniform vec4 focus; // distance, sharp within, fully soft beyond that by, strength
  float softness(float z) {
    return smoothstep(0.0, 1.0, (abs(-z - focus.x) - focus.y) / focus.z) * focus.w;
  }
`;

const HALF = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform vec2 texel;
  ${DEPTH}
  ${FOCUS}
  void main() {
    vec3 sum = vec3(0.0);
    float weight = 0.0;
    for (int i = 0; i < 4; i++) {
      vec2 at = vUv + (vec2(float(i % 2), float(i / 2)) - 0.5) * texel;
      vec3 c = min(texture2D(map, at).rgb, vec3(8.0));
      float w = 1.0 / (1.0 + max(c.r, max(c.g, c.b)));
      sum += c * w;
      weight += w;
    }
    gl_FragColor = vec4(sum / weight, softness(viewZ(vUv)));
  }
`;

const SOFT = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform vec2 texel;
  uniform float radius;
  ${NOISE}
  void main() {
    vec4 c = texture2D(map, vUv);
    if (c.a < 0.01) {
      gl_FragColor = c;
      return;
    }
    vec3 sum = c.rgb;
    float weight = 1.0;
    float turn = grain(gl_FragCoord.xy) * 6.2832;
    for (int i = 0; i < 22; i++) {
      float k = sqrt((float(i) + 0.5) / 22.0);
      float a = turn + float(i) * 2.399963;
      vec4 s = texture2D(map, vUv + vec2(cos(a), sin(a)) * k * radius * c.a * texel);
      // Sharp things do not smear into the blur behind them.
      float w = smoothstep(0.0, 0.5, s.a);
      sum += s.rgb * w;
      weight += w;
    }
    gl_FragColor = vec4(sum / weight, c.a);
  }
`;

const BRIGHT = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  void main() {
    vec3 c = texture2D(map, vUv).rgb;
    float l = max(c.r, max(c.g, c.b));
    float over = clamp(l - 0.85, 0.0, 0.7);
    gl_FragColor = vec4(c * max(over * over / 1.4, l - 1.2) / max(l, 0.001), 1.0);
  }
`;

const DOWN = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform vec2 texel;
  void main() {
    vec3 c = texture2D(map, vUv).rgb * 4.0;
    c += texture2D(map, vUv + texel).rgb + texture2D(map, vUv - texel).rgb;
    c += texture2D(map, vUv + vec2(texel.x, -texel.y)).rgb + texture2D(map, vUv + vec2(-texel.x, texel.y)).rgb;
    gl_FragColor = vec4(c / 8.0, 1.0);
  }
`;

const UP = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform vec2 texel;
  uniform float gain;
  void main() {
    vec3 c = vec3(0.0);
    for (int i = 0; i < 4; i++) {
      vec2 d = vec2(float(i % 2), float(i / 2)) * 2.0 - 1.0;
      c += texture2D(map, vUv + d * texel * 0.5).rgb * 2.0;
      c += texture2D(map, vUv + (i < 2 ? vec2(d.x, 0.0) : vec2(0.0, d.x)) * texel).rgb;
    }
    gl_FragColor = vec4(c / 12.0 * gain, 1.0);
  }
`;

const FINAL = /* glsl */ `
  varying vec2 vUv;
  uniform sampler2D map;
  uniform sampler2D shade;
  uniform sampler2D soft;
  uniform sampler2D glow;
  uniform vec2 halfTexel;
  uniform float full;
  uniform float glowing;
  uniform vec3 frame; // where the picture is centred, and how dark its corners are
  uniform vec3 dusk; // colour of the shadows
  ${DEPTH}
  ${FOCUS}
  ${NOISE}
  void main() {
    vec4 c = texture2D(map, vUv);
    if (full > 0.5) {
      float z = viewZ(vUv);
      // The shading is half size, so only borrow from pixels on the same surface.
      float sum = 0.0;
      float weight = 0.0001;
      for (int i = 0; i < 4; i++) {
        vec2 s = texture2D(shade, vUv + (vec2(float(i % 2), float(i / 2)) - 0.5) * halfTexel).xy;
        float w = 1.0 / (0.02 + abs(s.y - z));
        sum += s.x * w;
        weight += w;
      }
      float k = sum / weight;
      float lit = dot(c.rgb, vec3(0.3, 0.59, 0.11));
      k = mix(k, 1.0, smoothstep(0.7, 2.0, lit) * 0.5);
      c.rgb *= mix(dusk, vec3(1.0), k);
      vec4 s = texture2D(soft, vUv);
      c.rgb = mix(c.rgb, s.rgb, smoothstep(0.02, 0.35, softness(z)));
      c.rgb += texture2D(glow, vUv).rgb * glowing;
    }
    vec2 out2 = (vUv - frame.xy) * vec2(1.0, 0.9);
    c.rgb *= 1.0 - frame.z * smoothstep(0.12, 0.62, dot(out2, out2));
    gl_FragColor = vec4(c.rgb, 1.0);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>

    // The grade: a little more contrast and colour, cool shadows, warm lights.
    vec3 g = clamp(gl_FragColor.rgb, 0.0, 1.0);
    g = mix(g, g * g * (3.0 - 2.0 * g), 0.22);
    float l = dot(g, vec3(0.3, 0.59, 0.11));
    g = mix(vec3(l), g, 1.13);
    g += mix(vec3(-0.012, 0.0, 0.016), vec3(0.014, 0.004, -0.016), smoothstep(0.15, 0.85, l));
    gl_FragColor.rgb = g + (grain(gl_FragCoord.xy) - 0.5) / 255.0;
  }
`;

type Uniforms = Record<string, THREE.IUniform>;

function pass(fragmentShader: string, uniforms: Uniforms, defines: Record<string, string | number> = {}): FullScreenQuad {
  return new FullScreenQuad(new THREE.ShaderMaterial({ vertexShader: VERTEX, fragmentShader, uniforms, defines, depthTest: false, depthWrite: false }));
}

function target(options: THREE.RenderTargetOptions = {}): THREE.WebGLRenderTarget {
  return new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType, depthBuffer: false, ...options });
}

const GLOW_STEPS = 4;

export class Lens {
  /** Off, it only grades. For machines that cannot keep up. */
  full = true;
  /** Distance to the subject, how much either side is sharp, and how soon the rest is not. */
  readonly focus = new THREE.Vector4(40, 12, 30, 1);
  /** The middle of what the HUD leaves free, 0..1 from the bottom left, and the vignette. */
  readonly frame = new THREE.Vector3(0.5, 0.5, 0.3);
  readonly dusk = new THREE.Color(0.1, 0.13, 0.2);
  glowing = 0.5;

  private renderer: THREE.WebGLRenderer;
  private picture = target({ samples: 4, depthBuffer: true, depthTexture: new THREE.DepthTexture(1, 1, THREE.UnsignedIntType) });
  private shade = [0, 1].map(() => target({ format: THREE.RGFormat, magFilter: THREE.NearestFilter, minFilter: THREE.NearestFilter }));
  private half = target();
  private soft = target();
  private glow = Array.from({ length: GLOW_STEPS }, () => target());
  private camera = { depth: { value: this.picture.depthTexture }, lens: { value: new THREE.Vector4() }, range: { value: new THREE.Vector2() } };
  private texel = { value: new THREE.Vector2() };
  private halfTexel = { value: new THREE.Vector2() };

  private shading = pass(SHADE, { ...this.camera, texel: this.halfTexel, reach: { value: 1.15 }, strength: { value: 2.6 } }, { SAMPLES: 16 });
  private smoothing = pass(SMOOTH, { map: { value: null }, along: { value: new THREE.Vector2() } });
  private halving = pass(HALF, { ...this.camera, map: { value: this.picture.texture }, texel: this.texel, focus: { value: this.focus } });
  private softening = pass(SOFT, { map: { value: this.half.texture }, texel: this.halfTexel, radius: { value: 6 } });
  private bright = pass(BRIGHT, { map: { value: this.half.texture } });
  private down = pass(DOWN, { map: { value: null }, texel: { value: new THREE.Vector2() } });
  private up = pass(UP, { map: { value: null }, texel: { value: new THREE.Vector2() }, gain: { value: 1 } });
  private final = pass(FINAL, {
    ...this.camera,
    map: { value: this.picture.texture },
    shade: { value: this.shade[0]!.texture },
    soft: { value: this.soft.texture },
    glow: { value: this.glow[0]!.texture },
    halfTexel: this.halfTexel,
    focus: { value: this.focus },
    full: { value: 1 },
    glowing: { value: 0 },
    frame: { value: this.frame },
    dusk: { value: this.dusk },
  });

  constructor(renderer: THREE.WebGLRenderer) {
    this.renderer = renderer;
    const m = this.up.material as THREE.ShaderMaterial;
    m.blending = THREE.CustomBlending;
    m.blendSrc = m.blendDst = THREE.OneFactor;
    m.transparent = true;
    (this.final.material as THREE.ShaderMaterial).toneMapped = true;
  }

  setSize(w: number, h: number): void {
    this.picture.setSize(w, h);
    const [hw, hh] = [Math.max(1, w >> 1), Math.max(1, h >> 1)];
    for (const t of [...this.shade, this.half, this.soft]) t.setSize(hw, hh);
    this.glow.forEach((t, i) => t.setSize(Math.max(1, hw >> (i + 1)), Math.max(1, hh >> (i + 1))));
    this.texel.value.set(1 / w, 1 / h);
    this.halfTexel.value.set(1 / hw, 1 / hh);
    // The same blur whatever the size of the screen.
    this.set(this.softening, "radius", hh * 0.014);
  }

  /** Build the materials the way they will be drawn. */
  compile(scene: THREE.Scene, camera: THREE.Camera): void {
    this.renderer.setRenderTarget(this.picture);
    this.renderer.compile(scene, camera);
    this.renderer.setRenderTarget(null);
  }

  render(scene: THREE.Scene, camera: THREE.PerspectiveCamera): void {
    const e = camera.projectionMatrix.elements;
    this.camera.lens.value.set(e[0]!, e[5]!, e[8]!, e[9]!);
    this.camera.range.value.set(camera.near, camera.far);
    this.draw(null, this.picture, () => this.renderer.render(scene, camera));

    if (this.full) {
      this.draw(this.shading, this.shade[0]!);
      for (const [from, to, x, y] of [[0, 1, 1, 0], [1, 0, 0, 1]] as const) {
        this.set(this.smoothing, "map", this.shade[from]!.texture);
        this.uniform<THREE.Vector2>(this.smoothing, "along").set(x * this.halfTexel.value.x, y * this.halfTexel.value.y);
        this.draw(this.smoothing, this.shade[to]!);
      }
      this.draw(this.halving, this.half);
      this.draw(this.softening, this.soft);
      this.draw(this.bright, this.glow[0]!);
      for (let i = 1; i < GLOW_STEPS; i++) this.step(this.down, this.glow[i - 1]!, this.glow[i]!);
      for (let i = GLOW_STEPS - 1; i > 0; i--) this.step(this.up, this.glow[i]!, this.glow[i - 1]!);
    }
    this.set(this.final, "full", this.full ? 1 : 0);
    this.set(this.final, "glowing", this.glowing);
    this.draw(this.final, null);
  }

  private step(quad: FullScreenQuad, from: THREE.WebGLRenderTarget, to: THREE.WebGLRenderTarget): void {
    this.set(quad, "map", from.texture);
    this.uniform<THREE.Vector2>(quad, "texel").set(1 / from.width, 1 / from.height);
    this.draw(quad, to, undefined, quad === this.up);
  }

  private draw(quad: FullScreenQuad | null, to: THREE.WebGLRenderTarget | null, run?: () => void, keep = false): void {
    const { renderer } = this;
    renderer.setRenderTarget(to);
    const was = renderer.autoClear;
    renderer.autoClear = !keep && quad === null;
    if (run) run();
    else quad!.render(renderer);
    renderer.autoClear = was;
  }

  private uniform<T>(quad: FullScreenQuad, name: string): T {
    return (quad.material as THREE.ShaderMaterial).uniforms[name]!.value as T;
  }

  private set(quad: FullScreenQuad, name: string, value: unknown): void {
    (quad.material as THREE.ShaderMaterial).uniforms[name]!.value = value;
  }
}
