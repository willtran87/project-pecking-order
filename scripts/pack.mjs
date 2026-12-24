// Makes kit.glb quick to download. Blender writes every number out in full, in no
// particular order, and that does not compress. This rounds each one to more than
// anyone can see and puts the points in the order they are drawn.
//
// The result is an ordinary .glb (with KHR_mesh_quantization, for the normals),
// so nothing has to be unpacked in the game.

const FLOAT = 5126;
const BYTE = 5120;
const USHORT = 5123;
const UINT = 5125;
const ARRAY = 34962;
const INDICES = 34963;
/** A quarter of a millimetre. */
const PLACES = 4096;
/** Steps of brightness, as seen: more than there are between two shades of a feather. */
const SHADES = 127;

const seen = (x) => (x <= 0.0031308 ? x * 12.92 : 1.055 * x ** (1 / 2.4) - 0.055);
const stored = (x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4);
const clamp = (x) => Math.min(1, Math.max(0, x));

function open(glb) {
  const length = glb.readUInt32LE(12);
  return { json: JSON.parse(glb.subarray(20, 20 + length).toString("utf8")), bin: glb.subarray(28 + length) };
}

/** Numbers in an accessor, `size` to an item. */
function read({ json, bin }, index, size) {
  const a = json.accessors[index];
  const view = json.bufferViews[a.bufferView];
  const start = (view.byteOffset ?? 0) + (a.byteOffset ?? 0);
  const at = { [FLOAT]: [4, "readFloatLE"], [USHORT]: [2, "readUInt16LE"], [UINT]: [4, "readUInt32LE"] }[a.componentType];
  if (!at || (view.byteStride && view.byteStride !== at[0] * size)) throw new Error(`pack: did not expect accessor ${index} to look like that`);
  return Array.from({ length: a.count * size }, (_, i) => bin[at[1]](start + i * at[0]));
}

export function pack(glb) {
  const from = open(glb);
  const { json } = from;
  const accessors = [];
  const chunks = { position: [], normal: [], color: [], index: [] };
  const used = { position: 0, normal: 0, color: 0, index: 0 };
  const VIEWS = ["position", "normal", "color", "index"];
  const put = (kind, bytes, accessor) => {
    accessors.push({ bufferView: VIEWS.indexOf(kind), byteOffset: used[kind], ...accessor });
    const room = Buffer.alloc((4 - (bytes.length % 4)) % 4);
    chunks[kind].push(bytes, room);
    used[kind] += bytes.length + room.length;
    return accessors.length - 1;
  };

  for (const mesh of json.meshes) {
    for (const piece of mesh.primitives) {
      const { POSITION, NORMAL, COLOR_0, ...rest } = piece.attributes;
      if (Object.keys(rest).length || COLOR_0 === undefined) throw new Error(`pack: ${mesh.name} has ${Object.keys(piece.attributes)}`);
      const old = { index: read(from, piece.indices, 1), position: read(from, POSITION, 3), normal: read(from, NORMAL, 3), color: read(from, COLOR_0, 3) };
      const order = new Map();
      const index = old.index.map((i) => {
        if (!order.has(i)) order.set(i, order.size);
        return order.get(i);
      });
      const count = order.size;
      const wide = count > 65535;
      const position = Buffer.alloc(count * 12);
      const normal = Buffer.alloc(count * 4);
      const color = Buffer.alloc(count * 8);
      const min = [Infinity, Infinity, Infinity];
      const max = [-Infinity, -Infinity, -Infinity];
      for (const [was, now] of order) {
        for (let c = 0; c < 3; c++) {
          const p = Math.round(old.position[was * 3 + c] * PLACES) / PLACES + 0;
          position.writeFloatLE(p, now * 12 + c * 4);
          min[c] = Math.min(min[c], p);
          max[c] = Math.max(max[c], p);
          normal.writeInt8(Math.round(old.normal[was * 3 + c] * 63) * 2, now * 4 + c);
          const shade = Math.round(seen(clamp(old.color[was * 3 + c])) * SHADES) / SHADES;
          color.writeUInt16LE(Math.round(stored(shade) * 65535), now * 8 + c * 2);
        }
      }
      const order16 = Buffer.alloc(index.length * (wide ? 4 : 2));
      index.forEach((i, k) => (wide ? order16.writeUInt32LE(i, k * 4) : order16.writeUInt16LE(i, k * 2)));
      piece.attributes = {
        POSITION: put("position", position, { componentType: FLOAT, count, type: "VEC3", min, max }),
        NORMAL: put("normal", normal, { componentType: BYTE, normalized: true, count, type: "VEC3" }),
        COLOR_0: put("color", color, { componentType: USHORT, normalized: true, count, type: "VEC3" }),
      };
      piece.indices = put("index", order16, { componentType: wide ? UINT : USHORT, count: index.length, type: "SCALAR" });
    }
  }

  const stride = { position: 12, normal: 4, color: 8 };
  let byteOffset = 0;
  json.bufferViews = VIEWS.map((kind) => {
    const view = { buffer: 0, byteOffset, byteLength: used[kind], ...(stride[kind] && { byteStride: stride[kind] }), target: kind === "index" ? INDICES : ARRAY };
    byteOffset += used[kind];
    return view;
  });
  json.accessors = accessors;
  json.buffers = [{ byteLength: byteOffset }];
  for (const list of ["extensionsUsed", "extensionsRequired"]) json[list] = [...new Set([...(json[list] ?? []), "KHR_mesh_quantization"])];

  const text = Buffer.from(JSON.stringify(json), "utf8");
  const head = Buffer.concat([text, Buffer.alloc((4 - (text.length % 4)) % 4, " ")]);
  const body = Buffer.concat(VIEWS.flatMap((kind) => chunks[kind]));
  const u32 = (...n) => Buffer.from(Uint32Array.from(n).buffer);
  return Buffer.concat([u32(0x46546c67, 2, 28 + head.length + body.length, head.length, 0x4e4f534a), head, u32(body.length, 0x004e4942), body]);
}
