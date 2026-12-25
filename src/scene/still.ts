// A hen who is not going anywhere: the same parts and the same face as the ones
// that move. The shop's pictures use her, and so does the sculptor.

import * as THREE from "three";
import { Face } from "./faces.ts";
import type { Kit } from "./kit.ts";

const HEN = ["hen_body", "hen_head", "hen_wing_l", "hen_wing_r", "hen_face", "hen_leg_l", "hen_leg_r"] as const;

export function still(kit: Kit, extras: readonly string[] = [], shadows = false): THREE.Group {
  const hen = new THREE.Group().add(...[...HEN, ...extras].map((name) => kit.make(name, shadows)));
  // The eyes and beak are set in the same way as on the others.
  const neck = kit.part("hen_head").pivot;
  const at = (name: string) => kit.part(name).pivot.clone().sub(neck);
  const face = new Face();
  const head = new THREE.Matrix4().setPosition(neck);
  const set = (name: string) => (m: THREE.Matrix4) => {
    const part = kit.make(name, shadows);
    m.decompose(part.position, part.quaternion, part.scale);
    hen.add(part);
  };
  face.eyes(head, at("hen_eye"), set("hen_eye"), set("hen_lid"));
  set("hen_jaw")(face.jaw(head, at("hen_jaw")));
  return hen;
}
