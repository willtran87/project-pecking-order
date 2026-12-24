// Takes small pictures of everything in the shop, from the same models as the
// game. `npm run pictures` opens this in a browser and saves what it sends back.

import "@fontsource/caprasimo";
import "@fontsource/barlow-semi-condensed/600.css";
import * as THREE from "three";
import { Face } from "../../src/scene/faces.ts";
import { WHEELS, WHEEL_RADIUS } from "../../src/scene/farmer.ts";
import { HEN_COLORS, WEARS, hatted } from "../../src/scene/flock.ts";
import { FINISH, Kit } from "../../src/scene/kit.ts";
import { picture } from "../../src/scene/office.ts";
import { posterArt, starArt } from "../../src/scene/paint.ts";
import { ASSETS } from "../../src/sim/balance.ts";

const SIZE = 176;

async function take(): Promise<Record<string, string>> {
  const [kit] = await Promise.all([
    Kit.load("/models/kit.glb"),
    document.fonts.load("40px Caprasimo"),
    document.fonts.load("600 40px 'Barlow Semi Condensed'"),
  ]);
  const renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
  renderer.setSize(SIZE, SIZE);
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  const scene = new THREE.Scene();
  const sun = new THREE.DirectionalLight("#fff4e0", 4.2);
  sun.position.set(3, 5, 5);
  scene.add(sun, new THREE.HemisphereLight("#ffffff", "#cbd6db", 3.4));
  const camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 50);
  const box = new THREE.Box3();
  const taken: Record<string, string> = {};

  const shoot = (key: string, group: THREE.Object3D) => {
    scene.add(group);
    box.setFromObject(group);
    const c = box.getCenter(new THREE.Vector3());
    const r = box.getSize(new THREE.Vector3()).length() / 2;
    camera.position.set(c.x + 6, c.y + 5, c.z + 9);
    camera.lookAt(c);
    camera.left = camera.bottom = -r * 0.84;
    camera.right = camera.top = r * 0.84;
    camera.updateProjectionMatrix();
    renderer.render(scene, camera);
    taken[key] = renderer.domElement.toDataURL("image/webp", 0.92);
    scene.remove(group);
  };
  const group = (...names: string[]) => new THREE.Group().add(...names.map((name) => kit.make(name, false)));
  const repaint = (part: THREE.Object3D, finish: THREE.MeshStandardMaterial, color: string) => {
    const material = finish.clone();
    material.color.set(color);
    for (const child of part.children) (child as THREE.Mesh).material = material;
  };
  const bird = (color: string, ...extras: string[]) => {
    const hen = group("hen_body", "hen_head", "hen_wing_l", "hen_wing_r", "hen_face", "hen_leg_l", "hen_leg_r", ...extras);
    // The eyes and beak are set in the same way as the game does it.
    const neck = kit.part("hen_head").pivot;
    const at = (name: string) => kit.part(name).pivot.clone().sub(neck);
    const face = new Face();
    const head = new THREE.Matrix4().setPosition(neck);
    const set = (name: string) => (m: THREE.Matrix4) => {
      const part = kit.make(name, false);
      m.decompose(part.position, part.quaternion, part.scale);
      hen.add(part);
    };
    face.eyes(head, at("hen_eye"), set("hen_eye"), set("hen_lid"));
    set("hen_jaw")(face.jaw(head, at("hen_jaw")));
    for (const part of hen.children) if (/body|head|wing|lid/.test(part.name)) repaint(part, FINISH.paint, color);
    return hen;
  };

  // The newest hen has no comb yet, and there is no room for one under a hat.
  for (const [rank, extras] of WEARS.entries()) shoot(`rank-${rank}`, bird(HEN_COLORS[rank]!, ...(rank === 0 || hatted(rank) ? [] : ["hen_comb"]), ...extras));
  shoot("rooster", bird("#93401f", "hen_comb", "acc_tie", "rooster_tail", "rooster_cape"));
  // What can be seen of him from up here is mostly hat.
  shoot("farmer", group(...["body", "trim", "head", "brow_l", "brow_r", "tache", "arm_l", "arm_r", "leg_l", "leg_r"].map((part) => `farmer_${part}`)));
  const golden = group("egg");
  repaint(golden.children[0]!, FINISH.gloss, "#ffc02e");
  shoot("golden", golden);
  shoot("lease", group("desk", "monitor", "chair", "nest"));
  const pass = bird(HEN_COLORS[0], "acc_lanyard");
  pass.rotation.y = -2.2;
  shoot("pass", pass);
  shoot("manager", group("manager_bell"));
  shoot("move", group("files"));
  const truck = group("truck", "truck_lights");
  for (const [x, z] of WHEELS) {
    const wheel = kit.make("truck_wheel", false);
    wheel.position.set(x, WHEEL_RADIUS, z);
    truck.add(wheel);
  }
  truck.rotation.y = -0.5;
  shoot("truck", truck);
  for (const { id } of ASSETS) {
    const asset = group(`asset_${id}`);
    if (id === "poster") asset.add(picture(posterArt(), 1.42, 1.76, 0, 1.75, 0.062));
    if (id === "wall") asset.add(picture(starArt("You?", "#fbf6ea"), 0.72, 0.9, 0, 1.56, 0.075));
    if (id === "phone") asset.add(kit.make("phone_base", false), kit.make("phone_handset", false));
    if (id === "mainframe") asset.add(kit.make("mainframe_lights", false));
    shoot(id, asset);
  }
  return taken;
}

async function send(body: unknown): Promise<void> {
  await fetch("/taken", { method: "POST", body: JSON.stringify(body) });
  document.body.append("Done. You can close this.");
}

take().then(send, (error: unknown) => send({ error: String(error) }));
