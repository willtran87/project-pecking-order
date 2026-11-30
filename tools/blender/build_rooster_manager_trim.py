"""Deterministically build the sculpted Rooster Manager trim & Perch Gate kit (glTF).

Exports `assets/models/rooster_manager_trim.glb` containing six sculpted meshes
designed in Godot/character coordinates (+Z forward in Godot = -Y forward in Blender, +Y up in Godot = +Z up in Blender):
  - RoosterSickleTailMesh (13-plume keeled iridescent cascade, mounts to TailFeatherPivot)
  - RoosterHackleCapeMesh (2-tier 22-plume scalloped golden-copper cape, mounts to BodyPivot)
  - RoosterWaistcoatMesh  (double-breasted peaked-lapel waistcoat + collar + fob, mounts to BodyPivot)
  - RoosterClipboardMesh  (molded walnut clipboard + brass clip + wax seal + pen, mounts to ManagerClipboard)
  - SculptedGateFrameMesh (lathe-turned baluster fence wings + paneled newel posts + acorn finial, mounts to ManagerPerchGate)
  - SculptedGateLeafMesh  (hinged paneled walnut & turned-brass gate leaf + strap hinges + plaque, mounts to ManagerPerchGateHinge)
"""

from __future__ import annotations

import math
from pathlib import Path
import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CHICKEN_BLEND_PATH = PROJECT_ROOT / "assets" / "blender_source" / "chicken_employee.blend"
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


def beveled_box(
    name: str,
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    mat: bpy.types.Material,
    bevel: float = 0.010,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segments: int = 2,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    if bevel > 0.0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.use_clamp_overlap = True
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)
    return obj


def lathe_profile(
    name: str,
    profile_rz: list[tuple[float, float]],
    location: tuple[float, float, float],
    mat: bpy.types.Material,
    segments: int = 20,
) -> bpy.types.Object:
    """Revolve a (radius, z) profile around local Z at `location`."""
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    lx, ly, lz = location
    for r, z in profile_rz:
        for s in range(segments):
            ang = math.tau * s / segments
            verts.append((lx + r * math.cos(ang), ly + r * math.sin(ang), lz + z))
    rows = len(profile_rz)
    for row in range(rows - 1):
        b0 = row * segments
        b1 = (row + 1) * segments
        for s in range(segments):
            sn = (s + 1) % segments
            faces.append((b0 + s, b0 + sn, b1 + sn, b1 + s))
    # End caps
    bot_c = len(verts)
    verts.append((lx, ly, lz + profile_rz[0][1]))
    top_c = len(verts)
    verts.append((lx, ly, lz + profile_rz[-1][1]))
    for s in range(segments):
        sn = (s + 1) % segments
        faces.append((bot_c, sn, s))
        last = (rows - 1) * segments
        faces.append((top_c, last + s, last + sn))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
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
    """High-craft arched rooster sickle feather with 8-vertex keeled avian airfoil & rachis spine."""
    steps = 20
    ring_n = 8
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for i in range(steps + 1):
        t = i / steps
        inv = 1.0 - t
        pos = (inv * inv) * start + (2.0 * inv * t) * arch + (t * t) * tip
        tangent = (2.0 * inv * (arch - start) + 2.0 * t * (tip - arch)).normalized()
        side = tangent.cross(Vector((0.0, 1.0, 0.0)))
        if side.length < 0.001:
            side = Vector((1.0, 0.0, 0.0))
        side = side.normalized()
        normal = side.cross(tangent).normalized()
        cs_side = side * math.cos(roll_rad) + normal * math.sin(roll_rad)
        cs_norm = -side * math.sin(roll_rad) + normal * math.cos(roll_rad)
        envelope = math.sin(min(1.0, t * 1.10) * math.pi) ** 0.64
        if t < 0.14:
            envelope = max(envelope, 0.30)
        w = max(0.005, max_width * envelope * (1.0 - 0.52 * (t ** 2.3)))
        th = max(0.0025, thickness * (1.0 - 0.62 * t))
        # Cambered 8-point avian feather cross-section (raised dorsal rachis + arched vanes)
        camber = 0.012 * envelope * (1.0 - 0.5 * t)
        section = [
            (-w, -camber),
            (-w * 0.52, th * 0.42),
            (0.0, th * 1.18),       # Crisp raised dorsal rachis shaft
            (w * 0.52, th * 0.42),
            (w, -camber),
            (w * 0.50, -th * 0.25),
            (0.0, -th * 0.55),      # Ventral rachis groove
            (-w * 0.50, -th * 0.25),
        ]
        for sx_off, sz_off in section:
            vertices.append(tuple(pos + cs_side * sx_off + cs_norm * sz_off))
    for i in range(steps):
        base = i * ring_n
        nxt = (i + 1) * ring_n
        for k in range(ring_n):
            k2 = (k + 1) % ring_n
            faces.append((base + k, base + k2, nxt + k2, nxt + k))
    faces.append(tuple(reversed(range(ring_n))))
    last = steps * ring_n
    faces.append(tuple(range(last, last + ring_n)))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth = True
    return obj


def build_sickle_tail(emerald: bpy.types.Material, teal: bpy.types.Material, bronze: bpy.types.Material) -> bpy.types.Object:
    specs = [
        ("MainSickleC", Vector((0.0, 0.06, 0.05)), Vector((0.0, 0.36, 0.58)), Vector((0.0, 0.72, 0.14)), 0.098, 0.022, 0.0, emerald),
        ("HighSickleC", Vector((0.0, 0.04, 0.08)), Vector((0.0, 0.28, 0.68)), Vector((0.0, 0.58, 0.34)), 0.086, 0.020, 0.0, teal),
        ("MainSickleL", Vector((-0.05, 0.06, 0.04)), Vector((-0.16, 0.34, 0.52)), Vector((-0.25, 0.64, 0.12)), 0.085, 0.019, -0.28, emerald),
        ("MainSickleR", Vector((0.05, 0.06, 0.04)), Vector((0.16, 0.34, 0.52)), Vector((0.25, 0.64, 0.12)), 0.085, 0.019, 0.28, emerald),
        ("MidSickleL", Vector((-0.07, 0.05, 0.06)), Vector((-0.20, 0.28, 0.56)), Vector((-0.30, 0.52, 0.26)), 0.076, 0.018, -0.36, teal),
        ("MidSickleR", Vector((0.07, 0.05, 0.06)), Vector((0.20, 0.28, 0.56)), Vector((0.30, 0.52, 0.26)), 0.076, 0.018, 0.36, teal),
        ("OuterSickleL", Vector((-0.09, 0.05, 0.02)), Vector((-0.25, 0.28, 0.38)), Vector((-0.34, 0.52, 0.06)), 0.072, 0.016, -0.48, emerald),
        ("OuterSickleR", Vector((0.09, 0.05, 0.02)), Vector((0.25, 0.28, 0.38)), Vector((0.34, 0.52, 0.06)), 0.072, 0.016, 0.48, emerald),
        ("LowerSickleL", Vector((-0.11, 0.04, 0.00)), Vector((-0.26, 0.24, 0.24)), Vector((-0.36, 0.42, -0.02)), 0.064, 0.015, -0.56, bronze),
        ("LowerSickleR", Vector((0.11, 0.04, 0.00)), Vector((0.26, 0.24, 0.24)), Vector((0.36, 0.42, -0.02)), 0.064, 0.015, 0.56, bronze),
        ("SaddleCovertC", Vector((0.0, 0.02, 0.04)), Vector((0.0, 0.19, 0.30)), Vector((0.0, 0.36, 0.16)), 0.108, 0.022, 0.0, bronze),
        ("SaddleCovertL", Vector((-0.07, 0.02, 0.03)), Vector((-0.15, 0.18, 0.25)), Vector((-0.20, 0.33, 0.12)), 0.088, 0.018, -0.26, bronze),
        ("SaddleCovertR", Vector((0.07, 0.02, 0.03)), Vector((0.15, 0.18, 0.25)), Vector((0.20, 0.33, 0.12)), 0.088, 0.018, 0.26, bronze),
    ]
    plumes = [curved_sickle_plume(*spec) for spec in specs]
    return join_into(plumes, "RoosterSickleTailMesh")


