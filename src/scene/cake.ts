// Somebody's birthday. The only thing in the office that nobody ordered.

import * as THREE from "three";

const CANDLES = 5;

export class Cake {
  readonly root = new THREE.Group();
  private flames: THREE.Mesh[] = [];
  private age = 0;
  /** Seconds it is still there for. */
  private left = 0;

  constructor() {
    const icing = new THREE.MeshStandardMaterial({ color: "#fbf6ea", roughness: 0.55 });
    const sponge = new THREE.MeshStandardMaterial({ color: "#e9b85a", roughness: 0.9 });
    const board = new THREE.MeshStandardMaterial({ color: "#9fb2ba", roughness: 0.35, metalness: 0.5 });
    const wax = new THREE.MeshStandardMaterial({ color: "#8fb6c4", roughness: 0.6 });
    const fire = new THREE.MeshBasicMaterial({ color: "#ffd166", toneMapped: false });
    const add = (g: THREE.BufferGeometry, m: THREE.Material, y: number, x = 0, z = 0) => {
      const mesh = new THREE.Mesh(g, m);
      mesh.position.set(x, y, z);
      mesh.castShadow = m !== fire;
      this.root.add(mesh);
      return mesh;
    };
    add(new THREE.CylinderGeometry(0.33, 0.33, 0.025, 28), board, 0.012);
    add(new THREE.CylinderGeometry(0.265, 0.265, 0.17, 28), sponge, 0.11);
    // Rounded at the edge, and thick enough to be worth stopping for.
    const top = new THREE.LatheGeometry([[0.27, -0.045], [0.283, -0.03], [0.283, 0.03], [0.262, 0.062], [0.22, 0.075], [0, 0.075]].map(([x, y]) => new THREE.Vector2(x, y)), 28);
    add(top, icing, 0.2);
    const bead = new THREE.SphereGeometry(0.034, 8, 6);
    for (let i = 0; i < 16; i++) {
      const a = (i / 16) * Math.PI * 2;
      add(bead, icing, 0.045, Math.cos(a) * 0.27, Math.sin(a) * 0.27);
    }
    for (let i = 0; i < CANDLES; i++) {
      const a = (i / CANDLES) * Math.PI * 2 + 0.3;
      const [x, z] = [Math.cos(a) * 0.15, Math.sin(a) * 0.15];
      add(new THREE.CylinderGeometry(0.014, 0.014, 0.13, 6), wax, 0.33, x, z);
      const flame = add(new THREE.SphereGeometry(0.024, 8, 6), fire, 0.425, x, z);
      flame.scale.set(1, 1.9, 1);
      this.flames.push(flame);
    }
    this.root.visible = false;
  }

  bring(at: THREE.Vector3, seconds: number): void {
    this.root.position.copy(at);
    this.root.visible = true;
    this.age = 0;
    this.left = seconds;
  }

  clear(): void {
    this.root.visible = false;
    this.left = 0;
  }

  update(dt: number): void {
    if (this.left <= 0) return;
    this.left -= dt;
    this.age += dt;
    this.root.visible = this.left > 0;
    const t = Math.min(1, this.age / 0.35);
    // Set down, and later there is less and less of it.
    const gone = Math.min(1, Math.max(0, 1.2 - this.left) / 1.2);
    this.root.scale.setScalar(Math.max(0.01, (1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2) * (1 - gone)));
    // She blows them out before anybody gets a slice.
    const lit = this.age < 3.2;
    this.flames.forEach((flame, i) => {
      flame.visible = lit;
      flame.scale.y = 1.9 + Math.sin(this.age * 17 + i * 2.1) * 0.35;
    });
  }
}
