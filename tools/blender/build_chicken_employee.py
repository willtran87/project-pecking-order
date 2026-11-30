"""Deterministically rebuild the chicken employee Blender and glTF assets.

Run with Blender 5.x in background mode from the project root::

    blender --background --factory-startup --python tools/blender/build_chicken_employee.py

The character keeps the legacy empty/object names consumed by Godot while also
shipping a small deformation armature and authored action library.  The feather
shell is voxel-unioned before decimation, so the torso, breast, short neck,
head, folded wings, rump, and tail are one watertight connected mesh.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree


PROJECT_ROOT = Path(__file__).resolve().parents[2]
SOURCE_PATH = PROJECT_ROOT / "assets" / "blender_source" / "chicken_employee.blend"
MODEL_PATH = PROJECT_ROOT / "assets" / "models" / "chicken_employee.glb"
PREVIEW_PATH = PROJECT_ROOT / "captures" / "chicken_employee_rebuild.png"
PECK_PREVIEW_PATH = PROJECT_ROOT / "captures" / "chicken_employee_peck_attached.png"
ACCESSORY_PREVIEW_DIR = PROJECT_ROOT / "captures" / "chicken_accessory_profiles"


def clean_scene() -> None:
    bpy.ops.object.mode_set(mode="OBJECT") if bpy.context.object and bpy.context.object.mode != "OBJECT" else None
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (
        bpy.data.meshes,
        bpy.data.curves,
        bpy.data.metaballs,
        bpy.data.armatures,
        bpy.data.materials,
        bpy.data.cameras,
        bpy.data.lights,
        bpy.data.actions,
    ):
        for datablock in list(datablocks):
            if datablock.users == 0:
                datablocks.remove(datablock)


def make_material(
    name: str,
    color: tuple[float, float, float, float],
    roughness: float,
    metallic: float = 0.0,
) -> bpy.types.Material:
    material = bpy.data.materials.new(name)
    material.diffuse_color = color
    material.use_nodes = True
    principled = material.node_tree.nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value = color
    principled.inputs["Roughness"].default_value = roughness
    principled.inputs["Metallic"].default_value = metallic
    # Keep the asset inside glTF's inexpensive metallic/roughness workflow.
    # A restrained dielectric highlight separates feathers, keratin, cloth,
    # and glossy eyes without relying on Blender-only shaders or textures.
    if "IOR Level" in principled.inputs:
        principled.inputs["IOR Level"].default_value = 0.30 if metallic == 0.0 else 0.50
    return material


def apply_object_transform(obj: bpy.types.Object) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)


def ellipsoid(
    name: str,
    location: tuple[float, float, float],
    scale: tuple[float, float, float],
    rotation: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segments: int = 32,
    rings: int = 20,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segments,
        ring_count=rings,
        location=location,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    apply_object_transform(obj)
    return obj


def feather_mesh(
    name: str,
    location: tuple[float, float, float],
    length: float,
    width: float,
    thickness: float,
    rotation: tuple[float, float, float],
    material: bpy.types.Material,
) -> bpy.types.Object:
    """Make a softly beveled, pointed feather rather than an oval primitive."""
    # Root-to-tip profile: a rounded quill end, generous vane, then a tapered
    # point.  The x-axis is thin, y is vane width, and z is feather length.
    profile = [(0.50, 0.26), (0.25, 0.52), (-0.12, 0.46), (-0.38, 0.28), (-0.50, 0.035)]
    vertices: list[tuple[float, float, float]] = []
    for x in (-thickness, thickness):
        for z_factor, width_factor in profile:
            vertices.append((x, -width * width_factor, length * z_factor))
        for z_factor, width_factor in reversed(profile):
            vertices.append((x, width * width_factor, length * z_factor))
    front = list(range(10))
    back = list(range(10, 20))
    faces = [front, list(reversed(back))]
    for index in range(10):
        next_index = (index + 1) % 10
        faces.append((index, next_index, next_index + 10, index + 10))
    mesh = bpy.data.meshes.new(f"{name}Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = rotation
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    bevel = obj.modifiers.new(name="SoftFeatherEdges", type="BEVEL")
    bevel.width = min(0.016, thickness * 0.72)
    bevel.segments = 3
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    obj.select_set(False)
    apply_object_transform(obj)
    return obj


def cylinder(
    name: str,
    radius: float,
    depth: float,
    location: tuple[float, float, float],
    vertices: int = 20,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices,
        radius=radius,
        depth=depth,
        end_fill_type="NGON",
        location=location,
    )
    obj = bpy.context.object
    obj.name = name
    apply_object_transform(obj)
    return obj


def beveled_box(
    name: str,
    location: tuple[float, float, float],
    dimensions: tuple[float, float, float],
    material: bpy.types.Material,
    bevel: float = 0.008,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    apply_object_transform(obj)
    obj.data.materials.append(material)
    if bevel > 0.0:
        modifier = obj.modifiers.new(name="SoftAccessoryEdges", type="BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.select_set(False)
    return obj


def beveled_prism(
    name: str,
    points: list[tuple[float, float]],
    front_y: float,
    depth: float,
    material: bpy.types.Material,
    bevel: float = 0.006,
) -> bpy.types.Object:
    """Extrude an x/z silhouette into a softly finished accessory panel."""
    back_y = front_y + depth
    count = len(points)
    vertices = [(x, front_y, z) for x, z in points] + [(x, back_y, z) for x, z in points]
    faces: list[tuple[int, ...]] = [tuple(range(count)), tuple(reversed(range(count, count * 2)))]
    for index in range(count):
        next_index = (index + 1) % count
        faces.append((index, next_index, next_index + count, index + count))
    mesh = bpy.data.meshes.new(name + "Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if bevel > 0.0:
        modifier = obj.modifiers.new(name="SoftAccessoryEdges", type="BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        obj.select_set(False)
    triangulate = obj.modifiers.new(name="AccessoryTriangulation", type="TRIANGULATE")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=triangulate.name)
    obj.select_set(False)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def torus(
    name: str,
    location: tuple[float, float, float],
    major_radius: float,
    minor_radius: float,
    material: bpy.types.Material,
    rotation: tuple[float, float, float] = (math.pi / 2.0, 0.0, 0.0),
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_torus_add(
        major_segments=16,
        minor_segments=6,
        location=location,
        rotation=rotation,
        major_radius=major_radius,
        minor_radius=minor_radius,
    )
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(material)
    apply_object_transform(obj)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def cylinder_between(
    name: str,
    start: tuple[float, float, float],
    end: tuple[float, float, float],
    radius: float,
    material: bpy.types.Material,
    vertices: int = 8,
) -> bpy.types.Object:
    start_vector = Vector(start)
    end_vector = Vector(end)
    direction = end_vector - start_vector
    obj = cylinder(name, radius, direction.length, (start_vector + end_vector) * 0.5, vertices)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0.0, 0.0, 1.0)).rotation_difference(direction.normalized())
    apply_object_transform(obj)
    obj.rotation_mode = "XYZ"
    obj.data.materials.append(material)
    return obj


def triangle_count(obj: bpy.types.Object) -> int:
    return sum(max(0, len(poly.vertices) - 2) for poly in obj.data.polygons)


def join_and_remesh(
    parts: list[bpy.types.Object],
    name: str,
    voxel_size: float,
    target_triangles: int,
) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    # Joining retains the active primitive's object-space origin.  Bake that
    # origin now so region masks, armature bones, and compatibility pivots all
    # operate in the same character-local coordinates.
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    obj.data.remesh_voxel_size = voxel_size
    obj.data.remesh_voxel_adaptivity = 0.0
    bpy.ops.object.voxel_remesh()

    current_triangles = triangle_count(obj)
    if current_triangles > target_triangles:
        modifier = obj.modifiers.new(name="SilhouetteDecimate", type="DECIMATE")
        modifier.decimate_type = "COLLAPSE"
        modifier.ratio = max(0.05, min(1.0, target_triangles / current_triangles))
        modifier.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)

    triangulate = obj.modifiers.new(name="FinalTriangulation", type="TRIANGULATE")
    triangulate.quad_method = "BEAUTY"
    triangulate.ngon_method = "BEAUTY"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=triangulate.name)

    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    obj.select_set(False)
    return obj


def join_parts(parts: list[bpy.types.Object], name: str) -> bpy.types.Object:
    """Join separate feather pieces without fusing them into a rounded mass."""
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return obj


def consolidate_accessory_group(objects: list[bpy.types.Object]) -> list[bpy.types.Object]:
    """Keep one runtime visibility root and one mesh node per authored accessory.

    Accessory detail used to export every stitch, stud, frame bar, and clasp as
    an independent mesh.  Those pieces always move and hide as one unit, so the
    separation spent dozens of draw submissions per flock without adding any
    animation or customization value.  Joining below preserves material slots,
    the stable root name consumed by Godot, and the exact world-space silhouette.
    """
    if len(objects) <= 2:
        return objects
    group, *parts = objects
    joined = join_parts(parts, f"{group.name}_Mesh")
    if joined.parent is not group:
        world_transform = joined.matrix_world.copy()
        joined.parent = group
        joined.matrix_world = world_transform
    bpy.context.view_layer.objects.active = joined
    joined.select_set(True)
    bpy.ops.object.material_slot_remove_unused()
    joined.select_set(False)
    return [group, joined]


def create_wedge_beak(material: bpy.types.Material, detail: bpy.types.Material) -> tuple[bpy.types.Object, bpy.types.Object]:
    # Gently arched galliform culmen with dorsal ridge + separate articulated lower
    # mandible pivoted at its jaw hinge (0.0, -0.356, 1.338) for live beak actuation!
    upper_parts = []
    upper_stations = [
        (-0.350, 0.108, 1.358, 0.064, 0.008),
        (-0.392, 0.096, 1.363, 0.056, 0.007),
        (-0.448, 0.074, 1.361, 0.042, 0.005),
        (-0.512, 0.044, 1.356, 0.024, 0.004),
        (-0.575, 0.003, 1.348, 0.004, 0.002),
    ]
    segments = 20
    u_verts = []
    for row_idx, (y, width, z, upper, lower) in enumerate(upper_stations):
        t_len = row_idx / max(1, len(upper_stations) - 1)
        culmen = 0.007 * (1.0 - t_len * 0.75)
        for index in range(segments):
            angle = math.tau * index / segments
            cos_a = math.cos(angle)
            sine = math.sin(angle)
            ridge = culmen * max(0.0, sine) * (max(0.0, 1.0 - abs(cos_a) * 2.2) ** 1.5)
            u_verts.append((width * cos_a, y, z + sine * (upper if sine >= 0 else lower) + ridge))
    u_faces = [tuple(reversed(range(segments)))]
    for row in range(len(upper_stations) - 1):
        for index in range(segments):
            a, b = row * segments + index, row * segments + (index + 1) % segments
            u_faces.append((a, b, b + segments, a + segments))
    u_faces.append(tuple(range((len(upper_stations) - 1) * segments, len(upper_stations) * segments)))
    u_mesh = bpy.data.meshes.new("UpperBeakMesh")
    u_mesh.from_pydata(u_verts, [], u_faces)
    u_mesh.materials.append(material)
    u_obj = bpy.data.objects.new("UpperBeak", u_mesh)
    bpy.context.collection.objects.link(u_obj)
    for polygon in u_mesh.polygons:
        polygon.use_smooth = True
    upper_parts.append(u_obj)
    # Sculpted operculum / cere swell above each nostril slit
    for side in (-1, 1):
        cere = ellipsoid(f"Cere_{side}", (side * 0.056, -0.414, 1.392), (0.019, 0.024, 0.009), (0.18, 0.0, side * 0.22), segments=12, rings=8)
        cere.data.materials.append(material)
        nostril = ellipsoid(f"Nostril_{side}", (side * 0.058, -0.428, 1.385), (0.013, 0.019, 0.005), (0.15, 0.0, side * 0.20), segments=12, rings=8)
        nostril.data.materials.append(detail)
        upper_parts.extend([cere, nostril])
    beak_obj = join_parts(upper_parts, "Beak")

    # Separate LowerBeak with local origin right at the jaw hinge (0.0, -0.356, 1.338)
    hinge = Vector((0.0, -0.356, 1.338))
    lower_stations = [
        (-0.356, 0.088, 1.334, 0.005, 0.036),
        (-0.415, 0.070, 1.334, 0.004, 0.028),
        (-0.482, 0.044, 1.336, 0.003, 0.018),
        (-0.552, 0.004, 1.342, 0.002, 0.002),
    ]
    l_verts = []
    for y, width, z, upper, lower in lower_stations:
        for index in range(segments):
            angle = math.tau * index / segments
            sine = math.sin(angle)
            wx = width * math.cos(angle)
            wz = z + sine * (upper if sine >= 0 else lower)
            l_verts.append((wx - hinge.x, y - hinge.y, wz - hinge.z))
    l_faces = [tuple(reversed(range(segments)))]
    for row in range(len(lower_stations) - 1):
        for index in range(segments):
            a, b = row * segments + index, row * segments + (index + 1) % segments
            l_faces.append((a, b, b + segments, a + segments))
    l_faces.append(tuple(range((len(lower_stations) - 1) * segments, len(lower_stations) * segments)))
    l_mesh = bpy.data.meshes.new("LowerBeakMesh")
    l_mesh.from_pydata(l_verts, [], l_faces)
    l_mesh.materials.append(material)
    lower_obj = bpy.data.objects.new("LowerBeak", l_mesh)
    lower_obj.location = hinge
    bpy.context.collection.objects.link(lower_obj)
    for polygon in l_mesh.polygons:
        polygon.use_smooth = True

    for part_obj, ref_y_off in ((beak_obj, 0.0), (lower_obj, hinge.y)):
        b_col = part_obj.data.color_attributes.new(name="Plumage", type="FLOAT_COLOR", domain="POINT")
        for v in part_obj.data.vertices:
            tip_t = smoothstep(-0.40, -0.565, v.co.y + ref_y_off)
            b_col.data[v.index].color = (
                min(1.0, 0.96 + 0.04 * tip_t),
                min(1.0, 0.92 + 0.08 * tip_t),
                min(1.0, 0.86 + 0.14 * tip_t),
                1.0,
            )
        part_obj.data.update()
    return beak_obj, lower_obj


def create_body(materials: list[bpy.types.Material]) -> bpy.types.Object:
    parts = [
        # Primary pear-shaped torso, generous breast, saddle cushion, and round rear.
        ellipsoid("TorsoMass", (0.0, 0.020, 0.835), (0.378, 0.430, 0.535), segments=36, rings=22),
        ellipsoid("BreastMass", (0.0, -0.224, 0.815), (0.358, 0.330, 0.458), segments=34, rings=20),
        ellipsoid("RumpMass", (0.0, 0.228, 0.850), (0.352, 0.330, 0.415), segments=32, rings=20),
        ellipsoid("SaddleCushion", (0.0, 0.165, 1.015), (0.285, 0.265, 0.225), (-0.18, 0.0, 0.0), 28, 18),
        ellipsoid("TailCushion", (0.0, 0.315, 0.935), (0.215, 0.195, 0.175), (0.28, 0.0, 0.0), 24, 14),
        # Low feather trousers visually carry the body into each supporting leg.
        ellipsoid("HaunchL", (-0.180, 0.020, 0.455), (0.198, 0.225, 0.205), segments=26, rings=16),
        ellipsoid("HaunchR", (0.180, 0.020, 0.455), (0.198, 0.225, 0.205), segments=26, rings=16),
        ellipsoid("BellySkirt", (0.0, -0.055, 0.465), (0.325, 0.300, 0.185), segments=28, rings=16),
        # Deep short neck, expressive supraorbital brow ridges, eyelid cushions, cheek puffs, and ruff.
        ellipsoid("NeckMass", (0.0, -0.045, 1.205), (0.285, 0.300, 0.315), segments=32, rings=20),
        ellipsoid("HeadMass", (0.0, -0.125, 1.428), (0.294, 0.306, 0.278), segments=34, rings=22),
        ellipsoid("BrowRidgeL", (-0.108, -0.348, 1.535), (0.092, 0.078, 0.054), (0.10, 0.08, -0.18), 22, 14),
        ellipsoid("BrowRidgeR", (0.108, -0.348, 1.535), (0.092, 0.078, 0.054), (0.10, -0.08, 0.18), 22, 14),
        ellipsoid("EyelidUpperL", (-0.110, -0.370, 1.504), (0.052, 0.038, 0.028), (0.14, 0.06, -0.16), 18, 12),
        ellipsoid("EyelidUpperR", (0.110, -0.370, 1.504), (0.052, 0.038, 0.028), (0.14, -0.06, 0.16), 18, 12),
        ellipsoid("EyelidLowerL", (-0.112, -0.372, 1.444), (0.050, 0.036, 0.024), (-0.08, 0.04, -0.14), 18, 12),
        ellipsoid("EyelidLowerR", (0.112, -0.372, 1.444), (0.050, 0.036, 0.024), (-0.08, -0.04, 0.14), 18, 12),
        ellipsoid("CheekL", (-0.165, -0.288, 1.338), (0.148, 0.150, 0.154), segments=24, rings=16),
        ellipsoid("CheekR", (0.165, -0.288, 1.338), (0.148, 0.150, 0.154), segments=24, rings=16),
        ellipsoid("EarTuftL", (-0.238, -0.195, 1.395), (0.068, 0.086, 0.072), (0.05, -0.18, 0.22), 18, 12),
        ellipsoid("EarTuftR", (0.238, -0.195, 1.395), (0.068, 0.086, 0.072), (0.05, 0.18, -0.22), 18, 12),
        ellipsoid("RuffL", (-0.155, -0.190, 1.165), (0.158, 0.158, 0.172), (0.06, 0.0, 0.14), 22, 14),
        ellipsoid("RuffC", (0.0, -0.225, 1.130), (0.178, 0.168, 0.188), segments=24, rings=16),
        ellipsoid("RuffR", (0.155, -0.190, 1.165), (0.158, 0.158, 0.172), (0.06, 0.0, -0.14), 22, 14),
        # Expressive avian superciliary brow ridges & fluffy thigh drumstick coverts
        ellipsoid("BrowRidgeL", (-0.132, -0.352, 1.548), (0.052, 0.072, 0.032), (0.14, 0.16, 0.24), 18, 12),
        ellipsoid("BrowRidgeR", (0.132, -0.352, 1.548), (0.052, 0.072, 0.032), (0.14, -0.16, -0.24), 18, 12),
        ellipsoid("ThighFluffL", (-0.192, -0.012, 0.425), (0.132, 0.156, 0.138), (0.06, 0.0, 0.12), 20, 14),
        ellipsoid("ThighFluffR", (0.192, -0.012, 0.425), (0.132, 0.156, 0.138), (0.06, 0.0, -0.12), 20, 14),
    ]
    for side in (-1, 1):
        for row in range(4):
            parts.append(ellipsoid(
                f"RuffTuft_{side}_{row}",
                (side * (0.226 + row * 0.016), -0.162 + row * 0.032, 1.225 - row * 0.068),
                (0.080, 0.128, 0.092), (0.10, side * 0.24, side * 0.16), 20, 12,
            ))
    # Dorsal neck-hackle capelet ridge transitioning smoothly onto upper back
    for idx in range(5):
        ang = (idx - 2) * 0.34
        parts.append(ellipsoid(
            f"HackleCape_{idx}",
            (math.sin(ang) * 0.215, 0.125 + math.cos(ang) * 0.085, 1.115),
            (0.086, 0.115, 0.135), (-0.22, 0.0, ang * 0.5), 18, 12,
        ))
    body = join_and_remesh(parts, "Feather_Torso", voxel_size=0.0130, target_triangles=7400)
    # Sculpted wing-pocket saddle hollow, overlapping breast scallops, pointed neck-hackle
    # chevrons, flank coverts, and rich warm-to-umber Plumage vertex-color shading.
    plumage = body.data.color_attributes.new(name="Plumage", type="FLOAT_COLOR", domain="POINT")
    for vertex in body.data.vertices:
        p = vertex.co.copy()
        front = smoothstep(0.18, 0.38, -p.y)
        back = smoothstep(0.12, 0.34, p.y)
        flank = smoothstep(0.20, 0.34, abs(p.x)) * (1.0 - smoothstep(1.08, 1.24, p.z)) * smoothstep(0.48, 0.64, p.z)
        # Subtle feathered wing-pocket recess so folded wings nestle organically into the torso
        wing_pocket = (
            smoothstep(0.25, 0.35, abs(p.x))
            * smoothstep(-0.06, 0.05, p.y)
            * (1.0 - smoothstep(0.20, 0.32, p.y))
            * smoothstep(0.64, 0.76, p.z)
            * (1.0 - smoothstep(0.92, 1.02, p.z))
        )
        breast = front * smoothstep(0.45, 0.61, p.z) * (1.0 - smoothstep(1.05, 1.22, p.z))
        hackle = smoothstep(0.98, 1.10, p.z) * (1.0 - smoothstep(1.28, 1.38, p.z)) * (1.0 - front * 0.35)
        saddle = back * smoothstep(0.66, 0.82, p.z) * (1.0 - smoothstep(1.08, 1.24, p.z))
        trouser = (1.0 - smoothstep(0.36, 0.56, p.z)) * smoothstep(0.10, 0.24, abs(p.x))
        angle = math.atan2(p.x, -p.y + 0.05)
        raw_breast = math.sin(p.z * 50.0 + 1.65 * math.cos(angle * 15.0))
        scallop = raw_breast + 0.30 * math.sin(p.z * 100.0 + 3.3 * math.cos(angle * 15.0))
        hackle_wave = math.sin(p.z * 60.0 + 2.1 * abs(math.sin(angle * 11.0)))
        flank_wave = math.sin(p.z * 42.0 - p.y * 24.0 + 1.3 * math.cos(p.y * 19.0))
        saddle_wave = math.sin(p.z * 40.0 + math.cos(p.x * 20.0) * 1.5)
        trouser_fluff = math.sin(angle * 18.0 + p.z * 34.0)
        disp = (
            breast * 0.0120 * scallop
            + hackle * 0.0090 * hackle_wave
            + flank * 0.0075 * flank_wave
            + saddle * 0.0085 * saddle_wave
            + trouser * 0.0055 * trouser_fluff
            - wing_pocket * 0.016
        )
        vertex.co += vertex.normal * disp
        vertical_light = 0.75 + 0.25 * smoothstep(0.32, 1.50, p.z)
        crown_warmth = 1.0 + 0.06 * smoothstep(1.12, 1.56, p.z)
        underbelly_ao = 1.0 - 0.11 * (1.0 - smoothstep(0.32, 0.56, p.z)) - 0.08 * wing_pocket
        crevice = (
            breast * (0.060 - 0.060 * raw_breast)
            + hackle * (0.042 - 0.042 * hackle_wave)
            + flank * (0.036 - 0.036 * flank_wave)
            + saddle * (0.036 - 0.036 * saddle_wave)
        )
        tip_glow = max(0.0, raw_breast) * breast * 0.050 + max(0.0, hackle_wave) * hackle * 0.038
        shade = max(0.60, min(1.0, vertical_light * crown_warmth * underbelly_ao * (1.0 - crevice) + tip_glow))
        r = min(1.0, shade * (1.018 - crevice * 0.08))
        g = min(1.0, shade * (0.985 - crevice * 0.24))
        b = min(1.0, shade * (0.942 - crevice * 0.38))
        plumage.data[vertex.index].color = (r, g, b, 1.0)
    body.data.update()
    for material in materials:
        body.data.materials.append(material)

    # Zone the one connected surface by silhouette region. The animated tail
    # is a separate pivoted fan, while the torso remains a stable soft shell.
    for polygon in body.data.polygons:
        center = polygon.center
        if center.y < -0.270 and center.z > 1.185:
            polygon.material_index = 3  # face and cheek puffs
        elif center.y < -0.255 and 0.470 < center.z < 1.180:
            polygon.material_index = 1  # breast
        else:
            polygon.material_index = 0
    return body


def create_leg(name: str, material: bpy.types.Material, claw_material: bpy.types.Material, mirrored: bool) -> bpy.types.Object:
    toe_splay = -1.0 if mirrored else 1.0
    parts = [
        cylinder(f"{name}_Shin", radius=0.058, depth=0.345, location=(0.0, 0.0, 0.050), vertices=20),
        ellipsoid(f"{name}_Knee", (0.0, 0.0, 0.205), (0.086, 0.086, 0.106), segments=22, rings=14),
        ellipsoid(f"{name}_Ankle", (0.0, -0.005, -0.125), (0.072, 0.076, 0.088), segments=22, rings=14),
        ellipsoid(f"{name}_Pad", (0.0, -0.050, -0.225), (0.095, 0.125, 0.062), segments=24, rings=14),
        ellipsoid(f"{name}_ToeC", (0.0, -0.180, -0.246), (0.036, 0.142, 0.033), segments=18, rings=12),
        ellipsoid(
            f"{name}_ToeOuter",
            (0.050 * toe_splay, -0.158, -0.244),
            (0.034, 0.126, 0.031),
            (0.0, 0.0, 0.26 * toe_splay),
            segments=18,
            rings=12,
        ),
        ellipsoid(
            f"{name}_ToeInner",
            (-0.050 * toe_splay, -0.155, -0.244),
            (0.034, 0.120, 0.031),
            (0.0, 0.0, -0.25 * toe_splay),
            segments=18,
            rings=12,
        ),
        ellipsoid(f"{name}_BackToe", (0.0, 0.050, -0.232), (0.030, 0.076, 0.028), segments=16, rings=10),
    ]
    # Fused curved keratin claws on all three forward toes + hallux
    for index, (x, y, length, rot_z) in enumerate([
        (0.0, -0.318, 0.046, 0.0),
        (0.080 * toe_splay, -0.280, 0.040, 0.24 * toe_splay),
        (-0.078 * toe_splay, -0.275, 0.038, -0.24 * toe_splay),
    ]):
        parts.append(ellipsoid(f"{name}_Claw{index}", (x, y, -0.251), (0.021, length, 0.019), (-0.16, 0.0, rot_z), segments=14, rings=8))
    parts.append(ellipsoid(f"{name}_HalluxClaw", (0.0, 0.102, -0.238), (0.018, 0.034, 0.017), (0.20, 0.0, 0.0), segments=12, rings=8))
    leg = join_and_remesh(parts, name, voxel_size=0.0070, target_triangles=920)
    # Sculpt transverse avian tarsal & phalangeal scute scale ridges along anterior shin and dorsal toes
    for vertex in leg.data.vertices:
        p = vertex.co.copy()
        shin_mask = smoothstep(-0.14, -0.09, p.z) * (1.0 - smoothstep(0.14, 0.20, p.z)) * smoothstep(0.0, 0.045, -p.y)
        toe_mask = (1.0 - smoothstep(-0.26, -0.20, p.z)) * smoothstep(-0.29, -0.08, p.y) * smoothstep(-0.245, -0.215, p.z)
        shin_scute = math.sin(p.z * 145.0)
        toe_scute = math.sin(p.y * 155.0)
        vertex.co += vertex.normal * (shin_mask * 0.0028 * shin_scute + toe_mask * 0.0024 * toe_scute)
    leg.data.update()
    leg.data.materials.append(material)
    leg.data.materials.append(claw_material)
    for polygon in leg.data.polygons:
        p = polygon.center
        if p.y < (-0.310 if abs(p.x) < 0.043 else -0.279) or p.y > 0.092:
            polygon.material_index = 1
    return leg


def create_comb(material: bpy.types.Material) -> bpy.types.Object:
    parts = [
        # Cushioned cranial comb base + 5 distinct plump serrated blades
        ellipsoid("CombBase", (0.0, -0.030, 1.622), (0.044, 0.158, 0.056), (0.04, 0.0, 0.0), 20, 12),
        ellipsoid("CombFront", (0.0, -0.172, 1.658), (0.045, 0.054, 0.098), (-0.18, 0.0, 0.0), 18, 12),
        ellipsoid("CombPeakA", (0.0, -0.108, 1.710), (0.049, 0.056, 0.134), (-0.07, 0.0, 0.03), 18, 12),
        ellipsoid("CombCrown", (0.0, -0.034, 1.744), (0.053, 0.060, 0.156), (0.02, 0.0, -0.02), 20, 12),
        ellipsoid("CombPeakB", (0.0, 0.042, 1.718), (0.049, 0.058, 0.138), (0.12, 0.0, 0.03), 18, 12),
        ellipsoid("CombBack", (0.0, 0.114, 1.668), (0.045, 0.062, 0.104), (0.24, 0.0, 0.0), 18, 12),
    ]
    comb = join_and_remesh(parts, "Comb", voxel_size=0.0068, target_triangles=520)
    min_z = min(v.co.z for v in comb.data.vertices)
    for vertex in comb.data.vertices:
        p = vertex.co.copy()
        upper = smoothstep(min_z + 0.025, min_z + 0.14, p.z)
        wave = math.sin(p.y * 28.0) * 0.0035 * upper
        pebble = math.sin(p.y * 95.0) * math.cos(p.z * 95.0) * 0.0012 * upper
        vertex.co.x += wave
        vertex.co += vertex.normal * pebble
    comb.data.update()
    comb_col = comb.data.color_attributes.new(name="Plumage", type="FLOAT_COLOR", domain="POINT")
    for v in comb.data.vertices:
        tip = smoothstep(min_z + 0.015, min_z + 0.145, v.co.z)
        comb_col.data[v.index].color = (min(1.0, 0.88 + 0.18 * tip), 0.78 + 0.22 * tip, 0.78 + 0.22 * tip, 1.0)
    comb.data.materials.append(material)
    return comb


def create_wattles(material: bpy.types.Material) -> bpy.types.Object:
    """Twin pendulous teardrop chin wattles + sculpted crimson avian ear-lobes."""
    parts = [
        ellipsoid("Wattle_L", (-0.044, -0.392, 1.256), (0.032, 0.042, 0.078), (0.14, 0.0, 0.11), 20, 14),
        ellipsoid("Wattle_R", (0.044, -0.392, 1.256), (0.032, 0.042, 0.078), (0.14, 0.0, -0.11), 20, 14),
        ellipsoid("EarLobe_L", (-0.236, -0.228, 1.362), (0.021, 0.035, 0.044), (0.12, -0.14, 0.24), 16, 10),
        ellipsoid("EarLobe_R", (0.236, -0.228, 1.362), (0.021, 0.035, 0.044), (0.12, 0.14, -0.24), 16, 10),
    ]
    wattles = join_parts(parts, "Wattles")
    w_col = wattles.data.color_attributes.new(name="Plumage", type="FLOAT_COLOR", domain="POINT")
    for vertex in wattles.data.vertices:
        p = vertex.co
        if abs(p.x) < 0.12:
            drop = smoothstep(1.29, 1.20, p.z)
            p.x *= 1.0 + 0.16 * drop
            p.y -= 0.008 * drop
            w_col.data[vertex.index].color = (min(1.0, 0.90 + 0.14 * drop), 0.80 + 0.20 * drop, 0.80 + 0.20 * drop, 1.0)
        else:
            w_col.data[vertex.index].color = (1.0, 0.92, 0.90, 1.0)
    wattles.data.update()
    for polygon in wattles.data.polygons:
        polygon.use_smooth = True
    wattles.data.materials.clear()
    wattles.data.materials.append(material)
    return wattles


def create_bow_tie(material: bpy.types.Material) -> bpy.types.Object:
    def lobe(name: str, points: list[tuple[float, float]]) -> bpy.types.Object:
        front_y = -0.538
        back_y = -0.505
        vertices = [(x, front_y, z) for x, z in points] + [(x, back_y, z) for x, z in points]
        faces = [
            (0, 1, 2, 3), (4, 7, 6, 5),
            (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0),
        ]
        mesh = bpy.data.meshes.new(name + "Mesh")
        mesh.from_pydata(vertices, [], faces)
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj

    parts = [
        lobe("BowTie_LobeL", [(-0.025, 1.020), (-0.145, 1.060), (-0.135, 0.925), (-0.025, 0.960)]),
        lobe("BowTie_LobeR", [(0.025, 1.020), (0.145, 1.060), (0.135, 0.925), (0.025, 0.960)]),
        beveled_box("BowTie_Knot", (0.0, -0.536, 0.990), (0.065, 0.040, 0.070), material, 0.010),
    ]
    bpy.ops.object.select_all(action="DESELECT")
    for part in parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = parts[-1]
    bpy.ops.object.join()
    tie = bpy.context.object
    tie.name = "BowTie"
    bevel = tie.modifiers.new(name="SoftBowTieEdges", type="BEVEL")
    bevel.width = 0.007
    bevel.segments = 2
    bpy.context.view_layer.objects.active = tie
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    triangulate = tie.modifiers.new(name="BowTieTriangulation", type="TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=triangulate.name)
    for polygon in tie.data.polygons:
        polygon.use_smooth = True
    tie.select_set(False)
    return tie


def create_empty(
    name: str,
    parent: bpy.types.Object | None = None,
    location: tuple[float, float, float] = (0.0, 0.0, 0.0),
    display: str = "PLAIN_AXES",
    size: float = 0.08,
) -> bpy.types.Object:
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.empty_display_type = display
    obj.empty_display_size = size
    obj.location = location
    obj.parent = parent
    return obj


def create_accessory_group(name: str, parts: list[bpy.types.Object]) -> list[bpy.types.Object]:
    """Create one visibility root while preserving each modeled part in world space."""
    group = create_empty(name, size=0.045)
    for part in parts:
        world_transform = part.matrix_world.copy()
        part.parent = group
        part.matrix_world = world_transform
    return [group, *parts]


def create_round_glasses(material: bpy.types.Material) -> list[bpy.types.Object]:
    parts = [
        torus("RoundGlasses_LensL", (-0.112, -0.424, 1.475), 0.067, 0.010, material),
        torus("RoundGlasses_LensR", (0.112, -0.424, 1.475), 0.067, 0.010, material),
        cylinder_between("RoundGlasses_Bridge", (-0.047, -0.424, 1.475), (0.047, -0.424, 1.475), 0.009, material),
        cylinder_between("RoundGlasses_TempleL", (-0.178, -0.414, 1.478), (-0.260, -0.275, 1.465), 0.008, material),
        cylinder_between("RoundGlasses_TempleR", (0.178, -0.414, 1.478), (0.260, -0.275, 1.465), 0.008, material),
    ]
    return create_accessory_group("AccessoryHead_RoundGlasses", parts)


def create_square_glasses(material: bpy.types.Material) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    for side, center_x in (("L", -0.112), ("R", 0.112)):
        parts.extend([
            beveled_box(f"SquareGlasses_{side}_Top", (center_x, -0.424, 1.528), (0.145, 0.020, 0.016), material, 0.004),
            beveled_box(f"SquareGlasses_{side}_Bottom", (center_x, -0.424, 1.422), (0.145, 0.020, 0.016), material, 0.004),
            beveled_box(f"SquareGlasses_{side}_Outer", (center_x + (-0.064 if side == "L" else 0.064), -0.424, 1.475), (0.016, 0.020, 0.116), material, 0.004),
            beveled_box(f"SquareGlasses_{side}_Inner", (center_x + (0.064 if side == "L" else -0.064), -0.424, 1.475), (0.016, 0.020, 0.116), material, 0.004),
        ])
    parts.extend([
        beveled_box("SquareGlasses_Bridge", (0.0, -0.424, 1.478), (0.062, 0.020, 0.014), material, 0.004),
        cylinder_between("SquareGlasses_TempleL", (-0.182, -0.412, 1.485), (-0.260, -0.275, 1.465), 0.008, material),
        cylinder_between("SquareGlasses_TempleR", (0.182, -0.412, 1.485), (0.260, -0.275, 1.465), 0.008, material),
    ])
    return create_accessory_group("AccessoryHead_SquareGlasses", parts)


def create_accountant_visor(
    green_material: bpy.types.Material,
    band_material: bpy.types.Material,
) -> list[bpy.types.Object]:
    brim = ellipsoid("AccountantVisor_Brim", (0.0, -0.365, 1.610), (0.275, 0.185, 0.026), segments=20, rings=10)
    brim.data.materials.append(green_material)
    band = beveled_box("AccountantVisor_Band", (0.0, -0.300, 1.615), (0.475, 0.040, 0.060), band_material, 0.012)
    return create_accessory_group("AccessoryHead_AccountantVisor", [brim, band])


def create_headset(
    frame_material: bpy.types.Material,
    accent_material: bpy.types.Material,
) -> list[bpy.types.Object]:
    parts = [
        cylinder_between("Headset_BandL", (-0.286, -0.045, 1.435), (-0.205, -0.035, 1.650), 0.014, frame_material, 10),
        cylinder_between("Headset_BandTop", (-0.205, -0.035, 1.650), (0.205, -0.035, 1.650), 0.014, frame_material, 10),
        cylinder_between("Headset_BandR", (0.205, -0.035, 1.650), (0.286, -0.045, 1.435), 0.014, frame_material, 10),
    ]
    for side, x in (("L", -0.286), ("R", 0.286)):
        cup = ellipsoid(f"Headset_Cup{side}", (x, -0.075, 1.435), (0.035, 0.060, 0.082), segments=16, rings=10)
        cup.data.materials.append(frame_material)
        pad = ellipsoid(f"Headset_Pad{side}", (x + (0.010 if side == "L" else -0.010), -0.108, 1.435), (0.024, 0.032, 0.065), segments=12, rings=8)
        pad.data.materials.append(accent_material)
        parts.extend([cup, pad])
    parts.extend([
        cylinder_between("Headset_MicArm", (-0.286, -0.105, 1.420), (-0.180, -0.360, 1.370), 0.010, frame_material, 8),
        ellipsoid("Headset_Mic", (-0.175, -0.375, 1.365), (0.025, 0.035, 0.025), segments=12, rings=8),
    ])
    parts[-1].data.materials.append(accent_material)
    return create_accessory_group("AccessoryHead_Headset", parts)


def create_long_tie(material: bpy.types.Material) -> list[bpy.types.Object]:
    knot_vertices = [
        (-0.040, -0.525, 1.060), (0.040, -0.525, 1.060),
        (0.052, -0.525, 0.980), (-0.052, -0.525, 0.980),
        (-0.040, -0.495, 1.060), (0.040, -0.495, 1.060),
        (0.052, -0.495, 0.980), (-0.052, -0.495, 0.980),
    ]
    knot_faces = [
        (0, 1, 2, 3), (4, 7, 6, 5),
        (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0),
    ]
    knot_mesh = bpy.data.meshes.new("LongTieKnotMesh")
    knot_mesh.from_pydata(knot_vertices, [], knot_faces)
    knot_mesh.materials.append(material)
    knot = bpy.data.objects.new("LongTie_Knot", knot_mesh)
    bpy.context.collection.objects.link(knot)
    knot_bevel = knot.modifiers.new(name="SoftTieKnotEdges", type="BEVEL")
    knot_bevel.width = 0.008
    knot_bevel.segments = 2
    bpy.context.view_layer.objects.active = knot
    knot.select_set(True)
    bpy.ops.object.modifier_apply(modifier=knot_bevel.name)
    knot.select_set(False)
    vertices = [
        (-0.046, -0.525, 0.978), (0.046, -0.525, 0.978),
        (-0.062, -0.530, 0.735), (0.0, -0.528, 0.675), (0.062, -0.530, 0.735),
        (-0.046, -0.495, 0.978), (0.046, -0.495, 0.978),
        (-0.062, -0.500, 0.735), (0.0, -0.498, 0.675), (0.062, -0.500, 0.735),
    ]
    faces = [
        (0, 1, 4, 3, 2), (5, 7, 8, 9, 6),
        (0, 5, 6, 1), (1, 6, 9, 4), (4, 9, 8, 3),
        (3, 8, 7, 2), (2, 7, 5, 0),
    ]
    mesh = bpy.data.meshes.new("LongTieBladeMesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    blade = bpy.data.objects.new("LongTie_Blade", mesh)
    bpy.context.collection.objects.link(blade)
    bevel = blade.modifiers.new(name="SoftTieEdges", type="BEVEL")
    bevel.width = 0.009
    bevel.segments = 2
    bpy.context.view_layer.objects.active = blade
    blade.select_set(True)
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    blade.select_set(False)
    return create_accessory_group("AccessoryNeck_LongTie", [knot, blade])


def create_lanyard(
    cord_material: bpy.types.Material,
    badge_material: bpy.types.Material,
    accent_material: bpy.types.Material,
) -> list[bpy.types.Object]:
    parts = [
        cylinder_between("Lanyard_CordL", (-0.205, -0.420, 1.090), (-0.050, -0.515, 0.865), 0.008, cord_material, 8),
        cylinder_between("Lanyard_CordR", (0.205, -0.420, 1.090), (0.050, -0.515, 0.865), 0.008, cord_material, 8),
        beveled_box("Lanyard_Badge", (0.0, -0.530, 0.790), (0.175, 0.026, 0.145), badge_material, 0.012),
        beveled_box("Lanyard_BadgeStripe", (0.0, -0.548, 0.814), (0.120, 0.008, 0.022), accent_material, 0.004),
    ]
    return create_accessory_group("AccessoryNeck_Lanyard", parts)


def create_nameplate(
    plate_material: bpy.types.Material,
    accent_material: bpy.types.Material,
) -> list[bpy.types.Object]:
    parts = [
        beveled_box("Nameplate_Plate", (0.205, -0.515, 0.965), (0.155, 0.026, 0.070), plate_material, 0.010),
        beveled_box("Nameplate_Stripe", (0.205, -0.533, 0.965), (0.095, 0.008, 0.015), accent_material, 0.003),
    ]
    return create_accessory_group("AccessoryBadge_Nameplate", parts)


def create_golden_egg_pin(material: bpy.types.Material) -> list[bpy.types.Object]:
    rim = torus("GoldenEggPin_Rim", (0.205, -0.529, 0.970), 0.049, 0.007, material, (math.pi / 2.0, 0.0, 0.0))
    egg = ellipsoid("GoldenEggPin_Egg", (0.205, -0.536, 0.970), (0.038, 0.018, 0.050), segments=18, rings=10)
    egg.data.materials.append(material)
    bar = beveled_box("GoldenEggPin_Bar", (0.205, -0.510, 1.025), (0.085, 0.020, 0.018), material, 0.004)
    clasp = ellipsoid("GoldenEggPin_Clasp", (0.205, -0.505, 0.935), (0.018, 0.012, 0.018), segments=12, rings=8)
    clasp.data.materials.append(material)
    return create_accessory_group("AccessoryBadge_GoldenEgg", [rim, egg, bar, clasp])


def create_knit_scarf(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    collar = torus("KnitScarf_Collar", (0.0, -0.090, 1.175), 0.275, 0.040, cloth, (0.0, 0.0, 0.0))
    knot = ellipsoid("KnitScarf_Knot", (0.0, -0.485, 1.125), (0.075, 0.045, 0.070), segments=20, rings=12)
    knot.data.materials.append(cloth)
    left_tail = beveled_prism("KnitScarf_TailL", [(-0.060, 1.105), (-0.145, 0.800), (-0.035, 0.755), (0.010, 1.085)], -0.500, 0.032, cloth, 0.008)
    right_tail = beveled_prism("KnitScarf_TailR", [(0.015, 1.085), (0.045, 0.820), (0.145, 0.855), (0.065, 1.105)], -0.497, 0.032, cloth, 0.008)
    stitches = [
        cylinder_between(f"KnitScarf_Stitch{index}", (-0.112, -0.522, 0.815 + index * 0.050), (-0.057, -0.522, 0.830 + index * 0.050), 0.005, trim, 8)
        for index in range(5)
    ]
    return create_accessory_group("AccessoryNeck_KnitScarf", [collar, knot, left_tail, right_tail, *stitches])


def create_sweater_vest(cloth: bpy.types.Material, trim: bpy.types.Material, body: bpy.types.Object) -> list[bpy.types.Object]:
    """Build a 3D torso-fitted knit V-neck sweater vest with armhole scyes, ribbed trim, and argyle pattern."""
    th_n, z_min, z_max, z_n = 72, 0.54, 1.22, 32
    mw = body.matrix_world
    bvh = BVHTree.FromPolygons([tuple(mw @ v.co) for v in body.data.vertices], [tuple(p.vertices) for p in body.data.polygons])
    raw = [[0.34 for _ in range(z_n)] for _ in range(th_n)]
    for k in range(th_n):
        th = -math.pi + math.tau * k / th_n
        sx, cy = math.sin(th), -math.cos(th)
        for j in range(z_n):
            z = z_min + (z_max - z_min) * j / (z_n - 1)
            hit, _, _, _ = bvh.ray_cast(Vector((sx * 1.2, cy * 1.2, z)), Vector((-sx, -cy, 0.0)), 1.2)
            if hit is not None:
                raw[k][j] = math.hypot(hit.x, hit.y)
    env = [[max(raw[(k + dk) % th_n][max(0, min(z_n - 1, j + dj))] for dk in (-1, 0, 1) for dj in (-1, 0, 1)) for j in range(z_n)] for k in range(th_n)]

    def sr(th: float, z: float) -> float:
        wf = ((th + math.pi) % math.tau) / math.tau * th_n
        k0 = int(math.floor(wf)) % th_n
        tk = wf - math.floor(wf)
        zf = max(0.0, min(float(z_n - 1), (z - z_min) / (z_max - z_min) * (z_n - 1)))
        j0 = min(z_n - 2, int(math.floor(zf)))
        tj = zf - j0
        r0 = env[k0][j0] * (1.0 - tk) + env[(k0 + 1) % th_n][j0] * tk
        r1 = env[k0][j0 + 1] * (1.0 - tk) + env[(k0 + 1) % th_n][j0 + 1] * tk
        return r0 * (1.0 - tj) + r1 * tj

    def knit_patch(
        p_name: str,
        nu: int,
        nv: int,
        g_fn,
        ri_off: float,
        ro_off: float,
        mat: bpy.types.Material,
        periodic_u: bool = False,
    ) -> bpy.types.Object:
        bm = bmesh.new()
        ig, og = [], []
        for iu in range(nu):
            ir, orow = [], []
            for iv in range(nv):
                th, z = g_fn(iu, iv)
                br = sr(th, z)
                sx, cy = math.sin(th), -math.cos(th)
                ir.append(bm.verts.new(((br + ri_off) * sx, (br + ri_off) * cy, z)))
                orow.append(bm.verts.new(((br + ro_off) * sx, (br + ro_off) * cy, z)))
            ig.append(ir)
            og.append(orow)
        u_steps = nu if periodic_u else (nu - 1)
        for iu in range(u_steps):
            iu2 = (iu + 1) % nu
            for iv in range(nv - 1):
                bm.faces.new((og[iu][iv], og[iu2][iv], og[iu2][iv + 1], og[iu][iv + 1]))
                bm.faces.new((ig[iu][iv], ig[iu][iv + 1], ig[iu2][iv + 1], ig[iu2][iv]))
        for iu in range(u_steps):
            iu2 = (iu + 1) % nu
            bm.faces.new((ig[iu][0], og[iu][0], og[iu2][0], ig[iu2][0]))
            bm.faces.new((og[iu][nv - 1], ig[iu][nv - 1], ig[iu2][nv - 1], og[iu2][nv - 1]))
        if not periodic_u:
            for iv in range(nv - 1):
                bm.faces.new((og[0][iv], ig[0][iv], ig[0][iv + 1], og[0][iv + 1]))
                bm.faces.new((ig[nu - 1][iv], og[nu - 1][iv], og[nu - 1][iv + 1], ig[nu - 1][iv + 1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        m = bpy.data.meshes.new(p_name + "Mesh")
        bm.to_mesh(m)
        bm.free()
        m.materials.append(mat)
        for poly in m.polygons:
            poly.use_smooth = True
        o = bpy.data.objects.new(p_name, m)
        bpy.context.collection.objects.link(o)
        return o

    def vest_bounds(u: float) -> tuple[float, float]:
        zb = 0.605 + 0.042 * smoothstep(0.35, math.pi, u)
        if u <= 0.36:
            zt = 0.945 + 0.175 * (u / 0.36)
        elif u <= 0.66:
            zt = 1.120
        elif u <= 1.54:
            zt = 1.120 - 0.420 * smoothstep(0.66, 1.54, u)
        elif u <= 2.28:
            zt = 0.700 + 0.398 * smoothstep(1.54, 2.28, u)
        else:
            zt = 1.098 + 0.012 * smoothstep(2.28, math.pi, u)
        return zb, zt

    parts: list[bpy.types.Object] = []
    # Seamless 360-degree closed knit sweater vest shell (zero rear cutout — tail clips cleanly through solid back!)
    nu_s, nv_s = 60, 12
    def main_shell_grid(iu: int, iv: int):
        th = -math.pi + math.tau * (iu / nu_s)
        zb, zt = vest_bounds(abs(th))
        return th, zb + (zt - zb) * (iv / (nv_s - 1))
    parts.append(knit_patch("SweaterVest_Shell", nu_s, nv_s, main_shell_grid, 0.012, 0.030, cloth, periodic_u=True))

    # Full 360-degree closed ribbed waist hem + V-neck & rear collar trim
    nu_h = 48
    parts.append(knit_patch(
        "SweaterVest_RibbedHem", nu_h, 3,
        lambda iu, iv: (-math.pi + math.tau * (iu / nu_h), vest_bounds(abs(-math.pi + math.tau * (iu / nu_h)))[0] + 0.040 * (iv / 2.0)),
        0.026, 0.036, trim, periodic_u=True,
    ))
    parts.append(knit_patch(
        "SweaterVest_NeckTrim", 15, 3,
        lambda iu, iv: (-0.38 + 0.76 * (iu / 14.0), (0.935 + 0.185 * (abs(-0.38 + 0.76 * (iu / 14.0)) / 0.38)) - 0.030 * (1.0 - iv / 2.0)),
        0.026, 0.037, trim,
    ))
    def back_collar_trim_grid(iu: int, iv: int):
        span = 2.0 * (math.pi - 2.30)
        th = 2.30 + span * (iu / 12.0)
        if th > math.pi:
            th -= math.tau
        zt = vest_bounds(abs(th))[1]
        return th, (zt - 0.032) + 0.032 * (iv / 2.0)
    parts.append(knit_patch("SweaterVest_BackCollarTrim", 13, 3, back_collar_trim_grid, 0.026, 0.036, trim))

    # Surface-oriented Argyle knit diamonds on front chest
    for index, (th_d, z_d) in enumerate(((-0.22, 0.775), (0.0, 0.705), (0.22, 0.775), (0.0, 0.855))):
        diamond = beveled_box(f"SweaterVest_Argyle{index}", (0.0, 0.0, 0.0), (0.078, 0.010, 0.078), trim, 0.003)
        r_d = sr(th_d, z_d) + 0.033
        pos = Vector((r_d * math.sin(th_d), -r_d * math.cos(th_d), z_d))
        diamond.matrix_world = Matrix.Translation(pos) @ Matrix.Rotation(th_d, 4, "Z") @ Matrix.Rotation(math.radians(45.0), 4, "Y")
        bpy.context.view_layer.objects.active = diamond
        diamond.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        diamond.select_set(False)
        parts.append(diamond)
    return create_accessory_group("AccessoryBody_SweaterVest", parts)


def create_newsboy_cap(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    crown = ellipsoid("NewsboyCap_Crown", (0.0, -0.035, 1.720), (0.305, 0.270, 0.115), segments=28, rings=16)
    crown.data.materials.append(cloth)
    brim = ellipsoid("NewsboyCap_Brim", (0.0, -0.315, 1.655), (0.255, 0.170, 0.026), (0.04, 0.0, 0.0), 24, 12)
    brim.data.materials.append(trim)
    band = torus("NewsboyCap_Band", (0.0, -0.035, 1.665), 0.260, 0.018, trim, (0.0, 0.0, 0.0))
    button = ellipsoid("NewsboyCap_Button", (0.0, -0.035, 1.835), (0.030, 0.030, 0.020), segments=14, rings=8)
    button.data.materials.append(trim)
    seams = [
        cylinder_between(f"NewsboyCap_Seam{index}", (0.0, -0.285 + index * 0.095, 1.820), (0.0, -0.310 + index * 0.100, 1.690), 0.004, trim, 8)
        for index in range(4)
    ]
    return create_accessory_group("AccessoryHead_NewsboyCap", [crown, brim, band, button, *seams])


def create_cardigan_collar(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    left = beveled_prism("CardiganCollar_L", [(-0.230, 1.155), (-0.035, 0.970), (-0.070, 0.850), (-0.285, 1.070)], -0.505, 0.032, cloth, 0.009)
    right = beveled_prism("CardiganCollar_R", [(0.230, 1.155), (0.035, 0.970), (0.070, 0.850), (0.285, 1.070)], -0.505, 0.032, cloth, 0.009)
    placket = beveled_box("CardiganCollar_Placket", (0.0, -0.524, 0.800), (0.060, 0.020, 0.330), trim, 0.006)
    buttons: list[bpy.types.Object] = []
    for index in range(4):
        button = ellipsoid(f"CardiganCollar_Button{index}", (0.0, -0.546, 0.680 + index * 0.085), (0.020, 0.010, 0.020), segments=12, rings=8)
        button.data.materials.append(trim)
        buttons.append(button)
    return create_accessory_group("AccessoryNeck_CardiganCollar", [left, right, placket, *buttons])


def create_reading_glasses_chain(frame: bpy.types.Material, chain: bpy.types.Material) -> list[bpy.types.Object]:
    parts = [
        torus("ReadingChain_LensL", (-0.112, -0.424, 1.475), 0.067, 0.010, frame),
        torus("ReadingChain_LensR", (0.112, -0.424, 1.475), 0.067, 0.010, frame),
        cylinder_between("ReadingChain_Bridge", (-0.047, -0.424, 1.475), (0.047, -0.424, 1.475), 0.009, frame),
    ]
    for side, x in (("L", -1.0), ("R", 1.0)):
        points = [(0.178 * x, -0.414, 1.470), (0.250 * x, -0.330, 1.390), (0.235 * x, -0.410, 1.235), (0.180 * x, -0.470, 1.125)]
        for index in range(len(points) - 1):
            parts.append(cylinder_between(f"ReadingChain_{side}{index}", points[index], points[index + 1], 0.0045, chain, 8))
        for index, point in enumerate(points[1:-1]):
            bead = ellipsoid(f"ReadingChain_Bead{side}{index}", point, (0.010, 0.010, 0.010), segments=10, rings=6)
            bead.data.materials.append(chain)
            parts.append(bead)
    return create_accessory_group("AccessoryHead_ReadingGlassesChain", parts)


def create_comb_pencil(body_material: bpy.types.Material, eraser_material: bpy.types.Material, graphite: bpy.types.Material) -> list[bpy.types.Object]:
    start = (-0.175, -0.005, 1.690)
    end = (0.170, 0.065, 1.815)
    shaft = cylinder_between("CombPencil_Shaft", start, end, 0.014, body_material, 12)
    eraser = cylinder_between("CombPencil_Eraser", (-0.205, -0.011, 1.679), start, 0.016, eraser_material, 12)
    tip = cylinder_between("CombPencil_Tip", end, (0.205, 0.072, 1.828), 0.011, graphite, 10)
    ferrule = cylinder_between("CombPencil_Ferrule", (-0.185, -0.007, 1.686), (-0.160, -0.002, 1.695), 0.0165, graphite, 12)
    return create_accessory_group("AccessoryComb_Pencil", [shaft, eraser, tip, ferrule])


def create_pocket_protector(pocket: bpy.types.Material, ink: bpy.types.Material, brass: bpy.types.Material) -> list[bpy.types.Object]:
    sleeve = beveled_prism("PocketProtector_Sleeve", [(0.095, 1.000), (0.290, 1.000), (0.270, 0.790), (0.115, 0.790)], -0.520, 0.028, pocket, 0.009)
    lip = beveled_box("PocketProtector_Lip", (0.192, -0.540, 0.985), (0.205, 0.018, 0.028), ink, 0.005)
    pencils = [
        cylinder_between("PocketProtector_PencilA", (0.155, -0.550, 0.955), (0.145, -0.550, 1.105), 0.009, brass, 10),
        cylinder_between("PocketProtector_PencilB", (0.210, -0.550, 0.955), (0.230, -0.550, 1.080), 0.009, ink, 10),
    ]
    return create_accessory_group("AccessoryBody_PocketProtector", [sleeve, lip, *pencils])


def create_earmuffs(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    parts = [
        cylinder_between("Earmuffs_BandL", (-0.300, -0.010, 1.440), (-0.195, 0.000, 1.710), 0.018, trim, 12),
        cylinder_between("Earmuffs_BandTop", (-0.195, 0.000, 1.710), (0.195, 0.000, 1.710), 0.018, trim, 12),
        cylinder_between("Earmuffs_BandR", (0.195, 0.000, 1.710), (0.300, -0.010, 1.440), 0.018, trim, 12),
    ]
    for side, x in (("L", -0.300), ("R", 0.300)):
        outer = ellipsoid(f"Earmuffs_Outer{side}", (x, -0.060, 1.430), (0.050, 0.075, 0.105), segments=22, rings=14)
        outer.data.materials.append(cloth)
        inner = torus(f"Earmuffs_KnitRing{side}", (x, -0.118, 1.430), 0.060, 0.012, trim, (math.pi / 2.0, 0.0, 0.0))
        parts.extend([outer, inner])
    return create_accessory_group("AccessoryHead_Earmuffs", parts)


def create_neckerchief(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    band = torus("Neckerchief_Band", (0.0, -0.080, 1.155), 0.268, 0.022, cloth, (0.0, 0.0, 0.0))
    bib = beveled_prism("Neckerchief_Bib", [(-0.175, 1.130), (0.175, 1.130), (0.0, 0.820)], -0.505, 0.028, cloth, 0.009)
    knot = ellipsoid("Neckerchief_Knot", (0.0, -0.535, 1.125), (0.055, 0.030, 0.052), segments=18, rings=10)
    knot.data.materials.append(trim)
    edging = [
        cylinder_between("Neckerchief_EdgeL", (-0.158, -0.528, 1.115), (0.0, -0.528, 0.840), 0.008, trim, 8),
        cylinder_between("Neckerchief_EdgeR", (0.158, -0.528, 1.115), (0.0, -0.528, 0.840), 0.008, trim, 8),
    ]
    return create_accessory_group("AccessoryNeck_Neckerchief", [band, bib, knot, *edging])


def create_satchel(cloth: bpy.types.Material, trim: bpy.types.Material, brass: bpy.types.Material) -> list[bpy.types.Object]:
    strap = [
        cylinder_between("Satchel_StrapA", (-0.235, -0.405, 1.150), (0.085, -0.495, 0.760), 0.018, trim, 12),
        cylinder_between("Satchel_StrapB", (0.085, -0.495, 0.760), (0.305, -0.350, 0.610), 0.018, trim, 12),
    ]
    bag = beveled_box("Satchel_Bag", (0.315, -0.335, 0.585), (0.245, 0.110, 0.230), cloth, 0.025)
    flap = beveled_prism("Satchel_Flap", [(0.190, 0.675), (0.440, 0.675), (0.405, 0.555), (0.225, 0.555)], -0.405, 0.035, trim, 0.010)
    buckle = torus("Satchel_Buckle", (0.315, -0.430, 0.575), 0.035, 0.007, brass, (math.pi / 2.0, 0.0, 0.0))
    return create_accessory_group("AccessoryBody_Satchel", [*strap, bag, flap, buckle])


def create_tea_mug_charm(cord: bpy.types.Material, cup_material: bpy.types.Material, accent: bpy.types.Material) -> list[bpy.types.Object]:
    cord_part = cylinder_between("TeaCharm_Cord", (0.155, -0.495, 0.920), (0.225, -0.525, 0.735), 0.006, cord, 8)
    cup = cylinder("TeaCharm_Cup", 0.040, 0.075, (0.225, -0.540, 0.695), 18)
    cup.data.materials.append(cup_material)
    rim = torus("TeaCharm_Rim", (0.225, -0.540, 0.733), 0.034, 0.005, accent, (0.0, 0.0, 0.0))
    handle = torus("TeaCharm_Handle", (0.270, -0.540, 0.700), 0.025, 0.006, accent, (math.pi / 2.0, 0.0, 0.0))
    tag = beveled_box("TeaCharm_Tag", (0.165, -0.548, 0.665), (0.045, 0.012, 0.065), cord, 0.004)
    return create_accessory_group("AccessoryBody_TeaMugCharm", [cord_part, cup, rim, handle, tag])


def create_sleep_mask(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    parts: list[bpy.types.Object] = []
    for side, x in (("L", -0.105), ("R", 0.105)):
        pad = ellipsoid(f"SleepMask_Pad{side}", (x, -0.405, 1.610), (0.115, 0.035, 0.065), (0.0, 0.0, 0.03 if side == "L" else -0.03), 22, 12)
        pad.data.materials.append(cloth)
        star = ellipsoid(f"SleepMask_Stitch{side}", (x, -0.442, 1.610), (0.025, 0.008, 0.025), segments=12, rings=8)
        star.data.materials.append(trim)
        parts.extend([pad, star])
    parts.extend([
        cylinder_between("SleepMask_Bridge", (-0.015, -0.430, 1.610), (0.015, -0.430, 1.610), 0.012, trim, 10),
        cylinder_between("SleepMask_StrapL", (-0.220, -0.375, 1.610), (-0.290, -0.160, 1.590), 0.010, trim, 10),
        cylinder_between("SleepMask_StrapR", (0.220, -0.375, 1.610), (0.290, -0.160, 1.590), 0.010, trim, 10),
    ])
    return create_accessory_group("AccessoryHead_SleepMask", parts)


def create_quilted_capelet(cloth: bpy.types.Material, trim: bpy.types.Material) -> list[bpy.types.Object]:
    collar = torus("Capelet_Collar", (0.0, -0.020, 1.185), 0.285, 0.030, trim, (0.0, 0.0, 0.0))
    back = beveled_prism("Capelet_Back", [(-0.285, 1.155), (-0.320, 0.855), (-0.155, 0.775), (0.0, 0.805), (0.155, 0.775), (0.320, 0.855), (0.285, 1.155)], 0.225, 0.040, cloth, 0.014)
    shoulder_l = ellipsoid("Capelet_ShoulderL", (-0.245, -0.005, 1.095), (0.120, 0.155, 0.075), (0.0, 0.0, -0.18), 20, 12)
    shoulder_r = ellipsoid("Capelet_ShoulderR", (0.245, -0.005, 1.095), (0.120, 0.155, 0.075), (0.0, 0.0, 0.18), 20, 12)
    shoulder_l.data.materials.append(cloth)
    shoulder_r.data.materials.append(cloth)
    quilting: list[bpy.types.Object] = []
    for row, z in enumerate((0.865, 0.945, 1.025)):
        for column, x in enumerate((-0.155, 0.0, 0.155)):
            stud = ellipsoid(f"Capelet_QuiltStud{row}_{column}", (x, 0.200, z), (0.012, 0.010, 0.012), segments=10, rings=6)
            stud.data.materials.append(trim)
            quilting.append(stud)
    return create_accessory_group("AccessoryBody_QuiltedCapelet", [collar, back, shoulder_l, shoulder_r, *quilting])


def create_leg_watch(strap_material: bpy.types.Material, face_material: bpy.types.Material, metal: bpy.types.Material) -> list[bpy.types.Object]:
    strap = torus("LegWatch_Strap", (-0.170, 0.0, 0.190), 0.072, 0.015, strap_material, (0.0, 0.0, 0.0))
    face = beveled_box("LegWatch_Face", (-0.170, -0.075, 0.190), (0.075, 0.026, 0.070), face_material, 0.012)
    rim = torus("LegWatch_Rim", (-0.170, -0.092, 0.190), 0.032, 0.006, metal, (math.pi / 2.0, 0.0, 0.0))
    hand = cylinder_between("LegWatch_Hand", (-0.170, -0.101, 0.190), (-0.154, -0.101, 0.210), 0.0035, metal, 8)
    return create_accessory_group("AccessoryLeg_Watch", [strap, face, rim, hand])


def create_armature(parent: bpy.types.Object) -> bpy.types.Object:
    armature_data = bpy.data.armatures.new("ChickenArmatureData")
    armature = bpy.data.objects.new("ChickenArmature", armature_data)
    bpy.context.collection.objects.link(armature)
    armature.parent = parent
    armature.show_in_front = True

    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def bone(name: str, head: tuple[float, float, float], tail: tuple[float, float, float], parent_name: str | None = None):
        edit_bone = armature_data.edit_bones.new(name)
        edit_bone.head = head
        edit_bone.tail = tail
        if parent_name:
            edit_bone.parent = armature_data.edit_bones[parent_name]
        return edit_bone

    bone("root", (0.0, 0.0, 0.020), (0.0, 0.0, 0.440))
    bone("chest", (0.0, 0.0, 0.440), (0.0, -0.030, 1.170), "root")
    bone("head", (0.0, -0.030, 1.170), (0.0, -0.105, 1.515), "chest")
    # The shoulder is the actual visible hinge.  Keeping the bone root on the
    # exterior of the torso prevents wing motion from pulling body vertices.
    bone("wing_L", (-0.350, 0.0, 0.960), (-0.455, 0.030, 0.765), "chest")
    bone("wing_R", (0.350, 0.0, 0.960), (0.455, 0.030, 0.765), "chest")
    # A second feather-tip joint lets the outer wing scallops curl after the
    # shoulder has lifted, rather than treating the whole wing as one rigid
    # paddle. The short chains remain inexpensive for the office flock.
    bone("wing_L_tip", (-0.455, 0.030, 0.765), (-0.485, 0.145, 0.555), "wing_L")
    bone("wing_R_tip", (0.455, 0.030, 0.765), (0.485, 0.145, 0.555), "wing_R")
    bone("leg_L", (-0.170, 0.0, 0.500), (-0.170, 0.0, 0.075), "root")
    bone("leg_R", (0.170, 0.0, 0.500), (0.170, 0.0, 0.075), "root")

    bpy.ops.object.mode_set(mode="POSE")
    for pose_bone in armature.pose.bones:
        pose_bone.rotation_mode = "XYZ"
    bpy.ops.object.mode_set(mode="OBJECT")
    armature.select_set(False)
    return armature


def smoothstep(low: float, high: float, value: float) -> float:
    if high <= low:
        return 0.0
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def skin_body(body: bpy.types.Object, armature: bpy.types.Object) -> None:
    # The torso has no wing-bone weights. Wings are independent skinned meshes
    # attached at the shoulder sockets, so a flap can never stretch the body.
    groups = {name: body.vertex_groups.new(name=name) for name in ("root", "chest", "head")}
    for vertex in body.data.vertices:
        co = vertex.co
        head_weight = smoothstep(1.120, 1.390, co.z)
        lower_weight = 1.0 - smoothstep(0.360, 0.650, co.z)
        root_weight = min(0.75, lower_weight * (1.0 - head_weight))
        chest_weight = max(0.0, 1.0 - head_weight - root_weight)

        if root_weight > 0.0001:
            groups["root"].add([vertex.index], root_weight, "REPLACE")
        if chest_weight > 0.0001:
            groups["chest"].add([vertex.index], chest_weight, "REPLACE")
        if head_weight > 0.0001:
            groups["head"].add([vertex.index], head_weight, "REPLACE")
    modifier = body.modifiers.new(name="ChickenArmatureDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = True


def wing_plume(name, location, scale, rotation, segments, rings):
    """Sculpted avian flight/tail plume with raised rachis shaft, barbule herringbone, and 3-stop Plumage lacing."""
    obj = ellipsoid(name, location, scale, segments=segments, rings=rings)
    side = -1.0 if location[0] < -0.001 else (1.0 if location[0] > 0.001 else 0.0)
    along_y = scale[1] > scale[2]
    colors = obj.data.color_attributes.new(name="Plumage", type="FLOAT_COLOR", domain="POINT")
    for vertex in obj.data.vertices:
        p = vertex.co
        if along_y:
            # Tail rectrix: length runs along +Y (root -Y -> tip +Y), width across Z, thickness along X/Z
            length_t = p.y / scale[1]  # -1 at root, +1 at tip
            across = p.z / scale[2]
            taper = 0.62 + 0.38 * smoothstep(0.96, -0.18, length_t)
            p.z *= taper
            keel_mask = max(0.0, 1.0 - abs(across) * 3.4) * max(0.0, 1.0 - length_t * length_t * 0.85)
            barbule = math.sin(length_t * 34.0 - abs(across) * 11.0) * (1.0 - keel_mask) * max(0.0, 1.0 - abs(length_t) * 0.6)
            if abs(side) > 0.5:
                p.x += side * (0.0085 * keel_mask + 0.0018 * barbule)
            else:
                p.z += 0.0065 * keel_mask + 0.0015 * barbule
            root_ao = smoothstep(-1.0, -0.25, length_t)
            tip_lacing = smoothstep(0.48, 0.95, length_t) * smoothstep(0.35, 0.92, abs(across) + max(0.0, length_t - 0.55))
            shade = 0.74 + 0.18 * root_ao + 0.09 * keel_mask + 0.11 * tip_lacing + 0.025 * barbule
        else:
            # Wing remex / covert: length runs along -Z (root +Z -> tip -Z), width across Y, outward normal along side*X
            height = p.z / scale[2]  # +1 at root, -1 at tip
            across = p.y / scale[1]
            # Asymmetric avian vane: sleeker leading (-Y) edge, fuller rounded trailing (+Y) vane
            asym = 0.90 if across < 0.0 else 1.06
            taper = (0.52 + 0.48 * smoothstep(-0.96, 0.16, height)) * asym
            p.y *= taper
            # Crisp raised central rachis shaft + subtle angled herringbone barbules
            keel_mask = max(0.0, 1.0 - abs(across + 0.08) * 3.6) * max(0.0, 1.0 - height * height * 0.88)
            barbule = math.sin(height * 36.0 + abs(across) * 12.0) * (1.0 - keel_mask) * max(0.0, 1.0 - abs(height) * 0.55)
            out_sign = side if abs(side) > 0.5 else 1.0
            p.x += out_sign * (0.0090 * keel_mask + 0.0018 * barbule)
            # 3-stop Plumage vertex color: warm covert overlap AO at top, rich mid-vane, sunlit rachis & buff tip lacing
            root_ao = 1.0 - 0.16 * smoothstep(0.35, 0.95, height)
            tip_lacing = smoothstep(-0.38, -0.94, height) * smoothstep(0.30, 0.88, abs(across) + max(0.0, -height - 0.52))
            shade = (0.84 + 0.08 * smoothstep(-1.0, 0.5, height)) * root_ao + 0.08 * keel_mask + 0.12 * tip_lacing + 0.025 * barbule
        clamped = max(0.64, min(1.0, shade))
        colors.data[vertex.index].color = (
            min(1.0, clamped * (1.0 + 0.03 * tip_lacing)),
            min(1.0, clamped * (0.985 + 0.02 * tip_lacing)),
            min(1.0, clamped * (0.955 - 0.02 * (1.0 - tip_lacing))),
            1.0,
        )
    obj.data.update()
    obj.rotation_euler = rotation
    apply_object_transform(obj)
    return obj


def create_articulated_wing(
    side: int,
    covert_material: bpy.types.Material,
    flight_material: bpy.types.Material,
) -> bpy.types.Object:
    """Create a layered seven-feather sculpted fan hinged from the shoulder bone."""
    suffix = "L" if side < 0 else "R"
    x = float(side)
    coverts = [
        wing_plume(f"Wing{suffix}_Alula", (x * 0.396, -0.045, 0.896), (0.044, 0.100, 0.148), (0.02, 0.0, -x * 0.06), 16, 10),
        wing_plume(f"Wing{suffix}_CovertUpper", (x * 0.420, 0.024, 0.848), (0.054, 0.144, 0.208), (0.08, 0.0, -x * 0.09), 18, 12),
        wing_plume(f"Wing{suffix}_CovertLower", (x * 0.452, 0.068, 0.762), (0.046, 0.134, 0.198), (0.14, 0.0, -x * 0.11), 18, 10),
    ]
    primaries = [
        wing_plume(f"Wing{suffix}_Secondary", (x * 0.472, 0.108, 0.704), (0.036, 0.108, 0.214), (0.19, 0.0, -x * 0.13), 18, 10),
        wing_plume(f"Wing{suffix}_PrimaryA", (x * 0.488, 0.152, 0.648), (0.032, 0.096, 0.200), (0.26, 0.0, -x * 0.16), 18, 10),
        wing_plume(f"Wing{suffix}_PrimaryB", (x * 0.500, 0.196, 0.594), (0.028, 0.082, 0.174), (0.33, 0.0, -x * 0.18), 16, 10),
        wing_plume(f"Wing{suffix}_PrimaryC", (x * 0.506, 0.236, 0.544), (0.024, 0.068, 0.145), (0.41, 0.0, -x * 0.20), 16, 8),
    ]
    for feather in coverts:
        feather.data.materials.append(covert_material)
    for feather in primaries:
        feather.data.materials.append(flight_material)
    for feather in (*coverts, *primaries):
        for polygon in feather.data.polygons:
            polygon.use_smooth = True
    wing = join_parts([*coverts, *primaries], f"ArticulatedWing_{suffix}")
    return wing


def create_wing_pivot(side: int, material: bpy.types.Material) -> bpy.types.Object:
    """A small stationary shoulder socket that makes the hinge visible."""
    suffix = "L" if side < 0 else "R"
    pivot = ellipsoid(
        f"WingPivot_{suffix}",
        (float(side) * 0.350, 0.010, 0.960),
        (0.055, 0.060, 0.060),
        segments=14,
        rings=8,
    )
    pivot.data.materials.append(material)
    return pivot


def create_tail_fan(pivot: bpy.types.Object, material: bpy.types.Material) -> list[bpy.types.Object]:
    """Authentic peaked A-frame ('hen tent') 7-plume rectrix tail fan."""
    parts = [
        wing_plume("TailFeather_Center", (0.0, 0.462, 1.052), (0.056, 0.272, 0.168), (0.66, 0.0, 0.0), 18, 10),
        wing_plume("TailFeather_MidL", (-0.052, 0.450, 1.022), (0.052, 0.254, 0.156), (0.60, 0.22, -0.06), 18, 10),
        wing_plume("TailFeather_MidR", (0.052, 0.450, 1.022), (0.052, 0.254, 0.156), (0.60, -0.22, 0.06), 18, 10),
        wing_plume("TailFeather_InnerL", (-0.106, 0.428, 0.976), (0.048, 0.232, 0.140), (0.50, 0.34, -0.11), 16, 10),
        wing_plume("TailFeather_InnerR", (0.106, 0.428, 0.976), (0.048, 0.232, 0.140), (0.50, -0.34, 0.11), 16, 10),
        wing_plume("TailFeather_OuterL", (-0.162, 0.396, 0.922), (0.044, 0.198, 0.118), (0.39, 0.44, -0.16), 16, 8),
        wing_plume("TailFeather_OuterR", (0.162, 0.396, 0.922), (0.044, 0.198, 0.118), (0.39, -0.44, 0.16), 16, 8),
    ]
    for feather in parts:
        feather.data.materials.append(material)
        for polygon in feather.data.polygons:
            polygon.use_smooth = True
        world_transform = feather.matrix_world.copy()
        feather.parent = pivot
        feather.matrix_world = world_transform
    return parts


def skin_articulated_wing(wing: bpy.types.Object, armature: bpy.types.Object, side: int) -> None:
    """Bind the panel to the real shoulder/tip chain; the outer feathers lag the lift."""
    suffix = "L" if side < 0 else "R"
    root_group = wing.vertex_groups.new(name=f"wing_{suffix}")
    tip_group = wing.vertex_groups.new(name=f"wing_{suffix}_tip")
    for vertex in wing.data.vertices:
        # The low, rear scallops are deliberately tip-driven, giving the flap
        # a soft folding edge rather than one rigid board-like rotation.
        tip_weight = smoothstep(0.590, 0.790, 0.820 - vertex.co.z)
        tip_weight = max(0.0, min(0.78, tip_weight))
        root_group.add([vertex.index], 1.0 - tip_weight, "REPLACE")
        if tip_weight > 0.0001:
            tip_group.add([vertex.index], tip_weight, "REPLACE")
    modifier = wing.modifiers.new(name="ArticulatedWingDeform", type="ARMATURE")
    modifier.object = armature
    modifier.use_deform_preserve_volume = True


def clear_pose(armature: bpy.types.Object) -> None:
    for pose_bone in armature.pose.bones:
        pose_bone.location = (0.0, 0.0, 0.0)
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.scale = (1.0, 1.0, 1.0)


def key_pose(armature: bpy.types.Object, frame: int) -> None:
    for pose_bone in armature.pose.bones:
        pose_bone.keyframe_insert(data_path="location", frame=frame)
        pose_bone.keyframe_insert(data_path="rotation_euler", frame=frame)
        pose_bone.keyframe_insert(data_path="scale", frame=frame)


def create_action(
    armature: bpy.types.Object,
    name: str,
    frame_poses: list[tuple[int, dict[str, dict[str, tuple[float, float, float]]]]],
) -> bpy.types.Action:
    action = bpy.data.actions.new(name=name)
    action.use_fake_user = True
    armature.animation_data_create()
    armature.animation_data.action = action
    for frame, transforms in frame_poses:
        clear_pose(armature)
        for bone_name, values in transforms.items():
            pose_bone = armature.pose.bones[bone_name]
            if "location" in values:
                pose_bone.location = values["location"]
            if "rotation" in values:
                pose_bone.rotation_euler = values["rotation"]
            if "scale" in values:
                pose_bone.scale = values["scale"]
        key_pose(armature, frame)
    return action


def create_actions(armature: bpy.types.Object) -> dict[str, bpy.types.Action]:
    idle = create_action(
        armature,
        "Chicken_Idle",
        [
            (1, {
                "wing_L": {"rotation": (0.02, 0.0, 0.04)},
                "wing_R": {"rotation": (0.02, 0.0, -0.04)},
            }),
            # A slow, planted breathing cycle with a gentle wing settle/ruffle
            # so idle hens and roosters visibly actuate their wings.
            (18, {
                "chest": {"location": (0.0, 0.0, 0.006), "scale": (1.014, 1.010, 1.022)},
                "head": {"location": (0.0, 0.0, 0.007), "rotation": (0.014, -0.035, -0.010)},
                "wing_L": {"rotation": (0.05, 0.02, 0.13)},
                "wing_R": {"rotation": (0.05, -0.02, -0.13)},
                "wing_L_tip": {"rotation": (0.03, 0.0, 0.08)},
                "wing_R_tip": {"rotation": (0.03, 0.0, -0.08)},
            }),
            (36, {
                "chest": {"location": (0.0, 0.0, 0.012), "scale": (1.026, 1.018, 1.040)},
                "head": {"location": (0.0, 0.0, 0.014), "rotation": (0.020, 0.018, 0.016)},
                "wing_L": {"rotation": (0.08, 0.03, 0.22)},
                "wing_R": {"rotation": (0.08, -0.03, -0.22)},
                "wing_L_tip": {"rotation": (0.05, 0.0, 0.14)},
                "wing_R_tip": {"rotation": (0.05, 0.0, -0.14)},
            }),
            (54, {
                "chest": {"location": (0.0, 0.0, 0.004), "scale": (1.010, 1.008, 1.016)},
                "head": {"location": (0.0, 0.0, 0.004), "rotation": (0.004, 0.035, -0.008)},
                "wing_L": {"rotation": (0.03, 0.0, 0.07)},
                "wing_R": {"rotation": (0.03, 0.0, -0.07)},
                "wing_L_tip": {"rotation": (0.02, 0.0, 0.04)},
                "wing_R_tip": {"rotation": (0.02, 0.0, -0.04)},
            }),
            (66, {
                "chest": {"location": (0.0, 0.0, 0.010), "scale": (1.020, 1.014, 1.030)},
                "head": {"location": (0.0, 0.0, 0.010), "rotation": (-0.015, -0.028, 0.012)},
                "wing_L": {"rotation": (-0.04, 0.04, 0.30)},
                "wing_R": {"rotation": (-0.04, -0.04, -0.30)},
                "wing_L_tip": {"rotation": (0.06, 0.0, 0.19)},
                "wing_R_tip": {"rotation": (0.06, 0.0, -0.19)},
            }),
            (78, {
                "chest": {"location": (0.0, 0.0, 0.006), "scale": (1.012, 1.008, 1.018)},
                "head": {"location": (0.0, 0.0, 0.006), "rotation": (0.010, -0.015, 0.006)},
                "wing_L": {"rotation": (0.04, 0.0, 0.10)},
                "wing_R": {"rotation": (0.04, 0.0, -0.10)},
            }),
            (96, {
                "wing_L": {"rotation": (0.02, 0.0, 0.04)},
                "wing_R": {"rotation": (0.02, 0.0, -0.04)},
            }),
        ],
    )
    walk = create_action(
        armature,
        "Chicken_Walk",
        [
            # Left footfall: avian head thrusts forward (-Y in Blender) & locks in space
            (1, {
                "leg_L": {"rotation": (0.54, 0.0, 0.0)},
                "leg_R": {"rotation": (-0.54, 0.0, 0.0)},
                "chest": {"rotation": (0.04, -0.03, -0.068)},
                "head": {"location": (0.0, -0.026, -0.008), "rotation": (0.065, 0.03, 0.045)},
                "wing_L": {"rotation": (-0.18, 0.05, 0.36)},
                "wing_R": {"rotation": (0.16, -0.04, -0.18)},
                "wing_L_tip": {"rotation": (-0.09, 0.0, 0.24)},
                "wing_R_tip": {"rotation": (0.07, 0.0, -0.11)},
            }),
            # Mid-stride pass: body catches up under stabilized head (relative +Y draw)
            (7, {
                "root": {"location": (0.0, 0.0, 0.048)},
                "chest": {"rotation": (0.015, 0.0, 0.0)},
                "head": {"location": (0.0, 0.018, 0.012), "rotation": (-0.045, -0.035, 0.0)},
                "wing_L": {"rotation": (0.05, 0.02, 0.25)},
                "wing_R": {"rotation": (0.05, -0.02, -0.25)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.16)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.16)},
            }),
            # Right footfall: crisp second avian head thrust & opposite hip roll
            (13, {
                "leg_L": {"rotation": (-0.54, 0.0, 0.0)},
                "leg_R": {"rotation": (0.54, 0.0, 0.0)},
                "chest": {"rotation": (0.04, 0.03, 0.068)},
                "head": {"location": (0.0, -0.026, -0.008), "rotation": (0.065, -0.03, -0.045)},
                "wing_L": {"rotation": (0.16, 0.04, 0.18)},
                "wing_R": {"rotation": (-0.18, -0.05, -0.36)},
                "wing_L_tip": {"rotation": (0.07, 0.0, 0.11)},
                "wing_R_tip": {"rotation": (-0.09, 0.0, -0.24)},
            }),
            # Second mid-stride pass: body catches up under stabilized head
            (19, {
                "root": {"location": (0.0, 0.0, 0.048)},
                "chest": {"rotation": (0.015, 0.0, 0.0)},
                "head": {"location": (0.0, 0.018, 0.012), "rotation": (-0.045, 0.035, 0.0)},
                "wing_L": {"rotation": (0.05, 0.02, 0.25)},
                "wing_R": {"rotation": (0.05, -0.02, -0.25)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.16)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.16)},
            }),
            (25, {
                "leg_L": {"rotation": (0.54, 0.0, 0.0)},
                "leg_R": {"rotation": (-0.54, 0.0, 0.0)},
                "chest": {"rotation": (0.04, -0.03, -0.068)},
                "head": {"location": (0.0, -0.026, -0.008), "rotation": (0.065, 0.03, 0.045)},
                "wing_L": {"rotation": (-0.18, 0.05, 0.36)},
                "wing_R": {"rotation": (0.16, -0.04, -0.18)},
                "wing_L_tip": {"rotation": (-0.09, 0.0, 0.24)},
                "wing_R_tip": {"rotation": (0.07, 0.0, -0.11)},
            }),
        ],
    )
    peck = create_action(
        armature,
        "Chicken_Peck",
        [
            (1, {
                "wing_L": {"rotation": (0.06, 0.03, 0.13)},
                "wing_R": {"rotation": (0.06, -0.03, -0.13)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.08)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.08)},
            }),
            # Anticipation coil: hen draws neck slightly back & lifts chest while fixating key
            (6, {
                "chest": {"location": (0.0, 0.015, 0.012), "rotation": (-0.045, 0.0, 0.0)},
                "head": {"location": (0.0, 0.018, 0.014), "rotation": (-0.125, 0.0, 0.0)},
                "wing_L": {"rotation": (-0.08, -0.03, 0.24)},
                "wing_R": {"rotation": (-0.08, 0.03, -0.24)},
                "wing_L_tip": {"rotation": (-0.04, 0.0, 0.15)},
                "wing_R_tip": {"rotation": (-0.04, 0.0, -0.15)},
            }),
            # Whip-snap ballistic strike onto the key (peak contact at frame 11/12)
            (11, {
                "chest": {"location": (0.0, -0.022, -0.014), "rotation": (0.145, 0.0, 0.0)},
                "head": {"location": (0.0, -0.020, -0.015), "rotation": (0.435, 0.0, 0.0)},
                "wing_L": {"rotation": (0.18, 0.07, 0.44)},
                "wing_R": {"rotation": (0.18, -0.07, -0.44)},
                "wing_L_tip": {"rotation": (0.14, 0.05, 0.28)},
                "wing_R_tip": {"rotation": (0.14, -0.05, -0.28)},
            }),
            # Crisp tactile rebound right off the keycap
            (15, {
                "chest": {"location": (0.0, -0.004, -0.004), "rotation": (0.060, 0.0, 0.0)},
                "head": {"location": (0.0, -0.004, -0.003), "rotation": (0.140, 0.0, 0.0)},
                "wing_L": {"rotation": (0.10, 0.04, 0.25)},
                "wing_R": {"rotation": (0.10, -0.04, -0.25)},
                "wing_L_tip": {"rotation": (0.07, 0.02, 0.16)},
                "wing_R_tip": {"rotation": (0.07, -0.02, -0.16)},
            }),
            # Poised inspect / read beat before next cycle
            (21, {
                "chest": {"rotation": (0.020, 0.0, 0.0)},
                "head": {"rotation": (0.025, 0.0, 0.0)},
                "wing_L": {"rotation": (0.07, 0.03, 0.16)},
                "wing_R": {"rotation": (0.07, -0.03, -0.16)},
                "wing_L_tip": {"rotation": (0.05, 0.0, 0.10)},
                "wing_R_tip": {"rotation": (0.05, 0.0, -0.10)},
            }),
            (28, {
                "wing_L": {"rotation": (0.06, 0.03, 0.13)},
                "wing_R": {"rotation": (0.06, -0.03, -0.13)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.08)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.08)},
            }),
        ],
    )
    flap = create_action(
        armature,
        "Chicken_Flap",
        [
            (1, {}),
            (5, {
                # Mirror the shoulder lift away from the torso so the wings
                # open to the sides on the upstroke instead of clamping in.
                "wing_L": {"rotation": (0.08, 0.0, 1.05)},
                "wing_R": {"rotation": (0.08, 0.0, -1.05)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.58)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.58)},
            }),
            (9, {}),
            (13, {
                "wing_L": {"rotation": (0.08, 0.0, 1.05)},
                "wing_R": {"rotation": (0.08, 0.0, -1.05)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.58)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.58)},
            }),
            (17, {}),
        ],
    )
    panic = create_action(
        armature,
        "Chicken_Panic",
        [
            (1, {"head": {"rotation": (-0.10, -0.24, -0.08)}, "leg_L": {"rotation": (0.38, 0.0, 0.0)}, "leg_R": {"rotation": (-0.30, 0.0, 0.0)}}),
            (4, {
                "root": {"location": (0.0, 0.0, 0.055)},
                "head": {"rotation": (-0.18, 0.28, 0.10)},
                "wing_L": {"rotation": (0.10, 0.0, 1.05)}, "wing_R": {"rotation": (0.10, 0.0, -1.05)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.58)}, "wing_R_tip": {"rotation": (0.04, 0.0, -0.58)},
                "leg_L": {"rotation": (-0.38, 0.0, 0.0)}, "leg_R": {"rotation": (0.42, 0.0, 0.0)},
            }),
            (7, {"head": {"rotation": (-0.10, -0.30, -0.10)}, "leg_L": {"rotation": (0.42, 0.0, 0.0)}, "leg_R": {"rotation": (-0.38, 0.0, 0.0)}}),
            (10, {
                "root": {"location": (0.0, 0.0, 0.050)},
                "head": {"rotation": (-0.17, 0.30, 0.10)},
                "wing_L": {"rotation": (0.10, 0.0, 1.05)}, "wing_R": {"rotation": (0.10, 0.0, -1.05)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.58)}, "wing_R_tip": {"rotation": (0.04, 0.0, -0.58)},
                "leg_L": {"rotation": (-0.38, 0.0, 0.0)}, "leg_R": {"rotation": (0.42, 0.0, 0.0)},
            }),
            (14, {"head": {"rotation": (-0.08, -0.20, -0.06)}, "leg_L": {"rotation": (0.34, 0.0, 0.0)}, "leg_R": {"rotation": (-0.30, 0.0, 0.0)}}),
            (18, {}),
        ],
    )
    sit = create_action(
        armature,
        "Chicken_Sit",
        [
            (1, {
                "root": {"location": (0.0, 0.0, -0.110)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"rotation": (0.076, 0.0, 0.0)},
                "wing_L": {"rotation": (0.075, 0.03, 0.135)},
                "wing_R": {"rotation": (0.075, -0.03, -0.135)},
                "wing_L_tip": {"rotation": (0.048, 0.0, 0.088)},
                "wing_R_tip": {"rotation": (0.048, 0.0, -0.088)},
            }),
            (24, {
                "root": {"location": (0.0, 0.0, -0.107)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"location": (0.0, 0.0, 0.005), "rotation": (0.092, 0.012, -0.010), "scale": (1.012, 1.010, 1.016)},
                "head": {"rotation": (-0.018, 0.028, 0.014)},
                "wing_L": {"rotation": (0.092, 0.035, 0.168)},
                "wing_R": {"rotation": (0.092, -0.035, -0.168)},
                "wing_L_tip": {"rotation": (0.060, 0.0, 0.108)},
                "wing_R_tip": {"rotation": (0.060, 0.0, -0.108)},
            }),
            (48, {
                "root": {"location": (0.0, 0.0, -0.111)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"location": (0.0, 0.0, 0.002), "rotation": (0.082, -0.010, 0.008), "scale": (1.005, 1.004, 1.008)},
                "head": {"rotation": (0.012, -0.024, -0.012)},
                "wing_L": {"rotation": (0.082, 0.032, 0.148)},
                "wing_R": {"rotation": (0.082, -0.032, -0.148)},
                "wing_L_tip": {"rotation": (0.052, 0.0, 0.095)},
                "wing_R_tip": {"rotation": (0.052, 0.0, -0.095)},
            }),
            (72, {
                "root": {"location": (0.0, 0.0, -0.110)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"rotation": (0.076, 0.0, 0.0)},
                "wing_L": {"rotation": (0.075, 0.03, 0.135)},
                "wing_R": {"rotation": (0.075, -0.03, -0.135)},
                "wing_L_tip": {"rotation": (0.048, 0.0, 0.088)},
                "wing_R_tip": {"rotation": (0.048, 0.0, -0.088)},
            }),
        ],
    )
    lay = create_action(
        armature,
        "Chicken_Lay",
        [
            (1, {
                "root": {"location": (0.0, 0.0, -0.110)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"rotation": (0.08, 0.0, 0.0)},
                "wing_L": {"rotation": (0.08, 0.03, 0.14)},
                "wing_R": {"rotation": (0.08, -0.03, -0.14)},
            }),
            (8, {
                "root": {"location": (0.0, 0.025, -0.145), "scale": (1.025, 1.025, 0.955)},
                "chest": {"rotation": (0.12, 0.0, -0.035), "scale": (1.035, 1.035, 0.960)},
                "head": {"rotation": (-0.10, -0.10, 0.0)},
                "wing_L": {"rotation": (0.10, 0.0, 0.42)},
                "wing_R": {"rotation": (0.10, 0.0, -0.42)},
                "wing_L_tip": {"rotation": (0.06, 0.0, 0.26)},
                "wing_R_tip": {"rotation": (0.06, 0.0, -0.26)},
                "leg_L": {"rotation": (-1.15, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.15, 0.0, 0.0)},
            }),
            (15, {
                "root": {"location": (0.0, 0.050, -0.175), "scale": (1.045, 1.045, 0.920)},
                "chest": {"rotation": (0.16, 0.0, 0.040), "scale": (1.050, 1.050, 0.930)},
                "head": {"rotation": (-0.18, 0.12, -0.035)},
                "wing_L": {"rotation": (0.16, -0.05, 0.72)},
                "wing_R": {"rotation": (0.16, 0.05, -0.72)},
                "wing_L_tip": {"rotation": (0.10, 0.0, 0.44)},
                "wing_R_tip": {"rotation": (0.10, 0.0, -0.44)},
                "leg_L": {"rotation": (-1.20, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.20, 0.0, 0.0)},
            }),
            (22, {
                "root": {"location": (0.0, 0.020, -0.125), "scale": (0.985, 0.985, 1.035)},
                "chest": {"rotation": (0.05, 0.0, 0.0), "scale": (0.990, 0.990, 1.035)},
                "head": {"rotation": (0.10, 0.0, 0.0)},
                "wing_L": {"rotation": (-0.06, 0.06, 0.88)},
                "wing_R": {"rotation": (-0.06, -0.06, -0.88)},
                "wing_L_tip": {"rotation": (0.08, 0.0, 0.52)},
                "wing_R_tip": {"rotation": (0.08, 0.0, -0.52)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
            }),
            (29, {
                "root": {"location": (0.0, 0.008, -0.115)},
                "chest": {"rotation": (0.07, 0.0, 0.0)},
                "wing_L": {"rotation": (0.06, 0.0, 0.30)},
                "wing_R": {"rotation": (0.06, 0.0, -0.30)},
                "wing_L_tip": {"rotation": (0.04, 0.0, 0.18)},
                "wing_R_tip": {"rotation": (0.04, 0.0, -0.18)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
            }),
            (36, {
                "root": {"location": (0.0, 0.0, -0.110)},
                "leg_L": {"rotation": (-1.05, 0.0, 0.0)},
                "leg_R": {"rotation": (-1.05, 0.0, 0.0)},
                "chest": {"rotation": (0.08, 0.0, 0.0)},
                "wing_L": {"rotation": (0.08, 0.03, 0.14)},
                "wing_R": {"rotation": (0.08, -0.03, -0.14)},
            }),
        ],
    )
    armature.animation_data.action = idle
    bpy.context.scene.frame_set(1)
    clear_pose(armature)
    return {"idle": idle, "walk": walk, "peck": peck, "flap": flap, "panic": panic, "sit": sit, "lay": lay}


def connected_component_count(obj: bpy.types.Object) -> int:
    adjacency = [set() for _ in obj.data.vertices]
    for edge in obj.data.edges:
        a, b = edge.vertices
        adjacency[a].add(b)
        adjacency[b].add(a)
    remaining = set(range(len(obj.data.vertices)))
    components = 0
    while remaining:
        components += 1
        seed = remaining.pop()
        stack = [seed]
        while stack:
            current = stack.pop()
            for neighbor in adjacency[current]:
                if neighbor in remaining:
                    remaining.remove(neighbor)
                    stack.append(neighbor)
    return components


def validate_mesh(obj: bpy.types.Object, require_watertight: bool = True) -> tuple[int, int, int]:
    components = connected_component_count(obj)
    nonmanifold_edges = 0
    edge_face_count = [0] * len(obj.data.edges)
    edge_lookup = {tuple(sorted(edge.vertices)): edge.index for edge in obj.data.edges}
    for polygon in obj.data.polygons:
        vertices = list(polygon.vertices)
        for index, start in enumerate(vertices):
            end = vertices[(index + 1) % len(vertices)]
            edge_face_count[edge_lookup[tuple(sorted((start, end)))]] += 1
    nonmanifold_edges = sum(count != 2 for count in edge_face_count)
    triangles = triangle_count(obj)
    if components != 1:
        raise RuntimeError(f"{obj.name} has {components} disconnected components")
    if require_watertight and nonmanifold_edges:
        raise RuntimeError(f"{obj.name} has {nonmanifold_edges} non-manifold/boundary edges")
    return components, nonmanifold_edges, triangles


def parent_keep_local(child: bpy.types.Object, parent: bpy.types.Object) -> None:
    child.parent = parent
    child.matrix_parent_inverse = parent.matrix_world.inverted()


def parent_to_bone_keep_world(
    child: bpy.types.Object,
    armature: bpy.types.Object,
    bone_name: str,
) -> None:
    """Attach a rigid accessory to a deform bone without changing its pose."""
    world_transform = child.matrix_world.copy()
    child.parent = armature
    child.parent_type = "BONE"
    child.parent_bone = bone_name
    child.matrix_world = world_transform


def setup_preview(character_objects: list[bpy.types.Object], materials: dict[str, bpy.types.Material]) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 900
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW_PATH)
    scene.render.film_transparent = False
    scene.render.image_settings.color_mode = "RGBA"

    scene.world.use_nodes = True
    background = scene.world.node_tree.nodes.get("Background")
    background.inputs["Color"].default_value = (0.035, 0.045, 0.060, 1.0)
    background.inputs["Strength"].default_value = 0.42

    bpy.ops.mesh.primitive_plane_add(size=14.0, location=(0.0, 0.0, -0.005))
    ground = bpy.context.object
    ground.name = "PreviewGround"
    ground.data.materials.append(materials["ground"])

    camera_data = bpy.data.cameras.new("PreviewCameraData")
    camera = bpy.data.objects.new("PreviewCamera", camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = (2.75, -5.10, 2.30)
    camera.rotation_euler = (Vector((0.0, 0.0, 0.86)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera_data.lens = 62
    scene.camera = camera

    def area_light(name: str, energy: float, size: float, location: tuple[float, float, float], color: tuple[float, float, float]):
        data = bpy.data.lights.new(name + "Data", type="AREA")
        data.energy = energy
        data.shape = "DISK"
        data.size = size
        data.color = color
        light = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(light)
        light.location = location
        light.rotation_euler = (Vector((0.0, 0.0, 0.90)) - light.location).to_track_quat("-Z", "Y").to_euler()
        return light

    area_light("PreviewKey", 900.0, 4.0, (-3.0, -4.0, 5.0), (1.0, 0.78, 0.58))
    area_light("PreviewFill", 620.0, 3.0, (3.4, -1.5, 3.0), (0.55, 0.72, 1.0))
    area_light("PreviewRim", 800.0, 3.0, (1.2, 3.0, 4.2), (1.0, 0.46, 0.24))

    # Mark preview-only objects while keeping character selection independent.
    for obj in character_objects:
        obj.select_set(False)


def main() -> None:
    clean_scene()

    materials = {
        "feather": make_material("Feathers_Oat", (0.50, 0.245, 0.085, 1.0), 0.78),
        "breast": make_material("Feathers_Cream", (0.82, 0.600, 0.305, 1.0), 0.82),
        "wing": make_material("Feathers_Wing", (0.29, 0.105, 0.035, 1.0), 0.84),
        "wing_covert": make_material("Feathers_Wing_Covert", (0.46, 0.215, 0.075, 1.0), 0.78),
        "face": make_material("Feathers_Face", (0.70, 0.415, 0.175, 1.0), 0.80),
        "eye": make_material("Eyes_Glossy", (0.012, 0.010, 0.009, 1.0), 0.17),
        "eye_glint": make_material("Eyes_Catchlight", (1.0, 0.96, 0.82, 1.0), 0.20),
        "beak": make_material("Beak_and_Feet", (0.95, 0.440, 0.055, 1.0), 0.52),
        "beak_detail": make_material("Beak_Nostrils", (0.23, 0.095, 0.030, 1.0), 0.78),
        "claw": make_material("Claws_Keratin", (0.51, 0.32, 0.14, 1.0), 0.62),
        "comb": make_material("Comb_Barn_Red", (0.62, 0.055, 0.035, 1.0), 0.60),
        "tie": make_material("Corporate_Navy", (0.035, 0.180, 0.300, 1.0), 0.48),
        "tie_oxblood": make_material("Accessory_Cloth_Oxblood", (0.430, 0.075, 0.110, 1.0), 0.50),
        "knit": make_material("Accessory_Cloth_Knit", (0.315, 0.420, 0.455, 1.0), 0.88),
        "knit_trim": make_material("Accessory_Trim_Wool", (0.830, 0.755, 0.605, 1.0), 0.90),
        "leather": make_material("Accessory_Cloth_Leather", (0.285, 0.125, 0.060, 1.0), 0.64),
        "frame": make_material("Accessory_Frame_Graphite", (0.025, 0.040, 0.052, 1.0), 0.34, 0.10),
        "visor": make_material("Accessory_Visor_Green", (0.115, 0.310, 0.235, 1.0), 0.42),
        "headset_pad": make_material("Accessory_Headset_Pad", (0.055, 0.115, 0.145, 1.0), 0.62),
        "lanyard": make_material("Accessory_Lanyard_Mustard", (0.760, 0.420, 0.075, 1.0), 0.54),
        "badge": make_material("Accessory_Badge_Cream", (0.845, 0.825, 0.700, 1.0), 0.64),
        "badge_accent": make_material("Accessory_Badge_Ink", (0.035, 0.180, 0.300, 1.0), 0.48),
        "brass": make_material("Accessory_Brass", (0.610, 0.365, 0.080, 1.0), 0.30, 0.55),
        "ceramic": make_material("Accessory_Ceramic_Cream", (0.875, 0.825, 0.680, 1.0), 0.38),
        "pencil": make_material("Accessory_Pencil_Mustard", (0.890, 0.480, 0.055, 1.0), 0.55),
        "eraser": make_material("Accessory_Eraser_Rose", (0.760, 0.275, 0.255, 1.0), 0.68),
        "ground": make_material("Preview_Ground", (0.095, 0.110, 0.125, 1.0), 0.93),
    }

    root = create_empty("ChickenRig", size=0.12)
    body_pivot = create_empty("BodyPivot", root, size=0.11)
    head_pivot = create_empty("HeadPivot", body_pivot, (0.0, -0.105, 1.435), size=0.07)
    wing_left_pivot = create_empty("WingLeftPivot", body_pivot, (-0.295, 0.0, 0.875), size=0.07)
    wing_right_pivot = create_empty("WingRightPivot", body_pivot, (0.295, 0.0, 0.875), size=0.07)
    tail_feather_pivot = create_empty("TailFeatherPivot", body_pivot, (0.0, 0.330, 0.860), size=0.07)
    leg_left_pivot = create_empty("LegLeftPivot", body_pivot, (-0.170, 0.0, 0.320), size=0.065)
    leg_right_pivot = create_empty("LegRightPivot", body_pivot, (0.170, 0.0, 0.320), size=0.065)
    create_empty("FootLeftPivot", leg_left_pivot, (0.0, 0.0, -0.240), size=0.045)
    create_empty("FootRightPivot", leg_right_pivot, (0.0, 0.0, -0.240), size=0.045)

    body = create_body([materials["feather"], materials["breast"], materials["wing"], materials["face"]])
    tail_feathers = [join_parts(
        create_tail_fan(tail_feather_pivot, materials["wing"]),
        "TailFeatherFan",
    )]
    left_leg = create_leg("LegLeftMesh", materials["beak"], materials["claw"], mirrored=False)
    right_leg = create_leg("LegRightMesh", materials["beak"], materials["claw"], mirrored=True)
    left_leg.parent = leg_left_pivot
    right_leg.parent = leg_right_pivot
    left_leg.location = (0.0, 0.0, 0.0)
    right_leg.location = (0.0, 0.0, 0.0)

    eyes = []
    for side in (-1, 1):
        eye = ellipsoid(
            f"Eye_{side}",
            (0.112 * side, -0.388, 1.475),
            (0.044, 0.028, 0.051),
            segments=28,
            rings=18,
        )
        eye.data.materials.append(materials["eye"])
        for polygon in eye.data.polygons:
            polygon.use_smooth = True
        glint_main = ellipsoid(
            f"EyeGlintMain_{side}",
            (0.112 * side - 0.010, -0.415, 1.493),
            (0.0125, 0.006, 0.0145),
            segments=14,
            rings=8,
        )
        glint_main.data.materials.append(materials["eye_glint"])
        glint_sub = ellipsoid(
            f"EyeGlintSub_{side}",
            (0.112 * side + 0.011, -0.413, 1.458),
            (0.0065, 0.004, 0.0075),
            segments=12,
            rings=6,
        )
        glint_sub.data.materials.append(materials["eye_glint"])
        # One mesh per eye preserves the existing blink, surface-count, and head-bone contracts.
        eye = join_parts([eye, glint_main, glint_sub], f"Eye_{side}")
        eye_center = Vector((0.112 * side, -0.388, 1.475))
        for vertex in eye.data.vertices:
            vertex.co -= eye_center
        eye.location = eye_center
        eye.parent = body_pivot
        eyes.append(eye)

    beak, lower_beak = create_wedge_beak(materials["beak"], materials["beak_detail"])
    comb = create_comb(materials["comb"])
    wattles = create_wattles(materials["comb"])
    bow_tie = create_bow_tie(materials["tie"])
    for accent in (beak, lower_beak, comb, wattles, bow_tie):
        accent.parent = body_pivot

    accessory_sets = [
        create_round_glasses(materials["frame"]),
        create_square_glasses(materials["frame"]),
        create_accountant_visor(materials["visor"], materials["frame"]),
        create_headset(materials["frame"], materials["headset_pad"]),
        create_long_tie(materials["tie_oxblood"]),
        create_lanyard(materials["lanyard"], materials["badge"], materials["badge_accent"]),
        create_nameplate(materials["brass"], materials["badge_accent"]),
        create_golden_egg_pin(materials["brass"]),
        create_knit_scarf(materials["knit"], materials["knit_trim"]),
        create_sweater_vest(materials["knit"], materials["knit_trim"], body),
        create_newsboy_cap(materials["knit"], materials["knit_trim"]),
        create_cardigan_collar(materials["knit"], materials["knit_trim"]),
        create_reading_glasses_chain(materials["frame"], materials["brass"]),
        create_comb_pencil(materials["pencil"], materials["eraser"], materials["frame"]),
        create_pocket_protector(materials["badge"], materials["badge_accent"], materials["brass"]),
        create_earmuffs(materials["knit"], materials["knit_trim"]),
        create_neckerchief(materials["knit"], materials["knit_trim"]),
        create_satchel(materials["leather"], materials["knit_trim"], materials["brass"]),
        create_tea_mug_charm(materials["lanyard"], materials["ceramic"], materials["brass"]),
        create_sleep_mask(materials["knit"], materials["knit_trim"]),
        create_quilted_capelet(materials["knit"], materials["knit_trim"]),
        create_leg_watch(materials["leather"], materials["frame"], materials["brass"]),
    ]
    accessory_sets = [consolidate_accessory_group(objects) for objects in accessory_sets]
    accessory_roots = [objects[0] for objects in accessory_sets]
    accessory_objects = [obj for objects in accessory_sets for obj in objects]

    # The fuller breast/ruff intentionally projects farther forward. Keep all
    # lower accessories resting on top of that new silhouette rather than
    # becoming embedded in it; head accessories and raycast-fitted vests retain exact fit.
    bow_tie.location.y -= 0.075
    for accessory_root in accessory_roots:
        if (
            accessory_root.name.startswith(("AccessoryNeck_", "AccessoryBody_", "AccessoryBadge_"))
            and accessory_root.name != "AccessoryBody_SweaterVest"
        ):
            accessory_root.location.y -= 0.075

    # Interaction sockets are cheap compatibility points for future data-driven
    # chair, keyboard, peck-target, ground-contact, and egg alignment.
    sockets = [
        create_empty("ChairSocket", body_pivot, (0.0, 0.245, 0.460), "SPHERE", 0.045),
        create_empty("BeakTarget", body_pivot, (0.0, -0.575, 1.350), "SPHERE", 0.035),
        # The actual neck-root bite point.  This socket follows the head bone
        # so gameplay can align it exactly with a predator jaw socket.
        create_empty("NeckGripSocket", body_pivot, (0.0, -0.145, 1.205), "SPHERE", 0.035),
        create_empty("KeyboardTarget", body_pivot, (0.0, -0.500, 0.790), "CUBE", 0.035),
        create_empty("FootGround_L", leg_left_pivot, (0.0, -0.170, -0.285), "SPHERE", 0.025),
        create_empty("FootGround_R", leg_right_pivot, (0.0, -0.170, -0.285), "SPHERE", 0.025),
        create_empty("EggSocket", body_pivot, (0.0, 0.280, 0.320), "SPHERE", 0.035),
    ]

    armature = create_armature(body_pivot)
    body.parent = armature
    skin_body(body, armature)
    articulated_wing_left = create_articulated_wing(-1, materials["wing_covert"], materials["wing"])
    articulated_wing_right = create_articulated_wing(1, materials["wing_covert"], materials["wing"])
    wing_pivot_left = create_wing_pivot(-1, materials["wing"])
    wing_pivot_right = create_wing_pivot(1, materials["wing"])
    for wing, side in ((articulated_wing_left, -1), (articulated_wing_right, 1)):
        wing.parent = armature
        skin_articulated_wing(wing, armature, side)
    for pivot in (wing_pivot_left, wing_pivot_right):
        parent_to_bone_keep_world(pivot, armature, "chest")

    # The feather shell deforms with the armature, so every rigid facial piece
    # must follow the same head bone. Parenting them only to BodyPivot makes
    # the skinned face move underneath stationary eyes/beak/comb while pecking.
    for facial_part in (*eyes, beak, lower_beak, comb, wattles):
        parent_to_bone_keep_world(facial_part, armature, "head")
    parent_to_bone_keep_world(bow_tie, armature, "chest")
    for accessory_root in accessory_roots:
        if accessory_root.name.startswith("AccessoryHead_"):
            parent_to_bone_keep_world(accessory_root, armature, "head")
        elif accessory_root.name.startswith("AccessoryComb_"):
            world_transform = accessory_root.matrix_world.copy()
            accessory_root.parent = comb
            accessory_root.matrix_world = world_transform
        elif accessory_root.name.startswith("AccessoryLeg_"):
            parent_to_bone_keep_world(accessory_root, armature, "leg_L")
        else:
            parent_to_bone_keep_world(accessory_root, armature, "chest")
    for socket in sockets:
        if socket.name in {"BeakTarget", "NeckGripSocket"}:
            parent_to_bone_keep_world(socket, armature, "head")
        elif socket.name == "KeyboardTarget":
            parent_to_bone_keep_world(socket, armature, "chest")

    actions = create_actions(armature)

    body_validation = validate_mesh(body)
    left_validation = validate_mesh(left_leg)
    right_validation = validate_mesh(right_leg)
    base_triangles = sum(
        triangle_count(obj)
        for obj in (body, articulated_wing_left, articulated_wing_right, wing_pivot_left, wing_pivot_right, *tail_feathers, left_leg, right_leg, *eyes, beak, lower_beak, comb, wattles, bow_tie)
    )
    accessory_triangles = {
        objects[0].name: sum(triangle_count(obj) for obj in objects[1:] if obj.type == "MESH")
        for objects in accessory_sets
    }
    def accessory_max(prefix: str) -> int:
        candidates = [triangles for name, triangles in accessory_triangles.items() if name.startswith(prefix)]
        return max(candidates) if candidates else 0

    # The runtime profiles allow one item per compatibility slot. Budget the
    # most detailed legal silhouette rather than the sum of every hidden mesh.
    maximum_visible_triangles = (
        base_triangles
        - triangle_count(bow_tie)
        + accessory_max("AccessoryHead_")
        + max(triangle_count(bow_tie), accessory_max("AccessoryNeck_"))
        + accessory_max("AccessoryBody_")
        + accessory_max("AccessoryBadge_")
        + accessory_max("AccessoryComb_")
        + accessory_max("AccessoryLeg_")
    )
    exported_triangles = base_triangles + sum(accessory_triangles.values())
    # Layered sculpted feathers and softly beveled knit/leather details stay
    # within a responsive office-flock budget even in the richest legal profile.
    if maximum_visible_triangles > 35000:
        raise RuntimeError(f"Visible character triangle budget exceeded: {maximum_visible_triangles}")

    character_objects = [
        root,
        body_pivot,
        head_pivot,
        wing_left_pivot,
        wing_right_pivot,
        tail_feather_pivot,
        leg_left_pivot,
        leg_right_pivot,
        *[obj for obj in bpy.data.objects if obj.name in {"FootLeftPivot", "FootRightPivot"}],
        body,
        articulated_wing_left,
        articulated_wing_right,
        wing_pivot_left,
        wing_pivot_right,
        *tail_feathers,
        left_leg,
        right_leg,
        *eyes,
        beak,
        lower_beak,
        comb,
        wattles,
        bow_tie,
        *accessory_objects,
        *sockets,
        armature,
    ]

    setup_preview(character_objects, materials)
    SOURCE_PATH.parent.mkdir(parents=True, exist_ok=True)
    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    PREVIEW_PATH.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_PATH))

    bpy.ops.object.select_all(action="DESELECT")
    for obj in character_objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    color_options = {}
    export_properties = bpy.ops.export_scene.gltf.get_rna_type().properties
    if "export_vertex_color" in export_properties:
        color_options["export_vertex_color"] = "ACTIVE"
    if "export_all_vertex_colors" in export_properties:
        color_options["export_all_vertex_colors"] = True
    bpy.ops.export_scene.gltf(
        filepath=str(MODEL_PATH),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_skins=True,
        export_morph=False,
        **color_options,
    )

    if "--export-only" in sys.argv:
        print(f"CHICKEN_BUILD_COMPLETE body={body_validation} maximum_visible_triangles={maximum_visible_triangles} actions={list(actions)}")
        return

    # The runtime exposes no more than one head and one lower-body accessory.
    # Preview a representative actuary look without hiding anything from glTF.
    preview_accessories = {"AccessoryHead_RoundGlasses", "AccessoryNeck_LongTie"}
    bow_tie.hide_render = True
    for objects in accessory_sets:
        visible_in_preview = objects[0].name in preview_accessories
        for obj in objects[1:]:
            obj.hide_render = not visible_in_preview

    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.scene.render.filepath = str(PREVIEW_PATH)
    bpy.ops.render.render(write_still=True)

    # Render the maximum peck pose as an attachment regression image. Facial
    # pieces are rigidly bone-parented, so this catches any future hierarchy
    # change that would leave them behind while the feather head deforms.
    armature.animation_data.action = actions["peck"]
    bpy.context.scene.frame_set(12)
    bpy.context.scene.render.filepath = str(PECK_PREVIEW_PATH)
    bpy.ops.render.render(write_still=True)

    # Keep a close-up regression render for each live roster combination.  The
    # in-game isometric camera intentionally reads these mainly as silhouettes,
    # so these images catch clipping and floating before export handoff.
    showcase_profiles = [
        ("mabel_round_tie", {"AccessoryHead_RoundGlasses", "AccessoryNeck_LongTie"}),
        ("pip_headset_nameplate", {"AccessoryHead_Headset", "AccessoryBadge_Nameplate"}),
        ("henrietta_square_bow", {"AccessoryHead_SquareGlasses", "BowTie"}),
        ("dot_visor_lanyard", {"AccessoryHead_AccountantVisor", "AccessoryNeck_Lanyard"}),
        ("agnes_round_golden_pin", {"AccessoryHead_RoundGlasses", "AccessoryBadge_GoldenEgg"}),
        ("beatrice_visor_nameplate", {"AccessoryHead_AccountantVisor", "AccessoryBadge_Nameplate"}),
        ("cozy_librarian", {"AccessoryHead_NewsboyCap", "AccessoryNeck_KnitScarf", "AccessoryBody_PocketProtector", "AccessoryLeg_Watch"}),
        ("soft_accountant", {"AccessoryHead_ReadingGlassesChain", "AccessoryNeck_CardiganCollar", "AccessoryBadge_GoldenEgg"}),
        ("cozy_coder", {"AccessoryHead_Earmuffs", "AccessoryBody_SweaterVest", "AccessoryComb_Pencil"}),
        ("tea_runner", {"AccessoryHead_RoundGlasses", "AccessoryNeck_KnitScarf", "AccessoryBody_TeaMugCharm"}),
        ("messenger", {"AccessoryHead_AccountantVisor", "AccessoryNeck_Neckerchief", "AccessoryBody_Satchel", "AccessoryLeg_Watch"}),
        ("sleepy_clerk", {"AccessoryHead_SleepMask", "AccessoryBody_QuiltedCapelet"}),
    ]
    ACCESSORY_PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    armature.animation_data.action = actions["idle"]
    bpy.context.scene.frame_set(1)
    for profile_name, visible_accessories in showcase_profiles:
        bow_tie.hide_render = "BowTie" not in visible_accessories
        for objects in accessory_sets:
            visible_in_profile = objects[0].name in visible_accessories
            for obj in objects[1:]:
                obj.hide_render = not visible_in_profile
        bpy.context.scene.render.filepath = str(ACCESSORY_PREVIEW_DIR / f"{profile_name}.png")
        bpy.ops.render.render(write_still=True)

    print("CHICKEN_BUILD_COMPLETE")
    print(f"source={SOURCE_PATH}")
    print(f"model={MODEL_PATH}")
    print(f"preview={PREVIEW_PATH}")
    print(f"peck_preview={PECK_PREVIEW_PATH}")
    print(f"accessory_previews={ACCESSORY_PREVIEW_DIR}")
    print(f"body_components={body_validation[0]} body_nonmanifold={body_validation[1]} body_triangles={body_validation[2]}")
    print(f"left_leg_components={left_validation[0]} left_leg_nonmanifold={left_validation[1]} left_leg_triangles={left_validation[2]}")
    print(f"right_leg_components={right_validation[0]} right_leg_nonmanifold={right_validation[1]} right_leg_triangles={right_validation[2]}")
    print(f"exported_triangles={exported_triangles}")
    print(f"maximum_visible_triangles={maximum_visible_triangles}")
    print("accessory_triangles=" + ",".join(f"{name}:{triangles}" for name, triangles in accessory_triangles.items()))
    print("bones=" + ",".join(armature.data.bones.keys()))
    print("actions=" + ",".join(action.name for action in actions.values()))


if __name__ == "__main__":
    main()
