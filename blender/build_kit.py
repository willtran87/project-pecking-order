"""Models everything in Pecking Order and exports it for three.js.

    npm run models              build kit.glb and pecking-order.blend
    npm run models -- --preview also render contact sheets

Object names are the contract with src/scene/kit.ts. An object's location is
its pivot: the game reads it, so moving a hip or a neck here moves it there.
"""

import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

from shapes import Shape, make_materials  # noqa: E402

# 1970s farm bureaucracy: avocado, harvest gold, barn red, ink, oat.
OAT = "#EADDBE"
BONE = "#F7F0DE"
AVOCADO = "#76823F"
AVOCADO_DARK = "#505A2B"
GOLD = "#E9A92F"
YOLK = "#F7B921"
BARN = "#A9382B"
BARN_DARK = "#7C261F"
INK = "#26323D"
INK_SOFT = "#435261"
STEEL = "#A9B2B4"
STEEL_DARK = "#737E82"
WOOD = "#B27A46"
WOOD_DARK = "#7B5130"
WOOD_PALE = "#D2A56C"
STRAW = "#E2BD62"
STRAW_DARK = "#BE9340"
LEAF = "#5C8A3C"
LEAF_DARK = "#3F6A30"
RED = "#D8402F"
BEAK = "#F09A2A"
WHITE = "#FFFFFF"
BLACK = "#14181C"
RUBBER = "#2A2C30"
SKIN = "#DDA077"
DENIM = "#3F5E86"
DENIM_DARK = "#2F4768"


# ---------------------------------------------------------------- the flock

def feather(co):
    """Pale breast, darker back and tail. Multiplied by each hen's colour."""
    k = 0.90 - 0.20 * max(0.0, min(1.0, (co.y - 0.05) / 0.45))
    k += 0.10 * max(0.0, min(1.0, (-co.y - 0.10) / 0.25))
    k -= 0.10 * max(0.0, min(1.0, (0.28 - co.z) / 0.2))
    return k


NECK = (0, -0.13, 0.60)


def hen():
    Shape("hen_body").blob([
        (0.30, (0, 0.03, 0.42), (1.02, 1.18, 0.95)),
        (0.25, (0, -0.14, 0.43), (1.05, 0.95, 1.05)),
        (0.19, (0, -0.13, 0.61), (0.95, 0.9, 1.0)),
        (0.16, (0, 0.27, 0.53), (0.78, 1.10, 0.85), (30, 0, 0)),
        # a fan of three tail feathers, narrow side to side
        (0.085, (0, 0.41, 0.70), (0.50, 0.85, 1.75), (-28, 0, 0)),
        (0.085, (0, 0.47, 0.62), (0.46, 0.85, 1.75), (-52, 0, 0)),
        (0.075, (0, 0.48, 0.53), (0.42, 0.80, 1.60), (-76, 0, 0)),
    ], WHITE, voxel=0.028, tris=1000, shade=feather).done(hard=False)

    Shape("hen_head", NECK).blob([
        (0.17, (0, -0.13, 0.60), (0.95, 0.9, 1.0)),
        (0.15, (0, -0.16, 0.74), (0.92, 0.92, 1.0)),
        (0.175, (0, -0.19, 0.89), (1.0, 1.0, 0.98)),
    ], WHITE, voxel=0.026, tris=560, shade=lambda co: 0.98).done(hard=False)

    face = Shape("hen_face", NECK)
    face.cyl(0.062, 0.15, (0, -0.405, 0.875), BEAK, r2=0.008, seg=10, bevel=0, rot=(96, 0, 0), slot="gloss")
    face.ball(0.045, (0, -0.36, 0.845), "#D97F1C", scale=(1.0, 1.3, 0.5), seg=10, slot="gloss")
    for s in (-1, 1):
        face.ball(0.036, (s * 0.098, -0.325, 0.925), BLACK, scale=(0.75, 0.75, 1.15), seg=10, slot="gloss")
        face.ball(0.0115, (s * 0.098 + 0.012, -0.352, 0.945), WHITE, seg=6, slot="gloss")
        face.ball(0.040, (s * 0.035, -0.345, 0.775), RED, scale=(0.7, 0.6, 1.35), seg=10)
    face.done(hard=False)

    comb = Shape("hen_comb", (0, -0.19, 1.03))
    for y, z, r in ((-0.29, 1.045, 0.045), (-0.22, 1.085, 0.058), (-0.14, 1.08, 0.054), (-0.075, 1.045, 0.042)):
        comb.ball(r, (0, y, z), RED, scale=(0.55, 0.85, 1.3), seg=10)
    comb.ball(0.06, (0, -0.18, 1.02), RED, scale=(0.5, 2.0, 0.8), seg=10)
    comb.done(hard=False)

    for side, s in (("l", 1), ("r", -1)):
        wing = Shape(f"hen_wing_{side}", (s * 0.25, -0.10, 0.54))
        wing.blob([
            (0.15, (s * 0.29, -0.03, 0.47), (0.38, 1.0, 0.95), (15, 0, 0)),
            (0.12, (s * 0.31, 0.10, 0.44), (0.34, 1.15, 0.75), (22, 0, 0)),
            (0.075, (s * 0.31, 0.23, 0.47), (0.34, 1.25, 0.55), (28, 0, 0)),
            (0.070, (s * 0.31, 0.20, 0.39), (0.34, 1.25, 0.55), (22, 0, 0)),
        ], WHITE, voxel=0.024, tris=300, smooth=4, shade=lambda co: 0.80 - 0.25 * max(0, co.y)).done(hard=False)

        leg = Shape(f"hen_leg_{side}", (s * 0.12, 0.02, 0.24))
        leg.cyl(0.026, 0.22, (s * 0.12, 0.02, 0.13), BEAK, seg=8, bevel=0)
        for a in (-32, 0, 32):
            r = math.radians(a)
            leg.tube([(s * 0.12, 0.02, 0.028), (s * 0.12 + math.sin(r) * 0.075, 0.02 - math.cos(r) * 0.075, 0.026),
                      (s * 0.12 + math.sin(r) * 0.135, 0.02 - math.cos(r) * 0.135, 0.012)], [0.024, 0.020, 0.010], BEAK, sides=6)
        leg.tube([(s * 0.12, 0.02, 0.028), (s * 0.12, 0.09, 0.014)], [0.022, 0.010], BEAK, sides=6)
        leg.done(hard=False)

    tail = Shape("rooster_tail")
    colors = ("#1F5A4C", "#17423F", "#2B6E50", "#123236", "#1F5A4C")
    for i, x in enumerate((-0.13, -0.065, 0, 0.065, 0.13)):
        lift = 0.34 - abs(x) * 1.0
        tail.tube([(x * 0.4, 0.30, 0.60), (x * 0.8, 0.44, 0.80 + lift * 0.45), (x * 1.2, 0.62, 0.90 + lift * 0.72),
                   (x * 1.5, 0.79, 0.82 + lift * 0.62), (x * 1.7, 0.90, 0.63 + lift * 0.45)],
                  [0.035, 0.070, 0.072, 0.052, 0.010], colors[i], sides=8, flat=0.55)
    tail.done(hard=False)