def load_torso_envelope_sampler():
    """Sample exact horizontal radial contour of Feather_Torso from chicken_employee.blend.
    Angle convention: theta = 0 is Front (-Y), +pi/2 is Right (+X), -pi/2 is Left (-X), +-pi is Back (+Y).
    """
    th_n = 96
    z_min, z_max, z_n = 0.52, 1.32, 44
    raw = [[0.34 for _ in range(z_n)] for _ in range(th_n)]

    if CHICKEN_BLEND_PATH.exists():
        mats_before = set(bpy.data.materials)
        meshes_before = set(bpy.data.meshes)
        objs_before = set(bpy.data.objects)
        with bpy.data.libraries.load(str(CHICKEN_BLEND_PATH), link=False) as (data_from, data_to):
            if "Feather_Torso" in data_from.objects:
                data_to.objects = ["Feather_Torso"]
        torso_obj = next((o for o in bpy.data.objects if o not in objs_before and o.name.startswith("Feather_Torso")), None)
        if torso_obj is not None and torso_obj.data is not None:
            mw = torso_obj.matrix_world
            verts = [tuple(mw @ v.co) for v in torso_obj.data.vertices]
            polys = [tuple(p.vertices) for p in torso_obj.data.polygons]
            bvh = BVHTree.FromPolygons(verts, polys)
            for k in range(th_n):
                th = -math.pi + math.tau * k / th_n
                sx, cy = math.sin(th), -math.cos(th)
                ray_dir = Vector((-sx, -cy, 0.0))
                for j in range(z_n):
                    z = z_min + (z_max - z_min) * j / (z_n - 1)
                    origin = Vector((sx * 1.25, cy * 1.25, z))
                    hit_loc, _, _, _ = bvh.ray_cast(origin, ray_dir, 1.25)
                    if hit_loc is not None:
                        raw[k][j] = math.hypot(hit_loc.x, hit_loc.y)
        for o in list(set(bpy.data.objects) - objs_before):
            bpy.data.objects.remove(o, do_unlink=True)
        for m in list(set(bpy.data.meshes) - meshes_before):
            bpy.data.meshes.remove(m)
        for mt in list(set(bpy.data.materials) - mats_before):
            bpy.data.materials.remove(mt)

    # Local max-envelope clears every scalloped feather ridge, then smooths into tailored suiting drape
    env = [[0.0 for _ in range(z_n)] for _ in range(th_n)]
    for k in range(th_n):
        for j in range(z_n):
            best = 0.0
            for dk in (-2, -1, 0, 1, 2):
                kk = (k + dk) % th_n
                for dj in (-1, 0, 1):
                    jj = max(0, min(z_n - 1, j + dj))
                    if raw[kk][jj] > best:
                        best = raw[kk][jj]
            env[k][j] = best

    for _ in range(2):
        nxt = [[0.0 for _ in range(z_n)] for _ in range(th_n)]
        for k in range(th_n):
            for j in range(z_n):
                acc = 0.0
                w_sum = 0.0
                for dk in (-2, -1, 0, 1, 2):
                    kk = (k + dk) % th_n
                    wk = 2.0 if dk == 0 else 1.0
                    for dj in (-1, 0, 1):
                        jj = max(0, min(z_n - 1, j + dj))
                        wj = 2.0 if dj == 0 else 1.0
                        w = wk * wj
                        acc += env[kk][jj] * w
                        w_sum += w
                nxt[k][j] = acc / w_sum
        env = nxt

    def sample_r(theta: float, z: float) -> float:
        wrapped = ((theta + math.pi) % math.tau) / math.tau * th_n
        k0 = int(math.floor(wrapped)) % th_n
        k1 = (k0 + 1) % th_n
        tk = wrapped - math.floor(wrapped)
        zf = max(0.0, min(float(z_n - 1), (z - z_min) / (z_max - z_min) * (z_n - 1)))
        j0 = min(z_n - 2, int(math.floor(zf)))
        j1 = j0 + 1
        tj = zf - j0
        r0 = env[k0][j0] * (1.0 - tk) + env[k1][j0] * tk
        r1 = env[k0][j1] * (1.0 - tk) + env[k1][j1] * tk
        return r0 * (1.0 - tj) + r1 * tj

    return sample_r


