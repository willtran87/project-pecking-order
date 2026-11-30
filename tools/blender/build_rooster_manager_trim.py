"""Deterministically build the sculpted Rooster Manager trim kit (glTF).

Exports `assets/models/rooster_manager_trim.glb` containing four clean meshes
designed in Godot/character coordinates (+Z forward in Godot = -Y forward in Blender):
  - RoosterSickleTailMesh (mounts to TailFeatherPivot)
  - RoosterHackleCapeMesh (mounts to BodyPivot)
  - RoosterWaistcoatMesh  (mounts to BodyPivot)
  - RoosterClipboardMesh  (mounts to RoosterManager clipboard socket)
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
from mathutils import Vector

PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_PATH = PROJECT_ROOT / "assets" / "models" / "rooster_manager_trim.glb"


def clean_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.materials, bpy.data.curves):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def make_mat(name: str, color: tuple[float, float, float, float], roughness: float, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


def join_into(parts: list[bpy.types.Object], name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    obj.select_set(False)
    return obj


def curved_sickle_plume(
    name: str,
    start: Vector,
    arch: Vector,
    tip: Vector,
    max_width: float,
    thickness: float,
    roll_rad: float,
    mat: bpy.types.Material,
) -> bpy.types.Object:
    """Build a gracefully arched, keeled rooster sickle feather along a quadratic Bezier."""
    steps = 12
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    # Cross-section per station: 4 vertices (left edge, top keel, right edge, bottom keel)
    for i in range(steps + 1):
        t = i / steps
        inv = 1.0 - t
        pos = (inv * inv) * start + (2.0 * inv * t) * arch + (t * t) * tip
        tangent = (2.0 * inv * (arch - start) + 2.0 * t * (tip - arch)).normalized()
        side_ref = Vector((math.cos(roll_rad), math.sin(roll_rad) * 0.25, math.sin(roll_rad)))
        side = tangent.cross(Vector((0.0, 1.0, 0.0)))
        if side.length < 0.001:
            side = Vector((1.0, 0.0, 0.0))
        side = side.normalized()
        normal = side.cross(tangent).normalized()
        # Rotate cross-section by roll_rad around tangent
        cs_side = side * math.cos(roll_rad) + normal * math.sin(roll_rad)
        cs_norm = -side * math.sin(roll_rad) + normal * math.cos(roll_rad)
        envelope = math.sin(min(1.0, t * 1.12) * math.pi) ** 0.68
        if t < 0.12:
            envelope = max(envelope, 0.28)
        w = max(0.006, max_width * envelope * (1.0 - 0.55 * (t ** 2.4)))
        th = max(0.003, thickness * (1.0 - 0.65 * t))
        vertices.extend([
            tuple(pos - cs_side * w),
            tuple(pos + cs_norm * th),
            tuple(pos + cs_side * w),
            tuple(pos - cs_norm * (th * 0.7)),
        ])
    for i in range(steps):
        base = i * 4
        nxt = (i + 1) * 4
        for k in range(4):
            k2 = (k + 1) % 4
            faces.append((base + k, base + k2, nxt + k2, nxt + k))
    faces.append((3, 2, 1, 0))
    last = steps * 4
    faces.append((last, last + 1, last + 2, last + 3))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def build_sickle_tail(emerald: bpy.types.Material, bronze: bpy.types.Material) -> bpy.types.Object:
    # Local to TailFeatherPivot (in Blender coords: +Y is rear of chicken, +Z is up).
    specs = [
        ("MainSickleC", Vector((0.0, 0.06, 0.05)), Vector((0.0, 0.34, 0.54)), Vector((0.0, 0.66, 0.16)), 0.095, 0.022, 0.0, emerald),
        ("HighSickleC", Vector((0.0, 0.04, 0.08)), Vector((0.0, 0.26, 0.64)), Vector((0.0, 0.54, 0.34)), 0.082, 0.020, 0.0, emerald),
        ("MainSickleL", Vector((-0.05, 0.06, 0.04)), Vector((-0.16, 0.32, 0.48)), Vector((-0.24, 0.60, 0.12)), 0.082, 0.019, -0.28, emerald),
        ("MainSickleR", Vector((0.05, 0.06, 0.04)), Vector((0.16, 0.32, 0.48)), Vector((0.24, 0.60, 0.12)), 0.082, 0.019, 0.28, emerald),
        ("OuterSickleL", Vector((-0.09, 0.05, 0.02)), Vector((-0.24, 0.28, 0.36)), Vector((-0.32, 0.50, 0.06)), 0.070, 0.016, -0.46, emerald),
        ("OuterSickleR", Vector((0.09, 0.05, 0.02)), Vector((0.24, 0.28, 0.36)), Vector((0.32, 0.50, 0.06)), 0.070, 0.016, 0.46, emerald),
        ("SaddleCovertC", Vector((0.0, 0.02, 0.04)), Vector((0.0, 0.18, 0.28)), Vector((0.0, 0.34, 0.16)), 0.105, 0.022, 0.0, bronze),
        ("SaddleCovertL", Vector((-0.07, 0.02, 0.03)), Vector((-0.14, 0.17, 0.24)), Vector((-0.19, 0.31, 0.12)), 0.085, 0.018, -0.25, bronze),
        ("SaddleCovertR", Vector((0.07, 0.02, 0.03)), Vector((0.14, 0.17, 0.24)), Vector((0.19, 0.31, 0.12)), 0.085, 0.018, 0.25, bronze),
    ]
    plumes = [curved_sickle_plume(*spec) for spec in specs]
    return join_into(plumes, "RoosterSickleTailMesh")


def build_hackle_cape(copper: bpy.types.Material, gold: bpy.types.Material) -> bpy.types.Object:
    # Scalloped rooster neck-hackle collar in BodyPivot coordinates.
    parts: list[bpy.types.Object] = []
    count = 12
    for i in range(count):
        frac = i / count
        angle = math.tau * frac
        # Leave front throat clear for the executive bow tie (front is -Y -> angle ~ -pi/2)
        if math.sin(angle) < -0.58:
            continue
        rx, ry = 0.285, 0.295
        start = Vector((rx * math.cos(angle), ry * math.sin(angle) - 0.03, 1.24))
        out = Vector((math.cos(angle), math.sin(angle), 0.0))
        arch = start + out * 0.065 + Vector((0.0, 0.0, -0.09))
        tip = start + out * 0.095 + Vector((0.0, 0.0, -0.23))
        mat = gold if i % 2 == 0 else copper
        parts.append(curved_sickle_plume(f"Hackle_{i}", start, arch, tip, 0.062, 0.016, 0.0, mat))
    return join_into(parts, "RoosterHackleCapeMesh")


def beveled_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], mat: bpy.types.Material, bevel: float = 0.010, rot: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = bevel
    mod.segments = 3
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return obj


def build_waistcoat(navy: bpy.types.Material, trim: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    # Curved waistcoat front wrapping around BreastMass (front is -Y in Blender).
    parts: list[bpy.types.Object] = []
    for side in (-1.0, 1.0):
        panel = beveled_box(
            f"VestPanel_{side}",
            (side * 0.145, -0.515, 0.805),
            (0.215, 0.065, 0.430),
            navy,
            0.018,
            (0.06, 0.0, side * -0.18),
        )
        lapel = beveled_box(
            f"VestLapel_{side}",
            (side * 0.095, -0.548, 0.935),
            (0.075, 0.028, 0.245),
            trim,
            0.008,
            (0.05, side * -0.28, side * -0.12),
        )
        welt = beveled_box(
            f"VestPocketWelt_{side}",
            (side * 0.175, -0.548, 0.705),
            (0.105, 0.024, 0.026),
            trim,
            0.005,
            (0.0, 0.0, side * -0.18),
        )
        parts.extend([panel, lapel, welt])
    for idx, z in enumerate((0.665, 0.755, 0.845)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, location=(0.0, -0.562, z))
        btn = bpy.context.object
        btn.scale = (0.024, 0.014, 0.024)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        btn.data.materials.append(brass)
        parts.append(btn)
    # Catenary pocket-watch chain from center button to right pocket welt
    chain_pts = 7
    for i in range(chain_pts):
        t = i / (chain_pts - 1)
        x = 0.015 + t * 0.165
        z = 0.755 * (1.0 - t) + 0.710 * t - math.sin(t * math.pi) * 0.048
        y = -0.564 + abs(x) * 0.05
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, location=(x, y, z))
        link = bpy.context.object
        link.scale = (0.014, 0.010, 0.011)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        link.data.materials.append(brass)
        parts.append(link)
    return join_into(parts, "RoosterWaistcoatMesh")


def build_clipboard(walnut: bpy.types.Material, paper: bpy.types.Material, brass: bpy.types.Material, crimson: bpy.types.Material) -> bpy.types.Object:
    # Centered at origin (Godot parent node positions & tilts it).
    parts = [
        beveled_box("Board", (0.0, 0.0, 0.0), (0.38, 0.042, 0.50), walnut, 0.014),
        beveled_box("SheetBack", (0.008, -0.026, -0.01), (0.31, 0.012, 0.41), paper, 0.003, (0.0, 0.03, 0.0)),
        beveled_box("SheetTop", (0.0, -0.034, 0.005), (0.31, 0.012, 0.41), paper, 0.003),
        beveled_box("BrassClipBase", (0.0, -0.042, 0.225), (0.15, 0.028, 0.065), brass, 0.008),
        beveled_box("HeaderRule", (0.0, -0.043, 0.135), (0.23, 0.006, 0.022), crimson, 0.002),
    ]
    for row_z in (0.055, -0.010, -0.075):
        parts.append(beveled_box(f"Line_{row_z}", (-0.015, -0.043, row_z), (0.20, 0.005, 0.014), walnut, 0.002))
    # Wax seal + fountain pen
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.038, depth=0.014, location=(0.085, -0.044, -0.145), rotation=(math.pi / 2.0, 0.0, 0.0))
    seal = bpy.context.object
    seal.data.materials.append(crimson)
    parts.append(seal)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.014, depth=0.30, location=(0.145, -0.050, 0.015), rotation=(0.0, 0.08, 0.0))
    pen = bpy.context.object
    pen.data.materials.append(brass)
    parts.append(pen)
    return join_into(parts, "RoosterClipboardMesh")


def main() -> None:
    clean_scene()
    emerald = make_mat("Rooster_EmeraldPlume", (0.035, 0.145, 0.140, 1.0), 0.36, 0.22)
    bronze = make_mat("Rooster_BronzeCovert", (0.360, 0.155, 0.045, 1.0), 0.44, 0.18)
    copper = make_mat("Rooster_CopperHackle", (0.480, 0.195, 0.055, 1.0), 0.48, 0.12)
    gold = make_mat("Rooster_GoldHackle", (0.720, 0.415, 0.095, 1.0), 0.42, 0.18)
    navy = make_mat("Rooster_ExecNavy", (0.045, 0.105, 0.185, 1.0), 0.52, 0.04)
    trim = make_mat("Rooster_ExecLapel", (0.085, 0.175, 0.285, 1.0), 0.46, 0.06)
    brass = make_mat("Rooster_Brass", (0.780, 0.545, 0.145, 1.0), 0.26, 0.72)
    walnut = make_mat("Rooster_Walnut", (0.265, 0.145, 0.075, 1.0), 0.58, 0.0)
    paper = make_mat("Rooster_Paper", (0.910, 0.865, 0.755, 1.0), 0.88, 0.0)
    crimson = make_mat("Rooster_Seal", (0.560, 0.085, 0.095, 1.0), 0.42, 0.05)

    root = bpy.data.objects.new("RoosterManagerTrim", None)
    bpy.context.collection.objects.link(root)

    tail = build_sickle_tail(emerald, bronze)
    cape = build_hackle_cape(copper, gold)
    vest = build_waistcoat(navy, trim, brass)
    clip = build_clipboard(walnut, paper, brass, crimson)
    for child in (tail, cape, vest, clip):
        child.parent = root

    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(
        filepath=str(MODEL_PATH),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_animations=False,
    )
    print(f"ROOSTER_TRIM_BUILD_COMPLETE path={MODEL_PATH}")


if __name__ == "__main__":
    main()