def accessories():
    a = Shape("acc_lanyard")
    a.tube([(0.13, -0.20, 0.70), (0.09, -0.35, 0.56), (0.0, -0.405, 0.44)], 0.014, RED, sides=6)
    a.tube([(-0.13, -0.20, 0.70), (-0.09, -0.35, 0.56), (0.0, -0.405, 0.44)], 0.014, RED, sides=6)
    a.box((0.13, 0.016, 0.16), (0, -0.408, 0.36), WHITE, bevel=0.01, rot=(-8, 0, 0))
    a.box((0.07, 0.012, 0.06), (0, -0.419, 0.385), INK_SOFT, bevel=0.004, rot=(-8, 0, 0))
    a.done()

    v = Shape("acc_visor", NECK)
    v.ring(0.158, 0.020, (0, -0.185, 1.005), INK, rot=(-8, 0, 0), scale=(1, 1, 1.4), seg=20, sides=6)
    v.ball(0.17, (0, -0.31, 1.025), "#3F9A62", scale=(0.95, 0.95, 0.13), rot=(-4, 0, 0), seg=18, slot="gloss")
    v.done(hard=False)

    g = Shape("acc_glasses", NECK)
    for s in (-1, 1):
        g.ring(0.066, 0.013, (s * 0.088, -0.368, 0.925), INK, rot=(90, 0, s * 18), seg=16, sides=6, slot="gloss")
        g.tube([(s * 0.150, -0.345, 0.93), (s * 0.182, -0.19, 0.94)], 0.010, INK, sides=5)
    g.tube([(-0.028, -0.382, 0.935), (0.028, -0.382, 0.935)], 0.011, INK, sides=5)
    g.done(hard=False)

    h = Shape("acc_headset", NECK)
    h.tube([(math.cos(t) * 0.188, -0.19, 0.90 + math.sin(t) * 0.175) for t in [math.pi * i / 10 for i in range(11)]], 0.015, INK, sides=6)
    for s in (-1, 1):
        h.cyl(0.055, 0.045, (s * 0.185, -0.19, 0.89), GOLD, seg=14, rot=(0, 90, 0), slot="gloss")
    h.tube([(0.19, -0.20, 0.87), (0.18, -0.33, 0.80), (0.10, -0.40, 0.79)], 0.010, INK, sides=5)
    h.ball(0.022, (0.09, -0.405, 0.79), INK, seg=8)
    h.done(hard=False)

    t = Shape("acc_tie")
    t.box((0.085, 0.045, 0.06), (0, -0.375, 0.60), RED, bevel=0.015, rot=(-28, 0, 0))
    t.box((0.115, 0.026, 0.26), (0, -0.408, 0.45), RED, bevel=0.012, rot=(-6, 0, 0), taper=(0.55, 1))
    t.ring(0.165, 0.020, (0, -0.15, 0.645), WHITE, rot=(20, 0, 0), scale=(1.05, 1.15, 1.3), seg=20, sides=6)
    t.done()

    top = Shape("acc_tophat", NECK)
    top.cyl(0.215, 0.022, (0, -0.185, 1.035), INK, seg=24, bevel=0.008)
    top.cyl(0.130, 0.23, (0, -0.185, 1.155), INK, r2=0.150, seg=24, bevel=0.012)
    top.cyl(0.137, 0.045, (0, -0.185, 1.070), RED, seg=24, bevel=0.004)
    top.ring(0.058, 0.010, (0.090, -0.372, 0.925), GOLD, rot=(90, 0, 18), seg=16, sides=6, slot="gloss")
    top.done()

    c = Shape("acc_clipboard", (0.25, -0.10, 0.54))
    c.box((0.24, 0.02, 0.32), (0.33, -0.27, 0.46), WOOD, bevel=0.008, rot=(-14, 0, 14))
    c.box((0.20, 0.012, 0.26), (0.327, -0.286, 0.452), WHITE, bevel=0.004, rot=(-14, 0, 14))
    c.box((0.09, 0.03, 0.035), (0.345, -0.243, 0.60), STEEL, bevel=0.006, rot=(-14, 0, 14), slot="gloss")
    c.done()


# ---------------------------------------------------------------- the desks