def curved_cloth_patch(
    name: str,
    nu: int,
    nv: int,
    grid_fn,
    r_in_off: float,
    r_out_off: float,
    sample_r,
    mat: bpy.types.Material,
    bevel: float = 0.0035,
) -> bpy.types.Object:
    """Build a solid, watertight 2-sided tailored cloth shell over (theta, z) grid_fn(iu, iv)."""
    bm = bmesh.new()
    in_grid = []
    out_grid = []
    for iu in range(nu):
        in_row = []
        out_row = []
        for iv in range(nv):
            th, z, extra_out = grid_fn(iu, iv)
            base_r = sample_r(th, z)
            ri = base_r + r_in_off
            ro = base_r + r_out_off + extra_out
            sx, cy = math.sin(th), -math.cos(th)
            in_row.append(bm.verts.new((ri * sx, ri * cy, z)))
            out_row.append(bm.verts.new((ro * sx, ro * cy, z)))
        in_grid.append(in_row)
        out_grid.append(out_row)

    for iu in range(nu - 1):
        for iv in range(nv - 1):
            bm.faces.new((out_grid[iu][iv], out_grid[iu + 1][iv], out_grid[iu + 1][iv + 1], out_grid[iu][iv + 1]))
            bm.faces.new((in_grid[iu][iv], in_grid[iu][iv + 1], in_grid[iu + 1][iv + 1], in_grid[iu + 1][iv]))

    # Stitch all 4 perimeter hems cleanly
    for iu in range(nu - 1):
        bm.faces.new((in_grid[iu][0], out_grid[iu][0], out_grid[iu + 1][0], in_grid[iu + 1][0]))
        bm.faces.new((out_grid[iu][nv - 1], in_grid[iu][nv - 1], in_grid[iu + 1][nv - 1], out_grid[iu + 1][nv - 1]))
    for iv in range(nv - 1):
        bm.faces.new((out_grid[0][iv], in_grid[0][iv], in_grid[0][iv + 1], out_grid[0][iv + 1]))
        bm.faces.new((in_grid[nu - 1][iv], out_grid[nu - 1][iv], out_grid[nu - 1][iv + 1], in_grid[nu - 1][iv + 1]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "Mesh")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel > 0.0:
        mod = obj.modifiers.new("ClothRoll", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(42.0)
        mod.use_clamp_overlap = True
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)
    return obj


def build_hackle_cape(copper: bpy.types.Material, gold: bpy.types.Material, sample_r) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    # Two overlapping scalloped tiers of pointed rooster neck-hackle plumes conforming cleanly around neck & back yoke
    for tier, (count, z_top, r_pad, drop, width) in enumerate(((16, 1.255, 0.014, 0.21, 0.056), (16, 1.195, 0.028, 0.23, 0.064))):
        for i in range(count):
            frac = (i + tier * 0.5) / count
            theta = -math.pi + math.tau * frac
            # Keep front throat/bowtie V-zone open (|theta| < 0.82 rad is front chest)
            if abs(theta) < 0.82:
                continue
            sx, cy = math.sin(theta), -math.cos(theta)
            r0 = sample_r(theta, z_top) + r_pad
            r_mid = sample_r(theta, z_top - drop * 0.45) + r_pad + 0.036
            r_tip = sample_r(theta, z_top - drop) + r_pad + 0.048
            start = Vector((r0 * sx, r0 * cy, z_top))
            arch = Vector((r_mid * sx, r_mid * cy, z_top - drop * 0.44))
            tip = Vector((r_tip * sx, r_tip * cy, z_top - drop))
            mat = gold if (i + tier) % 2 == 0 else copper
            parts.append(curved_sickle_plume(f"Hackle_{tier}_{i}", start, arch, tip, width, 0.015, 0.0, mat))
    return join_into(parts, "RoosterHackleCapeMesh")


def build_waistcoat(
    navy: bpy.types.Material,
    trim: bpy.types.Material,
    shirt: bpy.types.Material,
    brass: bpy.types.Material,
    crimson: bpy.types.Material,
    sample_r,
) -> bpy.types.Object:
    """Tailored 360-degree Savile-Row Executive Waistcoat fitted directly to Feather_Torso."""
    parts: list[bpy.types.Object] = []

    def smooth01(a: float, b: float, x: float) -> float:
        if b <= a:
            return 0.0
        t = max(0.0, min(1.0, (x - a) / (b - a)))
        return t * t * (3.0 - 2.0 * t)

    def surf_pt(th: float, z: float, off: float) -> Vector:
        r = sample_r(th, z) + off
        return Vector((r * math.sin(th), -r * math.cos(th), z))

    def oriented_part(obj: bpy.types.Object, th: float, z: float, off: float, extra_rot: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
        pos = surf_pt(th, z, off)
        # Local frame: +X tangent right, -Y outward normal (-Y at th=0), +Z up
        rot_z = Matrix.Rotation(th, 4, "Z")
        ex = Matrix.Rotation(extra_rot[0], 4, "X") @ Matrix.Rotation(extra_rot[1], 4, "Y") @ Matrix.Rotation(extra_rot[2], 4, "Z")
        obj.matrix_world = Matrix.Translation(pos) @ rot_z @ ex
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        obj.select_set(False)
        return obj

    # 1. Crisp White Executive Dress Shirt Plastron + Center Placket + Spread Collar Points
    parts.append(curved_cloth_patch(
        "ShirtPlastron", 19, 12,
        lambda iu, iv: (-0.42 + 0.84 * iu / 18.0, 0.81 + 0.32 * iv / 11.0, 0.0),
        0.005, 0.016, sample_r, shirt, 0.0025,
    ))
    parts.append(curved_cloth_patch(
        "ShirtPlacket", 5, 8,
        lambda iu, iv: (-0.038 + 0.076 * iu / 4.0, 0.82 + 0.24 * iv / 7.0, 0.0),
        0.014, 0.022, sample_r, shirt, 0.002,
    ))
    for side in (-1.0, 1.0):
        def collar_grid(iu: int, iv: int, s: float = side):
            tu = iu / 6.0
            tv = iv / 4.0
            th = s * (0.032 + 0.235 * tu)
            z_lo = 1.005 - 0.048 * tu
            z_hi = 1.115 - 0.022 * tu
            flare = 0.014 * tu * (1.0 - tv * 0.45)
            return th, z_lo + (z_hi - z_lo) * tv, flare
        parts.append(curved_cloth_patch(f"SpreadCollar_{side}", 7, 5, collar_grid, 0.015, 0.026, sample_r, shirt, 0.0025))

    # 2. Continuous 360-Degree Closed Tailored Navy Waistcoat Shell (Zero Rear Cutout — Tail Clips Cleanly Through!)
    def vest_z_bounds(u: float) -> tuple[float, float]:
        # Bottom hem: center cutaway notch (0.648) -> sharp Savile-Row front point at u=0.28 (0.562) -> under-wing & solid closed rear waist (0.640)
        if u <= 0.28:
            t_pt = u / 0.28
            z_bot = 0.648 - 0.086 * math.sin(t_pt * math.pi * 0.5)
        elif u <= 1.54:
            z_bot = 0.562 + 0.060 * smooth01(0.28, 1.54, u)
        else:
            z_bot = 0.622 + 0.018 * smooth01(1.54, math.pi, u)

        # Top edge: V-neck (0.875 -> 1.120) -> collarbone shoulder strap -> deep U-shaped wing armhole scye (0.694) -> full closed rear collar (1.112)
        if u <= 0.40:
            z_top = 0.875 + 0.245 * (u / 0.40) ** 0.92
        elif u <= 0.68:
            z_top = 1.120
        elif u <= 1.54:
            z_top = 1.120 - 0.426 * smooth01(0.68, 1.54, u)
        elif u <= 2.30:
            z_top = 0.694 + 0.406 * smooth01(1.54, 2.30, u)
        else:
            z_top = 1.100 + 0.012 * smooth01(2.30, math.pi, u)
        return z_bot, z_top

    # Single seamless wrap from Right-Front overlap (-0.028) -> Right Scye (+pi/2) -> Solid Center Back (+pi) -> Left Scye (+3pi/2) -> Left-Front under-edge (tau - 0.002)
    nu_full, nv_full = 76, 15
    phi_start = -0.028
    phi_end = math.tau - 0.002

    def vest_closed_shell_grid(iu: int, iv: int):
        phi = phi_start + (phi_end - phi_start) * (iu / (nu_full - 1))
        th = ((phi + math.pi) % math.tau) - math.pi
        u_abs = abs(th)
        zb, zt = vest_z_bounds(u_abs)
        tv = iv / (nv_full - 1)
        z = zb + (zt - zb) * tv
        # Right-front double-breasted flap sits cleanly proud of left-front under-lap near center-front closure
        overlap_lift = 0.0038 * (1.0 - smooth01(-0.028, 0.24, phi))
        return th, z, overlap_lift

    parts.append(curved_cloth_patch("WaistcoatClosedShell", nu_full, nv_full, vest_closed_shell_grid, 0.015, 0.034, sample_r, navy, 0.0035))

    for side in (-1.0, 1.0):
        r_layer = 0.0038 if side > 0.0 else 0.0

        # Rolled Silk-Satin Notched Lapel along the curved V-neck
        def lapel_grid(iu: int, iv: int, s: float = side, rl: float = r_layer):
            tv = iv / 11.0  # 0 at button point (z=0.872) -> 1 at shoulder (z=1.115)
            u_in = 0.018 + 0.382 * (tv ** 0.92)
            # Peaked lapel flares wider at chest before notching back at collarbone
            notch_flare = 0.115 * math.sin(min(1.0, tv * 1.12) * math.pi * 0.78) + 0.035
            if 0.68 < tv < 0.78:
                notch_flare *= 0.76
            u = u_in + notch_flare * (iu / 4.0)
            z = 0.872 + 0.243 * tv - 0.018 * (iu / 4.0)
            roll = 0.005 * math.sin((iu / 4.0) * math.pi) + rl
            return s * u, z, roll

        parts.append(curved_cloth_patch(f"WaistcoatLapel_{side}", 5, 12, lapel_grid, 0.031, 0.042, sample_r, trim, 0.0025))

        # Curved Jetted Lower Waist Pocket Welt
        def pocket_grid(iu: int, iv: int, s: float = side):
            u = 0.26 + 0.36 * (iu / 7.0)
            z_mid = 0.685 + 0.016 * (iu / 7.0)
            z = z_mid + (-0.015 + 0.030 * (iv / 2.0))
            return s * u, z, 0.0

        parts.append(curved_cloth_patch(f"WaistPocketWelt_{side}", 8, 3, pocket_grid, 0.031, 0.042, sample_r, trim, 0.002))

    # 3. Flush Tailored Upper-Back Satin Yoke, Center-Back Seam Welt & Lower-Back Martingale Cinch Belt over the Solid Closed Back
    def back_yoke_grid(iu: int, iv: int):
        span = 2.0 * (math.pi - 2.34)
        th = 2.34 + span * (iu / 14.0)
        if th > math.pi:
            th -= math.tau
        z_bot_y = 0.995 + 0.020 * math.cos((iu / 14.0 - 0.5) * math.pi)
        z = z_bot_y + (1.112 - z_bot_y) * (iv / 5.0)
        return th, z, 0.0

    parts.append(curved_cloth_patch("UpperBackYoke", 15, 6, back_yoke_grid, 0.031, 0.039, sample_r, trim, 0.0025))

    def back_seam_grid(iu: int, iv: int):
        th = math.pi + (-0.018 + 0.036 * (iu / 2.0))
        if th > math.pi:
            th -= math.tau
        z = 0.644 + (1.005 - 0.644) * (iv / 8.0)
        return th, z, 0.0

    parts.append(curved_cloth_patch("CenterBackSeamWelt", 3, 9, back_seam_grid, 0.031, 0.038, sample_r, trim, 0.0015))

    # Tailored Rear Martingale Cinch Strap + Polished Brass Buckle resting flush on the Solid Closed Back
    def cinch_strap_grid(iu: int, iv: int):
        span = 2.0 * (math.pi - 2.52)
        th = 2.52 + span * (iu / 12.0)
        if th > math.pi:
            th -= math.tau
        z = 0.692 + 0.038 * (iv / 2.0)
        return th, z, 0.0

    parts.append(curved_cloth_patch("BackMartingaleStrap", 13, 3, cinch_strap_grid, 0.032, 0.042, sample_r, trim, 0.002))
    buckle = beveled_box("BackCinchBuckle", (0.0, 0.0, 0.0), (0.078, 0.016, 0.056), brass, 0.005, segments=2)
    parts.append(oriented_part(buckle, math.pi, 0.711, 0.044))
    prong = beveled_box("BackCinchProng", (0.0, 0.0, 0.0), (0.014, 0.020, 0.048), brass, 0.003)
    parts.append(oriented_part(prong, math.pi, 0.711, 0.047))

    # 4. Left-Chest Micro-Manager Breast Pocket + Folded Crimson Pocket Square + Twin Executive Pens
    parts.append(curved_cloth_patch(
        "BreastPocketWelt_L", 7, 3,
        lambda iu, iv: (-0.60 + 0.28 * (iu / 6.0), 0.915 + 0.012 * (iu / 6.0) + (-0.013 + 0.026 * (iv / 2.0)), 0.0),
        0.031, 0.043, sample_r, trim, 0.002,
    ))
    sq_a = beveled_box("PocketSquarePeakA", (0.0, 0.0, 0.0), (0.048, 0.010, 0.048), crimson, 0.003)
    parts.append(oriented_part(sq_a, -0.51, 0.948, 0.038, (0.0, 0.58, 0.0)))
    sq_b = beveled_box("PocketSquarePeakB", (0.0, 0.0, 0.0), (0.042, 0.010, 0.042), crimson, 0.003)
    parts.append(oriented_part(sq_b, -0.43, 0.944, 0.039, (0.0, 0.72, 0.0)))
    for pen_i, pen_th in enumerate((-0.37, -0.33)):
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.0065, depth=0.072, location=(0.0, 0.0, 0.0))
        p_cap = bpy.context.object
        p_cap.data.materials.append(brass if pen_i == 0 else shirt)
        parts.append(oriented_part(p_cap, pen_th, 0.946, 0.039, (0.06, -0.05, 0.0)))

    # 5. Surface-Normal-Aligned Double-Breasted 6-Button Brass Array
    for z_btn in (0.678, 0.762, 0.846):
        for th_btn in (-0.105, 0.105):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=(0.0, 0.0, 0.0))
            btn = bpy.context.object
            btn.scale = (0.020, 0.011, 0.020)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            btn.data.materials.append(brass)
            parts.append(oriented_part(btn, th_btn, z_btn, 0.038))

    # 6. Surface-Hugging Gold Albert Watch-Chain + Micro-Manager Stopwatch Fob
    chain_pts = 13
    for i in range(chain_pts):
        t = i / (chain_pts - 1)
        th_c = 0.105 * (1.0 - t) + 0.44 * t
        z_c = 0.762 * (1.0 - t) + 0.692 * t - math.sin(t * math.pi) * 0.058
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, location=(0.0, 0.0, 0.0))
        link = bpy.context.object
        link.scale = (0.0125, 0.0085, 0.0105)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        link.data.materials.append(brass)
        parts.append(oriented_part(link, th_c, z_c, 0.041, (0.0, 0.35 if i % 2 == 0 else -0.35, 0.0)))

    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.027, depth=0.012, location=(0.0, 0.0, 0.0))
    fob_case = bpy.context.object
    fob_case.data.materials.append(brass)
    parts.append(oriented_part(fob_case, 0.255, 0.640, 0.041, (math.pi / 2.0, 0.0, 0.0)))

    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.019, depth=0.006, location=(0.0, 0.0, 0.0))
    fob_dial = bpy.context.object
    fob_dial.data.materials.append(shirt)
    parts.append(oriented_part(fob_dial, 0.255, 0.640, 0.046, (math.pi / 2.0, 0.0, 0.0)))

    return join_into(parts, "RoosterWaistcoatMesh")


