import * as THREE from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";

/** The four finishes named in blender/shapes.py. */
export const FINISH = {
  paint: new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.86 }),
  gloss: new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.38, metalness: 0.02 }),
  glow: new THREE.MeshBasicMaterial({ vertexColors: true }),
  glass: new THREE.MeshStandardMaterial({ vertexColors: true, transparent: true, opacity: 0.24, roughness: 0.08, depthWrite: false }),
} as const;

interface Piece {
  geometry: THREE.BufferGeometry;
  material: THREE.Material;
}

function blocksLight(p: Piece): boolean {
  return p.material !== FINISH.glow && p.material !== FINISH.glass;
}

/** Models from public/models/kit.glb, looked up by their Blender object name. */
export class Kit {
  private parts = new Map<string, { pieces: Piece[]; pivot: THREE.Vector3 }>();

  static async load(url: string): Promise<Kit> {
    const kit = new Kit();
    const gltf = await new GLTFLoader().loadAsync(url);
    for (const node of gltf.scene.children) {
      const pieces: Piece[] = [];
      node.traverse((o) => {
        if (!(o instanceof THREE.Mesh)) return;
        const finish = (o.material as THREE.Material).name as keyof typeof FINISH;
        pieces.push({ geometry: o.geometry, material: FINISH[finish] ?? FINISH.paint });
      });
      kit.parts.set(node.name, { pieces, pivot: node.position.clone() });
    }
    return kit;
  }

  part(name: string): { pieces: Piece[]; pivot: THREE.Vector3 } {
    const part = this.parts.get(name);
    if (!part) throw new Error(`kit.glb has no "${name}". Run: npm run models`);
    return part;
  }

  /** A stand-alone copy, placed at its pivot. */
  make(name: string, shadows = true): THREE.Group {
    const { pieces, pivot } = this.part(name);
    const group = new THREE.Group();
    group.name = name;
    group.position.copy(pivot);
    for (const p of pieces) {
      const mesh = new THREE.Mesh(p.geometry, p.material);
      mesh.castShadow = shadows && blocksLight(p);
      mesh.receiveShadow = shadows;
      group.add(mesh);
    }
    return group;
  }

  batch(name: string, max: number, options: { cast?: boolean; receive?: boolean } = {}): Batch {
    return new Batch(this.part(name).pieces, max, options);
  }
}

const NO_TINT = new THREE.Color(1, 1, 1);

/** Many copies of one model in a draw call or two, refilled whenever they move. */
export class Batch extends THREE.Group {
  private meshes: THREE.InstancedMesh[];
  private n = 0;
  private max: number;

  constructor(pieces: Piece[], max: number, { cast = true, receive = true } = {}) {
    super();
    this.max = max;
    this.meshes = pieces.map((p) => {
      const mesh = new THREE.InstancedMesh(p.geometry, p.material, max);
      mesh.count = 0;
      mesh.castShadow = cast && blocksLight(p);
      mesh.receiveShadow = receive;
      mesh.frustumCulled = false;
      mesh.setColorAt(0, NO_TINT);
      this.add(mesh);
      return mesh;
    });
  }

  begin(): this {
    this.n = 0;
    return this;
  }

  push(matrix: THREE.Matrix4, color: THREE.Color = NO_TINT): void {
    if (this.n >= this.max) return;
    for (const mesh of this.meshes) {
      mesh.setMatrixAt(this.n, matrix);
      mesh.setColorAt(this.n, color);
    }
    this.n++;
  }

  end(): void {
    for (const mesh of this.meshes) {
      mesh.count = this.n;
      mesh.instanceMatrix.needsUpdate = true;
      if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
    }
  }
}

const M = new THREE.Matrix4();
const Q = new THREE.Quaternion();
const E = new THREE.Euler();
const P = new THREE.Vector3();
const S = new THREE.Vector3();

/** Scratch matrix from position, turn about Y, and scale. Copy it if you keep it. */
export function place(x: number, y: number, z: number, yaw = 0, scale = 1, pitch = 0, roll = 0): THREE.Matrix4 {
  return M.compose(P.set(x, y, z), Q.setFromEuler(E.set(pitch, yaw, roll, "YXZ")), S.setScalar(scale));
}
