"""Build the sculpted non-graphic Corporate Raider predator fox asset for Pecking Order.

Run from the project root with Blender 5.x:
  & 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe' --background --factory-startup --python tools/blender/build_predator_fox.py

Exports `assets/models/predator_fox.glb` with:
  - Supple multi-bone horizontal quadruped spine (`root`, `pelvis`, `spine`, `chest`, `neck`, `head`, `jaw`),
    ear radar bones (`ear_L`, `ear_R`), 3-bone brush tail (`tail`, `tail_mid`, `tail_tip`), and
    12-bone 3-segment digitigrade limbs (`leg_*`, `shin_*`, `paw_*` for FL, FR, BL, BR).
  - Seamless voxel-sculpted & skinned `FoxBody`, `FoxForelimb_L/R`, `FoxHindlimb_L/R`, sleek vulpine skull
    with swept cheek ruffs, lofted cupped ears, amber vertical-pupil eyes, fanged lower jaw, and 32-station brush tail.
  - Raycast-fitted & skinned Savile-Row quadruped `FoxWaistcoat` (front V-neck chest panels + 6 gold buttons +
    over-shoulder straps + contoured dorsal/flank saddle + rear gold cinch buckle + folded crimson pocket square),
    crisp spread collar wings, proud front-chest silk `FoxTieBlade` with gold tie bar, and French cuffs.
  - Biomechanical gait & encounter clips: `Fox_Idle`, `Fox_CarryWalk`, `Fox_SneakProwl`, `Fox_SprintRun`,
    `Fox_NeckGrabShake`, and `Fox_PickupRotateShake`, plus `JawGripSocket` and `LimpChicken*` contracts.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets" / "blender_source" / "predator_fox.blend"
MODEL = ROOT / "assets" / "models" / "predator_fox.glb"
PREVIEW = ROOT / "captures" / "predator_fox_carry.png"


def material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float = 0.76,
    metallic: float = 0.0,
) -> bpy.types.Material:
    value = bpy.data.materials.new(name)
    value.diffuse_color = color
    value.use_nodes = True
    shader = value.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if "IOR Level" in shader.inputs:
        shader.inputs["IOR Level"].default_value = 0.32 if metallic == 0.0 else 0.50
    return value


def smooth(obj: bpy.types.Object) -> None:
    for polygon in obj.data.polygons:
        polygon.use_smooth = True


def smoothstep(low: float, high: float, value: float) -> float:
    if high <= low:
        return 0.0
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def sphere(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material | None = None,
    segments: int = 26,
    rings: int = 16,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, location=location, rotation=rotation)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    smooth(obj)
    return obj


def cone(
    name: str,
    location: tuple[float, float, float],
    radius1: float,
    radius2: float,
    depth: float,
    mat: bpy.types.Material | None,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    vertices: int = 20,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
        location=location,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if mat is not None:
        obj.data.materials.append(mat)
    smooth(obj)
    return obj


def beveled_box(
    name: str,
    location: tuple[float, float, float],
    dims: tuple[float, float, float],
    mat: bpy.types.Material,
    bevel: float = 0.008,
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segments: int = 2,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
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
    smooth(obj)
    return obj


def cylinder_between(
    name: str,
    start: tuple[float, float, float],
    end: tuple[float, float, float],
    r1: float,
    r2: float,
    mat: bpy.types.Material | None = None,
    vertices: int = 18,
) -> bpy.types.Object:
    s_vec, e_vec = Vector(start), Vector(end)
    delta = e_vec - s_vec
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=r1,
        radius2=r2,
        depth=max(0.002, delta.length),
        location=(s_vec + e_vec) * 0.5,
    )
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(delta.normalized())
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.rotation_mode = "XYZ"
    if mat is not None:
        obj.data.materials.append(mat)
    smooth(obj)
    return obj


def join_parts(parts: list[bpy.types.Object], name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    smooth(obj)
    obj.select_set(False)
    return obj


def join_and_remesh(parts: list[bpy.types.Object], name: str, voxel_size: float, target_tris: int) -> bpy.types.Object:
    obj = join_parts(parts, name)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    obj.data.remesh_voxel_size = voxel_size
    obj.data.remesh_voxel_adaptivity = 0.0
    bpy.ops.object.voxel_remesh()
    tris = sum(max(0, len(p.vertices) - 2) for p in obj.data.polygons)
    if tris > target_tris:
        dec = obj.modifiers.new("FoxDecimate", "DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = max(0.08, min(1.0, target_tris / tris))
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
    tri_mod = obj.modifiers.new("FoxTriangulate", "TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=tri_mod.name)
    smooth(obj)
    obj.select_set(False)
    return obj


def parent_bone(obj: bpy.types.Object, armature: bpy.types.Object, bone: str) -> None:
    matrix = obj.matrix_world.copy()
    obj.parent = armature
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    obj.matrix_world = matrix


def empty(name: str, location: tuple[float, float, float], display_size: float = 0.035) -> bpy.types.Object:
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_type = "SPHERE"
    obj.empty_display_size = display_size
    obj.location = location
    return obj


def make_two_sided_grid_patch(
    name: str,
    nu: int,
    nv: int,
    inner_outer_fn,
    mat: bpy.types.Material,
    bevel: float = 0.0025,
) -> bpy.types.Object:
    """Build a watertight 2-sided manifold cloth patch from inner_outer_fn(iu, iv) -> (Vector_in, Vector_out)."""
    bm = bmesh.new()
    in_g, out_g = [], []
    for iu in range(nu):
        ir, orow = [], []
        for iv in range(nv):
            p_in, p_out = inner_outer_fn(iu, iv)
            ir.append(bm.verts.new(tuple(p_in)))
            orow.append(bm.verts.new(tuple(p_out)))
        in_g.append(ir)
        out_g.append(orow)

    for iu in range(nu - 1):
        for iv in range(nv - 1):
            bm.faces.new((out_g[iu][iv], out_g[iu + 1][iv], out_g[iu + 1][iv + 1], out_g[iu][iv + 1]))
            bm.faces.new((in_g[iu][iv], in_g[iu][iv + 1], in_g[iu + 1][iv + 1], in_g[iu + 1][iv]))
    for iu in range(nu - 1):
        bm.faces.new((in_g[iu][0], out_g[iu][0], out_g[iu + 1][0], in_g[iu + 1][0]))
        bm.faces.new((out_g[iu][nv - 1], in_g[iu][nv - 1], in_g[iu + 1][nv - 1], out_g[iu + 1][nv - 1]))
    for iv in range(nv - 1):
        bm.faces.new((out_g[0][iv], in_g[0][iv], in_g[0][iv + 1], out_g[0][iv + 1]))
        bm.faces.new((in_g[nu - 1][iv], out_g[nu - 1][iv], out_g[nu - 1][iv + 1], in_g[nu - 1][iv + 1]))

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
        mod = obj.modifiers.new("SuitRoll", "BEVEL")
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


# ---------------------------------------------------------------------------
# Anatomical Quadruped Armature (deterministic +X = Global Right roll)
# ---------------------------------------------------------------------------

def add_bones() -> bpy.types.Object:
    bpy.ops.object.armature_add(enter_editmode=True, location=(0.0, 0.0, 0.0))
    armature = bpy.context.object
    armature.name = "FoxArmature"
    armature.data.name = "FoxArmature"
    edit = armature.data.edit_bones
    root = edit[0]
    root.name = "root"
    root.head = (0.0, 0.0, 0.0)
    root.tail = (0.0, 0.0, 0.52)

    specs = [
        ("pelvis", (0.0, 0.08, 0.77), (0.0, 0.38, 0.78), "root"),
        ("spine", (0.0, 0.08, 0.77), (0.0, -0.15, 0.81), "root"),
        ("chest", (0.0, -0.15, 0.81), (0.0, -0.38, 0.88), "spine"),
        ("neck", (0.0, -0.34, 0.92), (0.0, -0.48, 1.18), "chest"),
        ("head", (0.0, -0.48, 1.18), (0.0, -0.82, 1.30), "neck"),
        ("jaw", (0.0, -0.58, 1.19), (0.0, -0.86, 1.15), "head"),
        ("ear_L", (-0.168, -0.44, 1.41), (-0.235, -0.40, 1.76), "head"),
        ("ear_R", (0.168, -0.44, 1.41), (0.235, -0.40, 1.76), "head"),
        ("tail", (0.0, 0.38, 0.78), (0.0, 0.74, 0.84), "pelvis"),
        ("tail_mid", (0.0, 0.74, 0.84), (0.0, 1.12, 0.98), "tail"),
        ("tail_tip", (0.0, 1.12, 0.98), (0.0, 1.46, 0.94), "tail_mid"),
        # 3-segment digitigrade forelimbs
        ("leg_FL", (-0.215, -0.28, 0.69), (-0.215, -0.19, 0.42), "chest"),
        ("shin_FL", (-0.215, -0.19, 0.42), (-0.215, -0.26, 0.14), "leg_FL"),
        ("paw_FL", (-0.215, -0.26, 0.14), (-0.215, -0.39, 0.03), "shin_FL"),
        ("leg_FR", (0.215, -0.28, 0.69), (0.215, -0.19, 0.42), "chest"),
        ("shin_FR", (0.215, -0.19, 0.42), (0.215, -0.26, 0.14), "leg_FR"),
        ("paw_FR", (0.215, -0.26, 0.14), (0.215, -0.39, 0.03), "shin_FR"),
        # 3-segment digitigrade hindlimbs
        ("leg_BL", (-0.230, 0.28, 0.69), (-0.230, 0.16, 0.41), "pelvis"),
        ("shin_BL", (-0.230, 0.16, 0.41), (-0.230, 0.35, 0.21), "leg_BL"),
        ("paw_BL", (-0.230, 0.35, 0.21), (-0.230, 0.21, 0.03), "shin_BL"),
        ("leg_BR", (0.230, 0.28, 0.69), (0.230, 0.16, 0.41), "pelvis"),
        ("shin_BR", (0.230, 0.16, 0.41), (0.230, 0.35, 0.21), "leg_BR"),
        ("paw_BR", (0.230, 0.35, 0.21), (0.230, 0.21, 0.03), "shin_BR"),
    ]
    for b_name, head, tail, parent_name in specs:
        bone = edit.new(b_name)
        bone.head = head
        bone.tail = tail
        bone.parent = edit[parent_name]

    right_vec = Vector((1.0, 0.0, 0.0))
    for bone in edit:
        y_dir = (bone.tail - bone.head).normalized()
        z_dir = right_vec.cross(y_dir)
        if z_dir.length > 0.001:
            bone.align_roll(z_dir.normalized())

    bpy.ops.object.mode_set(mode="POSE")
    for pb in armature.pose.bones:
        pb.rotation_mode = "XYZ"
    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


# ---------------------------------------------------------------------------
# Torso Skinning & True Savile-Row Quadruped Tailoring (Front Chest + Saddle!)
# ---------------------------------------------------------------------------

def assign_torso_weights(obj: bpy.types.Object, armature: bpy.types.Object) -> None:
    """Smoothly weight a torso/clothing mesh across pelvis, spine, chest, and neck."""
    groups = {n: obj.vertex_groups.new(name=n) for n in ("pelvis", "spine", "chest", "neck")}
    for v in obj.data.vertices:
        y, z = v.co.y, v.co.z
        w_neck = smoothstep(0.95, 1.15, z) * smoothstep(-0.24, -0.44, y)
        rem = 1.0 - w_neck
        w_pelvis = rem * smoothstep(0.06, 0.30, y)
        w_chest = rem * smoothstep(-0.08, -0.32, y)
        w_spine = max(0.0, rem - w_pelvis - w_chest)
        for g_name, w in (("pelvis", w_pelvis), ("spine", w_spine), ("chest", w_chest), ("neck", w_neck)):
            if w > 0.0005:
                groups[g_name].add([v.index], w, "REPLACE")
    mod = obj.modifiers.new(name=f"{obj.name}_Skin", type="ARMATURE")
    mod.object = armature
    mod.use_deform_preserve_volume = True


def build_fox_surface_samplers(torso_obj: bpy.types.Object):
    """Build BOTH:
      1) `sample_saddle(phi, y)` — cylindrical envelope around the ribcage/back/belly (y in [-0.34, +0.18])
      2) `sample_breast_y(x, z)` — anterior raycast onto the proud front chest (-Y face, x in [-0.24, +0.24], z in [0.60, 1.10])
    """
    verts = [tuple(v.co) for v in torso_obj.data.vertices]
    polys = [tuple(p.vertices) for p in torso_obj.data.polygons]
    bvh = BVHTree.FromPolygons(verts, polys)

    # 1. Cylindrical saddle/ribcage sampler
    phi_n = 88
    y_min, y_max, y_n = -0.38, 0.22, 36

    def z_axis(y: float) -> float:
        return 0.80 - 0.12 * y

    raw_cyl = [[0.23 for _ in range(y_n)] for _ in range(phi_n)]
    for ip in range(phi_n):
        phi = -math.pi + math.tau * ip / phi_n
        sx, cz = math.sin(phi), math.cos(phi)
        ray_dir = Vector((-sx, 0.0, -cz))
        for iy in range(y_n):
            y = y_min + (y_max - y_min) * iy / (y_n - 1)
            zc = z_axis(y)
            hit, _, _, _ = bvh.ray_cast(Vector((sx * 1.0, y, zc + cz * 1.0)), ray_dir, 1.0)
            if hit is not None:
                raw_cyl[ip][iy] = math.hypot(hit.x, hit.z - zc)

    env_cyl = [[max(raw_cyl[(ip + dp) % phi_n][max(0, min(y_n - 1, iy + dy))] for dp in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1)) for iy in range(y_n)] for ip in range(phi_n)]
    for _ in range(2):
        env_cyl = [[sum(env_cyl[(ip + dp) % phi_n][max(0, min(y_n - 1, iy + dy))] for dp in (-1, 0, 1) for dy in (-1, 0, 1)) / 9.0 for iy in range(y_n)] for ip in range(phi_n)]

    def sample_saddle(phi: float, y: float) -> tuple[float, float]:
        wf = ((phi + math.pi) % math.tau) / math.tau * phi_n
        p0 = int(math.floor(wf)) % phi_n
        tp = wf - math.floor(wf)
        yf = max(0.0, min(float(y_n - 1), (y - y_min) / (y_max - y_min) * (y_n - 1)))
        j0 = min(y_n - 2, int(math.floor(yf)))
        tj = yf - j0
        r0 = env_cyl[p0][j0] * (1.0 - tp) + env_cyl[(p0 + 1) % phi_n][j0] * tp
        r1 = env_cyl[p0][j0 + 1] * (1.0 - tp) + env_cyl[(p0 + 1) % phi_n][j0 + 1] * tp
        return r0 * (1.0 - tj) + r1 * tj, z_axis(y)

    # 2. Front-chest (-Y) sampler `y_chest(x, z)` (returns most-forward negative Y at (x, z))
    xn, zn = 33, 33
    x_lo, x_hi = -0.24, 0.24
    z_lo, z_hi = 0.60, 1.12
    raw_front = [[-0.44 for _ in range(zn)] for _ in range(xn)]
    for ix in range(xn):
        x = x_lo + (x_hi - x_lo) * ix / (xn - 1)
        for iz in range(zn):
            z = z_lo + (z_hi - z_lo) * iz / (zn - 1)
            hit, _, _, _ = bvh.ray_cast(Vector((x, -1.20, z)), Vector((0.0, 1.0, 0.0)), 1.25)
            if hit is not None:
                raw_front[ix][iz] = hit.y
            else:
                raw_front[ix][iz] = -0.44 + 0.35 * (x * x)

    # Min-Y envelope (most forward -Y) + smooth drape
    env_front = [[min(raw_front[max(0, min(xn - 1, ix + dx))][max(0, min(zn - 1, iz + dz))] for dx in (-1, 0, 1) for dz in (-1, 0, 1)) for iz in range(zn)] for ix in range(xn)]
    for _ in range(2):
        env_front = [[sum(env_front[max(0, min(xn - 1, ix + dx))][max(0, min(zn - 1, iz + dz))] for dx in (-1, 0, 1) for dz in (-1, 0, 1)) / 9.0 for iz in range(zn)] for ix in range(xn)]

    def sample_breast_y(x: float, z: float) -> float:
        xf = max(0.0, min(float(xn - 1), (x - x_lo) / (x_hi - x_lo) * (xn - 1)))
        zf = max(0.0, min(float(zn - 1), (z - z_lo) / (z_hi - z_lo) * (zn - 1)))
        i0 = min(xn - 2, int(math.floor(xf)))
        k0 = min(zn - 2, int(math.floor(zf)))
        tx, tz = xf - i0, zf - k0
        y0 = env_front[i0][k0] * (1.0 - tx) + env_front[i0 + 1][k0] * tx
        y1 = env_front[i0][k0 + 1] * (1.0 - tx) + env_front[i0 + 1][k0 + 1] * tx
        return y0 * (1.0 - tz) + y1 * tz

    return sample_saddle, sample_breast_y


def build_corporate_raider_attire(
    armature: bpy.types.Object,
    torso_obj: bpy.types.Object,
    mats: dict[str, bpy.types.Material],
) -> None:
    """Sculpt true Savile-Row quadruped waistcoat:
      - Proud front-chest V-neck waistcoat panels + rolled satin lapels + 6 gold buttons
      - Crisp white dress-shirt front plastron + sharp folded spread collar points (zero neck-donut!)
      - Proud front-chest silk cobalt tie + Windsor knot + gold tie bar
      - Over-shoulder straps + contoured dorsal/flank saddle + rear gold cinch buckle + crimson pocket square
      - French dress-shirt cuffs with gold cufflinks on both forearms
    """
    navy = mats["navy"]
    lapel = mats["lapel"]
    shirt = mats["shirt"]
    blue = mats["blue"]
    gold = mats["gold"]
    crimson = mats["crimson"]
    sample_saddle, sample_breast_y = build_fox_surface_samplers(torso_obj)

    def saddle_pt(phi: float, y: float, off: float) -> Vector:
        br, zc = sample_saddle(phi, y)
        r = br + off
        return Vector((r * math.sin(phi), y, zc + r * math.cos(phi)))

    def chest_pt(x: float, z: float, fwd_off: float) -> Vector:
        # Outward normal on the sloped front chest points predominantly (-Y) with slightradial (+/-X) curve
        yb = sample_breast_y(x, z)
        nx = x * 1.15
        n_vec = Vector((nx, -1.0, 0.08)).normalized()
        return Vector((x, yb, z)) + n_vec * fwd_off

    def orient_on_saddle(
        obj: bpy.types.Object,
        phi: float,
        y: float,
        off: float,
        extra_rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ) -> bpy.types.Object:
        pos = saddle_pt(phi, y, off)
        rot_y = Matrix.Rotation(phi, 4, "Y")
        ex = Matrix.Rotation(extra_rot[0], 4, "X") @ Matrix.Rotation(extra_rot[1], 4, "Y") @ Matrix.Rotation(extra_rot[2], 4, "Z")
        obj.matrix_world = Matrix.Translation(pos) @ rot_y @ ex
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        obj.select_set(False)
        return obj

    vest_parts: list[bpy.types.Object] = []

    # 1. Crisp White Dress Shirt Plastron & Sharp Folded Spread Collar Wings on Front Chest
    vest_parts.append(make_two_sided_grid_patch(
        "FoxShirtBib", 13, 10,
        lambda iu, iv: (
            chest_pt(-0.125 + 0.250 * (iu / 12.0), 0.81 + 0.23 * (iv / 9.0), 0.005),
            chest_pt(-0.125 + 0.250 * (iu / 12.0), 0.81 + 0.23 * (iv / 9.0), 0.015),
        ),
        shirt, 0.002,
    ))
    # Center stitched shirt placket strip
    vest_parts.append(make_two_sided_grid_patch(
        "FoxShirtPlacket", 5, 8,
        lambda iu, iv: (
            chest_pt(-0.022 + 0.044 * (iu / 4.0), 0.82 + 0.20 * (iv / 7.0), 0.013),
            chest_pt(-0.022 + 0.044 * (iu / 4.0), 0.82 + 0.20 * (iv / 7.0), 0.019),
        ),
        shirt, 0.0015,
    ))
    # Two sharp, crisp folded triangular spread dress-shirt collar wings at the throat
    for side in (-1.0, 1.0):
        def collar_wing_fn(iu: int, iv: int, s: float = side):
            tu = iu / 6.0  # 0 at center throat -> 1 at outer collar point
            tv = iv / 4.0  # 0 at lower point edge -> 1 at top neck fold
            x = s * (0.018 + 0.135 * tu)
            z_lo = 1.005 - 0.052 * tu
            z_hi = 1.068 - 0.015 * tu
            z = z_lo + (z_hi - z_lo) * tv
            flare = 0.010 * tu * (1.0 - tv * 0.5)
            return chest_pt(x, z, 0.015 + flare), chest_pt(x, z, 0.024 + flare)
        vest_parts.append(make_two_sided_grid_patch(f"FoxCollarWing_{side}", 7, 5, collar_wing_fn, shirt, 0.002))

    # 2. Proud Front-Chest Waistcoat Quarters (V-Neck + Twin Savile-Row Points + Rolled Satin Lapels + 6 Gold Buttons!)
    for side in (-1.0, 1.0):
        x_in_bias = -0.010 if side > 0.0 else 0.002
        lap_lift = 0.0025 if side > 0.0 else 0.0

        def front_vest_fn(iu: int, iv: int, s: float = side, xb: float = x_in_bias, ll: float = lap_lift):
            tv = iv / 13.0  # 0 at bottom pointed hem -> 1 at top shoulder
            z_inner = 0.675 + (0.845 - 0.675) * min(1.0, tv / 0.52) if tv <= 0.52 else 0.845 + (1.055 - 0.845) * ((tv - 0.52) / 0.48)
            # Inner edge: buttoned center up to z=0.845, then opens into sharp V-neck up to x=0.125 at collarbone!
            if tv <= 0.52:
                x_in = xb
            else:
                v_t = (tv - 0.52) / 0.48
                x_in = 0.008 + 0.122 * (v_t ** 0.92)
            # Outer edge: tapers from Savile-Row tip at bottom (0.095) out to chest rib (0.205), then narrows to shoulder strap (0.195)
            x_out = 0.105 + 0.100 * math.sin(min(1.0, tv * 1.15) * math.pi * 0.72)
            if tv > 0.75:
                x_out = max(x_in + 0.058, x_out)
            tu = iu / 9.0
            x = s * (x_in + (x_out - x_in) * tu)
            # Classic Savile-Row pointed bottom hem dip at tu = 0.45
            hem_dip = -0.048 * math.sin(tu * math.pi) * ((1.0 - tv) ** 2.2)
            z = z_inner + hem_dip
            lift = ll * (1.0 - smoothstep(0.0, 0.35, tu))
            return chest_pt(x, z, 0.014 + lift), chest_pt(x, z, 0.029 + lift)

        vest_parts.append(make_two_sided_grid_patch(f"FoxFrontVest_{side}", 10, 14, front_vest_fn, navy, 0.0025))

        # Rolled Satin Notched Lapel along the Front Chest V-Neck
        def front_lapel_fn(iu: int, iv: int, s: float = side, ll: float = lap_lift):
            tv = iv / 9.0
            x_in = 0.010 + 0.120 * (tv ** 0.92)
            w_x = 0.054 * math.sin(min(1.0, tv * 1.1) * math.pi * 0.78) + 0.018
            if 0.64 < tv < 0.76:
                w_x *= 0.72
            tu = iu / 3.0
            x = s * (x_in + w_x * tu)
            z = 0.842 + 0.208 * tv - 0.012 * tu
            return chest_pt(x, z, 0.026 + ll), chest_pt(x, z, 0.036 + ll)

        vest_parts.append(make_two_sided_grid_patch(f"FoxFrontLapel_{side}", 4, 10, front_lapel_fn, lapel, 0.002))

        # Over-Shoulder Suit Straps arching cleanly from Front Collarbone (z=1.05, y=-0.42) into Dorsal Saddle (y=-0.26)
        def shoulder_strap_fn(iu: int, iv: int, s: float = side):
            tu = iu / 4.0
            tv = iv / 8.0
            # Interpolate smoothly from front collarbone chest_pt to dorsal saddle_pt!
            x_f = s * (0.125 + 0.068 * tu)
            p_front_in = chest_pt(x_f, 1.045, 0.014)
            p_front_out = chest_pt(x_f, 1.045, 0.029)
            phi_s = s * (0.42 + 0.36 * tu)
            p_back_in = saddle_pt(phi_s, -0.25, 0.009)
            p_back_out = saddle_pt(phi_s, -0.25, 0.024)
            arch_z = Vector((0.0, 0.0, 0.036 * math.sin(tv * math.pi)))
            pin = p_front_in.lerp(p_back_in, tv) + arch_z
            pout = p_front_out.lerp(p_back_out, tv) + arch_z
            return pin, pout

        vest_parts.append(make_two_sided_grid_patch(f"FoxShoulderStrap_{side}", 5, 9, shoulder_strap_fn, navy, 0.0025))

        # Under-Arm Rib Band connecting lower Front Chest Vest seamlessly under the shoulder scye into the Flank Saddle!
        def underarm_band_fn(iu: int, iv: int, s: float = side):
            tu = iu / 4.0  # height band (z = 0.66..0.75 at front -> phi = 2.55..2.05 at saddle)
            tv = iv / 8.0  # front chest -> under armpit -> flank saddle
            z_f = 0.675 + 0.085 * tu
            x_f = s * (0.145 + 0.045 * tu)
            p_front_in = chest_pt(x_f, z_f, 0.013)
            p_front_out = chest_pt(x_f, z_f, 0.028)
            phi_b = s * (2.52 - 0.48 * tu)
            p_back_in = saddle_pt(phi_b, -0.135, 0.008)
            p_back_out = saddle_pt(phi_b, -0.135, 0.023)
            # Tuck slightly inward/downward under the deltoid armpit at mid-span so leg_FL/FR never touches it
            tuck = Vector((-s * 0.018 * math.sin(tv * math.pi), 0.0, -0.022 * math.sin(tv * math.pi)))
            return p_front_in.lerp(p_back_in, tv) + tuck, p_front_out.lerp(p_back_out, tv) + tuck

        vest_parts.append(make_two_sided_grid_patch(f"FoxUnderArmBand_{side}", 5, 9, underarm_band_fn, navy, 0.002))

    # Double-Breasted 6 Gold Front Chest Buttons
    for z_b in (0.705, 0.768, 0.830):
        for sx_b in (-0.044, 0.044):
            p_b = chest_pt(sx_b, z_b, 0.032)
            vest_parts.append(sphere(f"FoxFrontBtn_{sx_b}_{z_b}", tuple(p_b), (0.016, 0.010, 0.016), gold, 14, 8))

    # 3. Proud Front-Chest Cobalt Silk Tie + Windsor Knot + Gold Tie Bar!
    p_knot = chest_pt(0.0, 1.008, 0.030)
    vest_parts.append(beveled_box("FoxTieKnot", tuple(p_knot), (0.068, 0.032, 0.056), blue, 0.010, (0.18, 0.0, 0.0)))

    def front_tie_fn(iu: int, iv: int):
        tv = iv / 11.0  # 0 at tip (z=0.725) -> 1 under knot (z=0.990)
        z = 0.725 + 0.265 * tv
        if tv < 0.22:
            half_w = max(0.003, 0.050 * (tv / 0.22))
        else:
            half_w = 0.050 - 0.022 * ((tv - 0.22) / 0.78)
        x = (-1.0 + 2.0 * (iu / 4.0)) * half_w
        # Sits cleanly over shirt bib above z=0.84, and neatly tucks/drapes over top waistcoat closure!
        depth_lift = 0.033 if z < 0.855 else 0.027
        ridge = 0.004 * (1.0 - abs(-1.0 + 2.0 * (iu / 4.0)))
        return chest_pt(x, z, depth_lift - 0.008), chest_pt(x, z, depth_lift + ridge)

    vest_parts.append(make_two_sided_grid_patch("FoxTieBlade", 5, 12, front_tie_fn, blue, 0.002))

    p_clip = chest_pt(0.008, 0.895, 0.034)
    vest_parts.append(beveled_box("FoxTieBar", tuple(p_clip), (0.082, 0.014, 0.016), gold, 0.003, (0.16, 0.0, 0.0)))

    # 4. Contoured 360-Degree Dorsal & Ribcage Saddle Waistcoat (behind Foreleg Armholes, y = -0.26 .. +0.15)
    def saddle_y_bounds(u: float) -> tuple[float, float]:
        # Front armhole curve behind shoulder: -0.26 at dorsal spine, curving back to -0.105 behind elbow (u=1.95), then -0.14 under sternum
        if u <= 0.78:
            yf = -0.26
        elif u <= 1.95:
            yf = -0.26 + 0.155 * smoothstep(0.78, 1.95, u)
        else:
            yf = -0.105 - 0.035 * smoothstep(1.95, math.pi, u)
        # Rear waist hem: twin Savile-Row points (+0.155) at u=0.38, dorsal center notch (+0.105), tapering under waist (+0.065)
        if u <= 0.38:
            yb = 0.105 + 0.050 * math.sin((u / 0.38) * math.pi * 0.5)
        elif u <= 1.85:
            yb = 0.155 - 0.065 * smoothstep(0.38, 1.85, u)
        else:
            yb = 0.090 - 0.025 * smoothstep(1.85, math.pi, u)
        return yf, yb

    for side in (-1.0, 1.0):
        nu_s, nv_s = 26, 11

        def saddle_side_fn(iu: int, iv: int, s: float = side):
            u = math.pi * (iu / (nu_s - 1))
            yf, yb = saddle_y_bounds(u)
            y = yf + (yb - yf) * (iv / (nv_s - 1))
            return saddle_pt(s * u, y, 0.008), saddle_pt(s * u, y, 0.023)

        vest_parts.append(make_two_sided_grid_patch(f"FoxSaddleQuarter_{side}", nu_s, nv_s, saddle_side_fn, navy, 0.0025))

        # Flank Jetted Suit Pockets + Satin Armhole Trim
        def flank_pocket_fn(iu: int, iv: int, s: float = side):
            u = 0.92 + 0.44 * (iu / 6.0)
            y = -0.035 + 0.030 * (iv / 2.0) + 0.012 * (iu / 6.0)
            return saddle_pt(s * u, y, 0.021), saddle_pt(s * u, y, 0.030)

        vest_parts.append(make_two_sided_grid_patch(f"FoxFlankPocket_{side}", 7, 3, flank_pocket_fn, lapel, 0.002))

    # Folded Crimson Silk Pocket Square in Left Flank Pocket + Gold Watch Chain on Right Flank
    for pk_i, (pk_u, pk_y, pk_rz) in enumerate(((-1.06, -0.042, 0.42), (-1.19, -0.036, 0.64))):
        sq = beveled_box(f"FoxPocketSquare_{pk_i}", (0.0, 0.0, 0.0), (0.040, 0.042, 0.010), crimson, 0.003)
        vest_parts.append(orient_on_saddle(sq, pk_u, pk_y, 0.027, (0.0, 0.0, pk_rz)))

    for lk_i in range(8):
        t = lk_i / 7.0
        u_lk = 1.65 * (1.0 - t) + 1.05 * t
        y_lk = -0.10 * (1.0 - t) + (-0.03) * t + math.sin(t * math.pi) * 0.035
        lk = sphere(f"FoxWatchLink_{lk_i}", (0.0, 0.0, 0.0), (0.011, 0.010, 0.008), gold, 10, 6)
        vest_parts.append(orient_on_saddle(lk, u_lk, y_lk, 0.027))

    # Dorsal Satin Martingale Cinch-Belt & Gold Buckle on Back
    vest_parts.append(make_two_sided_grid_patch(
        "FoxBackMartingale", 13, 3,
        lambda iu, iv: (
            saddle_pt(-0.56 + 1.12 * (iu / 12.0), 0.038 + 0.034 * (iv / 2.0), 0.021),
            saddle_pt(-0.56 + 1.12 * (iu / 12.0), 0.038 + 0.034 * (iv / 2.0), 0.030),
        ),
        lapel, 0.002,
    ))
    buckle = beveled_box("FoxBackBuckle", (0.0, 0.0, 0.0), (0.072, 0.050, 0.014), gold, 0.004, segments=2)
    vest_parts.append(orient_on_saddle(buckle, 0.0, 0.055, 0.031))

    tailored_suit = join_parts(vest_parts, "FoxWaistcoat")
    tailored_suit.parent = armature
    assign_torso_weights(tailored_suit, armature)

    # 5. Crisp Rolled White Dress-Shirt Cuffs + Gold Cufflinks on both Forearms
    for side, shin_bone in ((-1.0, "shin_FL"), (1.0, "shin_FR")):
        cx = side * 0.215
        cuff_band = cylinder_between(
            f"FoxShirtCuff_{shin_bone}",
            (cx, -0.232, 0.255),
            (cx, -0.248, 0.195),
            0.066,
            0.070,
            shirt,
            20,
        )
        link_stud = sphere(
            f"FoxCufflink_{shin_bone}",
            (cx + side * 0.066, -0.238, 0.225),
            (0.012, 0.016, 0.016),
            gold,
            12,
            8,
        )
        cuff_unit = join_parts([cuff_band, link_stud], f"FoxCuff_{shin_bone}")
        parent_bone(cuff_unit, armature, shin_bone)


# ---------------------------------------------------------------------------
# Detailed Vulpine Body, Lofted Cupped Ears, Sleek Skull, & Brush Tail
# ---------------------------------------------------------------------------

def build_sweeping_brush_tail(orange: bpy.types.Material, cream: bpy.types.Material) -> bpy.types.Object:
    """32-station plush S-curved vulpine brush tail with layered fur fluting & snowy tip."""
    p0 = Vector((0.0, 0.36, 0.78))
    p1 = Vector((0.0, 0.74, 0.72))
    p2 = Vector((0.0, 1.14, 1.08))
    p3 = Vector((0.0, 1.50, 0.96))
    stations = 32
    ring_verts = 20
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []

    for i in range(stations + 1):
        t = i / stations
        u = 1.0 - t
        pos = (u ** 3) * p0 + 3.0 * (u ** 2) * t * p1 + 3.0 * u * (t ** 2) * p2 + (t ** 3) * p3
        deriv = (
            3.0 * (u ** 2) * (p1 - p0)
            + 6.0 * u * t * (p2 - p1)
            + 3.0 * (t ** 2) * (p3 - p2)
        ).normalized()
        right = deriv.cross(Vector((0.0, 0.0, 1.0)))
        if right.length < 0.001:
            right = Vector((1.0, 0.0, 0.0))
        right = right.normalized()
        up = right.cross(deriv).normalized()

        plush_env = math.sin(min(1.0, (t + 0.07) * 0.93) * math.pi) ** 0.68
        radius_x = max(0.012, 0.225 * plush_env * (1.0 - 0.38 * (t ** 2.5)))
        radius_z = max(0.012, 0.245 * plush_env * (1.0 - 0.38 * (t ** 2.5)))
        for k in range(ring_verts):
            ang = math.tau * k / ring_verts
            tuft = 1.0 + 0.085 * math.sin(ang * 8.0 + t * 22.0) * math.sin(t * math.pi)
            chevron = 0.016 * math.cos(ang * 4.0) * math.sin(t * 28.0) * math.sin(t * math.pi)
            offset = right * (math.cos(ang) * radius_x * tuft) + up * (math.sin(ang) * radius_z * tuft) + deriv * chevron
            verts.append(tuple(pos + offset))

    for i in range(stations):
        b0 = i * ring_verts
        b1 = (i + 1) * ring_verts
        for k in range(ring_verts):
            kn = (k + 1) % ring_verts
            faces.append((b0 + k, b0 + kn, b1 + kn, b1 + k))
    base_c = len(verts)
    verts.append(tuple(p0))
    tip_c = len(verts)
    verts.append(tuple(p3))
    for k in range(ring_verts):
        kn = (k + 1) % ring_verts
        faces.append((base_c, kn, k))
        last = stations * ring_verts
        faces.append((tip_c, last + k, last + kn))

    mesh = bpy.data.meshes.new("FoxTailBrushMesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(orange)
    mesh.materials.append(cream)
    for poly in mesh.polygons:
        poly.use_smooth = True
        c = poly.center
        angle = math.atan2(c.x, c.z - 0.98)
        zig = 0.055 * math.cos(angle * 5.0)
        poly.material_index = 1 if c.y > 1.14 + zig else 0
    obj = bpy.data.objects.new("FoxTailBrush", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build_sculpted_ear(
    side: int,
    orange: bpy.types.Material,
    dark: bpy.types.Material,
    ruff: bpy.types.Material,
) -> bpy.types.Object:
    """Seamless lofted cupped vulpine pinna (zero cone-stacking ledges!) + inner cream ear-tufts."""
    sx = float(side)
    stations = 12
    ring_n = 18
    verts: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    # Root nestled into cranium at (sx * 0.155, -0.45, 1.38) -> sleek pointed tip at (sx * 0.255, -0.40, 1.77)
    base_pt = Vector((sx * 0.148, -0.455, 1.375))
    tip_pt = Vector((sx * 0.255, -0.395, 1.775))
    axis = (tip_pt - base_pt).normalized()
    # Forward (-Y) is cupped concha side; lateral is perpendicular
    fwd = Vector((-sx * 0.18, -0.96, 0.18)).normalized()
    lat = axis.cross(fwd).normalized()
    fwd = lat.cross(axis).normalized()

    for i in range(stations + 1):
        t = i / stations
        # Smooth teardrop taper from skull base to sharp curved tip
        w_env = (1.0 - t ** 1.35) * (0.85 + 0.25 * math.sin(t * math.pi))
        half_w = max(0.005, 0.108 * w_env)
        thick = max(0.004, 0.052 * (1.0 - t ** 1.2))
        cup_depth = 0.036 * math.sin(t * math.pi) * (1.0 - t * 0.4)
        center = base_pt.lerp(tip_pt, t) + fwd * (-0.014 * math.sin(t * math.pi))
        for k in range(ring_n):
            ang = math.tau * k / ring_n
            ca, sa = math.cos(ang), math.sin(ang)  # ca: lateral width, sa > 0: front concha, sa < 0: convex velvet back
            if sa > 0.0:
                # Recessed concave front concha hollow!
                y_local = thick * 0.28 * sa - cup_depth * (sa ** 1.6) * (1.0 - ca * ca * 0.5)
            else:
                # Rounded dorsal velvet ear back
                y_local = thick * sa
            pt = center + lat * (half_w * ca) + fwd * y_local
            verts.append(tuple(pt))

    for i in range(stations):
        b0 = i * ring_n
        b1 = (i + 1) * ring_n
        for k in range(ring_n):
            kn = (k + 1) % ring_n
            faces.append((b0 + k, b0 + kn, b1 + kn, b1 + k))
    bot_c = len(verts)
    verts.append(tuple(base_pt))
    tip_c = len(verts)
    verts.append(tuple(tip_pt))
    for k in range(ring_n):
        kn = (k + 1) % ring_n
        faces.append((bot_c, kn, k))
        last = stations * ring_n
        faces.append((tip_c, last + k, last + kn))

    mesh = bpy.data.meshes.new(f"FoxEarLoft_{side}Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(orange)
    mesh.materials.append(dark)
    mesh.materials.append(ruff)
    for p_idx, poly in enumerate(mesh.polygons):
        poly.use_smooth = True
        if p_idx < stations * ring_n:
            row_i = p_idx // ring_n
            col_k = p_idx % ring_n
            ang_mid = math.tau * (col_k + 0.5) / ring_n
            sa_mid = math.sin(ang_mid)
            if sa_mid > 0.38 and 1 <= row_i <= 8:
                # Smooth quad-ring inner cream/velvet concha hollow
                poly.material_index = 2 if row_i <= 4 else 1
            elif row_i >= 7 or (sa_mid < -0.20 and row_i >= 4):
                # Crisp dark-espresso ear tip & upper velvet back
                poly.material_index = 1
            else:
                poly.material_index = 0
        else:
            poly.material_index = 1 if p_idx >= stations * ring_n + ring_n else 0

    pinna = bpy.data.objects.new(f"FoxEar_{side}", mesh)
    bpy.context.collection.objects.link(pinna)
    return pinna


def build_skinned_digitigrade_limb(
    name: str,
    side: int,
    is_front: bool,
    armature: bpy.types.Object,
    orange: bpy.types.Material,
    paw_dark: bpy.types.Material,
    black: bpy.types.Material,
) -> bpy.types.Object:
    """Build a seamless voxel-sculpted 3-segment digitigrade fox limb with dark stockings & claws."""
    sx = float(side)
    suffix = ("FL" if side < 0 else "FR") if is_front else ("BL" if side < 0 else "BR")
    if is_front:
        x = sx * 0.215
        p_top = (x, -0.28, 0.71)
        p_mid = (x, -0.19, 0.42)
        p_low = (x, -0.26, 0.14)
        p_paw = (x, -0.36, 0.052)
        raw_parts = [
            sphere(f"{name}_Deltoid", (x, -0.26, 0.65), (0.098, 0.128, 0.148), None, 20, 14, (-0.22, 0.0, 0.0)),
            cylinder_between(f"{name}_Humerus", p_top, p_mid, 0.092, 0.068, None, 18),
            sphere(f"{name}_Elbow", (x, -0.175, 0.42), (0.070, 0.080, 0.074), None, 16, 12),
            cylinder_between(f"{name}_Radius", p_mid, p_low, 0.066, 0.048, None, 18),
            sphere(f"{name}_Wrist", p_low, (0.052, 0.058, 0.054), None, 16, 10),
            cylinder_between(f"{name}_Pastern", p_low, p_paw, 0.050, 0.054, None, 16),
            sphere(f"{name}_PawPad", (x, -0.375, 0.050), (0.078, 0.108, 0.046), None, 18, 12),
        ]
        toe_base_y = -0.450
    else:
        x = sx * 0.230
        p_top = (x, 0.28, 0.71)
        p_mid = (x, 0.16, 0.41)
        p_low = (x, 0.35, 0.21)
        p_paw = (x, 0.21, 0.052)
        raw_parts = [
            sphere(f"{name}_Thigh", (x, 0.25, 0.60), (0.112, 0.158, 0.178), None, 22, 14, (0.28, 0.0, 0.0)),
            cylinder_between(f"{name}_Femur", p_top, p_mid, 0.102, 0.074, None, 18),
            sphere(f"{name}_Stifle", (x, 0.145, 0.41), (0.074, 0.084, 0.078), None, 16, 12),
            cylinder_between(f"{name}_Tibia", p_mid, p_low, 0.072, 0.050, None, 18),
            sphere(f"{name}_HockPoint", (x, 0.368, 0.218), (0.052, 0.068, 0.058), None, 16, 12),
            cylinder_between(f"{name}_Metatarsus", p_low, p_paw, 0.048, 0.052, None, 16),
            sphere(f"{name}_PawPad", (x, 0.185, 0.050), (0.076, 0.106, 0.046), None, 18, 12),
        ]
        toe_base_y = 0.108

    for t_idx, tx in enumerate((-0.044, -0.015, 0.015, 0.044)):
        ty = toe_base_y - (0.020 if abs(tx) < 0.025 else 0.005)
        raw_parts.append(sphere(f"{name}_Toe_{t_idx}", (x + tx, ty, 0.042), (0.022, 0.044, 0.028), None, 14, 10))

    limb = join_and_remesh(raw_parts, name, voxel_size=0.0092, target_tris=1250)

    claw_parts = [limb]
    for t_idx, tx in enumerate((-0.044, -0.015, 0.015, 0.044)):
        ty = toe_base_y - (0.020 if abs(tx) < 0.025 else 0.005) - 0.040
        claw_parts.append(cone(f"{name}_Claw_{t_idx}", (x + tx, ty, 0.034), 0.010, 0.002, 0.032, None, (math.pi * 0.54, 0.0, 0.0), 10))
    limb = join_parts(claw_parts, name)

    limb.data.materials.append(orange)
    limb.data.materials.append(paw_dark)
    limb.data.materials.append(black)
    stocking_z = 0.275 if is_front else 0.305
    claw_y_thresh = toe_base_y - 0.046
    for poly in limb.data.polygons:
        c = poly.center
        if c.y < claw_y_thresh and c.z < 0.060:
            poly.material_index = 2
        elif c.z < stocking_z + 0.025 * math.sin(c.x * 35.0):
            poly.material_index = 1
        else:
            poly.material_index = 0

    g_up = limb.vertex_groups.new(name=f"leg_{suffix}")
    g_mid = limb.vertex_groups.new(name=f"shin_{suffix}")
    g_paw = limb.vertex_groups.new(name=f"paw_{suffix}")
    z_knee = 0.42 if is_front else 0.41
    z_ankle = 0.14 if is_front else 0.21
    for v in limb.data.vertices:
        vz = v.co.z
        w_up = smoothstep(z_knee - 0.07, z_knee + 0.07, vz)
        w_paw = 1.0 - smoothstep(z_ankle - 0.05, z_ankle + 0.05, vz)
        w_mid = max(0.0, 1.0 - w_up - w_paw)
        if w_up > 0.0005:
            g_up.add([v.index], w_up, "REPLACE")
        if w_mid > 0.0005:
            g_mid.add([v.index], w_mid, "REPLACE")
        if w_paw > 0.0005:
            g_paw.add([v.index], w_paw, "REPLACE")
    mod = limb.modifiers.new(name=f"{name}_Skin", type="ARMATURE")
    mod.object = armature
    mod.use_deform_preserve_volume = True
    limb.parent = armature
    return limb


def build_fox(armature: bpy.types.Object, mats: dict[str, bpy.types.Material]) -> None:
    orange, cream, dark, black = mats["orange"], mats["cream"], mats["dark"], mats["black"]
    paw, shirt, ruff, amber = mats["paw"], mats["shirt"], mats["ruff"], mats["amber"]

    # 1. Lithe, Athletic Voxel-Sculpted Quadruped Fox Body
    torso_parts = [
        sphere("RibcageDeep", (0.0, -0.20, 0.81), (0.245, 0.34, 0.280), None, 30, 20, (0.14, 0.0, 0.0)),
        sphere("SternumProtrusion", (0.0, -0.35, 0.80), (0.195, 0.19, 0.225), None, 24, 16, (0.22, 0.0, 0.0)),
        sphere("LumbarWaist", (0.0, 0.06, 0.79), (0.198, 0.29, 0.220), None, 26, 18),
        sphere("PelvisCroup", (0.0, 0.30, 0.79), (0.228, 0.23, 0.242), None, 28, 18, (-0.16, 0.0, 0.0)),
        sphere("ScapulaL", (-0.172, -0.25, 0.83), (0.118, 0.18, 0.195), None, 20, 14),
        sphere("ScapulaR", (0.172, -0.25, 0.83), (0.118, 0.18, 0.195), None, 20, 14),
        sphere("HaunchL", (-0.192, 0.28, 0.74), (0.130, 0.21, 0.210), None, 20, 14),
        sphere("HaunchR", (0.192, 0.28, 0.74), (0.130, 0.21, 0.210), None, 20, 14),
        sphere("NeckBase", (0.0, -0.37, 0.96), (0.188, 0.195, 0.215), None, 26, 16, (0.28, 0.0, 0.0)),
        sphere("NeckUpper", (0.0, -0.45, 1.13), (0.175, 0.180, 0.195), None, 24, 16, (0.22, 0.0, 0.0)),
    ]
    torso = join_and_remesh(torso_parts, "FoxBody", voxel_size=0.0135, target_tris=4000)
    for v in torso.data.vertices:
        p = v.co
        haunch_mask = smoothstep(0.16, 0.34, p.y) * smoothstep(0.14, 0.24, abs(p.x))
        v.co += v.normal * (haunch_mask * 0.0045 * math.sin(p.y * 44.0 + p.z * 30.0))
    torso.data.update()

    torso.data.materials.append(orange)
    torso.data.materials.append(cream)
    for poly in torso.data.polygons:
        c = poly.center
        is_underbelly = c.z < (0.63 + 0.08 * smoothstep(-0.15, -0.42, c.y)) and abs(c.x) < 0.155 and -0.48 < c.y < 0.32
        is_throat_bib = c.y < -0.40 and abs(c.x) < 0.160 and c.z < 1.16
        poly.material_index = 1 if (is_underbelly or is_throat_bib) else 0
    torso.parent = armature
    assign_torso_weights(torso, armature)

    # 2. Bespoke Skinned Corporate Raider Suiting (Front Chest V-Neck + Saddle + Collar Wings + Front Tie + Cuffs)
    build_corporate_raider_attire(armature, torso, mats)

    # 3. Sleek Sculpted Vulpine Skull, Pointed Swept Cheek Ruffs, Tapered Snout, & Fanged Lower Jaw
    head_sculpt_parts = [
        sphere("FoxCranium", (0.0, -0.49, 1.29), (0.238, 0.275, 0.222), None, 30, 20),
        sphere("FoxForehead", (0.0, -0.62, 1.315), (0.178, 0.185, 0.162), None, 24, 16, (0.28, 0.0, 0.0)),
        sphere("FoxSnoutBridge", (0.0, -0.75, 1.255), (0.118, 0.225, 0.098), None, 24, 16, (0.16, 0.0, 0.0)),
        sphere("FoxMuzzleTip", (0.0, -0.90, 1.222), (0.086, 0.145, 0.076), None, 22, 14),
        sphere("FoxUpperJawBase", (0.0, -0.68, 1.205), (0.138, 0.185, 0.068), None, 20, 14),
        sphere("FoxCheekZygomaL", (-0.185, -0.55, 1.235), (0.125, 0.145, 0.105), None, 20, 14, (0.06, 0.12, 0.26)),
        sphere("FoxCheekZygomaR", (0.185, -0.55, 1.235), (0.125, 0.145, 0.105), None, 20, 14, (0.06, -0.12, -0.26)),
    ]
    for side in (-1, 1):
        head_sculpt_parts.append(sphere(
            f"FoxOrbitalBrow_{side}",
            (side * 0.128, -0.680, 1.362),
            (0.068, 0.056, 0.028),
            None, 18, 12, (0.12, -side * 0.18, side * 0.22),
        ))
        # Swept backward-pointed cheek-ruff fur locks (wide root in cheek -> sharp swept tip!)
        for idx, (s_pt, e_pt, r_root) in enumerate([
            ((side * 0.145, -0.555, 1.245), (side * 0.305, -0.445, 1.235), 0.064),
            ((side * 0.140, -0.575, 1.210), (side * 0.295, -0.465, 1.190), 0.058),
            ((side * 0.125, -0.595, 1.182), (side * 0.255, -0.505, 1.158), 0.048),
        ]):
            head_sculpt_parts.append(cylinder_between(
                f"CheekFlare_{side}_{idx}",
                s_pt,
                e_pt,
                r_root,
                0.008,
                None,
                16,
            ))

    head_mesh = join_and_remesh(head_sculpt_parts, "FoxHead", voxel_size=0.0092, target_tris=4200)
    head_mesh.data.materials.append(orange)
    head_mesh.data.materials.append(cream)
    for poly in head_mesh.data.polygons:
        c = poly.center
        cheek_mask = c.z < (1.242 + 0.075 * smoothstep(0.12, 0.28, abs(c.x))) and c.y < -0.43
        muzzle_mask = c.y < -0.70 and c.z < 1.236
        poly.material_index = 1 if (cheek_mask or muzzle_mask) else 0
    parent_bone(head_mesh, armature, "head")

    # Glossy Sculpted Wet Rhinarium Nose Pad
    nose_parts = [
        sphere("FoxNosePad", (0.0, -1.015, 1.236), (0.056, 0.050, 0.046), black, 22, 14, (-0.14, 0.0, 0.0)),
        sphere("FoxNostrilL", (-0.026, -1.038, 1.230), (0.016, 0.014, 0.013), dark, 12, 8),
        sphere("FoxNostrilR", (0.026, -1.038, 1.230), (0.016, 0.014, 0.013), dark, 12, 8),
    ]
    nose = join_parts(nose_parts, "FoxNose")
    parent_bone(nose, armature, "head")

    # Articulated Lower Jaw Seated Snugly Under Upper Flews (zero jaw gap at rest!)
    jaw_parts = [
        sphere("FoxJawMain", (0.0, -0.745, 1.174), (0.096, 0.195, 0.048), cream, 22, 14, (0.05, 0.0, 0.0)),
        sphere("FoxJawLip", (0.0, -0.775, 1.196), (0.084, 0.165, 0.020), dark, 18, 10),
        cone("FoxCanineL", (-0.048, -0.875, 1.206), 0.010, 0.002, 0.028, shirt, (-0.12, 0.0, -0.08), 10),
        cone("FoxCanineR", (0.048, -0.875, 1.206), 0.010, 0.002, 0.028, shirt, (-0.12, 0.0, 0.08), 10),
    ]
    lower_jaw = join_parts(jaw_parts, "FoxLowerJaw")
    parent_bone(lower_jaw, armature, "jaw")

    # Expressive Amber Vulpine Eyes + Whiskers
    for side in (-1, 1):
        ear = build_sculpted_ear(side, orange, dark, ruff)
        parent_bone(ear, armature, "ear_L" if side < 0 else "ear_R")

        eyeliner = sphere(f"FoxEyeliner_{side}", (side * 0.126, -0.682, 1.318), (0.048, 0.030, 0.056), dark, 20, 14, (0.06, 0.0, side * 0.16))
        iris = sphere(f"FoxIris_{side}", (side * 0.132, -0.694, 1.318), (0.040, 0.024, 0.048), amber, 22, 14, (0.06, 0.0, side * 0.16))
        slit_pupil = sphere(f"FoxPupil_{side}", (side * 0.138, -0.708, 1.318), (0.014, 0.012, 0.038), black, 16, 12, (0.06, 0.0, side * 0.16))
        glint_a = sphere(f"FoxGlintA_{side}", (side * 0.126, -0.716, 1.335), (0.012, 0.007, 0.014), shirt, 12, 8)
        glint_b = sphere(f"FoxGlintB_{side}", (side * 0.145, -0.712, 1.302), (0.006, 0.005, 0.007), shirt, 10, 6)
        brow = sphere(f"FoxSlyBrow_{side}", (side * 0.132, -0.690, 1.366), (0.076, 0.028, 0.022), dark, 16, 10, (0.10, -side * 0.26, side * 0.18))
        eye_unit = join_parts([eyeliner, iris, slit_pupil, glint_a, glint_b, brow], f"FoxEyeUnit_{side}")
        parent_bone(eye_unit, armature, "head")

        for w_idx, (dz, pitch) in enumerate(((-0.015, -0.035), (0.008, 0.015), (0.030, 0.055))):
            whisker = cylinder_between(
                f"FoxWhisker_{side}_{w_idx}",
                (side * 0.135, -0.855, 1.224 + dz),
                (side * 0.345, -0.885, 1.216 + dz + pitch),
                0.0050,
                0.0012,
                dark,
                10,
            )
            parent_bone(whisker, armature, "head")

    # 4. Seamless Skinned 3-Bone Digitigrade Forelimbs & Hindlimbs
    build_skinned_digitigrade_limb("FoxForelimb_L", -1, True, armature, orange, paw, black)
    build_skinned_digitigrade_limb("FoxForelimb_R", 1, True, armature, orange, paw, black)
    build_skinned_digitigrade_limb("FoxHindlimb_L", -1, False, armature, orange, paw, black)
    build_skinned_digitigrade_limb("FoxHindlimb_R", 1, False, armature, orange, paw, black)

    # 5. 3-Bone Skinned Plush Brush Tail
    tail_brush = build_sweeping_brush_tail(orange, ruff)
    tail_brush.parent = armature
    vg_base = tail_brush.vertex_groups.new(name="tail")
    vg_mid = tail_brush.vertex_groups.new(name="tail_mid")
    vg_tip = tail_brush.vertex_groups.new(name="tail_tip")
    for v in tail_brush.data.vertices:
        ty = v.co.y
        w_tip = smoothstep(0.98, 1.34, ty)
        w_base = 1.0 - smoothstep(0.56, 0.90, ty)
        w_mid = max(0.0, 1.0 - w_base - w_tip)
        if w_base > 0.001:
            vg_base.add([v.index], w_base, "REPLACE")
        if w_mid > 0.001:
            vg_mid.add([v.index], w_mid, "REPLACE")
        if w_tip > 0.001:
            vg_tip.add([v.index], w_tip, "REPLACE")
    arm_mod = tail_brush.modifiers.new(name="FoxTailSkin", type="ARMATURE")
    arm_mod.object = armature
    arm_mod.use_deform_preserve_volume = True


def build_limp_chicken(armature: bpy.types.Object, mats: dict[str, bpy.types.Material]) -> None:
    body = sphere("LimpChickenBody", (0.0, -0.92, 0.90), (0.15, 0.18, 0.29), mats["chicken"], 16, 10)
    neck = cylinder_between("LimpChickenNeck", (0.0, -0.90, 1.17), (0.0, -0.89, 1.05), 0.045, 0.045, mats["chicken"], 12)
    head = sphere("LimpChickenHead", (0.0, -0.89, 1.20), (0.08, 0.09, 0.075), mats["chicken"], 14, 10)
    beak = cone("LimpChickenBeak", (0.0, -0.98, 1.20), 0.037, 0.008, 0.09, mats["beak"], (math.pi / 2, 0.0, 0.0), 10)
    wing_l = sphere("LimpChickenWingL", (-0.14, -0.92, 0.91), (0.035, 0.11, 0.12), mats["wing"], 14, 10)
    wing_r = sphere("LimpChickenWingR", (0.14, -0.92, 0.91), (0.035, 0.11, 0.12), mats["wing"], 14, 10)
    for obj in [body, neck, head, beak, wing_l, wing_r]:
        parent_bone(obj, armature, "jaw")


# ---------------------------------------------------------------------------
# Biomechanical Vulpine Gait & Encounter Action Library
# ---------------------------------------------------------------------------

def clear_armature_pose(armature: bpy.types.Object) -> None:
    for pb in armature.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)


def key_all_bones(armature: bpy.types.Object, frame: int, overrides: dict[str, dict]) -> None:
    clear_armature_pose(armature)
    for b_name, attrs in overrides.items():
        pb = armature.pose.bones[b_name]
        if "rotation" in attrs:
            pb.rotation_euler = attrs["rotation"]
        if "location" in attrs:
            pb.location = attrs["location"]
    for pb in armature.pose.bones:
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("rotation_euler", frame=frame)


def sample_digitigrade_limb(
    phase: float,
    is_front: bool,
    stride_amp: float,
    lift_amp: float,
    stance_frac: float = 0.58,
) -> tuple[float, float, float]:
    """Compute (leg_rx, shin_rx, paw_rx) for one digitigrade fox limb over phase in [0, 1)."""
    u = phase % 1.0
    if u < stance_frac:
        s = u / stance_frac
        leg_rx = -stride_amp + 2.0 * stride_amp * s
        yield_bump = math.sin(s * math.pi)
        if is_front:
            shin_rx = 0.10 * yield_bump - 0.08 * s
            paw_rx = -(leg_rx + shin_rx) * 0.82
        else:
            shin_rx = -0.14 * yield_bump + 0.12 * s
            paw_rx = -(leg_rx + shin_rx) * 0.78
    else:
        w = (u - stance_frac) / (1.0 - stance_frac)
        swing_ease = 0.5 - 0.5 * math.cos(w * math.pi)
        leg_rx = stride_amp - 2.0 * stride_amp * swing_ease
        lift_bell = math.sin(w * math.pi)
        paw_drag = math.sin(min(1.0, w * 1.25) * math.pi)
        if is_front:
            leg_rx -= lift_amp * 0.42 * lift_bell
            shin_rx = lift_amp * 0.95 * lift_bell
            paw_rx = lift_amp * 0.85 * paw_drag - leg_rx * 0.25 * (1.0 - lift_bell)
        else:
            leg_rx -= lift_amp * 0.48 * lift_bell
            shin_rx = lift_amp * 0.82 * lift_bell
            paw_rx = lift_amp * 0.75 * paw_drag - leg_rx * 0.22 * (1.0 - lift_bell)
    return leg_rx, shin_rx, paw_rx


def build_cyclic_gait_action(
    armature: bpy.types.Object,
    name: str,
    total_frames: int,
    step: int,
    pose_fn,
) -> bpy.types.Action:
    clip = bpy.data.actions.new(name)
    clip.use_fake_user = True
    armature.animation_data_create()
    armature.animation_data.action = clip
    frame_list = list(range(1, total_frames + 1, step))
    if frame_list[-1] != (total_frames + 1):
        frame_list.append(total_frames + 1)
    for f in frame_list:
        phase = ((f - 1) / total_frames) % 1.0
        key_all_bones(armature, f, pose_fn(phase))
    return clip


def build_keyed_action(
    armature: bpy.types.Object,
    name: str,
    keyframes: list[tuple[int, dict[str, dict]]],
) -> bpy.types.Action:
    clip = bpy.data.actions.new(name)
    clip.use_fake_user = True
    armature.animation_data_create()
    armature.animation_data.action = clip
    for f, pose in keyframes:
        key_all_bones(armature, f, pose)
    return clip


def make_actions(armature: bpy.types.Object) -> list[bpy.types.Action]:
    def idle_pose(p: float) -> dict[str, dict]:
        ang = p * math.tau
        ang2 = ang * 2.0
        sniff = max(0.0, math.sin(ang * 3.0 - 0.8)) ** 2
        return {
            "root": {"location": (math.sin(ang) * 0.012, 0.0, math.sin(ang2) * 0.008)},
            "pelvis": {"rotation": (0.015 * math.sin(ang2), 0.025 * math.sin(ang), 0.028 * math.sin(ang))},
            "spine": {"rotation": (0.022 * math.sin(ang2 + 0.5), 0.0, -0.022 * math.sin(ang))},
            "chest": {"rotation": (0.032 * math.sin(ang2), -0.020 * math.sin(ang), -0.025 * math.sin(ang))},
            "neck": {"rotation": (-0.035 + 0.030 * math.sin(ang + 0.4), 0.0, 0.055 * math.sin(ang))},
            "head": {"rotation": (-0.025 - 0.035 * sniff, 0.045 * math.cos(ang), 0.11 * math.sin(ang - 0.3))},
            "jaw": {"rotation": (0.020 * sniff, 0.0, 0.0)},
            "ear_L": {"rotation": (0.12 * math.sin(ang2 + 0.4), 0.0, 0.16 * math.sin(ang + 0.8))},
            "ear_R": {"rotation": (-0.10 * math.sin(ang2 - 0.5), 0.0, -0.16 * math.cos(ang))},
            "tail": {"rotation": (0.04 + 0.03 * math.sin(ang2), 0.05 * math.sin(ang), 0.15 * math.sin(ang))},
            "tail_mid": {"rotation": (0.03 * math.cos(ang2), 0.0, 0.22 * math.sin(ang - 0.85))},
            "tail_tip": {"rotation": (-0.02 * math.sin(ang2), 0.0, 0.28 * math.sin(ang - 1.70))},
        }
    idle = build_cyclic_gait_action(armature, "Fox_Idle", 56, 4, idle_pose)

    def carry_walk_pose(p: float) -> dict[str, dict]:
        ang = p * math.tau
        ang2 = ang * 2.0
        fl_l, fl_s, fl_p = sample_digitigrade_limb(p + 0.00, True, 0.46, 0.68, 0.56)
        br_l, br_s, br_p = sample_digitigrade_limb(p + 0.06, False, 0.44, 0.64, 0.56)
        fr_l, fr_s, fr_p = sample_digitigrade_limb(p + 0.50, True, 0.46, 0.68, 0.56)
        bl_l, bl_s, bl_p = sample_digitigrade_limb(p + 0.56, False, 0.44, 0.64, 0.56)
        return {
            "root": {"location": (math.sin(ang) * 0.016, 0.0, -0.012 + 0.028 * math.sin(ang2 - 0.45))},
            "pelvis": {"rotation": (0.032 * math.sin(ang2), 0.075 * math.cos(ang), 0.068 * math.cos(ang))},
            "spine": {"rotation": (-0.028 * math.sin(ang2), -0.045 * math.cos(ang), -0.055 * math.cos(ang))},
            "chest": {"rotation": (0.035 * math.sin(ang2 + 0.6), -0.072 * math.cos(ang), -0.062 * math.cos(ang))},
            "neck": {"rotation": (-0.065 - 0.032 * math.sin(ang2), 0.035 * math.cos(ang), 0.045 * math.cos(ang))},
            "head": {"rotation": (-0.055 + 0.028 * math.sin(ang2), 0.025 * math.sin(ang), 0.035 * math.cos(ang))},
            "jaw": {"rotation": (0.035 + 0.012 * math.sin(ang2), 0.0, 0.0)},
            "ear_L": {"rotation": (0.10 + 0.08 * math.sin(ang2), 0.0, 0.10 + 0.07 * math.cos(ang))},
            "ear_R": {"rotation": (0.10 - 0.08 * math.sin(ang2), 0.0, -0.10 + 0.07 * math.cos(ang))},
            "leg_FL": {"rotation": (fl_l, 0.0, 0.0)}, "shin_FL": {"rotation": (fl_s, 0.0, 0.0)}, "paw_FL": {"rotation": (fl_p, 0.0, 0.0)},
            "leg_FR": {"rotation": (fr_l, 0.0, 0.0)}, "shin_FR": {"rotation": (fr_s, 0.0, 0.0)}, "paw_FR": {"rotation": (fr_p, 0.0, 0.0)},
            "leg_BL": {"rotation": (bl_l, 0.0, 0.0)}, "shin_BL": {"rotation": (bl_s, 0.0, 0.0)}, "paw_BL": {"rotation": (bl_p, 0.0, 0.0)},
            "leg_BR": {"rotation": (br_l, 0.0, 0.0)}, "shin_BR": {"rotation": (br_s, 0.0, 0.0)}, "paw_BR": {"rotation": (br_p, 0.0, 0.0)},
            "tail": {"rotation": (-0.05 + 0.04 * math.sin(ang2), 0.06 * math.cos(ang), 0.18 * math.sin(ang))},
            "tail_mid": {"rotation": (0.04 * math.cos(ang2), 0.0, 0.25 * math.sin(ang - 0.95))},
            "tail_tip": {"rotation": (0.03 * math.sin(ang2), 0.0, 0.32 * math.sin(ang - 1.90))},
        }
    carry = build_cyclic_gait_action(armature, "Fox_CarryWalk", 32, 2, carry_walk_pose)

    def sneak_prowl_pose(p: float) -> dict[str, dict]:
        ang = p * math.tau
        ang2 = ang * 2.0
        fl_l, fl_s, fl_p = sample_digitigrade_limb(p + 0.00, True, 0.40, 0.84, 0.64)
        br_l, br_s, br_p = sample_digitigrade_limb(p + 0.18, False, 0.38, 0.76, 0.64)
        fr_l, fr_s, fr_p = sample_digitigrade_limb(p + 0.50, True, 0.40, 0.84, 0.64)
        bl_l, bl_s, bl_p = sample_digitigrade_limb(p + 0.68, False, 0.38, 0.76, 0.64)
        return {
            "root": {"location": (math.sin(ang) * 0.024, 0.0, -0.068 + 0.014 * math.sin(ang2))},
            "pelvis": {"rotation": (-0.06 + 0.02 * math.sin(ang2), 0.095 * math.cos(ang), 0.088 * math.cos(ang))},
            "spine": {"rotation": (0.08 - 0.02 * math.sin(ang2), -0.06 * math.cos(ang), -0.075 * math.cos(ang))},
            "chest": {"rotation": (0.12 + 0.02 * math.sin(ang2), -0.085 * math.cos(ang), -0.075 * math.cos(ang))},
            "neck": {"rotation": (0.22 + 0.02 * math.sin(ang2), 0.0, 0.08 * math.sin(ang))},
            "head": {"rotation": (-0.24 + 0.02 * math.cos(ang2), 0.05 * math.sin(ang), 0.14 * math.sin(ang - 0.4))},
            "jaw": {"rotation": (0.02, 0.0, 0.0)},
            "ear_L": {"rotation": (-0.08 + 0.14 * math.sin(ang2), 0.0, 0.20 + 0.08 * math.sin(ang))},
            "ear_R": {"rotation": (-0.08 - 0.14 * math.sin(ang2), 0.0, -0.20 + 0.08 * math.sin(ang))},
            "leg_FL": {"rotation": (fl_l - 0.10, 0.0, 0.0)}, "shin_FL": {"rotation": (fl_s + 0.18, 0.0, 0.0)}, "paw_FL": {"rotation": (fl_p - 0.08, 0.0, 0.0)},
            "leg_FR": {"rotation": (fr_l - 0.10, 0.0, 0.0)}, "shin_FR": {"rotation": (fr_s + 0.18, 0.0, 0.0)}, "paw_FR": {"rotation": (fr_p - 0.08, 0.0, 0.0)},
            "leg_BL": {"rotation": (bl_l - 0.12, 0.0, 0.0)}, "shin_BL": {"rotation": (bl_s + 0.20, 0.0, 0.0)}, "paw_BL": {"rotation": (bl_p - 0.08, 0.0, 0.0)},
            "leg_BR": {"rotation": (br_l - 0.12, 0.0, 0.0)}, "shin_BR": {"rotation": (br_s + 0.20, 0.0, 0.0)}, "paw_BR": {"rotation": (br_p - 0.08, 0.0, 0.0)},
            "tail": {"rotation": (-0.18 + 0.03 * math.sin(ang2), 0.0, 0.14 * math.sin(ang))},
            "tail_mid": {"rotation": (-0.06, 0.0, 0.20 * math.sin(ang - 0.9))},
            "tail_tip": {"rotation": (0.08, 0.0, 0.26 * math.sin(ang - 1.8))},
        }
    sneak = build_cyclic_gait_action(armature, "Fox_SneakProwl", 36, 2, sneak_prowl_pose)

    def sprint_run_pose(p: float) -> dict[str, dict]:
        ang = p * math.tau
        fl_l, fl_s, fl_p = sample_digitigrade_limb(p + 0.50, True, 0.68, 0.88, 0.42)
        fr_l, fr_s, fr_p = sample_digitigrade_limb(p + 0.60, True, 0.68, 0.88, 0.42)
        bl_l, bl_s, bl_p = sample_digitigrade_limb(p + 0.00, False, 0.66, 0.82, 0.42)
        br_l, br_s, br_p = sample_digitigrade_limb(p + 0.10, False, 0.66, 0.82, 0.42)
        arch = math.sin(ang)
        return {
            "root": {"location": (0.0, 0.0, 0.048 * math.sin(ang - 0.6))},
            "pelvis": {"rotation": (-0.18 * arch, 0.04 * math.cos(ang), 0.0)},
            "spine": {"rotation": (0.18 * arch, 0.0, 0.0)},
            "chest": {"rotation": (0.16 * arch, -0.04 * math.cos(ang), 0.0)},
            "neck": {"rotation": (-0.12 * arch + 0.08, 0.0, 0.0)},
            "head": {"rotation": (-0.14 + 0.10 * arch, 0.0, 0.0)},
            "jaw": {"rotation": (0.06 + 0.04 * max(0.0, -arch), 0.0, 0.0)},
            "ear_L": {"rotation": (-0.36, 0.0, 0.24)},
            "ear_R": {"rotation": (-0.36, 0.0, -0.24)},
            "leg_FL": {"rotation": (fl_l, 0.0, 0.0)}, "shin_FL": {"rotation": (fl_s, 0.0, 0.0)}, "paw_FL": {"rotation": (fl_p, 0.0, 0.0)},
            "leg_FR": {"rotation": (fr_l, 0.0, 0.0)}, "shin_FR": {"rotation": (fr_s, 0.0, 0.0)}, "paw_FR": {"rotation": (fr_p, 0.0, 0.0)},
            "leg_BL": {"rotation": (bl_l, 0.0, 0.0)}, "shin_BL": {"rotation": (bl_s, 0.0, 0.0)}, "paw_BL": {"rotation": (bl_p, 0.0, 0.0)},
            "leg_BR": {"rotation": (br_l, 0.0, 0.0)}, "shin_BR": {"rotation": (br_s, 0.0, 0.0)}, "paw_BR": {"rotation": (br_p, 0.0, 0.0)},
            "tail": {"rotation": (-0.24 + 0.14 * arch, 0.0, 0.08 * math.cos(ang))},
            "tail_mid": {"rotation": (-0.10 - 0.16 * math.cos(ang), 0.0, 0.12 * math.sin(ang))},
            "tail_tip": {"rotation": (0.06 - 0.20 * math.sin(ang), 0.0, 0.16 * math.sin(ang - 0.8))},
        }
    sprint = build_cyclic_gait_action(armature, "Fox_SprintRun", 20, 2, sprint_run_pose)

    grab = build_keyed_action(armature, "Fox_NeckGrabShake", [
        (1, {}),
        (8, {
            "root": {"location": (0.0, 0.0, -0.045)},
            "pelvis": {"rotation": (-0.08, 0.0, 0.0)},
            "spine": {"rotation": (0.14, 0.0, 0.0)},
            "chest": {"rotation": (0.18, 0.0, 0.0)},
            "neck": {"rotation": (0.20, 0.0, 0.0)},
            "head": {"rotation": (0.22, 0.0, 0.0)},
            "jaw": {"rotation": (0.24, 0.0, 0.0)},
            "ear_L": {"rotation": (-0.30, 0.0, 0.24)},
            "ear_R": {"rotation": (-0.30, 0.0, -0.24)},
            "leg_FL": {"rotation": (-0.22, 0.0, 0.08)}, "shin_FL": {"rotation": (0.20, 0.0, 0.0)},
            "leg_FR": {"rotation": (-0.22, 0.0, -0.08)}, "shin_FR": {"rotation": (0.20, 0.0, 0.0)},
        }),
        (13, {
            "spine": {"rotation": (-0.08, 0.12, 0.16)},
            "chest": {"rotation": (-0.10, 0.16, 0.18)},
            "neck": {"rotation": (-0.16, 0.24, 0.28)},
            "head": {"rotation": (-0.20, 0.48, 0.42)},
            "jaw": {"rotation": (0.12, 0.0, 0.0)},
            "tail": {"rotation": (0.0, 0.0, -0.28)}, "tail_mid": {"rotation": (0.0, 0.0, -0.36)}, "tail_tip": {"rotation": (0.0, 0.0, -0.42)},
        }),
        (18, {
            "spine": {"rotation": (-0.08, -0.12, -0.16)},
            "chest": {"rotation": (-0.10, -0.16, -0.18)},
            "neck": {"rotation": (-0.16, -0.24, -0.28)},
            "head": {"rotation": (-0.20, -0.48, -0.42)},
            "jaw": {"rotation": (0.12, 0.0, 0.0)},
            "tail": {"rotation": (0.0, 0.0, 0.28)}, "tail_mid": {"rotation": (0.0, 0.0, 0.36)}, "tail_tip": {"rotation": (0.0, 0.0, 0.42)},
        }),
        (25, {"neck": {"rotation": (-0.08, 0.0, 0.10)}, "head": {"rotation": (-0.10, 0.14, 0.14)}, "spine": {"rotation": (0.06, 0.0, 0.0)}}),
        (36, {}),
    ])

    pickup_rotate_shake = build_keyed_action(armature, "Fox_PickupRotateShake", [
        (1, {}),
        (9, {
            "root": {"location": (0.0, 0.0, -0.05)},
            "spine": {"rotation": (0.12, 0.0, 0.0)},
            "chest": {"rotation": (0.16, 0.0, 0.0)},
            "neck": {"rotation": (0.22, 0.0, 0.0)},
            "head": {"rotation": (0.26, 0.0, 0.0)},
            "jaw": {"rotation": (0.25, 0.0, 0.0)},
            "ear_L": {"rotation": (-0.28, 0.0, 0.22)}, "ear_R": {"rotation": (-0.28, 0.0, -0.22)},
            "leg_FL": {"rotation": (-0.24, 0.0, 0.08)}, "shin_FL": {"rotation": (0.22, 0.0, 0.0)},
            "leg_FR": {"rotation": (-0.24, 0.0, -0.08)}, "shin_FR": {"rotation": (0.22, 0.0, 0.0)},
        }),
        (18, {
            "spine": {"rotation": (-0.06, 0.10, 0.14)},
            "chest": {"rotation": (-0.08, 0.14, 0.16)},
            "neck": {"rotation": (-0.16, 0.22, 0.22)},
            "head": {"rotation": (-0.18, 0.38, 0.32)},
            "jaw": {"rotation": (0.08, 0.0, 0.0)},
            "tail": {"rotation": (0.0, 0.0, -0.28)}, "tail_mid": {"rotation": (0.0, 0.0, -0.34)}, "tail_tip": {"rotation": (0.0, 0.0, -0.38)},
        }),
        (26, {
            "spine": {"rotation": (-0.08, -0.12, -0.16)},
            "chest": {"rotation": (-0.10, -0.16, -0.18)},
            "neck": {"rotation": (-0.18, -0.26, -0.26)},
            "head": {"rotation": (-0.20, -0.46, -0.38)},
            "jaw": {"rotation": (0.08, 0.0, 0.0)},
            "tail": {"rotation": (0.0, 0.0, 0.32)}, "tail_mid": {"rotation": (0.0, 0.0, 0.38)}, "tail_tip": {"rotation": (0.0, 0.0, 0.42)},
        }),
        (33, {
            "spine": {"rotation": (-0.10, 0.16, 0.20)},
            "chest": {"rotation": (-0.12, 0.20, 0.22)},
            "neck": {"rotation": (-0.22, 0.34, 0.32)},
            "head": {"rotation": (-0.26, 0.62, 0.52)},
            "jaw": {"rotation": (0.11, 0.0, 0.0)},
            "ear_L": {"rotation": (-0.34, 0.0, 0.28)}, "ear_R": {"rotation": (-0.34, 0.0, -0.28)},
            "tail": {"rotation": (0.0, 0.0, -0.48)}, "tail_mid": {"rotation": (0.0, 0.0, -0.54)}, "tail_tip": {"rotation": (0.0, 0.0, -0.58)},
        }),
        (39, {
            "spine": {"rotation": (-0.10, -0.16, -0.20)},
            "chest": {"rotation": (-0.12, -0.20, -0.22)},
            "neck": {"rotation": (-0.22, -0.34, -0.32)},
            "head": {"rotation": (-0.26, -0.62, -0.52)},
            "jaw": {"rotation": (0.11, 0.0, 0.0)},
            "ear_L": {"rotation": (-0.34, 0.0, 0.28)}, "ear_R": {"rotation": (-0.34, 0.0, -0.28)},
            "tail": {"rotation": (0.0, 0.0, 0.48)}, "tail_mid": {"rotation": (0.0, 0.0, 0.54)}, "tail_tip": {"rotation": (0.0, 0.0, 0.58)},
        }),
        (50, {}),
    ])

    armature.animation_data.action = idle
    bpy.context.scene.frame_set(1)
    clear_armature_pose(armature)
    return [idle, grab, carry, sneak, sprint, pickup_rotate_shake]


def setup_preview(mats: dict[str, bpy.types.Material], armature: bpy.types.Object) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW)
    scene.world.color = (0.055, 0.060, 0.072)
    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, 0))
    ground = bpy.context.object
    ground.name = "PreviewFloor"
    ground.data.materials.append(mats["ground"])
    bpy.ops.object.light_add(type="AREA", location=(-3, -4, 5))
    bpy.context.object.data.energy = 880
    bpy.context.object.data.shape = "DISK"
    bpy.context.object.data.size = 4
    bpy.ops.object.light_add(type="AREA", location=(3, 2, 3))
    bpy.context.object.data.energy = 480
    bpy.context.object.data.color = (0.55, 0.70, 1.0)
    bpy.context.object.data.size = 3
    bpy.ops.object.camera_add(location=(3.1, -5.0, 2.25))
    camera = bpy.context.object
    camera.rotation_euler = (Vector((0.0, -0.12, 0.84)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 64
    scene.camera = camera
    for obj in bpy.context.scene.objects:
        if obj.name.startswith("LimpChicken"):
            obj.hide_render = True
    armature.animation_data.action = bpy.data.actions["Fox_CarryWalk"]
    scene.frame_set(5)
    if "--export-only" not in sys.argv:
        bpy.ops.render.render(write_still=True)


def main() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    mats = {
        "orange": material("Fox_Russet", (0.64, 0.185, 0.048, 1.0), 0.72),
        "cream": material("Fox_Cream", (0.91, 0.79, 0.58, 1.0), 0.76),
        "dark": material("Fox_Ear_Dark", (0.11, 0.042, 0.026, 1.0), 0.68),
        "black": material("Fox_Eye_Nose", (0.012, 0.010, 0.010, 1.0), 0.16),
        "amber": material("Fox_Iris_Amber", (0.86, 0.44, 0.055, 1.0), 0.22),
        "paw": material("Fox_Paw_Dark", (0.12, 0.050, 0.028, 1.0), 0.74),
        "navy": material("Fox_Suit_Navy", (0.036, 0.088, 0.175, 1.0), 0.54, 0.03),
        "lapel": material("Fox_Suit_Lapel", (0.072, 0.155, 0.285, 1.0), 0.40, 0.08),
        "blue": material("Fox_Tie_Cobalt", (0.065, 0.28, 0.76, 1.0), 0.34, 0.06),
        "crimson": material("Fox_Pocket_Crimson", (0.58, 0.08, 0.095, 1.0), 0.42),
        "shirt": material("Fox_Shirt_White", (0.94, 0.95, 0.96, 1.0), 0.48),
        "gold": material("Fox_Tie_Pin_Gold", (0.86, 0.56, 0.14, 1.0), 0.26, 0.74),
        "ruff": material("Fox_Ruff_Cream", (0.95, 0.87, 0.70, 1.0), 0.74),
        "chicken": material("Chicken_Oat", (0.66, 0.43, 0.22, 1.0)),
        "wing": material("Chicken_Wing", (0.31, 0.13, 0.05, 1.0)),
        "beak": material("Chicken_Beak", (0.95, 0.46, 0.06, 1.0)),
        "ground": material("PreviewFloor", (0.10, 0.12, 0.13, 1.0)),
    }
    armature = add_bones()
    build_fox(armature, mats)
    build_limp_chicken(armature, mats)
    jaw_grip_socket = empty("JawGripSocket", (0.0, -0.90, 1.18))
    bpy.context.view_layer.update()
    parent_bone(jaw_grip_socket, armature, "jaw")
    clips = make_actions(armature)
    setup_preview(mats, armature)
    SOURCE.parent.mkdir(parents=True, exist_ok=True)
    MODEL.parent.mkdir(parents=True, exist_ok=True)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        if obj.type in {"MESH", "ARMATURE", "EMPTY"} and obj.name != "PreviewFloor":
            obj.select_set(True)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.export_scene.gltf(
        filepath=str(MODEL),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_skins=True,
    )
    print("PREDATOR_FOX_BUILD_COMPLETE")
    print(f"source={SOURCE}")
    print(f"model={MODEL}")
    print("actions=" + ",".join(c.name for c in clips))


if __name__ == "__main__":
    main()