def build_clipboard(walnut: bpy.types.Material, paper: bpy.types.Material, brass: bpy.types.Material, crimson: bpy.types.Material) -> bpy.types.Object:
    parts = [
        beveled_box("Board", (0.0, 0.0, 0.0), (0.38, 0.040, 0.51), walnut, 0.014, segments=3),
        beveled_box("BoardInlay", (0.0, -0.018, 0.0), (0.34, 0.010, 0.47), brass, 0.003),
        beveled_box("SheetBack", (0.010, -0.026, -0.010), (0.31, 0.010, 0.41), paper, 0.003, (0.0, 0.04, 0.0)),
        beveled_box("SheetMid", (-0.006, -0.031, -0.002), (0.31, 0.010, 0.41), paper, 0.003, (0.0, -0.025, 0.0)),
        beveled_box("SheetTop", (0.0, -0.037, 0.006), (0.31, 0.010, 0.41), paper, 0.003),
        beveled_box("BrassClipJaw", (0.0, -0.045, 0.222), (0.16, 0.028, 0.056), brass, 0.008, segments=3),
        beveled_box("BrassClipLever", (0.0, -0.052, 0.258), (0.085, 0.022, 0.042), brass, 0.006),
        beveled_box("HeaderRule", (0.0, -0.044, 0.140), (0.24, 0.006, 0.024), crimson, 0.002),
    ]
    for row_z in (0.072, 0.022, -0.028, -0.078):
        parts.append(beveled_box(f"Line_{row_z}", (-0.018, -0.044, row_z), (0.20, 0.005, 0.012), walnut, 0.002))
    # Embossed crimson wax seal + ribbon tails + executive fountain pen
    bpy.ops.mesh.primitive_cylinder_add(vertices=22, radius=0.040, depth=0.014, location=(0.085, -0.045, -0.142), rotation=(math.pi / 2.0, 0.0, 0.0))
    seal = bpy.context.object
    seal.data.materials.append(crimson)
    parts.extend([
        seal,
        beveled_box("RibbonL", (0.072, -0.044, -0.182), (0.018, 0.005, 0.056), crimson, 0.002, (0.0, 0.22, 0.0)),
        beveled_box("RibbonR", (0.098, -0.044, -0.182), (0.018, 0.005, 0.056), crimson, 0.002, (0.0, -0.22, 0.0)),
    ])
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.014, depth=0.31, location=(0.146, -0.052, 0.015), rotation=(0.0, 0.06, 0.0))
    pen = bpy.context.object
    pen.data.materials.append(brass)
    parts.extend([
        pen,
        beveled_box("PenClip", (0.138, -0.064, 0.095), (0.008, 0.010, 0.085), brass, 0.002, (0.0, 0.06, 0.0)),
    ])
    return join_into(parts, "RoosterClipboardMesh")


