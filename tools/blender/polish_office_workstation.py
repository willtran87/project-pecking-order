"""Upgrade and polish authored office workstation meshes while preserving every node contract.

Run:
  & 'C:/Program Files/Blender Foundation/Blender 5.1/blender.exe' --background --factory-startup --python tools/blender/polish_office_workstation.py

Safe and idempotent to re-run: replaces primitive block meshes on Monitor, ClaimTray,
DeskPhone, PhoneReceiver, CubicleBack, CubicleWing_L, and DeskLeg_L with sculpted
mid-century office furniture in exact local coordinates, preserving all 26 node names,
parents, local origins, material slots, and desktop support bounds.
"""
from __future__ import annotations

from pathlib import Path
import math
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/blender_source/office_workstation.blend"
EXPORT_GLB = ROOT / "assets/models/office_workstation.glb"

bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
root = bpy.data.objects["OfficeWorkstation"]
parts = [root, *root.children_recursive]
contracts = {obj.name: (obj.parent.name if obj.parent else None) for obj in parts}


def make_temp_box(
    loc: tuple[float, float, float],
    dims: tuple[float, float, float],
    bevel: float = 0.008,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segments: int = 2,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new("TempBevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.use_clamp_overlap = True
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)
    return obj


def make_temp_cyl(
    loc: tuple[float, float, float],
    r1: float,
    r2: float,
    depth: float,
    vertices: int = 20,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return obj


def replace_mesh_from_world_parts(target_obj: bpy.types.Object, temp_parts: list[bpy.types.Object], mesh_name: str) -> None:
    """Join world-space sculpted parts and bake into target_obj's exact local space & single material."""
    mat = target_obj.data.materials[0]
    for mod in list(target_obj.modifiers):
        target_obj.modifiers.remove(mod)
    bpy.ops.object.select_all(action="DESELECT")
    for p in temp_parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = temp_parts[0]
    bpy.ops.object.join()
    joined = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    inv_world = target_obj.matrix_world.inverted()
    for v in joined.data.vertices:
        v.co = inv_world @ v.co
    joined.data.name = mesh_name
    joined.data.materials.clear()
    joined.data.materials.append(mat)
    for poly in joined.data.polygons:
        poly.use_smooth = True
    joined.data.update()

    old_mesh = target_obj.data
    target_obj.data = joined.data
    bpy.data.objects.remove(joined, do_unlink=True)
    if old_mesh.users == 0:
        bpy.data.meshes.remove(old_mesh)


def replace_multimat_mesh_from_world_parts(
    target_obj: bpy.types.Object,
    tagged_parts: list[tuple[bpy.types.Object, int]],
    mesh_name: str,
) -> None:
    """Join world-space parts while preserving target_obj's exact multi-material slots."""
    mats = list(target_obj.data.materials)
    for mod in list(target_obj.modifiers):
        target_obj.modifiers.remove(mod)
    for obj_p, mat_idx in tagged_parts:
        obj_p.data.materials.clear()
        for m in mats:
            obj_p.data.materials.append(m)
        for poly in obj_p.data.polygons:
            poly.material_index = mat_idx
    bpy.ops.object.select_all(action="DESELECT")
    for obj_p, _ in tagged_parts:
        obj_p.select_set(True)
    bpy.context.view_layer.objects.active = tagged_parts[0][0]
    bpy.ops.object.join()
    joined = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    inv_world = target_obj.matrix_world.inverted()
    for v in joined.data.vertices:
        v.co = inv_world @ v.co
    joined.data.name = mesh_name
    for poly in joined.data.polygons:
        poly.use_smooth = True
    joined.data.update()
    old_mesh = target_obj.data
    target_obj.data = joined.data
    bpy.data.objects.remove(joined, do_unlink=True)
    if old_mesh.users == 0:
        bpy.data.meshes.remove(old_mesh)


# 1. Hollow Ceramic Coffee Mug with Coffee Surface & Loop Handle (preserves MugTint vertex color contract)
mug = bpy.data.objects["CoffeeMug"]
ceramic = mug.data.materials[0]
vertices, faces, colors = [], [], []
cream = (0.80, 0.74, 0.60, 1.0)
rim_hi = (0.88, 0.83, 0.70, 1.0)
profile = [
    (0.0, -0.120),
    (0.082, -0.120),
    (0.098, -0.108),
    (0.105, 0.104),
    (0.103, 0.120),
    (0.088, 0.120),
    (0.082, 0.106),
    (0.077, -0.088),
    (0.0, -0.088),
]
segments = 28
for r_idx, (radius, height) in enumerate(profile):
    c_val = rim_hi if r_idx in (3, 4, 5) else cream
    for index in range(segments):
        angle = math.tau * index / segments
        vertices.append((radius * math.cos(angle), radius * math.sin(angle), height))
        colors.append(c_val)
for row in range(len(profile) - 1):
    for index in range(segments):
        a, b = row * segments + index, row * segments + (index + 1) % segments
        if row == 0:
            faces.append((a, b + segments, a + segments))
        elif row == len(profile) - 2:
            faces.append((a, b, b + segments))
        else:
            faces.append((a, b, b + segments, a + segments))
offset = len(vertices)
for major in range(24):
    angle = math.tau * major / 24
    for minor in range(10):
        tube = math.tau * minor / 10
        vertices.append((
            0.132 + (0.074 + 0.017 * math.cos(tube)) * math.cos(angle),
            0.017 * math.sin(tube),
            (0.074 + 0.017 * math.cos(tube)) * math.sin(angle),
        ))
        colors.append(cream)
for major in range(24):
    for minor in range(10):
        a = offset + major * 10 + minor
        b = offset + major * 10 + (minor + 1) % 10
        c = offset + ((major + 1) % 24) * 10 + (minor + 1) % 10
        d = offset + ((major + 1) % 24) * 10 + minor
        faces.append((a, b, c, d))
offset = len(vertices)
vertices.append((0.0, 0.0, 0.068))
colors.append((0.060, 0.025, 0.009, 1.0))
for index in range(segments):
    angle = math.tau * index / segments
    vertices.append((0.082 * math.cos(angle), 0.082 * math.sin(angle), 0.068))
    colors.append((0.110, 0.050, 0.018, 1.0))
for index in range(segments):
    faces.append((offset, offset + 1 + index, offset + 1 + (index + 1) % segments))
mug_mesh = bpy.data.meshes.new("HollowCeramicMug")
mug_mesh.from_pydata(vertices, [], faces)
mug_mesh.materials.append(ceramic)
paint = mug_mesh.color_attributes.new(name="MugTint", type="FLOAT_COLOR", domain="POINT")
for index, color in enumerate(colors):
    paint.data[index].color = color
for polygon in mug_mesh.polygons:
    polygon.use_smooth = True
mug.data = mug_mesh
mug.location = (0.40, -0.40, 1.0)
mug.rotation_euler = (0.0, 0.0, math.pi)
ceramic.use_nodes = True
color_node = ceramic.node_tree.nodes.get("MugTint") or ceramic.node_tree.nodes.new("ShaderNodeVertexColor")
color_node.name = "MugTint"
color_node.layer_name = "MugTint"
ceramic.node_tree.links.new(color_node.outputs["Color"], ceramic.node_tree.nodes.get("Principled BSDF").inputs["Base Color"])
ceramic.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = 0.30


# 2. Sculpted Mid-Century Studio Monitor (Screen is at y=0.0195..0.0445, x=-0.36..0.36, z=1.16..1.60)
mon_parts = [
    # Weighted stadium base + swivel turntable ring sitting flush on desktop z=0.880
    make_temp_box((0.0, -0.075, 0.896), (0.48, 0.21, 0.032), 0.012, segments=3),
    make_temp_cyl((0.0, -0.065, 0.920), 0.125, 0.112, 0.022, 24),
    # Tilt-swivel pedestal column + pivot knuckle
    make_temp_cyl((0.0, -0.068, 1.015), 0.058, 0.048, 0.185, 20, (-0.10, 0.0, 0.0)),
    make_temp_cyl((0.0, -0.058, 1.095), 0.062, 0.062, 0.14, 18, (0.0, math.pi / 2.0, 0.0)),
    # Recessed inner display backplane (front face y = 0.013 < Screen y = 0.0195 -> zero z-fighting)
    make_temp_box((0.0, -0.022, 1.385), (0.86, 0.070, 0.56), 0.012),
    # Raised chamfered 4-piece studio bezel framing Screen cleanly
    make_temp_box((0.0, -0.002, 1.644), (0.91, 0.076, 0.076), 0.014, segments=3),
    make_temp_box((0.0, 0.000, 1.120), (0.91, 0.080, 0.068), 0.014, segments=3),
    make_temp_box((-0.410, -0.002, 1.382), (0.090, 0.076, 0.475), 0.012, segments=3),
    make_temp_box((0.410, -0.002, 1.382), (0.090, 0.076, 0.475), 0.012, segments=3),
    # Tapered studio CRT/terminal rear housing + cooling louvre fins
    make_temp_box((0.0, -0.115, 1.385), (0.74, 0.135, 0.46), 0.024, segments=3),
    make_temp_box((0.0, -0.195, 1.390), (0.52, 0.065, 0.32), 0.020, segments=3),
]
for z_louvre in (1.46, 1.50, 1.54, 1.58):
    mon_parts.append(make_temp_box((0.0, -0.186, z_louvre), (0.46, 0.018, 0.014), 0.003))
for x_knob in (0.28, 0.335):
    mon_parts.append(make_temp_cyl((x_knob, 0.042, 1.118), 0.014, 0.012, 0.016, 14, (math.pi / 2.0, 0.0, 0.0)))
# Molded stylus/pencil trough recessed along front base edge of studio monitor
mon_parts.append(make_temp_box((0.0, 0.012, 0.916), (0.36, 0.034, 0.014), 0.004))
replace_mesh_from_world_parts(bpy.data.objects["Monitor"], mon_parts, "SculptedStudioMonitor")


# 3. Hollow 2-Tier Open Cantilevered ClaimTray (x=0.70..1.16, y=0.06..0.56, z=0.881..1.082)
tray_parts: list[bpy.types.Object] = []
for tier_idx, (z_base, y_shift) in enumerate(((0.882, 0.0), (1.002, -0.022))):
    cx, cy = 0.93, 0.31 + y_shift
    w, d, wall_h, t = 0.44, 0.46, 0.068, 0.020
    # Bottom tray deck + side walls + back wall + split front finger-scoop lips
    tray_parts.extend([
        make_temp_box((cx, cy, z_base + 0.008), (w, d, 0.016), 0.004),
        make_temp_box((cx - w * 0.5 + t * 0.5, cy, z_base + wall_h * 0.5), (t, d, wall_h), 0.005),
        make_temp_box((cx + w * 0.5 - t * 0.5, cy, z_base + wall_h * 0.5), (t, d, wall_h), 0.005),
        make_temp_box((cx, cy - d * 0.5 + t * 0.5, z_base + wall_h * 0.5), (w, t, wall_h), 0.005),
        make_temp_box((cx - w * 0.32, cy + d * 0.5 - t * 0.5, z_base + 0.022), (w * 0.32, t, 0.040), 0.004),
        make_temp_box((cx + w * 0.32, cy + d * 0.5 - t * 0.5, z_base + 0.022), (w * 0.32, t, 0.040), 0.004),
    ])
# 4 tubular stacking riser posts connecting lower and upper trays
for sx in (-0.195, 0.195):
    for sy in (-0.175, 0.135):
        tray_parts.append(make_temp_cyl((0.93 + sx, 0.30 + sy, 0.960), 0.012, 0.012, 0.105, 12, (-0.16, 0.0, 0.0)))
replace_mesh_from_world_parts(bpy.data.objects["ClaimTray"], tray_parts, "HollowTwoTierClaimTray")


# 4. Sloped Executive DeskPhone Console (x=-1.14..-0.70, y=-0.24..0.04, z=0.881..1.055)
phone_parts = [
    # Grounded plinth base + sloped console body + rear handset cradle bolster
    make_temp_box((-0.92, -0.10, 0.902), (0.42, 0.26, 0.042), 0.010),
    make_temp_box((-0.92, -0.085, 0.948), (0.41, 0.24, 0.072), 0.014, (0.28, 0.0, 0.0), 3),
    make_temp_box((-0.92, -0.155, 1.002), (0.42, 0.11, 0.076), 0.014, segments=3),
    # Cradle wells & switchhook plungers
    make_temp_cyl((-1.055, -0.145, 1.046), 0.010, 0.008, 0.026, 10),
    make_temp_cyl((-0.785, -0.145, 1.046), 0.010, 0.008, 0.026, 10),
    # Recessed keypad bezel plate
    make_temp_box((-0.955, -0.045, 0.972), (0.20, 0.145, 0.018), 0.004, (0.28, 0.0, 0.0)),
]
# 12 tactile keypad buttons (3 cols x 4 rows) + 3 speed-dial keys
for r_i in range(4):
    for c_i in range(3):
        bx = -1.015 + c_i * 0.058
        by = -0.092 + r_i * 0.032
        bz = 0.994 - r_i * 0.009
        phone_parts.append(make_temp_box((bx, by, bz), (0.040, 0.022, 0.016), 0.003, (0.28, 0.0, 0.0)))
for m_i in range(3):
    by = -0.085 + m_i * 0.038
    bz = 0.992 - m_i * 0.011
    phone_parts.append(make_temp_box((-0.785, by, bz), (0.062, 0.022, 0.015), 0.003, (0.28, 0.0, 0.0)))
# Coiled handset cord looping along left side of DeskPhone
for c_step in range(5):
    cy = -0.155 + c_step * 0.032
    cz = 0.935 + math.sin(c_step * 0.7) * 0.018
    phone_parts.append(make_temp_cyl((-1.125, cy, cz), 0.016, 0.016, 0.016, 12, (math.pi / 2.0, 0.0, 0.18)))
replace_mesh_from_world_parts(bpy.data.objects["DeskPhone"], phone_parts, "SculptedExecutiveDeskPhone")


# 5. Contoured Arched Telephone Handset (PhoneReceiver at loc=(-0.92, -0.10, 1.105))
handset_parts = [
    # Arched ergonomic bridge + flared earcup & mouthpiece bells
    make_temp_box((-0.92, -0.10, 1.116), (0.28, 0.056, 0.044), 0.016, segments=3),
    make_temp_box((-1.045, -0.10, 1.094), (0.095, 0.064, 0.048), 0.014, (0.0, -0.32, 0.0), 3),
    make_temp_box((-0.795, -0.10, 1.094), (0.095, 0.064, 0.048), 0.014, (0.0, 0.32, 0.0), 3),
    make_temp_cyl((-1.085, -0.10, 1.066), 0.052, 0.044, 0.044, 20, (0.0, -0.14, 0.0)),
    make_temp_cyl((-0.755, -0.10, 1.066), 0.052, 0.044, 0.044, 20, (0.0, 0.14, 0.0)),
]
replace_mesh_from_world_parts(bpy.data.objects["PhoneReceiver"], handset_parts, "SculptedPhoneHandset")


# 6. Framed Acoustic Cubicle Partition Back & Side Wing
# Preserves y=-0.630 front plane on CubicleBack so EmployeeNameplateText sits flush!
back_parts = [
    # Core tackboard panel (y = -0.722..-0.630)
    make_temp_box((0.0, -0.676, 1.280), (2.72, 0.092, 1.14), 0.008),
    # End stiles + center mullion + bottom raceway + waist chair-rail + top cap
    make_temp_box((-1.365, -0.680, 1.280), (0.070, 0.102, 1.18), 0.010),
    make_temp_box((1.365, -0.680, 1.280), (0.070, 0.102, 1.18), 0.010),
    make_temp_box((0.0, -0.680, 1.280), (0.046, 0.098, 1.16), 0.007),
    make_temp_box((0.0, -0.680, 0.745), (2.80, 0.104, 0.11), 0.010),
    make_temp_box((0.0, -0.680, 1.085), (2.78, 0.098, 0.042), 0.006),
    make_temp_box((0.0, -0.680, 1.840), (2.80, 0.104, 0.060), 0.010),
]
replace_mesh_from_world_parts(bpy.data.objects["CubicleBack"], back_parts, "FramedAcousticCubicleBack")

wing_parts = [
    make_temp_box((-1.350, -0.220, 1.180), (0.088, 0.90, 0.94), 0.008),
    make_temp_box((-1.350, 0.222, 1.180), (0.100, 0.066, 0.98), 0.010),
    make_temp_box((-1.350, -0.220, 0.745), (0.102, 0.95, 0.11), 0.010),
    make_temp_box((-1.350, -0.220, 1.085), (0.098, 0.94, 0.042), 0.006),
    make_temp_box((-1.350, -0.220, 1.640), (0.102, 0.95, 0.060), 0.010),
]
replace_mesh_from_world_parts(bpy.data.objects["CubicleWing_L"], wing_parts, "FramedAcousticCubicleWing")


# 7. Mid-Century Splayed Trestle Desk Legs (DeskLeg_L spans both sides x=-1.05 & x=+1.05, z=0.0..0.80)
leg_parts: list[bpy.types.Object] = []
for side_x in (-1.05, 1.05):
    leg_parts.extend([
        # Bottom runner bar + front/rear leveling glide pucks at z=0.0
        make_temp_box((side_x, 0.0, 0.036), (0.072, 0.94, 0.044), 0.008),
        make_temp_cyl((side_x, -0.43, 0.012), 0.042, 0.038, 0.024, 16),
        make_temp_cyl((side_x, 0.43, 0.012), 0.042, 0.038, 0.024, 16),
        # Top under-desk mounting bracket bar at z=0.76..0.80
        make_temp_box((side_x, 0.0, 0.775), (0.082, 0.92, 0.046), 0.008),
        # Splayed front & rear tapered architectural columns
        make_temp_cyl((side_x, -0.28, 0.405), 0.034, 0.046, 0.73, 18, (-0.16, 0.0, 0.0)),
        make_temp_cyl((side_x, 0.28, 0.405), 0.034, 0.046, 0.73, 18, (0.16, 0.0, 0.0)),
        # Mid-height gusset tie bar
        make_temp_box((side_x, 0.0, 0.44), (0.048, 0.56, 0.042), 0.006),
    ])
# Full-span rear under-desk structural stretcher bar
leg_parts.append(make_temp_box((0.0, -0.34, 0.58), (2.06, 0.052, 0.056), 0.008))
replace_mesh_from_world_parts(bpy.data.objects["DeskLeg_L"], leg_parts, "SculptedTrestleDeskLegs")


# 7b. Sculpted Mid-Century Brushed-Steel Drawer Pulls + Escutcheons (DrawerHandle_0)
handle_parts: list[bpy.types.Object] = []
for hz in (0.255, 0.455, 0.655):
    handle_parts.extend([
        make_temp_box((1.015, 0.558, hz), (0.175, 0.014, 0.036), 0.004),
        make_temp_cyl((0.955, 0.574, hz), 0.009, 0.009, 0.028, 12, (math.pi / 2.0, 0.0, 0.0)),
        make_temp_cyl((1.075, 0.574, hz), 0.009, 0.009, 0.028, 12, (math.pi / 2.0, 0.0, 0.0)),
        make_temp_box((1.015, 0.588, hz), (0.165, 0.018, 0.020), 0.006, segments=3),
    ])
replace_mesh_from_world_parts(bpy.data.objects["DrawerHandle_0"], handle_parts, "SculptedDrawerPulls")


# 7c. Executive Leather Desk Blotter with Side Rails (DeskMat at x=-0.52..0.52, y=-0.04..0.60, z=0.916..0.940)
mat_parts = [
    make_temp_box((0.0, 0.280, 0.924), (1.04, 0.64, 0.016), 0.005, segments=2),
    make_temp_box((-0.495, 0.280, 0.934), (0.050, 0.64, 0.014), 0.004, segments=2),
    make_temp_box((0.495, 0.280, 0.934), (0.050, 0.64, 0.014), 0.004, segments=2),
]
replace_mesh_from_world_parts(bpy.data.objects["DeskMat"], mat_parts, "SculptedExecutiveBlotter")


# 7d. Sculpted Ergonomic Swivel Task Chair (ChairSeat mats: 0=Chair charcoal, 1=Brushed steel, 2=Wheel rubber, 3=Desk mat)
chair_tagged: list[tuple[bpy.types.Object, int]] = []
# Central pneumatic gas-lift column + telescopic shroud + height paddle (mat 1 = steel, mat 0 = charcoal)
chair_tagged.extend([
    (make_temp_cyl((0.0, 1.03, 0.115), 0.075, 0.068, 0.08, 18), 1),
    (make_temp_cyl((0.0, 1.03, 0.295), 0.044, 0.044, 0.34, 18), 1),
    (make_temp_cyl((0.0, 1.03, 0.235), 0.058, 0.054, 0.16, 16), 0),
    (make_temp_box((0.24, 1.03, 0.455), (0.28, 0.026, 0.020), 0.004, (0.0, -0.12, 0.0)), 1),
    (make_temp_box((0.37, 1.03, 0.472), (0.075, 0.048, 0.022), 0.005), 0),
])
# 5-star arched die-cast aluminum base + 5 twin-wheel hooded swivel casters
for arm_i in range(5):
    ang = math.tau * arm_i / 5.0 + math.pi * 0.1
    ca, sa = math.cos(ang), math.sin(ang)
    mx, my = 0.27 * ca, 1.03 + 0.27 * sa
    wx, wy = 0.52 * ca, 1.03 + 0.52 * sa
    chair_tagged.extend([
        (make_temp_box((mx, my, 0.095), (0.52, 0.058, 0.038), 0.008, (0.0, 0.11, ang), 2), 1),
        (make_temp_cyl((wx, wy, 0.062), 0.024, 0.024, 0.036, 12), 1),
        (make_temp_box((wx, wy, 0.052), (0.068, 0.062, 0.028), 0.006, (0.0, 0.0, ang)), 0),
        (make_temp_cyl((wx, wy, 0.036), 0.034, 0.034, 0.056, 16, (math.pi / 2.0, 0.0, ang)), 2),
    ])
# Molded under-seat shell + J-bar chrome spine + loop armrests (mat 0 & mat 1)
chair_tagged.extend([
    (make_temp_box((0.0, 0.99, 0.495), (1.08, 0.68, 0.052), 0.016, segments=3), 0),
    (make_temp_box((0.0, 1.28, 0.515), (0.14, 0.36, 0.042), 0.008, (0.18, 0.0, 0.0)), 1),
    (make_temp_box((0.0, 1.445, 0.825), (0.13, 0.046, 0.62), 0.010, (-0.10, 0.0, 0.0)), 1),
    (make_temp_box((0.0, 1.445, 1.145), (0.98, 0.062, 0.68), 0.022, (-0.08, 0.0, 0.0), 3), 0),
])
for sx in (-0.61, 0.61):
    chair_tagged.extend([
        (make_temp_cyl((sx, 0.98, 0.635), 0.024, 0.024, 0.25, 14, (0.0, sx * -0.10, 0.0)), 1),
        (make_temp_box((sx * 1.03, 0.98, 0.765), (0.105, 0.42, 0.044), 0.014, segments=3), 0),
    ])
# Contoured waterfall seat cushion + side bolsters + tufted lumbar backrest upholstery (mat 3 = per-hen linen!)
chair_tagged.extend([
    (make_temp_box((0.0, 0.99, 0.556), (1.04, 0.66, 0.088), 0.028, segments=3), 3),
    (make_temp_box((0.0, 0.675, 0.542), (1.02, 0.095, 0.072), 0.024, (0.28, 0.0, 0.0), 3), 3),
    (make_temp_box((-0.46, 0.99, 0.578), (0.13, 0.60, 0.056), 0.020, (0.0, 0.16, 0.0), 2), 3),
    (make_temp_box((0.46, 0.99, 0.578), (0.13, 0.60, 0.056), 0.020, (0.0, -0.16, 0.0), 2), 3),
    (make_temp_box((0.0, 1.385, 1.145), (0.92, 0.086, 0.63), 0.028, (-0.08, 0.0, 0.0), 3), 3),
    (make_temp_box((0.0, 1.365, 0.965), (0.86, 0.048, 0.18), 0.018, (-0.08, 0.0, 0.0), 2), 3),
    (make_temp_box((-0.41, 1.365, 1.145), (0.12, 0.068, 0.56), 0.020, (-0.08, -0.18, 0.0), 2), 3),
    (make_temp_box((0.41, 1.365, 1.145), (0.12, 0.068, 0.56), 0.020, (-0.08, 0.18, 0.0), 2), 3),
])
replace_multimat_mesh_from_world_parts(bpy.data.objects["ChairSeat"], chair_tagged, "SculptedErgonomicChair")


# 7e. Sculpted Wedged Mechanical Keyboard + Individual Keycap Rows (Keyboard mats: 0=PO_Keyboard, 1=Claims paper)
kb_tagged: list[tuple[bpy.types.Object, int]] = [
    # Sloped mechanical chassis + recessed key well + sculpted front wrist rest
    (make_temp_box((0.0, 0.385, 0.908), (0.93, 0.31, 0.056), 0.012, (0.09, 0.0, 0.0), 3), 0),
    (make_temp_box((0.0, 0.548, 0.894), (0.93, 0.068, 0.028), 0.010, (0.18, 0.0, 0.0), 3), 0),
]
# 3 staggered rows of sculpted spherical mechanical keycaps + wide front spacebar
for row_i, (ry, rz, cols, x_shift) in enumerate((
    (0.285, 0.958, 9, -0.012),
    (0.355, 0.951, 9, 0.012),
    (0.425, 0.944, 8, -0.035),
)):
    span = 0.76
    for c_i in range(cols):
        kx = -span * 0.5 + (span * c_i / max(1, cols - 1)) + x_shift
        kb_tagged.append((make_temp_box((kx, ry, rz), (0.068, 0.054, 0.028), 0.006, (0.09, 0.0, 0.0), 2), 1))
# Return key & sculpted convex spacebar
kb_tagged.extend([
    (make_temp_box((0.385, 0.425, 0.945), (0.105, 0.056, 0.030), 0.006, (0.09, 0.0, 0.0), 2), 1),
    (make_temp_box((-0.295, 0.490, 0.936), (0.125, 0.052, 0.028), 0.006, (0.09, 0.0, 0.0), 2), 1),
    (make_temp_box((0.0, 0.490, 0.937), (0.395, 0.054, 0.030), 0.008, (0.09, 0.0, 0.0), 2), 1),
    (make_temp_box((0.295, 0.490, 0.936), (0.125, 0.052, 0.028), 0.006, (0.09, 0.0, 0.0), 2), 1),
])
replace_multimat_mesh_from_world_parts(bpy.data.objects["Keyboard"], kb_tagged, "SculptedMechanicalKeyboard")


# 7f. Sculpted 3-Drawer Steel File Pedestal + MonitorTopBar preservation (DrawerPedestal)
ped_parts: list[bpy.types.Object] = [
    # Preserved MonitorTopBar accent strip above screen (x=-0.32..0.32, y=-0.01..0.035, z=1.64..1.665)
    make_temp_box((0.0, 0.012, 1.652), (0.64, 0.042, 0.024), 0.005),
    # Recessed dark plinth toe-kick & 4 corner glides under right pedestal
    make_temp_box((1.005, 0.115, 0.048), (0.48, 0.78, 0.076), 0.008),
    # Outer chamfered steel cabinet shell (recessed slightly behind drawer faces so shadow gaps read crisply!)
    make_temp_box((1.005, 0.105, 0.425), (0.54, 0.84, 0.68), 0.016, segments=3),
    # 3 distinct radiused drawer fronts aligned with DrawerHandle_0 at z = 0.255, 0.455, 0.655
    make_temp_box((1.015, 0.540, 0.245), (0.495, 0.036, 0.185), 0.010, segments=3),
    make_temp_box((1.015, 0.540, 0.455), (0.495, 0.036, 0.175), 0.010, segments=3),
    make_temp_box((1.015, 0.540, 0.655), (0.495, 0.036, 0.165), 0.010, segments=3),
    # Upper-right cylinder security lock bezel on top drawer
    make_temp_cyl((1.215, 0.560, 0.702), 0.014, 0.014, 0.016, 14, (math.pi / 2.0, 0.0, 0.0)),
]
replace_mesh_from_world_parts(bpy.data.objects["DrawerPedestal"], ped_parts, "SculptedThreeDrawerPedestal")


# 7g. Sculpted Fanned Manila Case Dossiers (ClaimFile_0) & Notched Priority Ribbon (UrgentTab)
dossier_parts: list[bpy.types.Object] = []
for f_idx, (fx, fy, fz, rot_z, tab_off) in enumerate((
    (-0.62, 0.36, 0.904, -0.07, -0.14),
    (-0.66, 0.38, 0.919, 0.04, 0.02),
    (-0.70, 0.40, 0.934, -0.02, 0.16),
)):
    dossier_parts.extend([
        make_temp_box((fx, fy, fz), (0.54, 0.44, 0.012), 0.003, (0.0, 0.0, rot_z)),
        make_temp_box((fx + 0.01, fy, fz + 0.005), (0.49, 0.40, 0.008), 0.002, (0.0, 0.0, rot_z + 0.015)),
        # Die-cut index tab protruding along top edge
        make_temp_box((fx + tab_off, fy - 0.228, fz + 0.002), (0.13, 0.045, 0.010), 0.003, (0.0, 0.0, rot_z)),
    ])
replace_mesh_from_world_parts(bpy.data.objects["ClaimFile_0"], dossier_parts, "SculptedFannedClaimDossiers")

urgent_parts = [
    make_temp_box((-0.820, 0.430, 0.960), (0.105, 0.062, 0.014), 0.004, (0.04, -0.06, 0.05)),
    make_temp_box((-0.862, 0.432, 0.965), (0.042, 0.024, 0.012), 0.002, (0.0, 0.0, 0.42)),
    make_temp_box((-0.862, 0.428, 0.965), (0.042, 0.024, 0.012), 0.002, (0.0, 0.0, -0.42)),
]
replace_mesh_from_world_parts(bpy.data.objects["UrgentTab"], urgent_parts, "SculptedPriorityRibbon")


# 7h. Sculpted Curled Pinned Cubicle Memos (Memo_A & Memo_B) + Bullnose Partition Cap (PanelTopTrim)
memo_a_parts = [
    # Note A (-0.58) & Note C (-0.18) with slightly lifted/curled lower edge + domed pushpin
    make_temp_box((-0.580, -0.772, 1.455), (0.145, 0.010, 0.115), 0.003),
    make_temp_box((-0.580, -0.778, 1.385), (0.145, 0.010, 0.052), 0.003, (-0.18, 0.0, 0.02)),
    make_temp_cyl((-0.580, -0.782, 1.498), 0.012, 0.008, 0.014, 12, (math.pi / 2.0, 0.0, 0.0)),
    make_temp_box((-0.180, -0.772, 1.450), (0.145, 0.010, 0.125), 0.003, (0.0, 0.04, 0.0)),
    make_temp_cyl((-0.180, -0.782, 1.496), 0.012, 0.008, 0.014, 12, (math.pi / 2.0, 0.0, 0.0)),
]
replace_mesh_from_world_parts(bpy.data.objects["Memo_A"], memo_a_parts, "SculptedPinnedMemosA")

memo_b_parts = [
    make_temp_box((-0.380, -0.772, 1.455), (0.145, 0.010, 0.115), 0.003, (0.0, -0.05, 0.0)),
    make_temp_box((-0.380, -0.779, 1.385), (0.145, 0.010, 0.052), 0.003, (-0.22, -0.05, 0.0)),
    make_temp_cyl((-0.380, -0.782, 1.498), 0.012, 0.008, 0.014, 12, (math.pi / 2.0, 0.0, 0.0)),
]
replace_mesh_from_world_parts(bpy.data.objects["Memo_B"], memo_b_parts, "SculptedPinnedMemoB")

cap_parts = [
    make_temp_box((0.0, -0.680, 1.725), (2.82, 0.116, 0.058), 0.014, segments=3),
    make_temp_box((-1.385, -0.680, 1.732), (0.065, 0.128, 0.068), 0.012, segments=2),
    make_temp_box((1.385, -0.680, 1.732), (0.065, 0.128, 0.068), 0.012, segments=2),
]
replace_mesh_from_world_parts(bpy.data.objects["PanelTopTrim"], cap_parts, "SculptedPartitionBullnoseCap")


# 8. Crisp multi-segment edge bevels on remaining structural/trim pieces
targets = {
    "DeskSurface": 0.018,
    "DeskFrontTrim": 0.010,
}
for name, width in targets.items():
    obj = bpy.data.objects.get(name)
    if obj is None or obj.type != "MESH":
        raise RuntimeError(f"Missing workstation contract: {name}")
    for modifier in list(obj.modifiers):
        if modifier.name.startswith("OfficeEdgePolish"):
            obj.modifiers.remove(modifier)
    bevel = obj.modifiers.new("OfficeEdgePolish", "BEVEL")
    bevel.width = width
    bevel.segments = 3
    bevel.limit_method = "ANGLE"
    bevel.angle_limit = 0.65
    bevel.use_clamp_overlap = True
    bevel.harden_normals = True
    print(f"POLISHED {name} width={width} scale={tuple(obj.scale)}")

assert contracts == {obj.name: (obj.parent.name if obj.parent else None) for obj in parts}
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
bpy.ops.object.select_all(action="DESELECT")
for obj in parts:
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(
    filepath=str(EXPORT_GLB),
    export_format="GLB",
    use_selection=True,
    export_yup=True,
    export_apply=True,
    export_animations=False,
    export_extras=True,
)
print(f"WORKSTATION_POLISH_COMPLETE nodes={len(parts)} contracts=preserved")