def workstation():
    """One hen-sized cell. She sits at the origin and faces -Y (camera-left)."""
    d = Shape("desk")
    d.box((1.62, 0.74, 0.06), (0, -0.78, 0.60), WOOD_PALE, bevel=0.022)
    d.box((1.56, 0.03, 0.34), (0, -1.10, 0.41), AVOCADO, bevel=0.01)
    d.box((0.42, 0.64, 0.54), (0.56, -0.78, 0.29), AVOCADO, bevel=0.02)
    for z in (0.17, 0.33, 0.48):
        d.box((0.36, 0.02, 0.13), (0.56, -0.455, z), AVOCADO_DARK, bevel=0.008)
        d.box((0.12, 0.022, 0.022), (0.56, -0.438, z), STEEL, bevel=0.006, slot="gloss")
    d.box((0.05, 0.64, 0.57), (-0.755, -0.78, 0.285), AVOCADO, bevel=0.015)
    # keyboard, in-tray, mug
    d.box((0.52, 0.20, 0.035), (0.02, -0.60, 0.647), OAT, bevel=0.012, rot=(4, 0, 0))
    for row in range(3):
        d.box((0.46, 0.038, 0.016), (0.02, -0.66 + row * 0.055, 0.668 + (2 - row) * 0.002), INK_SOFT, bevel=0.005, rot=(4, 0, 0))
    d.box((0.30, 0.36, 0.025), (0.57, -0.80, 0.645), WOOD_DARK, bevel=0.008)
    for i, (rot, tone) in enumerate(((3, WHITE), (-5, OAT), (2, WHITE))):
        d.box((0.23, 0.30, 0.012), (0.57, -0.80, 0.668 + i * 0.014), tone, bevel=0.003, rot=(0, 0, rot))
    d.cyl(0.045, 0.085, (0.33, -0.90, 0.672), BARN, seg=14, slot="gloss")
    d.done()

    # Turned to face the hen and the camera at once.
    yaw = 62
    m = Shape("monitor", (-0.46, -0.84, 0.63))
    m.box((0.30, 0.30, 0.04), (-0.46, -0.84, 0.65), OAT, bevel=0.012, rot=(0, 0, yaw))
    m.box((0.52, 0.42, 0.44), (-0.46, -0.84, 0.89), OAT, bevel=0.05, rot=(0, 0, yaw), segments=3)
    r = math.radians(yaw)
    fx, fy = math.sin(r), -math.cos(r)  # out of the screen, before the half turn below
    fx, fy = fx, -fy * -1
    back = (-0.46 - fx * 0.24, -0.84 - fy * 0.24)
    m.box((0.34, 0.16, 0.30), (back[0], back[1], 0.88), "#D3C5A2", bevel=0.04, rot=(0, 0, yaw))
    m.done()
    s = Shape("screen", (-0.46, -0.84, 0.63))
    s.box((0.40, 0.03, 0.31), (-0.46 + fx * 0.205, -0.84 + fy * 0.205, 0.905), WHITE, bevel=0.012, rot=(0, 0, yaw), slot="glow")
    s.done()

    c = Shape("chair")
    for i in range(5):
        a = math.tau * i / 5
        c.box((0.25, 0.05, 0.04), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.06), INK, bevel=0.012, rot=(0, 0, math.degrees(a)))
        c.ball(0.032, (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.032), RUBBER, seg=8)
    c.cyl(0.035, 0.20, (0, 0, 0.17), STEEL, seg=12, slot="gloss")
    c.cyl(0.33, 0.08, (0, 0, 0.30), GOLD, seg=24, bevel=0.03)
    c.done()

    n = Shape("nest")
    n.ring(0.30, 0.065, (0, 0, 0.375), STRAW, seg=22, sides=8)
    n.ring(0.27, 0.05, (0, 0, 0.425), STRAW_DARK, seg=18, sides=6)
    n.cyl(0.28, 0.03, (0, 0, 0.36), STRAW_DARK, seg=20, bevel=0)
    for i in range(14):
        a = math.tau * i / 14 + 0.2 * math.sin(i * 7)
        x, y = math.cos(a) * 0.33, math.sin(a) * 0.33
        n.tube([(x * 0.85, y * 0.85, 0.40), (x + math.cos(a + 1) * 0.11, y + math.sin(a + 1) * 0.11, 0.37 + 0.06 * math.sin(i * 3))], 0.011, STRAW, sides=4)
    n.done(hard=False)

    p = Shape("partition")  # white: tinted per department
    p.box((1.90, 0.07, 0.98), (0, 0.62, 0.55), WHITE, bevel=0.02)
    p.box((0.07, 1.95, 0.98), (-0.97, -0.34, 0.55), WHITE, bevel=0.02)
    p.done()
    trim = Shape("partition_trim")
    trim.box((1.96, 0.10, 0.05), (0, 0.62, 1.05), WOOD, bevel=0.015)
    trim.box((0.10, 1.98, 0.05), (-0.97, -0.34, 1.05), WOOD, bevel=0.015)
    trim.box((0.24, 0.012, 0.18), (0.42, 0.575, 0.80), WHITE, bevel=0.003, rot=(0, 5, 0))
    trim.box((0.16, 0.012, 0.16), (0.10, 0.575, 0.76), YOLK, bevel=0.003, rot=(0, -6, 0))
    trim.box((0.16, 0.012, 0.16), (-0.12, 0.575, 0.83), "#E88C76", bevel=0.003, rot=(0, 4, 0))
    trim.done()

    b = Shape("belongings")  # left on the desk of a hen who was taken
    b.box((0.42, 0.32, 0.24), (0, 0, 0.12), "#B98A55", bevel=0.01)
    b.box((0.37, 0.27, 0.02), (0, 0, 0.236), WOOD_DARK, bevel=0)
    b.cyl(0.05, 0.08, (-0.10, 0.03, 0.27), BARN, seg=10)
    for a in range(5):
        t = math.tau * a / 5
        b.tube([(-0.10, 0.03, 0.30), (-0.10 + math.cos(t) * 0.05, 0.03 + math.sin(t) * 0.05, 0.40), (-0.10 + math.cos(t) * 0.11, 0.03 + math.sin(t) * 0.11, 0.41)], [0.012, 0.022, 0.004], LEAF, sides=5)
    b.box((0.13, 0.02, 0.17), (0.09, 0.0, 0.31), GOLD, bevel=0.006, rot=(-12, 0, 14))
    b.box((0.09, 0.012, 0.12), (0.092, -0.013, 0.31), BONE, bevel=0.002, rot=(-12, 0, 14))
    b.done()


# ---------------------------------------------------------------- the assets