def build_gate_frame(slate: bpy.types.Material, walnut: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    """Full 3-sided architectural Executive Management Bullpen partition enclosure.
    Local to ManagerPerchGate at GATE_CENTER = (3.25, 0.0, -5.88):
      - West Return Wall at x = -4.70 (world x = -1.45), running y_bl = 0.0..+2.84 (world z = -5.88..-8.72, flush to BackWall)
      - East Return Wall at x = +4.25 (world x = +7.50), running y_bl = 0.0..+2.84 (world z = -5.88..-8.72, flush to BackWall)
      - Front-West Wall along y_bl = 0.0 from x = -4.70 to HingePost at x = -0.58
      - Front-East Wall along y_bl = 0.0 from LatchPost at x = +0.58 to x = +4.25
    """
    parts: list[bpy.types.Object] = []

    def add_wainscot_wall_run(
        prefix: str,
        p_start: tuple[float, float],
        p_end: tuple[float, float],
        bays: int,
    ) -> None:
        dx = p_end[0] - p_start[0]
        dy = p_end[1] - p_start[1]
        length = math.hypot(dx, dy)
        cx = (p_start[0] + p_end[0]) * 0.5
        cy = (p_start[1] + p_end[1]) * 0.5
        is_x_run = abs(dx) >= abs(dy)
        sx = length if is_x_run else 0.150
        sy = 0.150 if is_x_run else length
        plinth_sx = length if is_x_run else 0.195
        plinth_sy = 0.195 if is_x_run else length
        cap_sx = length + 0.02 if is_x_run else 0.215
        cap_sy = 0.215 if is_x_run else length + 0.02
        rail_sx = length if is_x_run else 0.036
        rail_sy = 0.036 if is_x_run else length

        parts.extend([
            beveled_box(f"{prefix}_Plinth", (cx, cy, 0.080), (plinth_sx, plinth_sy, 0.160), slate, 0.010, segments=2),
            beveled_box(f"{prefix}_ShoeMold", (cx, cy, 0.170), (sx + 0.016, sy + 0.016, 0.032), walnut, 0.005),
            beveled_box(f"{prefix}_WallCore", (cx, cy, 0.455), (sx, sy, 0.550), slate, 0.008),
            beveled_box(f"{prefix}_WalnutCap", (cx, cy, 0.760), (cap_sx, cap_sy, 0.068), walnut, 0.014, segments=3),
            beveled_box(f"{prefix}_CapBrassInlay", (cx, cy, 0.798), (rail_sx, rail_sy, 0.014), brass, 0.003),
            beveled_box(f"{prefix}_GalleryTopBar", (cx, cy, 0.905), (rail_sx, rail_sy, 0.030), brass, 0.006, segments=2),
        ])

        bay_step = length / bays
        for b_i in range(bays):
            t_mid = (b_i + 0.5) / bays
            bx = p_start[0] + dx * t_mid
            by = p_start[1] + dy * t_mid
            panel_len = max(0.32, bay_step - 0.18)
            frame_len = max(0.24, bay_step - 0.28)
            if is_x_run:
                for side_n in (-1.0, 1.0):
                    parts.append(beveled_box(f"{prefix}_Field_{b_i}_{side_n}", (bx, cy + side_n * 0.078, 0.455), (panel_len, 0.022, 0.390), walnut, 0.006))
                    parts.append(beveled_box(f"{prefix}_BrassTrim_{b_i}_{side_n}", (bx, cy + side_n * 0.090, 0.455), (frame_len, 0.010, 0.310), brass, 0.002))
            else:
                for side_n in (-1.0, 1.0):
                    parts.append(beveled_box(f"{prefix}_Field_{b_i}_{side_n}", (cx + side_n * 0.078, by, 0.455), (0.022, panel_len, 0.390), walnut, 0.006))
                    parts.append(beveled_box(f"{prefix}_BrassTrim_{b_i}_{side_n}", (cx + side_n * 0.090, by, 0.455), (0.010, frame_len, 0.310), brass, 0.002))
            parts.append(beveled_box(f"{prefix}_Stanchion_{b_i}", (bx, by, 0.848), (0.034, 0.034, 0.105), brass, 0.004))
            if b_i > 0:
                mx = p_start[0] + dx * (b_i / bays)
                my = p_start[1] + dy * (b_i / bays)
                mul_sx = 0.095 if is_x_run else 0.182
                mul_sy = 0.182 if is_x_run else 0.095
                parts.append(beveled_box(f"{prefix}_Mullion_{b_i}", (mx, my, 0.455), (mul_sx, mul_sy, 0.555), walnut, 0.008))
                parts.append(beveled_box(f"{prefix}_MullionStanchion_{b_i}", (mx, my, 0.848), (0.042, 0.042, 0.105), brass, 0.005))

    parts.append(beveled_box("ThresholdBase", (0.0, 0.0, 0.012), (1.14, 0.24, 0.024), brass, 0.006))
    for tread_y in (-0.065, 0.0, 0.065):
        parts.append(beveled_box(f"ThresholdTread_{tread_y}", (0.0, tread_y, 0.025), (1.02, 0.022, 0.006), slate, 0.002))

    add_wainscot_wall_run("WestReturn", (-4.70, 0.11), (-4.70, 2.74), 2)
    add_wainscot_wall_run("FrontWest", (-4.59, 0.0), (-0.69, 0.0), 3)
    add_wainscot_wall_run("FrontEast", (0.69, 0.0), (4.14, 0.0), 3)
    add_wainscot_wall_run("EastReturn", (4.25, 0.11), (4.25, 2.74), 2)

    column_specs = (
        ("BackWestWallPost", -4.70, 2.80, 0.96, False),
        ("FrontWestCornerPost", -4.70, 0.00, 0.96, False),
        ("HingeGatePost", -0.58, 0.00, 1.00, True),
        ("LatchGatePost", 0.58, 0.00, 1.00, True),
        ("FrontEastCornerPost", 4.25, 0.00, 0.96, False),
        ("BackEastWallPost", 4.25, 2.80, 0.96, False),
    )
    for c_name, px, py, col_h, is_gate_post in column_specs:
        w_base = 0.245 if is_gate_post else 0.230
        w_shaft = 0.200 if is_gate_post else 0.188
        parts.extend([
            beveled_box(f"{c_name}_Plinth", (px, py, 0.095), (w_base, w_base, 0.190), slate, 0.012, segments=2),
            beveled_box(f"{c_name}_Shaft", (px, py, col_h * 0.5), (w_shaft, w_shaft, col_h - 0.08), slate, 0.010, segments=2),
            beveled_box(f"{c_name}_PanelF", (px, py - w_shaft * 0.51, col_h * 0.50), (w_shaft * 0.62, 0.018, col_h * 0.56), walnut, 0.005),
            beveled_box(f"{c_name}_PanelB", (px, py + w_shaft * 0.51, col_h * 0.50), (w_shaft * 0.62, 0.018, col_h * 0.56), walnut, 0.005),
            beveled_box(f"{c_name}_Cornice", (px, py, col_h - 0.035), (w_base, w_base, 0.056), walnut, 0.012, segments=3),
            beveled_box(f"{c_name}_BrassCap", (px, py, col_h + 0.006), (w_shaft * 0.92, w_shaft * 0.92, 0.030), brass, 0.008, segments=2),
        ])

    parts.append(beveled_box("HingePostFinialCap", (-0.58, 0.0, 1.032), (0.115, 0.115, 0.032), brass, 0.010, segments=2))
    calyx_profile = [
        (0.052, 0.000),
        (0.038, 0.018),
        (0.068, 0.042),
        (0.056, 0.048),
        (0.028, 0.026),
    ]
    parts.append(lathe_profile("LatchPostLampCalyx", calyx_profile, (0.58, 0.0, 1.018), brass, 22))
    parts.append(beveled_box("LatchCatchPlate", (0.478, 0.0, 0.640), (0.024, 0.082, 0.115), brass, 0.004))
    return join_into(parts, "SculptedGateFrameMesh")


def build_gate_leaf(walnut: bpy.types.Material, slate: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    """Solid wainscot & brass executive gate door local to ManagerPerchGateHinge (-0.48, 0, 0).
    Matches the surrounding bullpen wall height, bullnose walnut rail, and upper brass gallery bar.
    """
    parts: list[bpy.types.Object] = []
    for hz in (0.24, 0.68):
        parts.extend([
            lathe_profile(f"HingeBarrel_{hz}", [(0.028, -0.050), (0.032, -0.040), (0.026, 0.0), (0.032, 0.040), (0.028, 0.050)], (0.0, 0.0, hz), brass, 18),
            beveled_box(f"HingeStrapF_{hz}", (0.115, -0.052, hz), (0.20, 0.014, 0.042), brass, 0.004),
            beveled_box(f"HingeStrapB_{hz}", (0.115, 0.052, hz), (0.20, 0.014, 0.042), brass, 0.004),
        ])
    parts.extend([
        beveled_box("DoorStileHinge", (0.055, 0.0, 0.455), (0.088, 0.105, 0.600), walnut, 0.008, segments=2),
        beveled_box("DoorStileLatch", (0.905, 0.0, 0.455), (0.088, 0.105, 0.600), walnut, 0.008, segments=2),
        beveled_box("DoorBottomRail", (0.480, 0.0, 0.195), (0.820, 0.102, 0.085), walnut, 0.008, segments=2),
        beveled_box("DoorCoreSlate", (0.480, 0.0, 0.455), (0.780, 0.072, 0.480), slate, 0.006),
        beveled_box("DoorRaisedFieldF", (0.480, -0.042, 0.455), (0.680, 0.022, 0.380), walnut, 0.006),
        beveled_box("DoorRaisedFieldB", (0.480, 0.042, 0.455), (0.680, 0.022, 0.380), walnut, 0.006),
        beveled_box("DoorBrassInlayF", (0.480, -0.054, 0.455), (0.580, 0.010, 0.290), brass, 0.002),
        beveled_box("DoorBrassInlayB", (0.480, 0.054, 0.455), (0.580, 0.010, 0.290), brass, 0.002),
        beveled_box("DoorBullnoseCap", (0.480, 0.0, 0.760), (0.955, 0.155, 0.068), walnut, 0.014, segments=3),
        beveled_box("DoorGalleryBar", (0.480, 0.0, 0.905), (0.920, 0.032, 0.028), brass, 0.005, segments=2),
        beveled_box("DoorGalleryPostL", (0.120, 0.0, 0.848), (0.032, 0.032, 0.105), brass, 0.004),
        beveled_box("DoorGalleryPostC", (0.480, 0.0, 0.848), (0.032, 0.032, 0.105), brass, 0.004),
        beveled_box("DoorGalleryPostR", (0.840, 0.0, 0.848), (0.032, 0.032, 0.105), brass, 0.004),
        beveled_box("LatchHousing", (0.905, 0.0, 0.640), (0.092, 0.118, 0.076), brass, 0.006),
        beveled_box("LatchBolt", (0.958, 0.0, 0.640), (0.065, 0.028, 0.034), brass, 0.004),
        lathe_profile("LatchKnobF", [(0.012, 0.0), (0.024, 0.022), (0.018, 0.034)], (0.895, -0.060, 0.640), brass, 14),
    ])
    return join_into(parts, "SculptedGateLeafMesh")


def build_rooster_spur(keratin: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    """Curved upward-swept rooster tarsal spur + dermal collar (mounts at leg_node (0, -0.09, -0.085))."""
    parts: list[bpy.types.Object] = [
        lathe_profile("SpurCollar", [(0.026, -0.010), (0.032, 0.0), (0.024, 0.012)], (0.0, 0.0, 0.0), brass, 14),
    ]
    p0 = Vector((0.0, 0.0, 0.0))
    p1 = Vector((0.0, 0.055, 0.010))
    p2 = Vector((0.0, 0.105, 0.042))
    steps = 8
    for i in range(steps):
        t0, t1 = i / steps, (i + 1) / steps
        a = ((1 - t0) ** 2) * p0 + 2 * (1 - t0) * t0 * p1 + (t0 ** 2) * p2
        b = ((1 - t1) ** 2) * p0 + 2 * (1 - t1) * t1 * p1 + (t1 ** 2) * p2
        seg_v = b - a
        r0 = max(0.003, 0.022 * (1.0 - t0 * 0.85))
        r1 = max(0.002, 0.022 * (1.0 - t1 * 0.85))
        bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=r0, radius2=r1, depth=seg_v.length * 1.12, location=(a + b) * 0.5)
        cone = bpy.context.object
        cone.rotation_mode = "QUATERNION"
        cone.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(seg_v.normalized())
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        cone.data.materials.append(keratin)
        parts.append(cone)
    return join_into(parts, "RoosterTarsalSpurMesh")


def build_command_podium_trim(walnut: bpy.types.Material, slate: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    """Executive carved pilasters, bullnose molding, and brass gallery finials for ManagerCommandStation."""
    parts: list[bpy.types.Object] = [
        # Stepped plinth base molding & front wainscot paneling (+Z in Godot = -Y in Blender)
        beveled_box("PodiumPlinth", (0.0, 0.0, 0.045), (3.56, 0.90, 0.090), walnut, 0.012, segments=3),
        beveled_box("PodiumBullnose", (0.0, -0.04, 0.785), (3.80, 1.08, 0.065), walnut, 0.016, segments=3),
        beveled_box("PodiumBrassInlay", (0.0, -0.585, 0.785), (3.76, 0.018, 0.022), brass, 0.004),
        beveled_box("BackboardCornice", (0.0, 0.38, 2.135), (3.64, 0.18, 0.075), walnut, 0.012, segments=3),
    ]
    for px in (-1.66, 0.0, 1.66):
        parts.append(beveled_box(f"FrontPilaster_{px}", (px, -0.425, 0.39), (0.12, 0.06, 0.66), walnut, 0.008))
    for panel_x in (-0.83, 0.83):
        parts.append(beveled_box(f"FrontRaisedField_{panel_x}", (panel_x, -0.422, 0.39), (1.28, 0.035, 0.46), slate, 0.008))
        parts.append(beveled_box(f"FrontBrassFrame_{panel_x}", (panel_x, -0.436, 0.39), (1.16, 0.014, 0.36), brass, 0.004))
    finial_prof = [(0.032, 0.0), (0.045, 0.022), (0.024, 0.048), (0.048, 0.085), (0.018, 0.125), (0.001, 0.138)]
    for fx in (-1.56, 0.0, 1.56):
        parts.append(lathe_profile(f"GalleryFinial_{fx}", finial_prof, (fx, 0.29, 2.12), brass, 18))
    return join_into(parts, "SculptedCommandPodiumTrimMesh")


def build_farmer_hat(straw: bpy.types.Material, leather: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    """Sculpted woven straw rancher hat with curled side brims & stitched hatband (mounts to FarmerHead at (0, 0.46, 0))."""
    parts: list[bpy.types.Object] = []
    # Curled oval rancher brim
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    rings = [0.22, 0.42, 0.62, 0.78]
    segs = 32
    for r_idx, r in enumerate(rings):
        t = r_idx / (len(rings) - 1)
        for s in range(segs):
            ang = math.tau * s / segs
            x = r * 1.02 * math.cos(ang)
            y = r * 0.82 * math.sin(ang)
            # Side-rolled cowboy/rancher curl on +/-X, slight front dip on -Y
            curl = (t ** 1.8) * (0.11 * (math.cos(ang) ** 2) - 0.025 * max(0.0, -math.sin(ang)))
            verts.append((x, y, curl))
            verts.append((x, y, curl + 0.038 * (1.0 - 0.35 * t)))
    for r_idx in range(len(rings) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            b0 = (r_idx * segs + s) * 2
            b1 = (r_idx * segs + sn) * 2
            n0 = ((r_idx + 1) * segs + s) * 2
            n1 = ((r_idx + 1) * segs + sn) * 2
            faces.append((b0, n0, n1, b1))
            faces.append((b0 + 1, b1 + 1, n1 + 1, n0 + 1))
            if r_idx == len(rings) - 2:
                faces.append((n0, n0 + 1, n1 + 1, n1))
    brim_m = bpy.data.meshes.new("FarmerHatBrimMesh")
    brim_m.from_pydata(verts, [], faces)
    brim_m.materials.append(straw)
    brim_obj = bpy.data.objects.new("FarmerHatBrim", brim_m)
    bpy.context.collection.objects.link(brim_obj)
    for p in brim_m.polygons:
        p.use_smooth = True
    parts.append(brim_obj)
    # Tapered cattleman crown + leather band + brass buckle
    crown = lathe_profile("FarmerHatCrown", [(0.45, 0.01), (0.44, 0.14), (0.40, 0.34), (0.31, 0.45), (0.001, 0.43)], (0.0, 0.0, 0.0), straw, 28)
    crown.scale = (0.96, 1.06, 1.0)
    bpy.context.view_layer.objects.active = crown
    crown.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    crown.select_set(False)
    parts.append(crown)
    band = lathe_profile("FarmerHatBand", [(0.456, 0.025), (0.452, 0.115), (0.440, 0.118)], (0.0, 0.0, 0.0), leather, 28)
    band.scale = (0.965, 1.065, 1.0)
    bpy.context.view_layer.objects.active = band
    band.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    band.select_set(False)
    parts.extend([
        band,
        beveled_box("HatBuckle", (0.0, -0.485, 0.072), (0.11, 0.026, 0.088), brass, 0.006),
    ])
    return join_into(parts, "SculptedFarmerHatMesh")


def build_farmer_body(
    flannel: bpy.types.Material,
    plaid_stripe: bpy.types.Material,
    denim: bpy.types.Material,
    skin: bpy.types.Material,
    bandana: bpy.types.Material,
    walnut: bpy.types.Material,
    paper: bpy.types.Material,
    brass: bpy.types.Material,
) -> bpy.types.Object:
    """Sculpted broad-shouldered rancher torso, denim overalls, rolled cuffs, hands & leather ledger (mounts on FarmerTorso)."""
    parts: list[bpy.types.Object] = []
    # Tapered athletic ranch torso in red flannel (z = -0.56..0.58)
    torso = lathe_profile(
        "FlannelTorsoCore",
        [(0.46, -0.56), (0.56, -0.36), (0.62, -0.05), (0.68, 0.28), (0.58, 0.50), (0.28, 0.60), (0.001, 0.61)],
        (0.0, 0.0, 0.0),
        flannel,
        26,
    )
    torso.scale = (1.12, 0.78, 1.0)
    bpy.context.view_layer.objects.active = torso
    torso.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    torso.select_set(False)
    parts.append(torso)
    # Knotted golden-ochre ranch bandana & collar around neck (z = 0.54)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.33, minor_radius=0.068, major_segments=22, minor_segments=10, location=(0.0, -0.03, 0.54), rotation=(0.16, 0.0, 0.0))
    neck_scarf = bpy.context.object
    neck_scarf.scale = (1.05, 0.92, 0.85)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    neck_scarf.data.materials.append(bandana)
    parts.extend([
        neck_scarf,
        beveled_box("BandanaKnot", (0.0, -0.37, 0.45), (0.15, 0.11, 0.14), bandana, 0.025, (0.25, 0.0, 0.78)),
    ])
    # Sculpted indigo denim bib overalls (front/back panels, waist cinch, shoulder straps & brass buckles)
    bib_waist = lathe_profile(
        "DenimWaistWrap",
        [(0.48, -0.58), (0.58, -0.36), (0.61, -0.14), (0.59, -0.12)],
        (0.0, 0.0, 0.0),
        denim,
        26,
    )
    bib_waist.scale = (1.13, 0.80, 1.0)
    bpy.context.view_layer.objects.active = bib_waist
    bib_waist.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bib_waist.select_set(False)
    parts.extend([
        bib_waist,
        beveled_box("DenimBibFront", (0.0, -0.47, 0.06), (0.76, 0.14, 0.68), denim, 0.028, (-0.06, 0.0, 0.0), segments=3),
        beveled_box("DenimChestPocket", (0.0, -0.535, 0.10), (0.42, 0.055, 0.28), denim, 0.012, (-0.06, 0.0, 0.0)),
        beveled_box("PocketBrassRule", (0.0, -0.562, 0.21), (0.40, 0.018, 0.022), brass, 0.004),
        # Carpenter pencil tucked into bib pocket
        beveled_box("BibPencil", (0.12, -0.565, 0.26), (0.032, 0.024, 0.18), bandana, 0.004, (0.0, 0.10, 0.0)),
    ])
    for sx in (-0.28, 0.28):
        parts.extend([
            beveled_box(f"DenimStrapF_{sx}", (sx, -0.42, 0.42), (0.145, 0.12, 0.38), denim, 0.018, (0.34, 0.0, 0.0)),
            beveled_box(f"DenimStrapTop_{sx}", (sx * 1.04, 0.02, 0.56), (0.145, 0.44, 0.085), denim, 0.016),
            beveled_box(f"StrapBuckle_{sx}", (sx, -0.515, 0.34), (0.165, 0.036, 0.075), brass, 0.008),
            lathe_profile(f"BibButton_{sx}", [(0.048, 0.0), (0.042, 0.024), (0.001, 0.028)], (sx, -0.53, 0.29), brass, 14),
        ])
    # Sculpted shoulders, rolled flannel cuffs, forearms & hands gripping leather-bound ReviewLedger
    for side in (-1.0, 1.0):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, location=(side * 0.72, -0.02, 0.26))
        shld = bpy.context.object
        shld.scale = (0.26, 0.25, 0.28)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        shld.data.materials.append(flannel)
        parts.append(shld)
        # Upper sleeve + rolled plaid cuff
        parts.append(beveled_box(f"UpperSleeve_{side}", (side * 0.78, -0.10, 0.04), (0.28, 0.28, 0.42), flannel, 0.045, (0.28, 0.0, side * -0.14), segments=3))
        bpy.ops.mesh.primitive_torus_add(major_radius=0.148, minor_radius=0.046, major_segments=18, minor_segments=10, location=(side * 0.80, -0.18, -0.15), rotation=(0.35, side * 0.14, 0.0))
        cuff = bpy.context.object
        cuff.data.materials.append(plaid_stripe)
        parts.append(cuff)
        # Sculpted forearm reaching forward (-Y) to hold ledger + hand + thumb
        parts.append(beveled_box(f"Forearm_{side}", (side * 0.74, -0.44, -0.38), (0.22, 0.52, 0.22), skin, 0.055, (0.58, side * 0.18, side * -0.22), segments=3))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, location=(side * 0.62, -0.71, -0.55))
        hand = bpy.context.object
        hand.scale = (0.14, 0.16, 0.12)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        hand.data.materials.append(skin)
        parts.extend([
            hand,
            beveled_box(f"Thumb_{side}", (side * 0.54, -0.76, -0.49), (0.09, 0.12, 0.075), skin, 0.022, (0.2, 0.0, side * 0.4)),
        ])
    # Heirloom leather-bound ReviewLedger with open cream pages, brass corners & crimson ribbon bookmark
    parts.extend([
        beveled_box("LedgerCover", (0.0, -0.78, -0.56), (1.32, 0.10, 0.66), walnut, 0.018, (0.22, 0.0, 0.0), segments=3),
        beveled_box("LedgerPagesL", (-0.30, -0.825, -0.55), (0.56, 0.045, 0.56), paper, 0.008, (0.22, 0.06, 0.0)),
        beveled_box("LedgerPagesR", (0.30, -0.825, -0.55), (0.56, 0.045, 0.56), paper, 0.008, (0.22, -0.06, 0.0)),
        beveled_box("LedgerSpineBrass", (0.0, -0.765, -0.56), (0.12, 0.12, 0.68), brass, 0.010, (0.22, 0.0, 0.0)),
        beveled_box("LedgerRibbon", (0.08, -0.84, -0.88), (0.065, 0.020, 0.22), plaid_stripe, 0.004, (0.18, 0.0, -0.14)),
    ])
    return join_into(parts, "SculptedFarmerBodyMesh")


def build_farmer_head(
    skin: bpy.types.Material,
    cheek_warm: bpy.types.Material,
    hair: bpy.types.Material,
    eye_dark: bpy.types.Material,
    shirt_white: bpy.types.Material,
) -> bpy.types.Object:
    """Sculpted friendly rancher head with rosy cheeks, brows, specular catchlights & handlebar moustache (mounts on FarmerHead)."""
    parts: list[bpy.types.Object] = []
    cranium = lathe_profile(
        "FarmerCranium",
        [(0.001, -0.50), (0.30, -0.46), (0.45, -0.28), (0.50, -0.02), (0.49, 0.24), (0.40, 0.44), (0.001, 0.52)],
        (0.0, 0.0, 0.0),
        skin,
        28,
    )
    cranium.scale = (0.98, 1.04, 1.0)
    bpy.context.view_layer.objects.active = cranium
    cranium.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    cranium.select_set(False)
    parts.append(cranium)
    # Sculpted nose bridge + warm tip
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, location=(0.0, -0.53, -0.02))
    nose = bpy.context.object
    nose.scale = (0.105, 0.135, 0.115)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    nose.data.materials.append(cheek_warm)
    parts.append(nose)
    # Back hair fringe + sideburns beneath hat brim
    parts.append(beveled_box("BackHairFringe", (0.0, 0.36, 0.12), (0.82, 0.26, 0.38), hair, 0.055, segments=3))
    for side in (-1.0, 1.0):
        # Ears, warm cheeks, sideburns, arched brows, glossy eyes + catchlights
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, location=(side * 0.49, 0.02, -0.02))
        ear = bpy.context.object
        ear.scale = (0.065, 0.10, 0.14)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        ear.data.materials.append(skin)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, location=(side * 0.27, -0.43, -0.10))
        cheek = bpy.context.object
        cheek.scale = (0.13, 0.075, 0.095)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        cheek.data.materials.append(cheek_warm)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, location=(side * 0.185, -0.475, 0.085))
        eye = bpy.context.object
        eye.scale = (0.068, 0.052, 0.076)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        eye.data.materials.append(eye_dark)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, location=(side * 0.165, -0.522, 0.112))
        glint = bpy.context.object
        glint.scale = (0.022, 0.016, 0.022)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        glint.data.materials.append(shirt_white)
        parts.extend([
            ear,
            cheek,
            eye,
            glint,
            beveled_box(f"Sideburn_{side}", (side * 0.45, -0.10, 0.12), (0.08, 0.14, 0.28), hair, 0.022),
            beveled_box(f"Eyebrow_{side}", (side * 0.19, -0.475, 0.205), (0.17, 0.055, 0.048), hair, 0.014, (0.0, side * -0.16, side * 0.08)),
        ])
        # Sweeping 4-segment handlebar moustache wing
        for m_i in range(4):
            t = m_i / 3.0
            mx = side * (0.055 + t * 0.22)
            mz = -0.155 - math.sin(t * math.pi * 0.65) * 0.045 + (t ** 2.2) * 0.065
            my = -0.525 + (t ** 1.6) * 0.065
            r_m = 0.068 * (1.0 - t * 0.58)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, location=(mx, my, mz))
            m_seg = bpy.context.object
            m_seg.scale = (0.095 * (1.0 - t * 0.35), r_m * 0.85, r_m)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            m_seg.data.materials.append(hair)
            parts.append(m_seg)
    return join_into(parts, "SculptedFarmerHeadMesh")


