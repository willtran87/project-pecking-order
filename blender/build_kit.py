"""Models everything in Pecking Order and exports it for three.js.

    npm run models              build kit.glb and pecking-order.blend
    npm run models -- --preview also render contact sheets

The models themselves are next door: hens.py, farmer.py (and his truck),
office.py, later.py, building.py and street.py, out of the shapes in shapes.py and the
colours in palette.py.

Object names are the contract with src/scene/kit.ts. An object's location is
its pivot: the game reads it, so moving a hip or a neck in a model moves it in the game.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

from building import building, lobby  # noqa: E402
from farmer import EYE as HIS_EYE, farmer, truck  # noqa: E402
from hens import EYE, EYE_OUT, accessories, hen, rooster  # noqa: E402
from later import later  # noqa: E402
from palette import FARMER  # noqa: E402
from office import cabinet, coffee, cooler, copier, golden_nest, honours_wall, mainframe, manager, phone, poster, table, workstation  # noqa: E402
from shapes import make_materials, settle  # noqa: E402
from street import street  # noqa: E402

HEN = ["hen_body", "hen_head", "hen_face", "hen_jaw", "hen_comb", "hen_wing_l", "hen_wing_r", "hen_leg_l", "hen_leg_r"]
MAN = ["farmer_body", "farmer_trim", "farmer_head", "farmer_brow_l", "farmer_brow_r", "farmer_tache", "farmer_arm_l", "farmer_arm_r", "farmer_leg_l", "farmer_leg_r"]
# What stands together is shaded together. Everything else is on its own.
TOGETHER = [
    HEN, ["rooster_tail", "hen_body"], ["rooster_cape", "hen_head"], MAN,
    ["desk", "monitor", "screen", "chair", "nest", "partition", "partition_trim"],
    ["asset_phone", "phone_base", "phone_handset"], ["asset_mainframe", "mainframe_lights"],
    ["asset_switchboard", "switchboard_lights"],
]
# Not these: a flat wall has nothing but corners to be dark in, and an eye should shine.
UNSHADED = {"wall", "wall_window", "wall_feature", "elevator", "post", "clock", "hen_eye", "hen_lid", "farmer_eye", "farmer_lid", "egg", "screen", "truck_lights"}


def eyes(name, at, size, out, shut):
    """One eye and one lid are modelled. The game sets out two of each, and so does this."""
    return [(f"{name}_{part}", (side * at[0] * size, at[1] * size, at[2] * size), (-math.radians(tip), 0, side * math.radians(out)))
            for side in (1, -1) for part, tip in (("eye", 0), ("lid", shut))]


def sheet(path, names, spacing, camera, target, scale, size=(1600, 900)):
    """Lay the named objects out in a row and render them."""
    scene = bpy.context.scene
    show = []
    for i, group in enumerate(names):
        for name in group:
            name, at, rot = name if isinstance(name, tuple) else (name, None, None)
            src = bpy.data.objects[name]
            dup = src.copy()
            dup.location = src.location.copy() if at is None else Vector(at)
            if rot:
                dup.rotation_euler = rot
            dup.location.x += (i - (len(names) - 1) / 2) * spacing
            scene.collection.objects.link(dup)
            show.append(dup)
    hidden = [o for o in scene.objects if o.type == "MESH" and o not in show and o.name != "ground"]
    for o in hidden:
        o.hide_render = True
    cam = bpy.data.objects["cam"]
    cam.location = camera
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in hidden:
        o.hide_render = False
    for o in show:
        bpy.data.objects.remove(o, do_unlink=True)


def preview(out):
    scene = bpy.context.scene
    engines = bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items.keys()
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    scene.world = bpy.data.worlds.new("sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.68, 1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.data.color = (1, 0.93, 0.82)
    sun.rotation_euler = (math.radians(48), math.radians(12), math.radians(50))
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=200)
    ground = bpy.context.object
    ground.name = "ground"
    grey = bpy.data.materials.new("ground")
    grey.use_nodes = True
    grey.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.30, 0.33, 0.24, 1)
    ground.data.materials.append(grey)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.view_settings.view_transform = "Standard"

    body = [*HEN, *eyes("hen", EYE, 1, EYE_OUT, 168)]
    sheet(os.path.join(out, "flock.png"), [
        body + ["acc_lanyard"], body + ["acc_visor"], body + ["acc_glasses"], body + ["acc_headset"],
        body + ["acc_tie"], body + ["acc_tophat"], body + ["acc_tie", "rooster_tail", "rooster_cape", "acc_clipboard"],
    ], 1.25, (6, -9, 5.0), (0, 0, 0.55), 8.6, (1800, 620))
    hatted = [n for n in body if n != "hen_comb"]
    sheet(os.path.join(out, "flock2.png"), [
        hatted + ["acc_bowler", "acc_pearls"], hatted + ["acc_tophat", "acc_stole"], hatted + ["acc_stovepipe", "acc_chain"],
        body + ["acc_chain", "acc_glasses", "acc_wingback"], hatted + ["acc_strawhat"], ["visitor_chair"], ["manager_plate"], ["manager_bell"], ["desk_phone"],
    ], 1.3, (6, -9, 5.0), (0, 0, 0.55), 11.4, (1800, 560))
    sheet(os.path.join(out, "desks.png"), [
        ["desk", "monitor", "screen", "chair", "nest", "partition", "partition_trim"],
        ["belongings"], ["files"], ["phone_base", "phone_handset"], ["hopper", "tube_outlet"], ["plant"], ["lamp"], ["sign"], ["tube_intake"], ["tube_joint"],
    ], 2.6, (12, -14, 11), (0, 0, 1.0), 19, (1800, 800))
    sheet(os.path.join(out, "assets.png"), [
        ["asset_coffee"], ["asset_cooler"], ["asset_poster"], ["asset_copier"], ["asset_phone", "phone_base", "phone_handset"],
    ], 2.9, (9, -14, 9), (0, 0, 0.8), 13.5, (1800, 760))
    sheet(os.path.join(out, "assets2.png"), [
        ["asset_cabinet"], ["asset_table"], ["asset_nest"], ["asset_mainframe", "mainframe_lights"], ["asset_wall"],
    ], 3.2, (9, -14, 9), (0, 0, 0.8), 15, (1800, 760))
    sheet(os.path.join(out, "later.png"), [
        ["asset_speakers"], ["asset_parking"], ["asset_switchboard", "switchboard_lights"], ["asset_tennis"], ["asset_noise"], ["asset_vending"],
    ], 3.2, (9, -14, 9), (0, 0, 0.9), 18, (1900, 760))
    sheet(os.path.join(out, "later2.png"), [
        ["asset_polisher", "polisher_machine"], ["polisher_machine"], ["asset_ticker"], ["asset_statue"], ["asset_green"],
    ], 2.6, (6, -14, 9), (0, 0, 0.6), 14.5, (1900, 760))
    sheet(os.path.join(out, "later3.png"), [["asset_wallboard"]], 2.6, (3, -14, 5), (0, 0, 3), 6, (900, 400))
    man = [*MAN, *eyes("farmer", HIS_EYE, FARMER, 0, 118)]
    sheet(os.path.join(out, "street.png"), [
        ["truck", "truck_lights"], man, ["car"], ["tree"], ["planter"], ["streetlamp"], ["rooftop"],
    ], 4.4, (13, -16, 11), (0, 0, 2.4), 28, (1800, 860))
    sheet(os.path.join(out, "walls.png"), [
        ["wall"], ["wall_window"], ["wall_feature"], ["elevator"], ["post"],
    ], 3.1, (5, -16, 5), (0, 0, 1.8), 15, (1800, 700))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make_materials()
    hen()
    rooster()
    accessories()
    workstation()
    for build in (coffee, cooler, poster, copier, phone, cabinet, table, manager, golden_nest, mainframe, honours_wall):
        build()
    later()
    building()
    lobby()
    truck()
    farmer()
    street()

    grouped = {name for names in TOGETHER for name in names}
    settle(TOGETHER + [[o.name] for o in bpy.context.scene.objects if o.name not in grouped | UNSHADED])

    graph = bpy.context.evaluated_depsgraph_get()
    total = 0
    for obj in sorted(bpy.context.scene.objects, key=lambda o: o.name):
        mesh = obj.evaluated_get(graph).data
        tris = len(mesh.loop_triangles)
        total += tris
        print(f"KIT {obj.name:20s} {tris:6d}")
    print(f"KIT {'total':20s} {total:6d}")

    bpy.ops.export_scene.gltf(
        filepath=os.path.join(ROOT, "public", "models", "kit.glb"),
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=False,
        export_vertex_color="MATERIAL",
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )

    # A tidy file to open by hand: everything spread out on a grid.
    if "--preview" in args:
        out = args[args.index("--preview") + 1]
        os.makedirs(out, exist_ok=True)
        preview(out)
    else:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "pecking-order.blend"), compress=True)


main()