def coffee():
    s = Shape("asset_coffee")
    s.box((2.3, 0.72, 0.86), (0, 0, 0.43), AVOCADO, bevel=0.03)
    s.box((2.4, 0.80, 0.07), (0, 0, 0.895), WOOD_PALE, bevel=0.02)
    for x in (-0.76, 0, 0.76):
        s.box((0.70, 0.03, 0.68), (x, -0.365, 0.44), AVOCADO_DARK, bevel=0.012)
        s.box((0.16, 0.03, 0.03), (x, -0.392, 0.68), STEEL, bevel=0.008, slot="gloss")
    s.box((0.52, 0.42, 0.12), (-0.60, 0.02, 0.99), INK, bevel=0.03)
    s.box((0.52, 0.18, 0.66), (-0.60, 0.16, 1.28), BARN, bevel=0.04, slot="gloss")
    s.box((0.54, 0.44, 0.18), (-0.60, 0.02, 1.62), BARN, bevel=0.05, slot="gloss")
    s.cyl(0.13, 0.22, (-0.60, -0.06, 1.17), "#4A2A18", r2=0.105, seg=18, slot="gloss")
    s.cyl(0.115, 0.05, (-0.60, -0.06, 1.305), STEEL, seg=18, slot="gloss")
    s.tube([(-0.47, -0.08, 1.25), (-0.38, -0.10, 1.22), (-0.38, -0.10, 1.12), (-0.47, -0.08, 1.09)], 0.018, INK, sides=6)
    for i, c in enumerate((GOLD, BONE, BARN, BONE, AVOCADO)):
        s.cyl(0.055, 0.10, (0.02 + (i % 3) * 0.17, -0.12 + (i // 3) * 0.19, 0.98), c, seg=14, slot="gloss")
    s.box((0.42, 0.30, 0.10), (0.84, 0.0, 0.98), "#E88C76", bevel=0.02)
    for i in range(4):
        s.ring(0.062, 0.032, (0.73 + (i % 2) * 0.21, -0.06 + (i // 2) * 0.14, 1.045), ("#C98A4B", "#8A4B2C")[i % 2], seg=12, sides=6)
    s.done()


def cooler():
    s = Shape("asset_cooler")
    s.box((0.62, 0.58, 1.05), (0, 0, 0.525), BONE, bevel=0.05)
    s.box((0.40, 0.05, 0.34), (0, -0.28, 0.66), INK_SOFT, bevel=0.02)
    s.box((0.36, 0.16, 0.03), (0, -0.33, 0.49), STEEL, bevel=0.008, slot="gloss")
    for x, c in ((-0.09, RED), (0.09, "#3E7FB8")):
        s.box((0.06, 0.09, 0.06), (x, -0.33, 0.74), c, bevel=0.012, slot="gloss")
    s.cyl(0.10, 0.14, (0, 0, 1.10), "#7FB4CF", r2=0.24, seg=22, slot="gloss")
    s.cyl(0.255, 0.52, (0, 0, 1.42), "#8CC4DD", seg=22, bevel=0.06, slot="gloss")
    s.ring(0.258, 0.018, (0, 0, 1.36), "#6BA5C2", seg=22, sides=6, slot="gloss")
    s.cyl(0.07, 0.34, (0.42, -0.05, 0.84), WHITE, r2=0.085, seg=12)
    s.box((0.06, 0.12, 0.10), (0.34, -0.05, 0.80), STEEL, bevel=0.01)
    s.done()


def poster():
    s = Shape("asset_poster")  # the artwork itself is a canvas texture
    s.box((1.62, 0.09, 1.96), (0, 0, 1.75), WOOD_DARK, bevel=0.025)
    s.box((1.48, 0.02, 1.82), (0, -0.045, 1.75), BONE, bevel=0.004)
    for x in (-0.62, 0.62):
        s.box((0.07, 0.07, 1.90), (x, 0.10, 0.93), WOOD, bevel=0.015, rot=(5, 0, 0))
    s.box((1.40, 0.16, 0.06), (0, -0.02, 0.74), WOOD, bevel=0.015)
    s.done()


def copier():
    s = Shape("asset_copier")
    s.box((1.30, 0.80, 0.80), (0, 0, 0.42), BONE, bevel=0.04)
    s.box((1.36, 0.86, 0.18), (0, 0, 0.90), OAT, bevel=0.04)
    s.box((0.80, 0.70, 0.08), (-0.18, 0.02, 1.03), INK_SOFT, bevel=0.025)
    s.box((0.80, 0.70, 0.06), (-0.18, 0.30, 1.28), INK, bevel=0.02, rot=(-62, 0, 0))
    s.box((0.66, 0.54, 0.02), (-0.18, 0.0, 1.075), "#CFF5E4", bevel=0.004, slot="glow")
    s.box((0.30, 0.34, 0.05), (0.46, -0.16, 1.015), INK, bevel=0.012, rot=(10, 0, 0))
    for i, c in enumerate((RED, YOLK, "#58B26A")):
        s.cyl(0.028, 0.03, (0.37 + i * 0.09, -0.20, 1.05), c, seg=10, slot="gloss")
    s.box((0.46, 0.60, 0.04), (0.88, 0.0, 0.62), OAT, bevel=0.012, rot=(0, -12, 0))
    for i in range(3):
        s.ball(0.075, (0.80 + 0.13 * (i % 2), -0.16 + i * 0.15, 0.70), BONE, scale=(0.8, 0.8, 1.05), seg=12)
    for z in (0.24, 0.46):
        s.box((1.06, 0.03, 0.18), (0, -0.40, z), OAT, bevel=0.012)
        s.box((0.24, 0.03, 0.03), (0, -0.42, z + 0.04), STEEL_DARK, bevel=0.008)
    s.done()


def phone():
    s = Shape("asset_phone")
    s.box((1.90, 0.66, 0.92), (0, 0, 0.46), WOOD, bevel=0.03)
    s.box((2.02, 0.80, 0.07), (0, 0, 0.955), WOOD_DARK, bevel=0.02)
    s.box((1.70, 0.03, 0.62), (0, -0.335, 0.47), WOOD_PALE, bevel=0.012)
    s.cyl(0.085, 0.07, (0.66, -0.12, 1.02), GOLD, r2=0.03, seg=16, slot="gloss")
    s.box((0.48, 0.34, 0.02), (-0.58, -0.05, 1.0), INK, bevel=0.006)
    s.box((0.42, 0.28, 0.015), (-0.58, -0.05, 1.013), WHITE, bevel=0.003, rot=(0, 0, 4))
    s.done()
    p = Shape("phone_base", (0.12, -0.05, 0.99))
    p.box((0.42, 0.34, 0.16), (0.12, -0.05, 1.07), RED, bevel=0.045, taper=(0.72, 0.72), slot="gloss")
    p.cyl(0.095, 0.03, (0.12, -0.155, 1.10), BONE, seg=18, rot=(52, 0, 0), slot="gloss")
    p.cyl(0.035, 0.035, (0.12, -0.165, 1.108), RED, seg=12, rot=(52, 0, 0), slot="gloss")
    p.done()
    h = Shape("phone_handset", (0.12, 0.0, 1.19))
    h.tube([(-0.09, 0.0, 1.19), (0.0, 0.0, 1.235), (0.12, 0.0, 1.245), (0.24, 0.0, 1.235), (0.33, 0.0, 1.19)], [0.035, 0.034, 0.032, 0.034, 0.035], RED, sides=8, slot="gloss")
    for x in (-0.09, 0.33):
        h.cyl(0.062, 0.06, (x, 0.0, 1.165), RED, seg=14, slot="gloss")
    h.done()


def cabinet():
    s = Shape("asset_cabinet")
    for i, (x, c, d) in enumerate(((-0.62, AVOCADO, AVOCADO_DARK), (0.0, GOLD, "#C48A22"), (0.62, AVOCADO, AVOCADO_DARK))):
        s.box((0.58, 0.66, 1.62), (x, 0, 0.81), c, bevel=0.025)
        for j in range(4):
            z = 0.24 + j * 0.385
            out = 0.26 if (i, j) == (1, 2) else 0.0
            s.box((0.50, 0.03 + out, 0.33), (x, -0.335 - out / 2, z), d, bevel=0.012)
            s.box((0.16, 0.035, 0.03), (x, -0.36 - out, z + 0.05), STEEL, bevel=0.008, slot="gloss")
            s.box((0.12, 0.012, 0.06), (x, -0.352 - out, z - 0.04), WHITE, bevel=0.002)
            if out:
                for k in range(6):
                    s.box((0.40, 0.012, 0.26), (x + 0.012 * (-1) ** k, -0.36 - out + 0.05 + k * 0.045, z + 0.10), (OAT, WHITE)[k % 2], bevel=0.002, rot=(8 - k * 3, 0, 3 * (-1) ** k))
    for i in range(9):
        s.box((0.40, 0.30, 0.035), (-0.60 + 0.03 * math.sin(i * 5), 0.02, 1.64 + i * 0.036), (WHITE, OAT, "#E8D9A8")[i % 3], bevel=0.004, rot=(0, 0, 9 * math.sin(i * 3.3)))
    s.box((0.40, 0.32, 0.26), (0.62, 0, 1.75), "#B98A55", bevel=0.012)
    s.done()


def table():
    s = Shape("asset_table")
    s.cyl(0.84, 0.07, (0, 0, 0.74), WOOD_DARK, seg=30, bevel=0.02)
    s.cyl(0.10, 0.68, (0, 0, 0.37), INK, seg=14)
    s.cyl(0.42, 0.06, (0, 0, 0.04), INK, seg=22, bevel=0.02)
    for a, c in ((200, GOLD), (340, GOLD), (90, BARN)):
        r = math.radians(a)
        x, y = math.cos(r) * 1.12, math.sin(r) * 1.12
        s.cyl(0.26, 0.09, (x, y, 0.42), c, seg=20, bevel=0.03)
        s.cyl(0.035, 0.36, (x, y, 0.20), STEEL, seg=10, slot="gloss")
        s.cyl(0.20, 0.03, (x, y, 0.03), STEEL_DARK, seg=16)
        s.box((0.07, 0.46, 0.44), (x + math.cos(r) * 0.24, y + math.sin(r) * 0.24, 0.72), c, bevel=0.03, rot=(0, 0, a))
    s.box((0.34, 0.46, 0.02), (-0.20, -0.28, 0.785), WHITE, bevel=0.003, rot=(0, 0, 16))
    s.box((0.34, 0.46, 0.02), (0.30, -0.18, 0.785), WHITE, bevel=0.003, rot=(0, 0, -22))
    s.cyl(0.10, 0.03, (0, 0.24, 0.79), GOLD, seg=16, slot="gloss")
    s.cyl(0.018, 0.34, (0, 0.24, 0.95), GOLD, seg=8, slot="gloss")
    s.cyl(0.20, 0.20, (0, 0.24, 1.17), "#FFE7A8", r2=0.12, seg=18, slot="glow", bevel=0)
    s.done()


def golden_nest():
    s = Shape("asset_nest")
    s.box((1.10, 1.10, 0.14), (0, 0, 0.07), INK, bevel=0.03)
    s.box((0.84, 0.84, 0.72), (0, 0, 0.50), BONE, bevel=0.03, taper=(0.86, 0.86))
    s.box((0.90, 0.90, 0.10), (0, 0, 0.91), INK, bevel=0.025)
    s.box((0.44, 0.02, 0.18), (0, -0.40, 0.52), GOLD, bevel=0.008, rot=(-5, 0, 0), slot="gloss")
    s.ring(0.34, 0.09, (0, 0, 1.03), STRAW, seg=22, sides=8)
    s.ring(0.29, 0.07, (0, 0, 1.11), STRAW_DARK, seg=20, sides=6)
    for i in range(16):
        a = math.tau * i / 16
        x, y = math.cos(a) * 0.38, math.sin(a) * 0.38
        s.tube([(x * 0.85, y * 0.85, 1.07), (x + math.cos(a + 1.1) * 0.15, y + math.sin(a + 1.1) * 0.15, 1.05 + 0.08 * math.sin(i * 3))], 0.014, STRAW, sides=4)
    s.ball(0.24, (0, 0, 1.30), YOLK, scale=(1, 1, 1.32), rot=(0, 8, 0), seg=22, slot="gloss")
    s.done(hard=False)


def mainframe():
    s = Shape("asset_mainframe")
    for i, x in enumerate((-1.0, 0.0, 1.0)):
        s.box((0.96, 0.78, 2.10), (x, 0, 1.05), "#C9CFC4" if i != 1 else AVOCADO, bevel=0.03)
        s.box((0.84, 0.03, 0.96), (x, -0.385, 1.48), INK, bevel=0.015)
        s.box((0.84, 0.03, 0.66), (x, -0.385, 0.56), "#B3BAAF" if i != 1 else AVOCADO_DARK, bevel=0.015)
        for z in range(4):
            s.box((0.60, 0.02, 0.025), (x, -0.405, 0.38 + z * 0.12), INK, bevel=0.004)
    s.done()
    lamp = Shape("mainframe_lights")
    for r in range(5):
        for c in range(7):
            if (r * 3 + c * 5) % 4 != 0:
                lamp.box((0.06, 0.02, 0.05), (-0.30 + c * 0.10, -0.412, 1.18 + r * 0.14), (RED, YOLK, "#7BE08C")[(r + c) % 3], bevel=0.006, slot="glow")
    lamp.done()
    reel = Shape("mainframe_reel")
    reel.cyl(0.19, 0.03, (0, 0, 0), OAT, seg=24, rot=(90, 0, 0), bevel=0.008)
    reel.cyl(0.06, 0.05, (0, -0.01, 0), RED, seg=14, rot=(90, 0, 0), bevel=0.008)
    for a in (0, 120, 240):
        r = math.radians(a + 60)
        reel.cyl(0.042, 0.034, (math.cos(r) * 0.115, -0.001, math.sin(r) * 0.115), INK, seg=10, rot=(90, 0, 0), bevel=0)
    reel.done()


def honours_wall():
    s = Shape("asset_wall")  # the portrait is a canvas texture
    s.box((2.30, 0.14, 1.80), (0, 0.10, 1.50), WOOD, bevel=0.03)
    s.box((2.14, 0.04, 1.64), (0, 0.02, 1.50), "#2F6B4F", bevel=0.01)
    s.box((0.86, 0.07, 1.06), (0, -0.03, 1.56), GOLD, bevel=0.025, slot="gloss")
    for x in (-0.76, 0.76):
        for z in (1.86, 1.28):
            s.box((0.42, 0.04, 0.46), (x, -0.02, z), WOOD_DARK, bevel=0.012)
            s.box((0.33, 0.03, 0.36), (x, -0.035, z), BONE, bevel=0.004)
            s.ball(0.09, (x, -0.05, z - 0.02), ("#D9C9A0", "#A5673E")[(x > 0) != (z > 1.5)], scale=(1, 0.35, 1.15), seg=12)
            s.ball(0.028, (x, -0.06, z + 0.10), RED, scale=(1, 0.5, 1), seg=8)
    s.box((2.30, 0.44, 0.08), (0, -0.10, 0.60), WOOD_DARK, bevel=0.02)
    for x in (-0.95, 0.95):
        s.box((0.10, 0.36, 0.56), (x, -0.06, 0.28), WOOD, bevel=0.02)
    for x, h in ((-0.66, 0.30), (0.0, 0.42), (0.66, 0.26)):
        s.box((0.20, 0.20, 0.08), (x, -0.12, 0.68), INK, bevel=0.012)
        s.cyl(0.03, h * 0.5, (x, -0.12, 0.72 + h * 0.25), GOLD, seg=10, slot="gloss")
        s.ball(0.095, (x, -0.12, 0.74 + h * 0.62), GOLD, scale=(1, 1, 1.25), seg=14, slot="gloss")
    s.done()


# ---------------------------------------------------------------- the barn

def barn():
    def boards(s, w, z0, z1, gap=0.5):
        n = round(w / gap)
        for i in range(n):
            tone = (BARN, "#A03427", "#B13E30")[(i * 7) % 3]
            s.box((gap - 0.02, 0.12, z1 - z0), (-w / 2 + gap * (i + 0.5), 0, (z0 + z1) / 2), tone, bevel=0.015, segments=1)

    s = Shape("wall")  # 3 wide, 3.6 tall
    boards(s, 3.0, 0, 3.6)
    s.box((3.0, 0.20, 0.22), (0, -0.02, 0.11), WOOD_DARK, bevel=0.02)
    s.box((3.0, 0.20, 0.18), (0, -0.02, 3.55), BONE, bevel=0.02)
    s.done()

    s = Shape("wall_window")
    boards(s, 3.0, 0, 1.25)
    boards(s, 3.0, 2.85, 3.6)
    for x in (-1.25, 1.25):
        s.box((0.48, 0.12, 1.62), (x, 0, 2.05), BARN, bevel=0.015, segments=1)
    s.box((3.0, 0.20, 0.22), (0, -0.02, 0.11), WOOD_DARK, bevel=0.02)
    s.box((3.0, 0.20, 0.18), (0, -0.02, 3.55), BONE, bevel=0.02)
    for x in (-1.0, 0, 1.0):
        s.box((0.11 if x else 0.07, 0.22, 1.70), (x, -0.02, 2.05), BONE, bevel=0.015)
    for z, h in ((1.25, 0.14), (2.05, 0.07), (2.85, 0.14)):
        s.box((2.14 if h > 0.1 else 2.0, 0.24, h), (0, -0.03, z), BONE, bevel=0.015)
    s.done()

    s = Shape("post")
    s.box((0.30, 0.30, 4.0), (0, 0, 2.0), WOOD_DARK, bevel=0.03)
    s.done()

    s = Shape("lamp")  # hangs from y = 0
    s.cyl(0.012, 1.0, (0, 0, -0.5), INK, seg=6, bevel=0)
    s.cyl(0.34, 0.24, (0, 0, -1.10), AVOCADO, r2=0.09, seg=22, bevel=0, slot="gloss")
    s.ball(0.12, (0, 0, -1.20), "#FFE9B0", seg=12, slot="glow")
    s.done()

    s = Shape("plant")
    s.cyl(0.22, 0.36, (0, 0, 0.18), BARN, r2=0.28, seg=18, bevel=0.02)
    s.cyl(0.25, 0.02, (0, 0, 0.35), "#4A3324", seg=16, bevel=0)
    for i in range(9):
        a = math.tau * i / 9 * 1.6
        reach = 0.28 + 0.14 * ((i * 5) % 3) / 2
        h = 0.95 - 0.055 * i
        s.tube([(0, 0, 0.34), (math.cos(a) * reach * 0.45, math.sin(a) * reach * 0.45, h * 0.85),
                (math.cos(a) * reach, math.sin(a) * reach, h), (math.cos(a) * reach * 1.45, math.sin(a) * reach * 1.45, h * 0.84)],
               [0.018, 0.055, 0.075, 0.006], (LEAF, LEAF_DARK)[i % 2], sides=6, flat=0.35)
    s.done(hard=False)

    s = Shape("hay")
    s.box((1.30, 0.80, 0.70), (0, 0, 0.35), STRAW, bevel=0.07)
    for x in (-0.34, 0.34):
        s.box((0.05, 0.83, 0.73), (x, 0, 0.35), BARN, bevel=0.01)
    for i in range(16):
        x, y = 0.6 * math.sin(i * 2.4), 0.40 * math.cos(i * 1.7)
        s.tube([(x, y, 0.68), (x + 0.12 * math.cos(i), y + 0.12 * math.sin(i), 0.74)], 0.012, STRAW_DARK, sides=4)
    s.done()


def dock():
    s = Shape("hopper")  # glass is added in the game; the eggs are real instances
    for a in range(4):
        r = math.radians(45 + a * 90)
        x, y = math.cos(r) * 1.25, math.sin(r) * 1.25
        s.box((0.16, 0.16, 1.0), (x, y, 0.50), STEEL_DARK, bevel=0.02)
        s.box((0.36, 0.36, 0.08), (x, y, 0.04), STEEL_DARK, bevel=0.02)
    s.cyl(1.36, 0.18, (0, 0, 1.02), STEEL, seg=40, bevel=0.03, slot="gloss")
    s.cyl(0.42, 0.62, (0, 0, 0.64), STEEL_DARK, r2=1.15, seg=32, bevel=0, slot="gloss")
    s.cyl(0.26, 0.24, (0, 0, 0.26), STEEL, seg=20, slot="gloss")
    s.ring(1.34, 0.07, (0, 0, 4.28), STEEL, seg=44, sides=8, slot="gloss")
    for a in range(6):
        r = math.radians(a * 60 + 30)
        s.box((0.09, 0.09, 3.2), (math.cos(r) * 1.35, math.sin(r) * 1.35, 2.68), STEEL, bevel=0.02, rot=(0, 0, a * 60 + 30), slot="gloss")
    s.done()

    s = Shape("hopper_line")  # the target, at the height the game calls 100%
    s.ring(1.37, 0.055, (0, 0, 0), RED, seg=44, sides=8, slot="gloss")
    s.done()

    s = Shape("egg")
    s.ball(0.13, (0, 0, 0), WHITE, scale=(0.80, 0.80, 1.06), seg=14, slot="gloss",
           shade=lambda co: 1.0 if co.z > 0 else 0.97)
    s.done(hard=False)

    s = Shape("sign")
    s.box((0.12, 0.12, 1.5), (0, 0.06, 0.75), WOOD, bevel=0.02)
    s.box((1.9, 0.08, 0.95), (0, 0, 1.55), WOOD_PALE, bevel=0.025)
    s.done()


# ---------------------------------------------------------------- the farmer

def truck():
    """Drives towards +X. Wheels are separate so they can turn."""
    s = Shape("truck")
    s.box((5.2, 1.50, 0.26), (0, 0, 0.66), RUBBER, bevel=0.04)
    s.box((1.75, 1.78, 0.72), (1.72, 0, 1.12), BARN, bevel=0.16, segments=4, slot="gloss")     # bonnet
    s.box((1.55, 1.92, 0.80), (0.28, 0, 1.14), BARN, bevel=0.10, segments=3, slot="gloss")     # cab
    s.box((1.45, 1.80, 0.86), (0.18, 0, 1.92), BARN, bevel=0.17, segments=4, taper=(0.86, 0.90), slot="gloss")
    s.box((0.08, 1.46, 0.54), (0.865, 0, 1.93), "#2C3D48", bevel=0.03, rot=(0, -7, 0), slot="gloss")
    for y in (-1, 1):
        s.box((0.92, 0.06, 0.50), (0.18, y * 0.885, 1.93), "#2C3D48", bevel=0.03, rot=(y * 3, 0, 0), slot="gloss")
        s.box((0.20, 0.05, 0.05), (-0.18, y * 0.975, 1.36), STEEL, bevel=0.012, slot="gloss")
        s.box((1.30, 0.34, 0.24), (1.78, y * 0.92, 0.98), BARN_DARK, bevel=0.10, segments=3, slot="gloss")
        s.box((1.30, 0.30, 0.22), (-1.62, y * 0.95, 1.00), BARN_DARK, bevel=0.09, segments=3, slot="gloss")
        s.ball(0.10, (0.86, y * 1.10, 1.72), STEEL, scale=(0.4, 1.2, 1.4), seg=10, slot="gloss")
    s.box((0.10, 1.40, 0.46), (2.60, 0, 1.08), STEEL, bevel=0.03, slot="gloss")
    for i in range(6):
        s.box((0.05, 0.05, 0.38), (2.66, -0.52 + i * 0.208, 1.08), INK, bevel=0.01)
    s.box((0.18, 1.96, 0.18), (2.74, 0, 0.68), STEEL, bevel=0.05, slot="gloss")
    s.box((0.03, 0.62, 0.17), (2.84, 0, 0.72), BONE, bevel=0.006)
    # slatted bed, for passengers
    s.box((2.40, 1.86, 0.12), (-1.55, 0, 1.02), WOOD_DARK, bevel=0.02)
    for y in (-0.90, 0.90):
        for z in (1.28, 1.58, 1.88, 2.18):
            s.box((2.40, 0.06, 0.16), (-1.55, y, z), WOOD, bevel=0.015)
        for x in (-2.68, -1.93, -1.17, -0.42):
            s.box((0.10, 0.10, 1.32), (x, y, 1.64), WOOD_DARK, bevel=0.015)
    for z in (1.28, 1.58, 1.88, 2.18):
        s.box((0.06, 1.80, 0.16), (-0.42, 0, z), WOOD, bevel=0.015)
    s.box((0.10, 1.80, 0.14), (-2.72, 0, 1.16), WOOD, bevel=0.015)
    for i in range(12):
        x, y = -1.55 + 0.98 * math.sin(i * 2.1), 0.70 * math.cos(i * 1.3)
        s.tube([(x, y, 1.09), (x + 0.22 * math.cos(i), y + 0.22 * math.sin(i), 1.15)], 0.02, STRAW, sides=4)
    s.done()
    w = Shape("truck_wheel")
    w.cyl(0.46, 0.30, (0, 0, 0), RUBBER, seg=26, bevel=0.06, rot=(90, 0, 0))
    w.cyl(0.24, 0.33, (0, 0, 0), BONE, seg=18, bevel=0.03, rot=(90, 0, 0), slot="gloss")
    for a in range(5):
        r = math.tau * a / 5
        w.ball(0.028, (math.cos(r) * 0.15, -0.165, math.sin(r) * 0.15), STEEL_DARK, seg=6)
        w.ball(0.028, (math.cos(r) * 0.15, 0.165, math.sin(r) * 0.15), STEEL_DARK, seg=6)
    w.done()
    g = Shape("truck_lights")
    for y in (-0.66, 0.66):
        g.cyl(0.17, 0.08, (2.63, y, 1.18), "#FFF1C4", seg=18, rot=(0, 90, 0), slot="glow")
    g.done()


def farmer():
    """Three hens tall. The hat hides most of his face, which is how he likes it."""
    s = Shape("farmer_body", (0, 0, 1.45))
    s.blob([
        (0.52, (0, 0.0, 1.55), (1.0, 0.86, 0.85)),
        (0.50, (0, -0.10, 1.80), (1.02, 0.92, 0.95)),
        (0.44, (0, 0.0, 2.25), (1.12, 0.72, 0.90)),
    ], DENIM, voxel=0.05, tris=900, shade=lambda co: 1.0).done(hard=False)
    t = Shape("farmer_trim", (0, 0, 1.45))
    t.blob([
        (0.455, (0, 0.03, 2.32), (1.13, 0.74, 0.80)),
        (0.24, (-0.46, 0.0, 2.44), (1, 0.9, 0.9)),
        (0.24, (0.46, 0.0, 2.44), (1, 0.9, 0.9)),
    ], BARN, voxel=0.05, tris=700)
    for x in (-0.24, 0.24):
        t.tube([(x * 0.9, -0.545, 2.00), (x, -0.44, 2.30), (x * 1.05, -0.24, 2.62), (x, 0.10, 2.66), (x * 0.9, 0.36, 2.34)], 0.055, DENIM_DARK, sides=6, flat=0.5)
        t.cyl(0.05, 0.03, (x * 0.9, -0.60, 2.02), GOLD, seg=12, rot=(80, 0, 0), slot="gloss")
    t.box((0.40, 0.05, 0.28), (0, -0.585, 1.92), DENIM_DARK, bevel=0.02, rot=(6, 0, 0))
    t.done(hard=False)

    h = Shape("farmer_head", (0, 0, 2.66))
    h.blob([
        (0.15, (0, 0, 2.70), (1, 1, 1.1)),
        (0.27, (0, -0.02, 2.96), (0.95, 0.95, 1.05)),
        (0.19, (0, -0.10, 2.82), (1.12, 0.95, 0.85)),
        (0.085, (0, -0.31, 2.95), (0.85, 0.9, 1.0)),
    ], SKIN, voxel=0.035, tris=700)
    h.tube([(-0.17, -0.275, 2.875), (-0.08, -0.315, 2.895), (0, -0.33, 2.885), (0.08, -0.315, 2.895), (0.17, -0.275, 2.875)], [0.012, 0.045, 0.040, 0.045, 0.012], "#C9BFAE", sides=6)
    for x in (-0.10, 0.10):
        h.ball(0.026, (x, -0.262, 3.00), BLACK, seg=8, slot="gloss")
    h.cyl(0.56, 0.035, (0, -0.02, 3.115), STRAW, seg=30, bevel=0.01, rot=(5, 0, 0))
    h.ring(0.555, 0.028, (0, -0.02, 3.115), STRAW_DARK, rot=(5, 0, 0), seg=30, sides=6)
    h.cyl(0.29, 0.27, (0, 0.0, 3.25), STRAW, r2=0.23, seg=24, bevel=0.06)
    h.cyl(0.298, 0.075, (0, -0.005, 3.165), BARN_DARK, r2=0.282, seg=24, bevel=0.004)
    h.done(hard=False)

    for side, x in (("l", 1), ("r", -1)):
        a = Shape(f"farmer_arm_{side}", (x * 0.52, 0, 2.46))
        a.tube([(x * 0.50, 0, 2.48), (x * 0.66, 0.0, 2.18), (x * 0.70, -0.06, 1.90)], [0.17, 0.145, 0.125], BARN, sides=10)
        a.tube([(x * 0.70, -0.06, 1.92), (x * 0.70, -0.12, 1.66)], [0.10, 0.085], SKIN, sides=10)
        a.ball(0.125, (x * 0.70, -0.14, 1.56), SKIN, scale=(0.8, 1, 1.15), seg=12)
        a.done(hard=False)
        g = Shape(f"farmer_leg_{side}", (x * 0.23, 0, 1.42))
        g.tube([(x * 0.23, 0, 1.46), (x * 0.25, -0.02, 0.85), (x * 0.25, 0, 0.32)], [0.235, 0.19, 0.165], DENIM, sides=12)
        g.cyl(0.175, 0.34, (x * 0.25, 0, 0.26), "#5B3B25", r2=0.185, seg=16, bevel=0.03)
        g.ball(0.17, (x * 0.25, -0.14, 0.11), "#5B3B25", scale=(0.98, 1.55, 0.66), seg=14)
        g.done(hard=False)


# ---------------------------------------------------------------- outdoors

def outdoors():
    s = Shape("fence")  # 3 wide
    s.box((0.16, 0.16, 1.15), (-1.5, 0, 0.57), BONE, bevel=0.03)
    for z in (0.42, 0.84):
        s.box((3.0, 0.07, 0.17), (0, 0, z), BONE, bevel=0.02)
    s.done()

    s = Shape("tree")
    s.tube([(0, 0, 0), (0.05, 0, 0.9), (0, 0, 1.7)], [0.22, 0.15, 0.12], WOOD_DARK, sides=8)
    s.blob([
        (0.85, (0, 0, 2.35), (1, 1, 0.9)), (0.62, (0.55, 0.1, 2.05), (1, 1, 0.9)), (0.60, (-0.55, 0.15, 2.15), (1, 1, 0.9)),
        (0.58, (0.05, -0.50, 2.10), (1, 1, 0.9)), (0.55, (0.1, 0.1, 3.0), (1, 1, 0.95)),
    ], LEAF, voxel=0.10, tris=520, smooth=2, shade=lambda co: 0.62 + 0.42 * max(0.0, min(1.0, (co.z - 1.5) / 1.9))).done(hard=False)

    s = Shape("corn")
    s.tube([(0, 0, 0), (0.02, 0, 0.8), (0, 0, 1.55)], [0.035, 0.03, 0.015], LEAF, sides=5)
    for i in range(6):
        a = i * 2.4
        z = 0.28 + i * 0.19
        s.tube([(0, 0, z), (math.cos(a) * 0.22, math.sin(a) * 0.22, z + 0.24), (math.cos(a) * 0.46, math.sin(a) * 0.46, z + 0.06)], [0.02, 0.05, 0.005], (LEAF, LEAF_DARK)[i % 2], sides=4, flat=0.3)
    s.ball(0.07, (0.07, -0.03, 0.88), YOLK, scale=(0.8, 0.8, 2.0), rot=(0, 16, 0), seg=8)
    s.tube([(0, 0, 1.5), (0.02, 0.02, 1.80)], [0.045, 0.006], STRAW, sides=5)
    s.done(hard=False)

    s = Shape("silo")
    s.cyl(1.5, 6.0, (0, 0, 3.0), STEEL, seg=32, bevel=0.02, slot="gloss")
    for z in range(1, 7):
        s.ring(1.51, 0.035, (0, 0, z * 0.95), STEEL_DARK, seg=32, sides=6)
    s.ball(1.5, (0, 0, 6.0), BARN, scale=(1, 1, 0.62), seg=28, slot="gloss")
    s.cyl(0.12, 0.3, (0, 0, 7.0), BARN_DARK, seg=10)
    s.done()


# ---------------------------------------------------------------- export

def sheet(path, names, spacing, camera, target, scale, size=(1600, 900)):
    """Lay the named objects out in a row and render them."""
    scene = bpy.context.scene
    show = []
    for i, group in enumerate(names):
        for name in group:
            src = bpy.data.objects[name]
            dup = src.copy()
            dup.location = src.location.copy()
            dup.location.x += (i - (len(names) - 1) / 2) * spacing
            scene.collection.objects.link(dup)
            show.append(dup)
    hidden = [o for o in scene.objects if o.type == "MESH" and o not in show and o.name != "ground"]
    for o in hidden:
        o.hide_render = True
    cam = bpy.data.objects["cam"]
    cam.location = camera
    direction = __import__("mathutils").Vector(target) - cam.location
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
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

    body = ["hen_body", "hen_head", "hen_face", "hen_comb", "hen_wing_l", "hen_wing_r", "hen_leg_l", "hen_leg_r"]
    sheet(os.path.join(out, "flock.png"), [
        body + ["acc_lanyard"], body + ["acc_visor"], body + ["acc_glasses"], body + ["acc_headset"],
        body + ["acc_tie"], body + ["acc_tophat"], body + ["acc_tie", "rooster_tail", "acc_clipboard"],
    ], 1.25, (6, -9, 5.0), (0, 0, 0.55), 8.6, (1800, 620))
    sheet(os.path.join(out, "desks.png"), [
        ["desk", "monitor", "screen", "chair", "nest", "partition", "partition_trim"],
        ["belongings"], ["egg"], ["phone_base", "phone_handset"], ["hopper"], ["plant"], ["hay"], ["sign"],
    ], 2.6, (12, -14, 11), (0, 0, 1.0), 19, (1800, 800))
    sheet(os.path.join(out, "assets.png"), [
        ["asset_coffee"], ["asset_cooler"], ["asset_poster"], ["asset_copier"], ["asset_phone", "phone_base", "phone_handset"],
    ], 2.9, (9, -14, 9), (0, 0, 0.8), 13.5, (1800, 760))
    sheet(os.path.join(out, "assets2.png"), [
        ["asset_cabinet"], ["asset_table"], ["asset_nest"], ["asset_mainframe", "mainframe_lights"], ["asset_wall"],
    ], 3.2, (9, -14, 9), (0, 0, 0.8), 15, (1800, 760))
    man = ["farmer_body", "farmer_trim", "farmer_head", "farmer_arm_l", "farmer_arm_r", "farmer_leg_l", "farmer_leg_r"]
    sheet(os.path.join(out, "farm.png"), [
        ["truck", "truck_lights"], man, body, ["tree"], ["corn"], ["fence"], ["wall_window"], ["silo"],
    ], 3.6, (13, -16, 11), (0, 0, 2.0), 25, (1800, 860))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make_materials()
    hen()
    accessories()
    workstation()
    for build in (coffee, cooler, poster, copier, phone, cabinet, table, golden_nest, mainframe, honours_wall):
        build()
    barn()
    dock()
    truck()
    farmer()
    outdoors()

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
