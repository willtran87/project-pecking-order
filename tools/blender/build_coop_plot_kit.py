"""Deterministically build the sculpted Coop Plot, Banker Lamp & Egg Nest 3D kit (glTF).

Exports `assets/models/coop_plot_kit.glb` containing five sculpted meshes:
  - PlotTimberFrame      (4.26m x 4.16m multi-step routed ogee border + brass inlay + corner rosettes)
  - BlueprintPlotProps   (slatted dovetail roost crate + straw, drafting board, ribboned blueprints, compass, turned stakes)
  - BankerDeskLamp       (lathe-turned brass base, S-curved gooseneck arm, cased-emerald glass shade + pull chain)
  - WovenEggNestMesh     (24-strand interlaced braided straw nest basket for collectible floor eggs)
  - SculptedEggShellMesh (true smooth avian ovoid shell mesh for collectible floor eggs)
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
from mathutils import Vector

PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_PATH = PROJECT_ROOT / "assets" / "models" / "coop_plot_kit.glb"


def clean_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.materials):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def make_mat(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float,
    metallic: float = 0.0,
    emission: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0.0 and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = color
        bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def beveled_box(
    name: str,
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    mat: bpy.types.Material,
    bevel: float = 0.008,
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
    segments: int = 24,
) -> bpy.types.Object:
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


def build_plot_frame(oak: bpy.types.Material, walnut: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    # Blender X = Godot X (4.26m), Blender Y = -Godot Z (4.16m), Blender Z = Godot Y (up).
    w, d, t = 4.26, 4.16, 0.14
    parts: list[bpy.types.Object] = []
    # Stepped routed ogee-style timber border rails with inlaid brass bead
    for rail_name, loc, span_x, span_y in (
        ("North", (0.0, d * 0.5 - t * 0.5, 0.0), w - t * 1.6, t),
        ("South", (0.0, -d * 0.5 + t * 0.5, 0.0), w - t * 1.6, t),
        ("West", (-w * 0.5 + t * 0.5, 0.0, 0.0), t, d - t * 1.6),
        ("East", (w * 0.5 - t * 0.5, 0.0, 0.0), t, d - t * 1.6),
    ):
        is_horiz = span_x > span_y
        crown_x = span_x if is_horiz else span_x * 0.62
        crown_y = span_y * 0.62 if is_horiz else span_y
        inlay_x = span_x * 0.96 if is_horiz else 0.020
        inlay_y = 0.020 if is_horiz else span_y * 0.96
        parts.extend([
            beveled_box(f"{rail_name}Plinth", (loc[0], loc[1], 0.012), (span_x, span_y, 0.024), walnut, 0.005),
            beveled_box(f"{rail_name}OgeeCrown", (loc[0], loc[1], 0.028), (crown_x, crown_y, 0.022), oak, 0.007, segments=3),
            beveled_box(f"{rail_name}BrassBead", (loc[0], loc[1], 0.041), (inlay_x, inlay_y, 0.008), brass, 0.002),
        ])
    # Relief-beveled octagonal corner plinths + domed brass rosette medallions
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            cx, cy = sx * (w * 0.5 - t * 0.5), sy * (d * 0.5 - t * 0.5)
            parts.append(beveled_box(f"CornerBlock_{sx}_{sy}", (cx, cy, 0.020), (t * 1.22, t * 1.22, 0.040), walnut, 0.008))
            bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.088, depth=0.018, location=(cx, cy, 0.044), rotation=(0.0, 0.0, math.pi / 8.0))
            rosette = bpy.context.object
            rosette.data.materials.append(brass)
            parts.append(rosette)
            parts.append(lathe_profile(f"CornerRivet_{sx}_{sy}", [(0.042, 0.0), (0.036, 0.012), (0.016, 0.020), (0.001, 0.023)], (cx, cy, 0.052), brass, 16))
    return join_into(parts, "PlotTimberFrame")


def build_blueprint_props(
    pine: bpy.types.Material,
    walnut: bpy.types.Material,
    blueprint: bpy.types.Material,
    parchment: bpy.types.Material,
    brass: bpy.types.Material,
    crimson: bpy.types.Material,
    straw: bpy.types.Material,
) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    # 1. Slatted Dovetail Roost Kit Crate in upper-left corner (-1.34, 1.20) with golden straw tufts
    crate_cx, crate_cy, crate_rot = -1.34, 1.20, 0.22
    cos_r, sin_r = math.cos(crate_rot), math.sin(crate_rot)

    def crate_world(lx: float, ly: float, lz: float) -> tuple[float, float, float]:
        return (crate_cx + lx * cos_r - ly * sin_r, crate_cy + lx * sin_r + ly * cos_r, lz)

    # Crate floor & 4 corner posts
    parts.append(beveled_box("CrateFloor", crate_world(0.0, 0.0, 0.025), (0.76, 0.56, 0.035), walnut, 0.005, (0.0, 0.0, crate_rot)))
    for px in (-0.35, 0.35):
        for py in (-0.25, 0.25):
            parts.append(beveled_box(f"CratePost_{px}_{py}", crate_world(px, py, 0.24), (0.058, 0.058, 0.44), walnut, 0.006, (0.0, 0.0, crate_rot)))
            parts.append(beveled_box(f"CrateCornerBrass_{px}_{py}", crate_world(px * 1.03, py * 1.03, 0.44), (0.068, 0.068, 0.045), brass, 0.004, (0.0, 0.0, crate_rot)))
    # 3 horizontal pine slats on all 4 sides
    for sz in (0.10, 0.24, 0.38):
        for py in (-0.265, 0.265):
            parts.append(beveled_box(f"SlatFB_{sz}_{py}", crate_world(0.0, py, sz), (0.76, 0.026, 0.092), pine, 0.005, (0.0, 0.0, crate_rot)))
        for px in (-0.365, 0.365):
            parts.append(beveled_box(f"SlatLR_{sz}_{px}", crate_world(px, 0.0, sz), (0.026, 0.56, 0.092), pine, 0.005, (0.0, 0.0, crate_rot)))
    # Cozy straw bedding & diagonal lid plank resting atop crate
    parts.append(beveled_box("CrateStrawBed", crate_world(0.0, 0.0, 0.36), (0.64, 0.44, 0.12), straw, 0.022, (0.0, 0.0, crate_rot)))
    for s_i in range(5):
        ang = crate_rot + (s_i - 2) * 0.28
        parts.append(beveled_box(f"StrawWisps_{s_i}", crate_world(-0.18 + s_i * 0.09, 0.16, 0.43), (0.24, 0.026, 0.018), straw, 0.004, (0.18, -0.12, ang)))
    parts.append(beveled_box("CrateLooseLid", crate_world(0.08, -0.06, 0.475), (0.78, 0.26, 0.028), pine, 0.006, (0.04, 0.0, crate_rot - 0.18)))

    # 2. Architectural Drafting Board, Blueprint Sheet, T-Square, Brass Compass & Ribboned Parchment Rolls (1.18, -1.14)
    bp_cx, bp_cy, bp_rot = 1.18, -1.14, -0.18
    parts.extend([
        beveled_box("DraftingBoard", (bp_cx, bp_cy, 0.022), (1.04, 0.76, 0.032), walnut, 0.008, (0.0, 0.0, bp_rot)),
        beveled_box("BlueprintSheet", (bp_cx, bp_cy, 0.042), (0.94, 0.66, 0.012), blueprint, 0.003, (0.0, 0.0, bp_rot)),
        beveled_box("BlueprintRuleOuter", (bp_cx, bp_cy, 0.050), (0.84, 0.56, 0.005), parchment, 0.001, (0.0, 0.0, bp_rot)),
        beveled_box("BlueprintPlanBox", (bp_cx - 0.08, bp_cy + 0.04, 0.053), (0.44, 0.32, 0.005), blueprint, 0.001, (0.0, 0.0, bp_rot)),
        # Wooden T-square + Brass Drafting Compass resting on plan
        beveled_box("TSquareHead", (bp_cx - 0.44, bp_cy + 0.08, 0.060), (0.055, 0.28, 0.018), pine, 0.003, (0.0, 0.0, bp_rot)),
        beveled_box("TSquareBlade", (bp_cx - 0.06, bp_cy + 0.01, 0.058), (0.74, 0.042, 0.010), pine, 0.002, (0.0, 0.0, bp_rot)),
        beveled_box("CompassLegA", (bp_cx + 0.26, bp_cy + 0.10, 0.062), (0.22, 0.016, 0.012), brass, 0.002, (0.0, 0.0, bp_rot + 0.35)),
        beveled_box("CompassLegB", (bp_cx + 0.28, bp_cy + 0.04, 0.062), (0.22, 0.016, 0.012), brass, 0.002, (0.0, 0.0, bp_rot - 0.12)),
    ])
    for i, (rx, ry, rz, yaw) in enumerate(((0.94, -1.38, 0.082, -0.18), (1.03, -1.31, 0.145, -0.06))):
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.050, depth=0.68, location=(rx, ry, rz), rotation=(0.0, math.pi / 2.0, yaw))
        roll = bpy.context.object
        roll.data.materials.append(parchment)
        bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.054, depth=0.042, location=(rx, ry, rz), rotation=(0.0, math.pi / 2.0, yaw))
        band = bpy.context.object
        band.data.materials.append(crimson)
        parts.extend([roll, band])

    # 3. Four Lathe-Turned Brass Corner Survey Stakes
    stake_profile = [
        (0.008, 0.00),
        (0.026, 0.06),
        (0.028, 0.16),
        (0.018, 0.18),
        (0.036, 0.21),
        (0.032, 0.24),
        (0.014, 0.26),
    ]
    for sx in (-1.82, 1.82):
        for sy in (-1.76, 1.76):
            parts.append(lathe_profile(f"SurveyStake_{sx}_{sy}", stake_profile, (sx, sy, 0.0), brass, 16))
    return join_into(parts, "BlueprintPlotProps")


def build_banker_lamp(
    brass: bpy.types.Material,
    emerald_shade: bpy.types.Material,
    warm_bulb: bpy.types.Material,
    porcelain: bpy.types.Material,
) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    # Stepped lathe-turned weighted heirloom brass base
    base_profile = [
        (0.118, 0.000),
        (0.118, 0.014),
        (0.104, 0.022),
        (0.092, 0.032),
        (0.058, 0.048),
        (0.032, 0.064),
        (0.036, 0.076),
        (0.022, 0.088),
    ]
    parts.append(lathe_profile("BankerBase", base_profile, (0.0, 0.0, 0.0), brass, 26))
    # Graceful S-curved gooseneck brass arm built along a 12-station spline
    p0 = Vector((0.0, 0.0, 0.082))
    p1 = Vector((0.0, 0.075, 0.175))
    p2 = Vector((0.0, 0.085, 0.295))
    p3 = Vector((0.0, -0.005, 0.342))
    arm_steps = 12
    for i in range(arm_steps):
        t0, t1 = i / arm_steps, (i + 1) / arm_steps
        pts = []
        for t in (t0, t1):
            u = 1.0 - t
            pts.append((u ** 3) * p0 + 3 * (u ** 2) * t * p1 + 3 * u * (t ** 2) * p2 + (t ** 3) * p3)
        seg_vec = pts[1] - pts[0]
        mid = (pts[0] + pts[1]) * 0.5
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.015, depth=seg_vec.length * 1.08, location=mid)
        seg = bpy.context.object
        seg.rotation_mode = "QUATERNION"
        seg.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(seg_vec.normalized())
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        seg.data.materials.append(brass)
        parts.append(seg)
    # Cased-emerald arched trough shade + brass end-caps + porcelain inner reflector + glowing bulb + pull chain
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.068, depth=0.245, location=(0.0, -0.022, 0.335), rotation=(0.20, math.pi / 2.0, 0.0))
    shade = bpy.context.object
    shade.scale = (0.72, 1.08, 1.0)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    shade.data.materials.append(emerald_shade)
    parts.append(shade)
    for sx in (-0.124, 0.124):
        bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.072, depth=0.014, location=(sx, -0.022, 0.335), rotation=(0.20, math.pi / 2.0, 0.0))
        cap = bpy.context.object
        cap.scale = (0.74, 1.10, 1.0)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        cap.data.materials.append(brass)
        parts.append(cap)
    parts.extend([
        beveled_box("PorcelainLiner", (0.0, -0.022, 0.308), (0.215, 0.098, 0.018), porcelain, 0.005, (0.20, 0.0, 0.0)),
        beveled_box("LampBulbGlow", (0.0, -0.022, 0.292), (0.165, 0.076, 0.028), warm_bulb, 0.010, (0.20, 0.0, 0.0)),
    ])
    # Beaded brass pull-chain & acorn fob hanging beneath right side of shade
    for b_i in range(5):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, location=(0.078, -0.032, 0.282 - b_i * 0.022))
        bead = bpy.context.object
        bead.scale = (0.006, 0.006, 0.006)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        bead.data.materials.append(brass)
        parts.append(bead)
    parts.append(lathe_profile("PullChainAcorn", [(0.009, 0.0), (0.013, 0.012), (0.008, 0.024), (0.001, 0.028)], (0.078, -0.032, 0.168), brass, 12))
    return join_into(parts, "BankerDeskLamp")


def build_woven_egg_nest(straw: bpy.types.Material) -> bpy.types.Object:
    """24-strand interlaced braided straw nest cup for collectible floor eggs."""
    parts: list[bpy.types.Object] = []
    # Base bowl + 2 braided torus wreaths + 16 angled outer straw wisps
    bowl_profile = [
        (0.001, -0.035),
        (0.115, -0.035),
        (0.175, -0.015),
        (0.198, 0.028),
        (0.182, 0.052),
        (0.140, 0.038),
        (0.095, -0.005),
        (0.001, -0.012),
    ]
    parts.append(lathe_profile("NestCupCore", bowl_profile, (0.0, 0.0, 0.0), straw, 24))
    for w_i in range(18):
        ang = math.tau * w_i / 18.0
        r = 0.178
        wx, wy = r * math.cos(ang), r * math.sin(ang)
        parts.append(beveled_box(
            f"NestBraid_{w_i}",
            (wx, wy, 0.028 + 0.008 * math.sin(w_i * 3.0)),
            (0.095, 0.034, 0.032),
            straw,
            0.010,
            (0.22 * math.cos(ang), 0.22 * math.sin(ang), ang + math.pi * 0.42),
        ))
    return join_into(parts, "WovenEggNestMesh")


def build_sculpted_egg_shell(porcelain: bpy.types.Material) -> bpy.types.Object:
    """True smooth avian ovoid egg shell (fuller basal pole, tapered apical crown, height ~0.43m)."""
    rows = 24
    profile: list[tuple[float, float]] = []
    for i in range(rows + 1):
        # theta = 0 at bottom pole (-0.215), pi at top apex (+0.215)
        theta = math.pi * i / rows
        z = -0.215 * math.cos(theta)
        # Classic avian egg asymmetry: slightly wider below equator, sleeker pointed crown
        t_up = (z + 0.215) / 0.430
        ovoid_taper = 1.0 - 0.24 * (t_up ** 1.65)
        r = max(0.0008, 0.168 * math.sin(theta) * ovoid_taper)
        profile.append((r, z))
    return lathe_profile("SculptedEggShellMesh", profile, (0.0, 0.0, 0.0), porcelain, 30)


def build_coffee_urn(
    steel: bpy.types.Material,
    copper: bpy.types.Material,
    brass: bpy.types.Material,
    bakelite: bpy.types.Material,
    amber: bpy.types.Material,
) -> bpy.types.Object:
    """Commercial cafe percolator urn (mounts at (-10.99, 1.00, -2.35), +X facing room)."""
    parts: list[bpy.types.Object] = []
    # Stepped lathe-turned urn body, copper warming collar, and domed lid + finial
    urn_profile = [
        (0.205, 0.020),
        (0.248, 0.055),
        (0.252, 0.145),
        (0.246, 0.165),
        (0.248, 0.545),
        (0.262, 0.575),
        (0.245, 0.600),
        (0.264, 0.620),
        (0.235, 0.655),
        (0.145, 0.690),
        (0.042, 0.708),
        (0.001, 0.712),
    ]
    parts.append(lathe_profile("UrnBody", urn_profile, (0.0, 0.0, 0.0), steel, 28))
    parts.append(lathe_profile("UrnCopperBand", [(0.254, 0.065), (0.257, 0.145), (0.252, 0.150)], (0.0, 0.0, 0.0), copper, 28))
    parts.append(lathe_profile("UrnBrassCrown", [(0.251, 0.555), (0.265, 0.575), (0.251, 0.595)], (0.0, 0.0, 0.0), brass, 28))
    parts.append(lathe_profile("UrnFinial", [(0.028, 0.705), (0.044, 0.735), (0.036, 0.762), (0.001, 0.772)], (0.0, 0.0, 0.0), bakelite, 18))
    # 3 cabriole plinth legs
    for leg_i in range(3):
        ang = math.tau * leg_i / 3.0 + math.pi / 3.0
        parts.append(beveled_box(f"UrnFoot_{leg_i}", (0.195 * math.cos(ang), 0.195 * math.sin(ang), 0.028), (0.065, 0.048, 0.056), bakelite, 0.008, (0.0, 0.0, ang)))
    # Twin bakelite loop handles on -Y and +Y (Godot +Z and -Z)
    for sy in (-1.0, 1.0):
        parts.extend([
            beveled_box(f"UrnLugU_{sy}", (0.0, sy * 0.262, 0.485), (0.042, 0.048, 0.032), brass, 0.005),
            beveled_box(f"UrnLugL_{sy}", (0.0, sy * 0.262, 0.335), (0.042, 0.048, 0.032), brass, 0.005),
            beveled_box(f"UrnGrip_{sy}", (0.0, sy * 0.296, 0.410), (0.038, 0.032, 0.175), bakelite, 0.008),
        ])
    # Sight-glass gauge + brass collars & espresso spigot on +X (facing into breakroom)
    parts.extend([
        beveled_box("SightCollarTop", (0.258, -0.115, 0.495), (0.056, 0.038, 0.028), brass, 0.004),
        beveled_box("SightCollarBot", (0.258, -0.115, 0.225), (0.056, 0.038, 0.028), brass, 0.004),
        lathe_profile("SightTube", [(0.018, 0.235), (0.018, 0.485)], (0.276, -0.115, 0.0), amber, 14),
        beveled_box("SpigotShank", (0.275, 0.035, 0.185), (0.085, 0.042, 0.042), brass, 0.006),
        lathe_profile("SpigotNozzle", [(0.016, 0.125), (0.022, 0.185)], (0.312, 0.035, 0.0), brass, 14),
        beveled_box("SpigotTapCross", (0.308, 0.035, 0.232), (0.028, 0.095, 0.024), bakelite, 0.005),
    ])
    return join_into(parts, "SculptedCoffeeUrnMesh")


def build_water_cooler_trim(
    steel: bpy.types.Material,
    teal_glass: bpy.types.Material,
    brass: bpy.types.Material,
) -> bpy.types.Object:
    """Sculpted carboy crown/shoulder ribs, stainless spill collar, and cup turret (mounts at (-11.05, 0.95, -3.15))."""
    parts: list[bpy.types.Object] = []
    # Stainless bottle receiver collar at top of cooler cabinet (z = 0.0)
    parts.append(lathe_profile("ReceiverCollar", [(0.295, -0.015), (0.295, 0.025), (0.268, 0.048), (0.268, 0.010)], (0.0, 0.0, 0.0), steel, 26))
    # Fluted crystal-aqua stiffening rings & molded handle cap around WaterJug (z = 0.0..0.62)
    for ring_z in (0.14, 0.30, 0.46):
        parts.append(lathe_profile(f"CarboyRib_{ring_z}", [(0.261, ring_z - 0.016), (0.276, ring_z), (0.261, ring_z + 0.016)], (0.0, 0.0, 0.0), teal_glass, 26))
    cap_profile = [
        (0.262, 0.585),
        (0.242, 0.625),
        (0.145, 0.658),
        (0.088, 0.678),
        (0.098, 0.702),
        (0.001, 0.708),
    ]
    parts.append(lathe_profile("CarboyCrown", cap_profile, (0.0, 0.0, 0.0), teal_glass, 26))
    # Side-mounted brushed-steel paper-cup dispenser tube + brass bracket at x = +0.43
    parts.extend([
        beveled_box("CupBracketU", (0.375, -0.02, 0.28), (0.10, 0.042, 0.032), brass, 0.004),
        beveled_box("CupBracketL", (0.375, -0.02, 0.06), (0.10, 0.042, 0.032), brass, 0.004),
        lathe_profile("CupTurret", [(0.084, 0.02), (0.084, 0.36), (0.090, 0.375), (0.001, 0.382)], (0.43, -0.02, 0.0), steel, 20),
    ])
    return join_into(parts, "SculptedWaterCoolerTrimMesh")


def build_egg_scale_trim(
    slate: bpy.types.Material,
    brass: bpy.types.Material,
    porcelain: bpy.types.Material,
) -> bpy.types.Object:
    """Vintage farm-bureau egg grading scale housing & brass dial bezel (mounts at (10.10, 1.12, 5.73))."""
    parts: list[bpy.types.Object] = [
        beveled_box("ScaleFootPlinth", (0.0, 0.0, 0.022), (0.62, 0.52, 0.044), slate, 0.010, segments=3),
        beveled_box("ScaleColumn", (0.0, -0.05, 0.165), (0.22, 0.14, 0.26), slate, 0.012, segments=3),
        # Curved counterweight beam reaching toward EggScalePan (Godot z=-0.27 -> Blender y=+0.27)
        beveled_box("ScaleBeam", (0.0, 0.12, 0.185), (0.065, 0.34, 0.045), brass, 0.006, (0.14, 0.0, 0.0)),
        lathe_profile("ScaleCounterweight", [(0.048, -0.025), (0.056, 0.0), (0.048, 0.025)], (0.0, -0.16, 0.165), brass, 18),
    ]
    # Brass dial bezel ring framing EggScaleDial at local Godot (0, 0.30, 0.06) -> Blender (0, -0.06, 0.30)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.205, minor_radius=0.022, major_segments=28, minor_segments=10, location=(0.0, -0.06, 0.30), rotation=(math.pi / 2.0, 0.0, 0.0))
    bezel = bpy.context.object
    bezel.data.materials.append(brass)
    parts.append(bezel)
    parts.append(lathe_profile("ScaleCrownFinial", [(0.022, 0.0), (0.032, 0.022), (0.012, 0.045), (0.001, 0.052)], (0.0, -0.06, 0.515), brass, 14))
    return join_into(parts, "SculptedEggScaleTrimMesh")


def build_executive_basket_trim(
    oak: bpy.types.Material,
    walnut: bpy.types.Material,
    straw: bpy.types.Material,
    brass: bpy.types.Material,
) -> bpy.types.Object:
    """Heirloom woven wicker & brass-strapped trim for ExecutiveEggBasket at (9.40, 0.0, -6.85).
    Leaves front plaque bay (x in -0.54..0.54, y_bl = -0.89, z_bl in 0.31..0.53) framed cleanly.
    """
    parts: list[bpy.types.Object] = []
    # Stepped walnut plinth molding around PresentationPlinth (2.70 x 2.10, z=0.01..0.19)
    for r_name, loc, sx, sy in (
        ("PlinthFront", (0.0, -1.06, 0.08), 2.78, 0.06),
        ("PlinthBack", (0.0, 1.06, 0.08), 2.78, 0.06),
        ("PlinthLeft", (-1.36, 0.0, 0.08), 0.06, 2.16),
        ("PlinthRight", (1.36, 0.0, 0.08), 0.06, 2.16),
    ):
        parts.append(beveled_box(r_name, loc, (sx, sy, 0.14), walnut, 0.012, segments=3))

    # Braided golden-willow wicker weave courses along back (+Y), sides (+/-X), and front (-Y flanking plaque)
    for row_i, wz in enumerate((0.23, 0.33, 0.43, 0.53, 0.62)):
        twist = 0.035 if row_i % 2 == 0 else -0.035
        # Back wall full-width woven ribs
        for seg_i in range(8):
            bx = -0.96 + seg_i * 0.274
            parts.append(beveled_box(f"WickerBack_{row_i}_{seg_i}", (bx, 0.915, wz), (0.26, 0.042, 0.072), straw if (seg_i + row_i) % 2 == 0 else oak, 0.014, (0.0, twist, 0.0)))
        # Side walls woven ribs
        for sx in (-1.155, 1.155):
            for seg_i in range(6):
                by = -0.68 + seg_i * 0.272
                parts.append(beveled_box(f"WickerSide_{sx}_{row_i}_{seg_i}", (sx, by, wz), (0.042, 0.26, 0.072), straw if (seg_i + row_i) % 2 == 0 else oak, 0.014, (twist, 0.0, 0.0)))
        # Front wall (-Y): skip plaque window (-0.55..0.55) on middle rows (0.33, 0.43, 0.53)
        for seg_i in range(8):
            bx = -0.96 + seg_i * 0.274
            if wz in (0.33, 0.43, 0.53) and abs(bx) < 0.56:
                continue
            parts.append(beveled_box(f"WickerFront_{row_i}_{seg_i}", (bx, -0.915, wz), (0.25, 0.040, 0.072), straw if (seg_i + row_i) % 2 == 0 else oak, 0.014, (0.0, -twist, 0.0)))

    # Engraved brass bezel framing PresentationPlaqueText on front (-Y) without occluding text
    parts.extend([
        beveled_box("PlaqueFrameTop", (0.0, -0.922, 0.535), (1.10, 0.032, 0.032), brass, 0.006),
        beveled_box("PlaqueFrameBot", (0.0, -0.922, 0.305), (1.10, 0.032, 0.032), brass, 0.006),
        beveled_box("PlaqueFrameL", (-0.535, -0.922, 0.420), (0.036, 0.032, 0.250), brass, 0.006),
        beveled_box("PlaqueFrameR", (0.535, -0.922, 0.420), (0.036, 0.032, 0.250), brass, 0.006),
    ])

    # Rolled walnut & braided-straw top gunwale rim (z = 0.675) + riveted brass corner straps
    parts.extend([
        beveled_box("RimFront", (0.0, -0.88, 0.675), (2.34, 0.13, 0.075), walnut, 0.018, segments=3),
        beveled_box("RimBack", (0.0, 0.88, 0.675), (2.34, 0.13, 0.075), walnut, 0.018, segments=3),
        beveled_box("RimLeft", (-1.13, 0.0, 0.675), (0.13, 1.84, 0.075), walnut, 0.018, segments=3),
        beveled_box("RimRight", (1.13, 0.0, 0.675), (0.13, 1.84, 0.075), walnut, 0.018, segments=3),
    ])
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            parts.append(beveled_box(f"BrassCornerAngleX_{sx}_{sy}", (sx * 1.13, sy * 0.935, 0.44), (0.16, 0.028, 0.48), brass, 0.005))
            parts.append(beveled_box(f"BrassCornerAngleY_{sx}_{sy}", (sx * 1.185, sy * 0.88, 0.44), (0.028, 0.16, 0.48), brass, 0.005))

    # Graceful arched steam-bent walnut bail handle + corded center grip wrap
    arch_steps = 16
    p0 = Vector((-1.10, 0.0, 0.68))
    p1 = Vector((-1.08, 0.0, 1.56))
    p2 = Vector((1.08, 0.0, 1.56))
    p3 = Vector((1.10, 0.0, 0.68))
    for i in range(arch_steps):
        t0, t1 = i / arch_steps, (i + 1) / arch_steps
        pts = []
        for t in (t0, t1):
            u = 1.0 - t
            pts.append((u ** 3) * p0 + 3 * (u ** 2) * t * p1 + 3 * u * (t ** 2) * p2 + (t ** 3) * p3)
        seg_v = pts[1] - pts[0]
        mid = (pts[0] + pts[1]) * 0.5
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.056, depth=seg_v.length * 1.08, location=mid)
        seg = bpy.context.object
        seg.rotation_mode = "QUATERNION"
        seg.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(seg_v.normalized())
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        seg.data.materials.append(walnut)
        parts.append(seg)
    # Braided straw/rope grip coils + brass ferrules around apex of handle
    for c_i in range(-4, 5):
        cx = c_i * 0.068
        mat_c = brass if abs(c_i) == 4 else straw
        bpy.ops.mesh.primitive_torus_add(major_radius=0.062, minor_radius=0.018, major_segments=18, minor_segments=8, location=(cx, 0.0, 1.345 - (cx * cx) * 0.08), rotation=(0.0, math.pi / 2.0, 0.0))
        coil = bpy.context.object
        coil.data.materials.append(mat_c)
        parts.append(coil)
    for sx in (-1.10, 1.10):
        parts.append(lathe_profile(f"BailEscutcheon_{sx}", [(0.085, 0.0), (0.075, 0.05), (0.058, 0.09)], (sx, 0.0, 0.66), brass, 16))
    return join_into(parts, "SculptedExecutiveBasketTrimMesh")


def build_copier_detail(
    slate: bpy.types.Material,
    steel: bpy.types.Material,
    porcelain: bpy.types.Material,
    emerald: bpy.types.Material,
    bakelite: bpy.types.Material,
) -> tuple[bpy.types.Object, bpy.types.Object]:
    """Sculpted cassette drawers, bypass paper tray, casters & console for Copier (10.25, 0, 0) + ADF handle for CopierLid."""
    body_parts: list[bpy.types.Object] = []
    # 4 heavy-duty hooded appliance casters
    for sx in (-0.60, 0.60):
        for sy in (-0.36, 0.36):
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.048, depth=0.045, location=(sx, sy, 0.048), rotation=(0.0, math.pi / 2.0, 0.0))
            whl = bpy.context.object
            whl.data.materials.append(bakelite)
            body_parts.append(whl)
    # Molded front cassette faceplates (-Y in Blender = +Z in Godot) with paper-level gauges
    for row_i, dz in enumerate((0.24, 0.44)):
        body_parts.extend([
            beveled_box(f"CassetteBezel_{row_i}", (0.0, -0.482, dz), (1.16, 0.036, 0.155), slate, 0.008),
            beveled_box(f"CassetteGrip_{row_i}", (0.0, -0.502, dz + 0.015), (0.36, 0.032, 0.045), steel, 0.006),
            beveled_box(f"PaperGaugeSlot_{row_i}", (0.44, -0.498, dz), (0.048, 0.020, 0.095), bakelite, 0.003),
            beveled_box(f"PaperGaugeFill_{row_i}", (0.44, -0.502, dz - 0.015), (0.030, 0.018, 0.055), emerald, 0.002),
            beveled_box(f"TrayBadge_{row_i}", (-0.45, -0.498, dz), (0.11, 0.016, 0.052), porcelain, 0.003),
        ])
    # Fold-out side bypass paper tray + crisp paper ream on -X side (facing office interior!)
    body_parts.extend([
        beveled_box("BypassTrayLeaf", (-0.82, -0.02, 0.78), (0.28, 0.46, 0.032), slate, 0.006, (0.0, -0.34, 0.0)),
        beveled_box("BypassPaperReam", (-0.80, -0.02, 0.81), (0.22, 0.36, 0.026), porcelain, 0.004, (0.0, -0.34, 0.0)),
        beveled_box("SideTonerDoor", (-0.732, -0.02, 0.40), (0.024, 0.56, 0.48), slate, 0.006),
        beveled_box("SideDoorLatch", (-0.742, -0.20, 0.40), (0.022, 0.06, 0.12), steel, 0.004),
        # Angled control pod bezel + glowing emerald start button on front-top ledge
        beveled_box("ConsolePodBezel", (0.22, -0.31, 1.195), (0.56, 0.26, 0.048), bakelite, 0.010, (0.22, 0.0, 0.0)),
        lathe_profile("StartKeyGlow", [(0.032, 0.0), (0.028, 0.018), (0.001, 0.022)], (0.40, -0.34, 1.215), emerald, 16),
    ])
    copier_detail = join_into(body_parts, "SculptedCopierDetailMesh")

    # Sculpted ADF feeder chute + front grip bar local to CopierLid (size 1.35 x 0.18 x 0.88)
    lid_parts: list[bpy.types.Object] = [
        beveled_box("ADFChuteDeck", (-0.18, 0.02, 0.105), (0.76, 0.58, 0.065), porcelain, 0.012, (0.0, 0.11, 0.0), segments=3),
        beveled_box("ADFIntakeHood", (-0.44, 0.02, 0.135), (0.32, 0.62, 0.095), slate, 0.014, segments=3),
        beveled_box("ADFDocSheet", (-0.08, 0.02, 0.132), (0.42, 0.38, 0.012), porcelain, 0.003, (0.0, 0.11, 0.0)),
        beveled_box("LidGripBracketL", (-0.28, -0.445, -0.01), (0.048, 0.065, 0.052), slate, 0.006),
        beveled_box("LidGripBracketR", (0.28, -0.445, -0.01), (0.048, 0.065, 0.052), slate, 0.006),
        beveled_box("LidErgonomicBar", (0.0, -0.478, -0.01), (0.64, 0.042, 0.042), steel, 0.010, segments=3),
    ]
    copier_lid_handle = join_into(lid_parts, "SculptedCopierLidHandleMesh")
    return copier_detail, copier_lid_handle


def build_break_sofa_trim(
    walnut: bpy.types.Material,
    brass: bpy.types.Material,
    crimson: bpy.types.Material,
    parchment: bpy.types.Material,
) -> bpy.types.Object:
    """Mid-century walnut frame, splayed brass-ferrule legs, curved arm caps & bolsters for BreakroomSofa (-11.31, 0, 1.18)."""
    parts: list[bpy.types.Object] = [
        # Sculpted walnut base plinth rail along +X front & +/-Y ends
        beveled_box("SofaWalnutApronF", (0.37, 0.0, 0.21), (0.075, 1.78, 0.075), walnut, 0.012, segments=3),
        beveled_box("SofaWalnutApronL", (0.02, 0.90, 0.21), (0.74, 0.075, 0.075), walnut, 0.012, segments=3),
        beveled_box("SofaWalnutApronR", (0.02, -0.90, 0.21), (0.74, 0.075, 0.075), walnut, 0.012, segments=3),
        # Walnut top crest rail along sofa back (x = -0.31, z = 1.40)
        beveled_box("SofaBackWalnutCrest", (-0.31, 0.0, 1.405), (0.18, 1.88, 0.065), walnut, 0.016, segments=3),
    ]
    # 4 splayed tapered mid-century walnut legs + brass toe ferrules
    for sx in (-0.24, 0.30):
        for sy in (-0.80, 0.80):
            splay_x = 0.14 if sy > 0 else -0.14
            splay_y = 0.12 if sx > 0 else -0.12
            bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=0.026, radius2=0.046, depth=0.22, location=(sx, sy, 0.11), rotation=(splay_x, splay_y, 0.0))
            leg = bpy.context.object
            leg.data.materials.append(walnut)
            parts.append(leg)
            bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.028, depth=0.048, location=(sx + splay_y * 0.06, sy - splay_x * 0.06, 0.026), rotation=(splay_x, splay_y, 0.0))
            ferrule = bpy.context.object
            ferrule.data.materials.append(brass)
            parts.append(ferrule)
    # Curved walnut armrest caps & cylindrical bolster pillows on both ends (y = +/-0.90)
    for sy in (-1.0, 1.0):
        parts.append(beveled_box(f"WalnutArmCap_{sy}", (0.01, sy * 0.90, 0.835), (0.66, 0.21, 0.055), walnut, 0.016, (0.0, 0.03, 0.0), segments=3))
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.115, depth=0.56, location=(0.02, sy * 0.72, 0.59), rotation=(0.0, math.pi / 2.0, 0.0))
        bolster = bpy.context.object
        bolster.data.materials.append(crimson if sy > 0 else parchment)
        parts.append(bolster)
        for bx in (-0.285, 0.285):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, location=(0.02 + bx, sy * 0.72, 0.59))
            btn = bpy.context.object
            btn.scale = (0.018, 0.032, 0.032)
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            btn.data.materials.append(brass)
            parts.append(btn)
    return join_into(parts, "SculptedBreakSofaTrimMesh")


def build_windmill_rotor(steel: bpy.types.Material, brass: bpy.types.Material, crimson: bpy.types.Material) -> bpy.types.Object:
    """8-vane galvanized American farm windmill wheel centered at (0,0,0), facing -Y (Godot +Z) so rotating Godot Z spins cleanly."""
    parts: list[bpy.types.Object] = []
    # Conical nose hub pointing toward -Y (Godot +Z)
    bpy.ops.mesh.primitive_cone_add(vertices=18, radius1=0.052, radius2=0.008, depth=0.075, location=(0.0, -0.025, 0.0), rotation=(math.pi / 2.0, 0.0, 0.0))
    hub = bpy.context.object
    hub.data.materials.append(brass)
    parts.append(hub)
    # Inner & outer galvanized tension rings in X-Z plane
    for r_ring, minor in ((0.145, 0.008), (0.285, 0.010)):
        bpy.ops.mesh.primitive_torus_add(major_radius=r_ring, minor_radius=minor, major_segments=28, minor_segments=8, location=(0.0, 0.0, 0.0), rotation=(math.pi / 2.0, 0.0, 0.0))
        ring = bpy.context.object
        ring.data.materials.append(steel)
        parts.append(ring)
    # 8 angled farm windmill vanes + red-tipped heritage tail trim
    vane_count = 10
    for i in range(vane_count):
        ang = math.tau * i / vane_count
        cx, cz = math.cos(ang) * 0.205, math.sin(ang) * 0.205
        # Spoke rod
        parts.append(beveled_box(f"Spoke_{i}", (math.cos(ang) * 0.14, 0.005, math.sin(ang) * 0.14), (0.26, 0.010, 0.010), steel, 0.002, (0.0, -ang, 0.0)))
        # Pitched galvanized blade + crimson farm tip stripe
        blade = beveled_box(f"Vane_{i}", (cx, -0.006, cz), (0.195, 0.010, 0.078), steel, 0.003, (0.46, 0.0, 0.0))
        blade.rotation_euler = (0.0, -ang, 0.0)
        bpy.context.view_layer.objects.active = blade
        blade.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        blade.select_set(False)
        parts.append(blade)
        if i % 2 == 0:
            tip = beveled_box(f"VaneTip_{i}", (math.cos(ang) * 0.292, -0.008, math.sin(ang) * 0.292), (0.028, 0.012, 0.082), crimson, 0.002, (0.0, -ang, 0.0))
            parts.append(tip)
    return join_into(parts, "SculptedWindmillRotorMesh")


def build_ceiling_fan(
    brass: bpy.types.Material,
    walnut: bpy.types.Material,
    straw: bpy.types.Material,
    warm_bulb: bpy.types.Material,
) -> tuple[bpy.types.Object, bpy.types.Object]:
    """Vintage farm-bureau brass ceiling fan motor bell + milk-glass uplight (Hub) and 4-blade cane/walnut Rotor."""
    hub_parts: list[bpy.types.Object] = [
        # Ceiling canopy rosette + downrod + fluted antique-brass motor bell + warm opal bowl shade
        lathe_profile("FanCanopy", [(0.135, 0.24), (0.125, 0.21), (0.045, 0.185)], (0.0, 0.0, 0.0), brass, 22),
        lathe_profile("FanDownrod", [(0.022, 0.045), (0.022, 0.195)], (0.0, 0.0, 0.0), brass, 14),
        lathe_profile("FanMotorHousing", [(0.055, -0.045), (0.195, -0.025), (0.205, 0.025), (0.165, 0.055), (0.045, 0.065)], (0.0, 0.0, 0.0), brass, 28),
        lathe_profile("FanOpalBowl", [(0.001, -0.135), (0.095, -0.120), (0.148, -0.075), (0.138, -0.042)], (0.0, 0.0, 0.0), warm_bulb, 24),
        lathe_profile("FanBottomFinial", [(0.024, -0.145), (0.014, -0.175), (0.001, -0.185)], (0.0, 0.0, 0.0), brass, 12),
    ]
    fan_hub = join_into(hub_parts, "SculptedCeilingFanHubMesh")

    rotor_parts: list[bpy.types.Object] = [
        lathe_profile("RotorFlywheelRing", [(0.198, -0.012), (0.212, 0.0), (0.198, 0.012)], (0.0, 0.0, 0.0), brass, 26),
    ]
    for b_i in range(4):
        ang = math.tau * b_i / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        # Ornate brass blade iron + pitched walnut paddle + woven cane inlay panel
        iron = beveled_box(f"BladeIron_{b_i}", (ca * 0.24, sa * 0.24, 0.0), (0.14, 0.052, 0.016), brass, 0.004, (0.19, 0.0, ang))
        paddle = beveled_box(f"WalnutPaddle_{b_i}", (ca * 0.58, sa * 0.58, 0.004), (0.64, 0.175, 0.018), walnut, 0.007, (0.20, 0.0, ang), segments=2)
        inlay = beveled_box(f"CaneInlay_{b_i}", (ca * 0.59, sa * 0.59, 0.005), (0.48, 0.105, 0.021), straw, 0.003, (0.20, 0.0, ang))
        rotor_parts.extend([iron, paddle, inlay])
    fan_rotor = join_into(rotor_parts, "SculptedCeilingFanRotorMesh")
    return fan_hub, fan_rotor


def build_intake_counter_trim(
    walnut: bpy.types.Material,
    oak: bpy.types.Material,
    brass: bpy.types.Material,
) -> bpy.types.Object:
    """Heritage carved walnut pilasters, wainscot paneling & brass teller rail for IntakeCounter at (9.55, 0.0, 5.35)."""
    parts: list[bpy.types.Object] = [
        # Stepped walnut plinth molding around base (2.25 x 2.20)
        beveled_box("IntakePlinthF", (0.0, -1.115, 0.055), (2.34, 0.055, 0.11), walnut, 0.010, segments=2),
        beveled_box("IntakePlinthB", (0.0, 1.115, 0.055), (2.34, 0.055, 0.11), walnut, 0.010, segments=2),
        beveled_box("IntakePlinthL", (-1.14, 0.0, 0.055), (0.055, 2.26, 0.11), walnut, 0.010, segments=2),
        beveled_box("IntakePlinthR", (1.14, 0.0, 0.055), (0.055, 2.26, 0.11), walnut, 0.010, segments=2),
        # Bullnose walnut edgeband + inlaid brass strip around IntakeTop (2.45 x 2.40 at z=1.05)
        beveled_box("CounterNoseF", (0.0, -1.215, 1.05), (2.52, 0.055, 0.155), walnut, 0.016, segments=3),
        beveled_box("CounterNoseB", (0.0, 1.215, 1.05), (2.52, 0.055, 0.155), walnut, 0.016, segments=3),
        beveled_box("CounterNoseL", (-1.24, 0.0, 1.05), (0.055, 2.46, 0.155), walnut, 0.016, segments=3),
        beveled_box("CounterNoseR", (1.24, 0.0, 1.05), (0.055, 2.46, 0.155), walnut, 0.016, segments=3),
        beveled_box("CounterBrassBeadF", (0.0, -1.242, 1.05), (2.48, 0.014, 0.024), brass, 0.004),
        beveled_box("CounterBrassBeadL", (-1.266, 0.0, 1.05), (0.014, 2.42, 0.024), brass, 0.004),
    ]
    # 4 carved corner pilasters with brass capitals
    for sx in (-1.10, 1.10):
        for sy in (-1.08, 1.08):
            parts.extend([
                beveled_box(f"IntakePilaster_{sx}_{sy}", (sx, sy, 0.53), (0.13, 0.13, 0.88), walnut, 0.012, segments=2),
                beveled_box(f"IntakeCapital_{sx}_{sy}", (sx, sy, 0.955), (0.155, 0.155, 0.045), brass, 0.006),
            ])
    # Raised oak & brass wainscot panels on room-facing -X side (x = -1.135) and +Y back (y = 1.11)
    for py in (-0.48, 0.48):
        parts.extend([
            beveled_box(f"SideWainscot_{py}", (-1.135, py, 0.53), (0.036, 0.78, 0.66), oak, 0.008),
            beveled_box(f"SideBrassFrame_{py}", (-1.152, py, 0.53), (0.014, 0.68, 0.56), brass, 0.003),
        ])
    for px in (-0.50, 0.50):
        parts.append(beveled_box(f"BackWainscot_{px}", (px, 1.11, 0.53), (0.82, 0.036, 0.66), oak, 0.008))
    # Heritage brass teller gallery rail along back (+Y) edge of counter top (z = 1.12..1.25)
    for gx in (-1.06, -0.35, 0.35, 1.06):
        parts.append(lathe_profile(f"GalleryStanchion_{gx}", [(0.024, 0.0), (0.016, 0.06), (0.022, 0.12), (0.014, 0.14)], (gx, 1.12, 1.12), brass, 14))
    parts.append(beveled_box("GalleryTopBar", (0.0, 1.12, 1.255), (2.20, 0.028, 0.028), brass, 0.006))
    return join_into(parts, "SculptedIntakeCounterTrimMesh")


def build_file_cabinet_trim_and_drawer(
    slate: bpy.types.Material,
    steel: bpy.types.Material,
    brass: bpy.types.Material,
    parchment: bpy.types.Material,
    emerald: bpy.types.Material,
    crimson: bpy.types.Material,
    straw: bpy.types.Material,
) -> tuple[bpy.types.Object, bpy.types.Object]:
    """Molded cornice & brass lock bar for FileCabinet (0.95 x 1.75 x 0.78) + actuated sliding top dossier drawer."""
    trim_parts: list[bpy.types.Object] = [
        beveled_box("CabPlinth", (0.0, 0.0, 0.035), (0.99, 0.82, 0.070), slate, 0.008),
        beveled_box("CabCornice", (0.0, 0.0, 1.765), (1.01, 0.84, 0.052), slate, 0.010, segments=3),
        beveled_box("CabBrassCrest", (0.0, -0.418, 1.765), (0.98, 0.016, 0.020), brass, 0.003),
        # Vertical brass locking bar & cylinder lock on right front stile
        beveled_box("CabLockRod", (0.415, -0.398, 0.88), (0.022, 0.022, 1.56), brass, 0.004),
        lathe_profile("CabThumbLock", [(0.022, 0.0), (0.022, 0.020), (0.001, 0.024)], (0.415, -0.412, 1.68), brass, 14),
    ]
    cab_trim = join_into(trim_parts, "SculptedFileCabinetTrimMesh")

    # Sliding upper inspection file drawer local to front bay (mounts at (cab_x, 1.54, -7.86), slides along +Z_godot = -Y_bl!)
    drw_parts: list[bpy.types.Object] = [
        # Drawer front faceplate at y_bl = 0.0 + steel drawer trough extending back into cabinet (+Y_bl = 0.0..0.44)
        beveled_box("OpenDrawerFront", (0.0, -0.018, 0.0), (0.84, 0.036, 0.30), slate, 0.008, segments=2),
        beveled_box("OpenDrawerPull", (0.0, -0.048, -0.045), (0.28, 0.042, 0.040), steel, 0.006),
        beveled_box("OpenDrawerCardFrame", (0.0, -0.040, 0.065), (0.32, 0.018, 0.095), brass, 0.004),
        beveled_box("OpenDrawerCard", (0.0, -0.046, 0.065), (0.27, 0.012, 0.065), parchment, 0.002),
        beveled_box("OpenDrawerBoxFloor", (0.0, 0.22, -0.115), (0.78, 0.44, 0.022), steel, 0.004),
        beveled_box("OpenDrawerSideL", (-0.38, 0.22, -0.02), (0.024, 0.44, 0.19), steel, 0.004),
        beveled_box("OpenDrawerSideR", (0.38, 0.22, -0.02), (0.024, 0.44, 0.19), steel, 0.004),
    ]
    folder_mats = (parchment, emerald, straw, crimson)
    for f_i in range(8):
        fy = 0.055 + f_i * 0.046
        fmat = folder_mats[f_i % len(folder_mats)]
        tab_x = -0.22 + (f_i % 3) * 0.22
        drw_parts.extend([
            beveled_box(f"HangingFolder_{f_i}", (0.0, fy, 0.015), (0.72, 0.014, 0.22), fmat, 0.003, (0.06, 0.0, 0.0)),
            beveled_box(f"HangingTab_{f_i}", (tab_x, fy, 0.135), (0.16, 0.014, 0.036), fmat, 0.003),
        ])
    open_drawer = join_into(drw_parts, "SculptedOpenFileDrawerMesh")
    return cab_trim, open_drawer


def main() -> None:
    clean_scene()
    oak = make_mat("Plot_WarmOak", (0.420, 0.275, 0.150, 1.0), 0.58, 0.0)
    walnut = make_mat("Plot_RichWalnut", (0.265, 0.155, 0.085, 1.0), 0.62, 0.0)
    brass = make_mat("Plot_Brass", (0.785, 0.575, 0.205, 1.0), 0.28, 0.68)
    pine = make_mat("Plot_CratePine", (0.600, 0.425, 0.225, 1.0), 0.68, 0.0)
    straw = make_mat("Plot_GoldenStraw", (0.790, 0.635, 0.315, 1.0), 0.82, 0.0)
    blueprint = make_mat("Plot_BlueprintBlue", (0.115, 0.315, 0.485, 1.0), 0.74, 0.0)
    parchment = make_mat("Plot_Parchment", (0.925, 0.875, 0.750, 1.0), 0.82, 0.0)
    crimson = make_mat("Plot_RibbonCrimson", (0.620, 0.115, 0.125, 1.0), 0.52, 0.0)
    emerald = make_mat("Lamp_EmeraldGlass", (0.075, 0.385, 0.255, 1.0), 0.24, 0.08, emission=0.42)
    porcelain = make_mat("Egg_WarmPorcelain", (0.960, 0.925, 0.845, 1.0), 0.34, 0.0)
    bulb = make_mat("Lamp_WarmGlow", (1.0, 0.88, 0.55, 1.0), 0.20, 0.0, emission=1.75)
    steel = make_mat("Appliance_BrushedSteel", (0.580, 0.625, 0.640, 1.0), 0.30, 0.72)
    copper = make_mat("Appliance_WarmCopper", (0.720, 0.385, 0.205, 1.0), 0.32, 0.74)
    bakelite = make_mat("Appliance_Bakelite", (0.135, 0.115, 0.105, 1.0), 0.44, 0.06)
    amber = make_mat("Appliance_CoffeeAmber", (0.520, 0.220, 0.065, 1.0), 0.22, 0.0, emission=0.35)
    teal_glass = make_mat("Appliance_CarboyTeal", (0.365, 0.635, 0.695, 1.0), 0.20, 0.08, emission=0.18)
    slate = make_mat("Appliance_CastSlate", (0.235, 0.315, 0.345, 1.0), 0.54, 0.22)

    root = bpy.data.objects.new("CoopPlotKit", None)
    bpy.context.collection.objects.link(root)
    copier_detail, copier_lid_handle = build_copier_detail(slate, steel, porcelain, emerald, bakelite)
    fan_hub, fan_rotor = build_ceiling_fan(brass, walnut, straw, bulb)
    cab_trim, open_drawer = build_file_cabinet_trim_and_drawer(slate, steel, brass, parchment, emerald, crimson, straw)
    children = (
        build_plot_frame(oak, walnut, brass),
        build_blueprint_props(pine, walnut, blueprint, parchment, brass, crimson, straw),
        build_banker_lamp(brass, emerald, bulb, porcelain),
        build_woven_egg_nest(straw),
        build_sculpted_egg_shell(porcelain),
        build_coffee_urn(steel, copper, brass, bakelite, amber),
        build_water_cooler_trim(steel, teal_glass, brass),
        build_egg_scale_trim(slate, brass, porcelain),
        build_executive_basket_trim(oak, walnut, straw, brass),
        copier_detail,
        copier_lid_handle,
        build_break_sofa_trim(walnut, brass, crimson, parchment),
        build_windmill_rotor(steel, brass, crimson),
        fan_hub,
        fan_rotor,
        build_intake_counter_trim(walnut, oak, brass),
        cab_trim,
        open_drawer,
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
    print(f"COOP_PLOT_KIT_BUILD_COMPLETE path={MODEL_PATH} children={[c.name for c in children]}")


if __name__ == "__main__":
    main()