def build_farmer_boot_leg(
    denim: bpy.types.Material,
    cuff_cloth: bpy.types.Material,
    leather: bpy.types.Material,
    sole_rubber: bpy.types.Material,
    brass: bpy.types.Material,
) -> bpy.types.Object:
    """Sculpted indigo denim trouser leg, rolled selvedge cuff & laced ranch work boot (mounts on LeftLeg / RightLeg)."""
    parts: list[bpy.types.Object] = []
    # Tapered denim trouser column (z = -0.60..0.72)
    trouser = lathe_profile(
        "DenimTrouser",
        [(0.24, -0.60), (0.25, -0.25), (0.27, 0.25), (0.28, 0.70), (0.001, 0.72)],
        (0.0, 0.0, 0.0),
        denim,
        22,
    )
    parts.append(trouser)
    # Rolled contrast selvedge denim cuff (z = -0.58)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.235, minor_radius=0.052, major_segments=22, minor_segments=10, location=(0.0, 0.0, -0.58))
    cuff = bpy.context.object
    cuff.data.materials.append(cuff_cloth)
    parts.append(cuff)
    # Laced leather ranch boot ankle + rounded moc-toe vamp extending forward (-Y = Godot +Z)
    parts.extend([
        lathe_profile("BootShaft", [(0.22, -0.92), (0.21, -0.60), (0.001, -0.59)], (0.0, -0.02, 0.0), leather, 20),
        beveled_box("BootVamp", (0.0, -0.18, -0.84), (0.52, 0.76, 0.30), leather, 0.085, segments=3),
        beveled_box("BootToeCap", (0.0, -0.36, -0.86), (0.48, 0.42, 0.25), leather, 0.095, segments=3),
        beveled_box("BootWelt", (0.0, -0.17, -0.965), (0.58, 0.86, 0.055), brass, 0.014, segments=2),
        beveled_box("BootLugSole", (0.0, -0.17, -1.025), (0.62, 0.90, 0.095), sole_rubber, 0.020, segments=2),
    ])
    for lz in (-0.74, -0.67):
        parts.append(beveled_box(f"BootLace_{lz}", (0.0, -0.24, lz), (0.22, 0.045, 0.028), brass, 0.005))
    return join_into(parts, "SculptedFarmerBootLegMesh")


