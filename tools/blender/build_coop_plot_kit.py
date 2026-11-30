"""Deterministically build the Coop Plot & Desk Lamp 3D kit (glTF).

Exports `assets/models/coop_plot_kit.glb` containing:
  - PlotTimberFrame    (4.26m x 4.16m chamfered mitered border + corner brass medallions)
  - BlueprintPlotProps (rolled blueprints, timber roost crate, brass survey stakes for next square)
  - BankerDeskLamp     (classic curved brass banker's task lamp + glowing emerald/amber shade)
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy

PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_PATH = PROJECT_ROOT / "assets" / "models" / "coop_plot_kit.glb"


def clean_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in (bpy.data.meshes, bpy.data.materials):
        for item in list(collection):
            if item.users == 0:
                collection.remove(item)


def make_mat(name: str, color: tuple[float, float, float, float], roughness: float, metallic: float = 0.0, emission: float = 0.0) -> bpy.types.Material:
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


def beveled_box(name: str, loc: tuple[float, float, float], dims: tuple[float, float, float], mat: bpy.types.Material, bevel: float = 0.008, rot: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.object
    obj.name = name
    obj.scale = dims
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = bevel
    mod.segments = 2
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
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


def build_plot_frame(oak: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    # Blender X = Godot X (4.26m), Blender Y = -Godot Z (4.16m), Blender Z = Godot Y (up).
    w, d, t, h = 4.26, 4.16, 0.13, 0.036
    parts = [
        beveled_box("FrameNorth", (0.0, d * 0.5 - t * 0.5, h * 0.5), (w - t * 1.6, t, h), oak, 0.010),
        beveled_box("FrameSouth", (0.0, -d * 0.5 + t * 0.5, h * 0.5), (w - t * 1.6, t, h), oak, 0.010),
        beveled_box("FrameWest", (-w * 0.5 + t * 0.5, 0.0, h * 0.5), (t, d - t * 1.6, h), oak, 0.010),
        beveled_box("FrameEast", (w * 0.5 - t * 0.5, 0.0, h * 0.5), (t, d - t * 1.6, h), oak, 0.010),
    ]
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            cx, cy = sx * (w * 0.5 - t * 0.5), sy * (d * 0.5 - t * 0.5)
            bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.115, depth=h + 0.012, location=(cx, cy, (h + 0.012) * 0.5), rotation=(0.0, 0.0, math.pi / 8.0))
            medallion = bpy.context.object
            medallion.data.materials.append(brass)
            parts.append(medallion)
    return join_into(parts, "PlotTimberFrame")


def build_blueprint_props(pine: bpy.types.Material, blueprint: bpy.types.Material, parchment: bpy.types.Material, brass: bpy.types.Material) -> bpy.types.Object:
    # Neat coop-construction kit placed in the upper-left corner of the next unlockable square
    # so the center label stays 100% legible while giving the plot real 3D storytelling!
    parts = [
        # Slatted timber roost kit crate
        beveled_box("CrateBody", (-1.32, 1.18, 0.24), (0.76, 0.58, 0.46), pine, 0.014, (0.0, 0.0, 0.22)),
        beveled_box("CrateBandA", (-1.32, 1.18, 0.24), (0.79, 0.12, 0.49), brass, 0.006, (0.0, 0.0, 0.22)),
        # Open architectural blueprint sheet + rolled parchment tubes on top
        beveled_box("BlueprintSheet", (1.18, -1.12, 0.035), (0.96, 0.68, 0.018), blueprint, 0.004, (0.0, 0.0, -0.18)),
        beveled_box("BlueprintBorder", (1.18, -1.12, 0.045), (0.84, 0.56, 0.006), parchment, 0.002, (0.0, 0.0, -0.18)),
    ]
    for i, off in enumerate(((0.95, -1.36, 0.085), (1.03, -1.30, 0.145))):
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.052, depth=0.68, location=off, rotation=(0.0, math.pi / 2.0, -0.18 + i * 0.12))
        roll = bpy.context.object
        roll.data.materials.append(parchment)
        parts.append(roll)
    # Four low corner brass survey pegs
    for sx in (-1.82, 1.82):
        for sy in (-1.76, 1.76):
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.036, depth=0.22, location=(sx, sy, 0.11))
            peg = bpy.context.object
            peg.data.materials.append(brass)
            parts.append(peg)
    return join_into(parts, "BlueprintPlotProps")


def build_banker_lamp(brass: bpy.types.Material, emerald_shade: bpy.types.Material, warm_bulb: bpy.types.Material) -> bpy.types.Object:
    parts: list[bpy.types.Object] = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.115, depth=0.032, location=(0.0, 0.0, 0.016))
    base = bpy.context.object
    base.data.materials.append(brass)
    parts.append(base)
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.018, depth=0.32, location=(0.0, 0.03, 0.17), rotation=(-0.14, 0.0, 0.0))
    stem = bpy.context.object
    stem.data.materials.append(brass)
    parts.append(stem)
    parts.append(beveled_box("LampShade", (0.0, -0.02, 0.33), (0.24, 0.14, 0.085), emerald_shade, 0.022, (0.22, 0.0, 0.0)))
    parts.append(beveled_box("LampBulbGlow", (0.0, -0.02, 0.295), (0.18, 0.09, 0.028), warm_bulb, 0.008, (0.22, 0.0, 0.0)))
    return join_into(parts, "BankerDeskLamp")


def main() -> None:
    clean_scene()
    oak = make_mat("Plot_WarmOak", (0.380, 0.245, 0.135, 1.0), 0.64, 0.0)
    brass = make_mat("Plot_Brass", (0.760, 0.555, 0.195, 1.0), 0.30, 0.65)
    pine = make_mat("Plot_CratePine", (0.580, 0.405, 0.215, 1.0), 0.72, 0.0)
    blueprint = make_mat("Plot_BlueprintBlue", (0.115, 0.305, 0.465, 1.0), 0.78, 0.0)
    parchment = make_mat("Plot_Parchment", (0.915, 0.865, 0.735, 1.0), 0.84, 0.0)
    emerald = make_mat("Lamp_EmeraldGlass", (0.085, 0.365, 0.245, 1.0), 0.28, 0.08, emission=0.35)
    bulb = make_mat("Lamp_WarmGlow", (1.0, 0.86, 0.52, 1.0), 0.22, 0.0, emission=1.65)

    root = bpy.data.objects.new("CoopPlotKit", None)
    bpy.context.collection.objects.link(root)
    for child in (
        build_plot_frame(oak, brass),
        build_blueprint_props(pine, blueprint, parchment, brass),
        build_banker_lamp(brass, emerald, bulb),
    ):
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
    print(f"COOP_PLOT_KIT_BUILD_COMPLETE path={MODEL_PATH}")


if __name__ == "__main__":
    main()