def main() -> None:
    clean_scene()
    emerald = make_mat("Rooster_EmeraldPlume", (0.032, 0.155, 0.145, 1.0), 0.34, 0.24)
    teal = make_mat("Rooster_TealPlume", (0.045, 0.205, 0.235, 1.0), 0.36, 0.22)
    bronze = make_mat("Rooster_BronzeCovert", (0.380, 0.165, 0.048, 1.0), 0.42, 0.20)
    copper = make_mat("Rooster_CopperHackle", (0.500, 0.205, 0.058, 1.0), 0.46, 0.14)
    gold = make_mat("Rooster_GoldHackle", (0.740, 0.435, 0.105, 1.0), 0.40, 0.20)
    navy = make_mat("Rooster_ExecNavy", (0.048, 0.125, 0.235, 1.0), 0.54, 0.03)
    trim = make_mat("Rooster_ExecLapel", (0.095, 0.205, 0.345, 1.0), 0.38, 0.08)
    shirt = make_mat("Rooster_CrispShirt", (0.940, 0.935, 0.910, 1.0), 0.52, 0.0)
    brass = make_mat("Rooster_Brass", (0.790, 0.560, 0.155, 1.0), 0.26, 0.72)
    walnut = make_mat("Rooster_Walnut", (0.285, 0.160, 0.085, 1.0), 0.54, 0.0)
    slate = make_mat("Rooster_GateSlate", (0.165, 0.215, 0.245, 1.0), 0.58, 0.18)
    paper = make_mat("Rooster_Paper", (0.915, 0.870, 0.760, 1.0), 0.86, 0.0)
    crimson = make_mat("Rooster_Seal", (0.580, 0.085, 0.095, 1.0), 0.40, 0.05)
    keratin = make_mat("Rooster_SpurKeratin", (0.865, 0.745, 0.485, 1.0), 0.36, 0.05)
    straw = make_mat("Farmer_WovenStraw", (0.785, 0.595, 0.285, 1.0), 0.76, 0.0)
    flannel = make_mat("Farmer_FlannelRed", (0.560, 0.185, 0.155, 1.0), 0.78, 0.0)
    denim = make_mat("Farmer_IndigoDenim", (0.165, 0.305, 0.405, 1.0), 0.80, 0.0)
    skin = make_mat("Farmer_WarmSkin", (0.790, 0.525, 0.365, 1.0), 0.72, 0.0)
    cheek_warm = make_mat("Farmer_RosyCheek", (0.740, 0.405, 0.295, 1.0), 0.70, 0.0)
    eye_dark = make_mat("Farmer_GlossEye", (0.055, 0.060, 0.068, 1.0), 0.14, 0.05)
    sole_rubber = make_mat("Farmer_BootRubber", (0.095, 0.082, 0.075, 1.0), 0.86, 0.0)

    sample_r = load_torso_envelope_sampler()

    root = bpy.data.objects.new("RoosterManagerTrim", None)
    bpy.context.collection.objects.link(root)

    children = (
        build_sickle_tail(emerald, teal, bronze),
        build_hackle_cape(copper, gold, sample_r),
        build_waistcoat(navy, trim, shirt, brass, crimson, sample_r),
        build_clipboard(walnut, paper, brass, crimson),
        build_gate_frame(slate, walnut, brass),
        build_gate_leaf(walnut, slate, brass),
        build_rooster_spur(keratin, brass),
        build_command_podium_trim(walnut, slate, brass),
        build_farmer_hat(straw, walnut, brass),
        build_farmer_body(flannel, crimson, denim, skin, gold, walnut, paper, brass),
        build_farmer_head(skin, cheek_warm, walnut, eye_dark, shirt),
        build_farmer_boot_leg(denim, trim, walnut, sole_rubber, brass),
    )
    for child in children:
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
    print(f"ROOSTER_TRIM_BUILD_COMPLETE path={MODEL_PATH} children={[c.name for c in children]}")


if __name__ == "__main__":
    main()
