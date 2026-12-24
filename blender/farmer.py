"""The farmer and his truck. Everything red, straw or denim is his."""

import math

from mathutils import Vector

from hens import strawhat
from palette import *  # noqa: F403
from shapes import Shape, curve, oval, ramp

MUD = (0.62, 0.50, 0.38)
BOOT = "#6B4429"
BOOT_DARK = "#3E2718"
STITCH = "#C9A25A"
TACHE = "#CFC6B4"

EYE = (0.108, -0.232, 2.985)
EYE_R = 0.050


def denim(co):
    """Worn pale where it creases, and darker lower down."""
    k = 0.96 + 0.09 * math.sin(co.z * 17 + math.sin(co.x * 9) * 1.4) * math.sin(co.x * 11 + co.y * 7)
    return k * (0.86 + 0.16 * ramp(co.z, 0.3, 1.4))


def plaid(co, along=None):
    """A checked shirt: broad dark bands both ways, and a thin pale line between them."""
    a, b = (co.x, co.z) if along is None else along
    band = lambda v: ramp(math.cos(v * math.tau / 0.23), 0.05, 0.55)  # noqa: E731
    line = lambda v: ramp(math.cos((v + 0.115) * math.tau / 0.23), 0.90, 0.985)  # noqa: E731
    k = 1.12 - 0.34 * band(a) - 0.34 * band(b)
    pale = max(line(a), line(b)) * 0.55
    return (k + pale * 0.55, k + pale * 2.2, k + pale * 1.7)


def farmer():
    """Two and a half hens tall. The hat hides most of his face, which is how he likes it."""
    shirt(overalls())
    head()
    arms()
    legs()


def overalls():
    s = Shape("farmer_body", (0, 0, 1.45), FARMER)
    s.blob([
        (0.50, (0, 0.02, 1.52), (1.0, 0.86, 0.80)),
        (0.53, (0, -0.12, 1.77), (1.02, 0.92, 0.88)),
        (0.44, (0, -0.02, 2.14), (1.06, 0.76, 0.84)),
    ], DENIM, voxel=0.045, tris=1900, smooth=5, shade=denim)
    skin = s.skin()

    def on(x, z, off=0.0, back=False):
        """A point on the front of him, or the back."""
        way = 1 if back else -1
        hit, out, _, _ = skin.ray_cast(Vector((x, way * 3, z)), Vector((0, -way, 0)))
        return hit + out * off

    def seam(points, color=STITCH, r=0.0065, back=False):
        fine = [(a[0] + (b[0] - a[0]) * k / 4, a[1] + (b[1] - a[1]) * k / 4) for a, b in zip(points, points[1:]) for k in range(4)] + [points[-1]]
        s.tube([on(x, z, 0.004, back) for x, z in fine], r, color, sides=5)

    # The bib, stitched round, with a pocket for the little book he does his sums in.
    seam([(-0.30, 1.98), (-0.29, 2.18), (-0.27, 2.36)])
    seam([(0.30, 1.98), (0.29, 2.18), (0.27, 2.36)])
    s.drape([[on(-0.185 + 0.0463 * j, 1.905 + 0.034 * i, 0.026 - 0.010 * (i == 0)) for j in range(9)] for i in range(9)], DENIM, shade=lambda co: denim(co) * 1.16, thick=0.04)
    s.tube([on(x, 2.178, 0.034) for x in (-0.185, -0.09, 0, 0.09, 0.185)], 0.011, DENIM_DARK, sides=6)
    s.tube([on(-0.170, 2.16, 0.029), on(-0.170, 2.04, 0.029), on(-0.170, 1.925, 0.029), on(-0.085, 1.922, 0.029), on(0, 1.920, 0.029), on(0.085, 1.922, 0.029), on(0.170, 1.925, 0.029), on(0.170, 2.04, 0.029), on(0.170, 2.16, 0.029)], 0.006, STITCH, sides=5)
    book = on(-0.075, 2.20, 0.030)
    s.box((0.135, 0.030, 0.15), book + Vector((0, 0, 0.01)), "#E9E1CC", bevel=0.006, rot=(-14, 6, 0))
    s.box((0.145, 0.014, 0.16), book + Vector((0, -0.020, 0.005)), HIS_RED_DARK, bevel=0.006, rot=(-14, 6, 0))
    pen = on(0.095, 2.21, 0.030)
    s.tube([pen + Vector((0, 0, -0.06)), pen + Vector((0.012, 0.01, 0.13))], 0.013, YOLK, sides=6)
    s.tube([pen + Vector((0.012, 0.01, 0.13)), pen + Vector((0.016, 0.013, 0.165))], [0.013, 0.002], WOOD, sides=6)

    # Waistband, fly, hip buttons and pockets.
    s.tube([on(x, 1.655 + 0.05 * abs(x), 0.004) for x in (-0.44, -0.30, -0.15, 0, 0.15, 0.30, 0.44)], 0.016, DENIM_DARK, sides=6, flat=1.6)
    seam([(0, 1.63), (0.02, 1.45), (0.0, 1.28)])
    for side in (-1, 1):
        seam([(side * 0.20, 1.62), (side * 0.30, 1.52), (side * 0.43, 1.47)])
        for z in (1.72, 1.84):
            at = on(side * 0.445, z, 0.006)
            s.ball(0.030, at, GOLD, scale=(0.75, 0.75, 1), seg=10, slot="gloss")
        # Behind: two patch pockets, and a red rag hanging out of one.
        seam([(side * 0.09, 1.60), (side * 0.09, 1.38), (side * 0.20, 1.33), (side * 0.31, 1.38), (side * 0.31, 1.60), (side * 0.09, 1.60)], back=True)
    rag = on(0.21, 1.58, 0.02, back=True)
    s.blob([(0.060, rag + Vector((0, 0.01, 0.03)), (1.2, 0.5, 0.9)), (0.055, rag + Vector((0.03, 0.03, -0.07)), (0.9, 0.45, 1.5)), (0.040, rag + Vector((-0.02, 0.035, -0.17)), (0.8, 0.4, 1.6))],
           HIS_RED, voxel=0.022, tris=260, smooth=2, shade=lambda co: 0.9 + 0.35 * (math.sin(co.x * 90) * math.sin(co.z * 90) > 0.72))
    s.done(hard=False)
    return skin


def shirt(bib):
    t = Shape("farmer_trim", (0, 0, 1.45), FARMER)
    t.blob([
        (0.455, (0, 0.03, 2.30), (1.13, 0.74, 0.80)),
        (0.24, (-0.44, 0.0, 2.44), (1.05, 0.9, 0.9)),
        (0.24, (0.44, 0.0, 2.44), (1.05, 0.9, 0.9)),
        (0.20, (0, 0.02, 2.60), (1.0, 0.95, 0.7)),
    ], HIS_RED, voxel=0.032, tris=4600, smooth=8, shade=plaid)
    # An open collar, a button or two, and a vest that was white.
    for side in (-1, 1):
        t.box((0.175, 0.026, 0.125), (side * 0.128, -0.232, 2.608), HIS_RED, bevel=0.012, rot=(-50, side * 30, side * 30), shade=lambda co: 0.80)
    t.ball(0.075, (0, -0.232, 2.560), "#E8E2D2", scale=(1.0, 0.55, 0.95), seg=12)
    # Straps, over the shoulders and crossed behind, with brass at the front.
    skin = t.skin()

    def over(points):
        out = []
        for x, y, z in points:
            at, way, _, _ = skin.find_nearest(Vector((x, y, z)))
            out.append(at + way * 0.018)
        return out
    for side in (-1, 1):
        path = over([(side * 0.235, -0.42, 2.26), (side * 0.255, -0.36, 2.42), (side * 0.262, -0.22, 2.60), (side * 0.262, -0.02, 2.72), (side * 0.235, 0.18, 2.66), (side * 0.15, 0.34, 2.48), (side * 0.03, 0.40, 2.26), (side * -0.10, 0.40, 2.06)])
        t.tube(curve(path, 4), 0.056, DENIM_DARK, sides=8, flat=0.32, shade=lambda co: 1.12)
        front = bib.ray_cast(Vector((side * 0.235, -3, 2.262)), Vector((0, 1, 0)))[0] + Vector((0, -0.010, 0))
        t.box((0.135, 0.022, 0.105), front, GOLD, bevel=0.010, rot=(-12, 0, side * 14), slot="gloss")
        t.box((0.085, 0.028, 0.055), front, DENIM_DARK, bevel=0.006, rot=(-12, 0, side * 14))
        t.ball(0.026, front + Vector((0, -0.020, -0.075)), GOLD, scale=(1, 0.6, 1), seg=10, slot="gloss")
    t.done(hard=False)


def head():
    ruddy = lambda co: (  # noqa: E731
        1.0 + 0.10 * cheek(co),
        1.0 - 0.24 * cheek(co) - 0.13 * stubble(co),
        1.0 - 0.28 * cheek(co) - 0.09 * stubble(co),
    )
    cheek = lambda co: math.exp(-(((abs(co.x) - 0.17) / 0.075) ** 2 + ((co.z - 2.895) / 0.06) ** 2)) * (co.y < -0.05) + 0.7 * ramp(co.y, 0.06, 0.16) * (1 - ramp(co.z, 2.72, 2.90))  # noqa: E731
    stubble = lambda co: (1 - ramp(co.z, 2.80, 2.88)) * ramp(-co.y, 0.0, 0.14) * 1.5  # noqa: E731

    h = Shape("farmer_head", (0, 0, 2.66), FARMER)
    h.blob([
        (0.155, (0, 0.01, 2.68), (1, 1, 1.15)),
        (0.265, (0, -0.01, 2.97), (0.95, 0.98, 1.05)),
        (0.185, (0, -0.105, 2.82), (1.16, 0.98, 0.80)),
        (0.095, (0, -0.225, 2.755), (1.1, 0.8, 0.75)),      # chin
        (0.090, (0.150, -0.185, 2.885), (1, 0.9, 0.9)), (0.090, (-0.150, -0.185, 2.885), (1, 0.9, 0.9)),
        (0.070, (0.10, -0.232, 3.052), (1.5, 0.7, 0.55)), (0.070, (-0.10, -0.232, 3.052), (1.5, 0.7, 0.55)),  # brow bone
    ], SKIN, voxel=0.026, tris=1900, smooth=4, shade=ruddy)
    # The nose arrives first.
    h.blob([(0.060, (0, -0.262, 3.005), (0.75, 0.9, 1.4)), (0.088, (0, -0.338, 2.945), (1.0, 0.95, 0.90)), (0.052, (0.062, -0.300, 2.928), (1, 1, 0.85)), (0.052, (-0.062, -0.300, 2.928), (1, 1, 0.85))],
           "#D88A68", voxel=0.018, tris=620, smooth=4, shade=lambda co: (1.0, 1.0 - 0.20 * ramp(-co.y, 0.32, 0.41), 1.0 - 0.20 * ramp(-co.y, 0.32, 0.41)))
    for side in (-1, 1):
        h.blob([(0.062, (side * 0.262, 0.010, 2.955), (0.45, 0.85, 1.25), (0, 0, side * -18)), (0.034, (side * 0.268, 0.000, 2.880), (0.55, 0.9, 1.0))], "#D6936F", voxel=0.014, tris=300, smooth=3)
        h.ball(0.030, (side * 0.288, -0.006, 2.955), "#B06B4E", scale=(0.35, 0.8, 1.2), seg=10)
        # Grey over the ears.
        for i in range(5):
            h.tube([(side * (0.232 + 0.004 * i), -0.050 + i * 0.046, 3.085), (side * (0.268 + 0.002 * i), -0.040 + i * 0.050, 3.01), (side * (0.262 - 0.004 * i), -0.030 + i * 0.054, 2.945 - 0.008 * i)], [0.026, 0.027, 0.004], "#A79F92", sides=6, flat=0.6)
    for i in range(9):
        a = math.radians(38 + i * 13)
        h.tube([(math.cos(a) * 0.248, math.sin(a) * 0.250, 3.08), (math.cos(a) * 0.262, math.sin(a) * 0.268, 2.96), (math.cos(a) * 0.236, math.sin(a) * 0.242, 2.845)], [0.030, 0.034, 0.005], "#A79F92", sides=6, flat=0.6)
    # Lines he has earned, and a straw he has not finished with.
    for side in (-1, 1):
        for i in range(3):
            h.tube([(side * 0.196, -0.212 + i * 0.008, 2.992 - i * 0.018), (side * (0.232 - 0.006 * i), -0.160, 3.000 - i * 0.034)], [0.0055, 0.001], "#A96A4A", sides=4)
        h.tube([(side * 0.068, -0.270, 2.945), (side * 0.118, -0.264, 2.930), (side * 0.158, -0.238, 2.945)], [0.003, 0.0075, 0.002], "#B87754", sides=5)
    h.tube([(0.075, -0.285, 2.822), (0.150, -0.390, 2.812), (0.235, -0.470, 2.835)], [0.011, 0.010, 0.009], STRAW, sides=6)
    for i in range(6):
        k = i / 5
        at = Vector((0.235 + 0.075 * k, -0.470 - 0.055 * k, 2.835 + 0.028 * k))
        h.ball(0.015, at + Vector((0.010 * (-1) ** i, 0, 0.010)), STRAW_DARK, scale=(0.8, 1.2, 0.8), rot=(0, 0, 50), seg=6)

    # The hat has been sat on, and rained on, and is still his good one.
    strawhat(h, (0, -0.015, 3.100), 0.575, 0.292, 0.285, tilt=6, weave=11, seg=52, dent=0.16)
    h.done(hard=False)

    # He has a face as well, for anyone low enough to see it.
    e = Shape("farmer_eye", EYE, FARMER)
    rim = lambda deg: (math.sin(math.radians(deg)) * EYE_R, math.cos(math.radians(deg)) * EYE_R)  # noqa: E731
    e.lathe([(*rim(115), "#EFE6D8"), rim(88), rim(60), (*rim(36), "#4F6B78"), (*rim(22), "#14110F"), (0, EYE_R)], EYE, WHITE, seg=20, rot=(90, 0, 0), slot="gloss", crisp=90)
    look = Vector((0.24, -0.88, 0.40)).normalized()
    e.lathe([(0.009, -0.001), (0, 0.002)], Vector(EYE) + look * EYE_R, WHITE, seg=8, rot=[math.degrees(a) for a in look.to_track_quat("Z", "Y").to_euler()], slot="gloss", crisp=90)
    e.done(hard=False)
    r = EYE_R * 1.10
    lid = Shape("farmer_lid", EYE, FARMER)  # shut, like a hen's: see hens.py
    lid.lathe([(math.sin(math.radians(d)) * r, math.cos(math.radians(d)) * r) for d in (92, 74, 52, 28)] + [(0, r)], EYE, "#CE8C67", seg=18, rot=(90, 0, 0), crisp=90)
    lid.ring(r * 0.99, 0.0065, EYE, "#7A4630", rot=(90, 0, 0), seg=18, sides=5)
    lid.done(hard=False)
    for tag, side in (("l", 1), ("r", -1)):
        b = Shape(f"farmer_brow_{tag}", (side * 0.110, -0.285, 3.052), FARMER)
        for i in range(9):
            t = i / 8
            x, y, z = side * (0.040 + 0.150 * t), -0.296 + 0.065 * t * t, 3.046 + 0.022 * math.sin(t * math.pi) - 0.012 * t
            b.tube([(x - side * 0.022, y + 0.010, z - 0.014), (x, y - 0.018, z + 0.006 * math.sin(i * 4)), (x + side * 0.052, y - 0.010, z + 0.004 - 0.012 * t)], [0.012, 0.021 - 0.007 * t, 0.003], (TACHE, "#B5AB98")[i % 2], sides=6)
        b.done(hard=False)
    m = Shape("farmer_tache", (0, -0.300, 2.880), FARMER)
    for side in (-1, 1):
        for i in range(10):
            t = i / 9
            x = side * (0.012 + 0.118 * t)
            m.tube([(x * 0.72, -0.312 + 0.050 * t, 2.892 - 0.004 * t), (x * 1.10, -0.352 + 0.072 * t, 2.866 - 0.006 * t), (x * 1.40 + side * 0.008, -0.328 + 0.082 * t, 2.808 + 0.004 * math.sin(i * 5)), (x * 1.52 + side * 0.014, -0.312 + 0.086 * t, 2.776 + 0.010 * math.sin(i * 3))],
                   [0.017, 0.029, 0.021, 0.003], (TACHE, "#BDB3A1", "#DAD2C2")[i % 3], sides=7)
    m.done(hard=False)


def arms():
    for tag, x in (("l", 1), ("r", -1)):
        a = Shape(f"farmer_arm_{tag}", (x * 0.52, 0, 2.46), FARMER)
        path = [Vector((x * 0.47, 0, 2.52)), Vector((x * 0.575, 0, 2.40)), Vector((x * 0.655, -0.005, 2.20)), Vector((x * 0.695, -0.030, 2.05)), Vector((x * 0.705, -0.060, 1.93))]
        radii = [0.150, 0.172, 0.152, 0.146, 0.140]
        fine, size = [], []
        for i in range(len(path) - 1):
            for k in range(6):
                fine.append(path[i].lerp(path[i + 1], k / 6))
                size.append(radii[i] + (radii[i + 1] - radii[i]) * k / 6 + 0.004 * math.sin((i * 6 + k) * 1.7))
        fine.append(path[-1])
        size.append(radii[-1])
        a.tube(fine, size, HIS_RED, sides=28, shade=lambda co: plaid(co, (math.atan2(co.y, (co.x - x * 0.62) * x) * 0.15 + 0.05, co.z)))
        # Sleeves rolled, once in the spring.
        a.lathe([(0.136, -0.050), (0.158, -0.044), (0.164, 0.0), (0.156, 0.046), (0.138, 0.050)], (x * 0.705, -0.063, 1.945), HIS_RED, seg=22, rot=(12, 0, 0), shade=lambda co: 0.72)
        arm = lambda co: (1.0, 1.0 - 0.10 * ramp(co.z, 1.70, 1.95), 1.0 - 0.12 * ramp(co.z, 1.70, 1.95))  # noqa: E731
        a.tube([(x * 0.705, -0.058, 1.95), (x * 0.708, -0.088, 1.84), (x * 0.706, -0.112, 1.74), (x * 0.702, -0.128, 1.655)], [0.104, 0.108, 0.088, 0.068], SKIN, sides=14, shade=arm)
        hand(a, x)
        a.done(hard=False)


def hand(a, x):
    """Both have a finger out: his right for counting, his left for showing hens the truck."""
    a.blob([(0.075, (x * 0.700, -0.135, 1.625), (0.72, 1.0, 1.0)), (0.092, (x * 0.698, -0.142, 1.560), (0.62, 1.05, 0.95)), (0.066, (x * 0.698, -0.142, 1.500), (0.70, 1.35, 0.8))],
           SKIN, voxel=0.018, tris=520, smooth=3)
    for i in range(4):
        y = -0.212 + i * 0.047
        long = (0.94, 1.05, 1.0, 0.82)[i]
        straight = i == 0
        if straight:
            path = [(x * 0.698, y, 1.515), (x * 0.692, y - 0.006, 1.440), (x * 0.688, y - 0.010, 1.375), (x * 0.686, y - 0.012, 1.310)]
        else:
            # Curled in towards his leg.
            path = [(x * 0.704, y, 1.515), (x * 0.706, y, 1.515 - 0.060 * long), (x * 0.672, y, 1.515 - 0.098 * long), (x * 0.634, y, 1.515 - 0.080 * long), (x * 0.628, y, 1.515 - 0.040 * long)]
        r = 0.0265 - 0.0015 * i
        a.tube(path, [r * 1.05] + [r] * (len(path) - 2) + [r * 0.72], SKIN, sides=8, shade=lambda co: (1.0, 0.95, 0.93))
        a.ball(r * 0.74, path[-1], SKIN, seg=8)
        a.ball(r * 1.12, path[1], "#D2946C", seg=8)
        if straight:
            a.box((0.010, 0.030, 0.034), (x * 0.664 if x > 0 else x * 0.712, y - 0.012, 1.325), "#EBC3A4", bevel=0.004)
    thumb = [(x * 0.690, -0.200, 1.590), (x * 0.660, -0.245, 1.545), (x * 0.640, -0.240, 1.490)]
    a.tube(thumb, [0.034, 0.031, 0.024], SKIN, sides=8)
    a.ball(0.0245, thumb[-1], SKIN, seg=8)


def legs():
    for tag, side in (("l", 1), ("r", -1)):
        g = Shape(f"farmer_leg_{tag}", (side * 0.23, 0, 1.42), FARMER)
        x = side * 0.25
        path, size = [], []
        for i in range(17):
            t = i / 16
            z = 1.47 - 1.03 * t
            # It sags towards the boot.
            fold = 0.011 * math.sin(t * 34) * ramp(t, 0.45, 0.95) + 0.010 * math.exp(-((t - 0.56) / 0.07) ** 2)
            path.append((side * (0.228 + 0.022 * min(1, t * 1.6)), -0.022 * math.sin(t * math.pi) * 1.2, z))
            size.append(0.238 - 0.062 * ramp(t, 0.0, 0.62) + fold)
        g.tube(path, size, DENIM, sides=18, shade=denim)
        g.lathe([(0.168, -0.055), (0.192, -0.050), (0.197, 0.0), (0.190, 0.050), (0.170, 0.055)], (x, 0, 0.455), DENIM, seg=22, shade=lambda co: 1.42)
        if side > 0:
            # A patch on the knee he kneels on.
            g.box((0.21, 0.03, 0.21), (x, -0.203, 0.865), DENIM, bevel=0.014, rot=(3, 0, 5), shade=lambda co: 1.45)
            for i in range(5):
                for dx, dz in ((-0.088 + i * 0.044, 0.092), (-0.088 + i * 0.044, -0.092), (0.092, -0.088 + i * 0.044), (-0.092, -0.088 + i * 0.044)):
                    g.box((0.020 if abs(dz) > 0.09 else 0.007, 0.010, 0.007 if abs(dz) > 0.09 else 0.020), (x + dx, -0.218 + dx * 0.05, 0.865 + dz), STITCH, bevel=0)
        # Boots: a shaft, a tongue, a toe, a welt, and laces that have been repaired.
        muddy = lambda co: tuple(1 + (m * 1.25 - 1) * (1 - ramp(co.z, 0.04, 0.17)) for m in MUD)  # noqa: E731
        g.lathe([(0.150, 0.12), (0.152, 0.20), (0.150, 0.28), (0.160, 0.36), (0.172, 0.405), (0.160, 0.415), (0.140, 0.38)], (x, 0.005, 0), BOOT, seg=20, scale=(1, 1.08, 1), shade=muddy)
        g.blob([(0.150, (x, 0.02, 0.15), (1.0, 1.08, 0.85)), (0.145, (x, -0.12, 0.135), (1.02, 1.05, 0.74)), (0.142, (x, -0.245, 0.120), (1.08, 1.0, 0.70)), (0.115, (x, -0.06, 0.235), (0.95, 1.1, 0.75))],
               BOOT, voxel=0.028, tris=620, smooth=4, shade=muddy)
        g.blob([(0.150, (x, -0.255, 0.108), (1.06, 0.92, 0.64))], "#7C5233", voxel=0.03, tris=160, smooth=2, shade=muddy)
        g.blob([(0.165, (x, y, 0.040), (1.02 if y < -0.1 else 0.90, 1.0, 0.26)) for y in (0.045, -0.04, -0.13, -0.24)], BOOT_DARK, voxel=0.024, tris=360, smooth=2, shade=muddy)
        g.box((0.255, 0.16, 0.062), (x, 0.075, 0.032), BOOT_DARK, bevel=0.012, shade=muddy)
        for i in range(4):
            z, y = 0.232 + i * 0.044, -0.172 + i * 0.022
            g.tube([(x - 0.062, y + 0.028, z), (x, y - 0.012, z + 0.014), (x + 0.062, y + 0.028, z + 0.004)], 0.0095, "#D8C7A0", sides=5)
        for s in (-1, 1):
            g.tube([(x, -0.128, 0.385), (x + s * 0.055, -0.170, 0.400), (x + s * 0.080, -0.180, 0.355), (x + s * 0.012, -0.150, 0.372)], 0.0085, "#D8C7A0", sides=5)
        g.done(hard=False)


# ---------------------------------------------------------------- his truck

def rust(co):
    """Forty years of the same road: dust up to the sills, and a sunburnt roof."""
    low = 1 - ramp(co.z, 0.70, 1.12)
    old = 0.96 + 0.05 * math.sin(co.x * 5.3 + co.z * 3) * math.sin(co.x * 2.1 - co.y * 4)
    return tuple(old * (1 + (m * 1.30 - 1) * low * 0.75) for m in MUD)


def truck():
    """Drives towards +X. Wheels are separate so they can turn: WHEELS in farmer.ts."""
    s = Shape("truck", size=TRUCK)
    paint = dict(slot="gloss", shade=rust)
    s.box((5.10, 0.90, 0.20), (-0.05, 0, 0.62), RUBBER, bevel=0.03)
    for x in (-1.72, 1.78):
        s.cyl(0.055, 1.70, (x, 0, 0.46), RUBBER, seg=10, rot=(90, 0, 0))
        s.ball(0.17, (x, 0, 0.46), RUBBER, seg=12)

    # Bonnet: narrow, high in the middle, with a crease of chrome and louvres down each side.
    s.loft([oval(x, half, 0.70, high, n) for x, half, high, n in ((0.80, 0.80, 1.585, 4.2), (1.10, 0.775, 1.590, 4.0), (1.50, 0.735, 1.585, 3.8), (1.90, 0.680, 1.560, 3.6), (2.25, 0.620, 1.515, 3.4),
                                                              (2.45, 0.580, 1.465, 3.3), (2.58, 0.540, 1.405, 3.2), (2.645, 0.490, 1.340, 3.0), (2.67, 0.420, 1.260, 2.8))], HIS_RED, **paint)
    s.tube([(0.98, 0, 1.590), (1.60, 0, 1.592), (2.20, 0, 1.545), (2.58, 0, 1.430), (2.70, 0, 1.300)], [0.020, 0.024, 0.026, 0.028, 0.012], STEEL, sides=8, slot="gloss")
    s.blob([(0.050, (2.60, 0, 1.500), (1.5, 0.6, 0.9)), (0.034, (2.50, 0, 1.545), (1.7, 0.5, 1.0))], STEEL, voxel=0.016, tris=200, smooth=2, slot="gloss")
    for y in (-1, 1):
        for i in range(6):
            s.box((0.030, 0.022, 0.20), (1.18 + i * 0.105, y * 0.722, 1.24), HIS_RED_DARK, bevel=0.008, rot=(0, 14, 0), slot="gloss")

    # Cab: a belly, a waist, and a roof that rolls over at the edges.
    s.box((1.52, 1.80, 0.82), (0.20, 0, 1.14), HIS_RED, bevel=0.15, segments=5, **paint)
    s.box((1.38, 1.66, 0.88), (0.14, 0, 1.90), HIS_RED, bevel=0.22, segments=6, taper=(0.84, 0.90), slot="gloss", shade=lambda co: 1.0 + 0.10 * ramp(co.z, 2.15, 2.34))
    s.box((0.25, 1.44, 0.040), (0.865, 0, 2.225), HIS_RED_DARK, bevel=0.016, rot=(0, 14, 0), slot="gloss")  # a peak over the windscreen
    dark = "#24343E"
    pane = lambda co: 0.80 + 0.75 * ramp(co.z - co.x * 0.25 + co.y * 0.12, 1.62, 2.05)  # noqa: E731
    for y in (-0.36, 0.36):
        s.box((0.05, 0.66, 0.45), (0.800, y, 1.945), dark, bevel=0.024, segments=3, rot=(0, -8, 0), slot="gloss", shade=pane)
        s.tube([(0.862, y * 1.75, 1.720), (0.842, y * 1.05, 1.850), (0.826, y * 0.80, 1.985)], [0.010, 0.008, 0.006], INK, sides=5)
    s.box((0.055, 0.050, 0.50), (0.808, 0, 1.945), HIS_RED, bevel=0.012, rot=(0, -8, 0), slot="gloss")
    s.box((0.04, 0.96, 0.34), (-0.505, 0, 1.96), dark, bevel=0.024, segments=3, rot=(0, 6, 0), slot="gloss", shade=pane)
    for y in (-1, 1):
        s.box((0.86, 0.045, 0.46), (0.155, y * 0.805, 1.925), dark, bevel=0.030, segments=3, rot=(y * 4, 0, 0), slot="gloss", shade=pane)
        s.box((0.032, 0.055, 0.47), (0.415, y * 0.806, 1.925), HIS_RED, bevel=0.008, rot=(y * 4, 0, 0), slot="gloss")
        # The door: its edge, its handle, and the farm's name rubbed off it.
        edge = [(-0.36, 1.48), (-0.36, 0.96), (-0.28, 0.88), (0.62, 0.88), (0.70, 0.96), (0.70, 1.48)]
        s.tube([(x, y * 0.905, z) for x, z in edge], 0.0075, HIS_RED_DARK, sides=5)
        s.box((0.20, 0.035, 0.040), (-0.20, y * 0.925, 1.43), STEEL, bevel=0.012, slot="gloss")
        s.cyl(0.026, 0.03, (-0.12, y * 0.912, 1.43), STEEL, seg=10, rot=(90, 0, 0), slot="gloss")
        s.ball(0.27, (0.17, y * 0.893, 1.22), "#D8C49A", scale=(1.0, 0.045, 0.62), seg=22, slot="gloss", shade=lambda co: 0.86 + 0.16 * math.sin(co.x * 23) * math.sin(co.z * 31))
        s.ball(0.20, (0.17, y * 0.899, 1.22), HIS_RED, scale=(1.0, 0.045, 0.58), seg=20, slot="gloss", shade=lambda co: 0.95)
        # Mirror on a bent arm.
        s.tube([(0.62, y * 0.90, 1.60), (0.70, y * 1.07, 1.72), (0.70, y * 1.09, 1.86)], 0.013, STEEL, sides=6, slot="gloss")
        s.box((0.050, 0.165, 0.250), (0.695, y * 1.12, 1.88), INK, bevel=0.022, slot="gloss")
        s.box((0.012, 0.135, 0.215), (0.668, y * 1.12, 1.88), "#C6D7DE", bevel=0.004, slot="gloss")
        # Running board and wings.
        s.box((1.78, 0.30, 0.055), (0.10, y * 0.92, 0.64), RUBBER, bevel=0.016)
        for i in range(5):
            s.box((1.66, 0.016, 0.012), (0.10, y * (0.82 + i * 0.05), 0.672), STEEL_DARK, bevel=0)
        for cx, reach in ((1.78, 1.0), (-1.72, 0.94)):
            arch = []
            for i in range(13):
                a = math.radians(-6 + i * 16)
                flare = 0.155 + 0.035 * math.sin(a) if a < math.pi else 0.12
                arch.append((max(0.09, flare), (cx + math.cos(a) * 0.605 * reach, y * 0.905, 0.46 + math.sin(a) * 0.600 * reach), (1.0, 1.18, 1.0)))
            s.blob(arch, HIS_RED, voxel=0.045, tris=820, smooth=5, **paint)
        # A headlamp sits on each front wing.
        s.lathe([(0.0, -0.30), (0.09, -0.26), (0.165, -0.12), (0.185, 0.0), (0.200, 0.010, STEEL), (0.206, 0.028), (0.186, 0.046), (0.166, 0.030)], (2.36, y * 0.80, 1.155), HIS_RED, seg=24, rot=(0, 90, 0), slot="gloss")
        s.cyl(0.050, 0.09, (2.33, y * 0.93, 0.93), "#E89A35", seg=12, bevel=0.015, rot=(0, 90, 0), slot="gloss")

    # A grille like a set of teeth.
    s.box((0.10, 1.06, 0.62), (2.660, 0, 1.040), INK, bevel=0.06, segments=3)
    s.tube([(2.725, -0.50, 0.80), (2.725, -0.53, 1.10), (2.720, -0.40, 1.33), (2.715, 0, 1.37), (2.720, 0.40, 1.33), (2.725, 0.53, 1.10), (2.725, 0.50, 0.80), (2.725, 0, 0.77), (2.725, -0.50, 0.80)], 0.036, STEEL, sides=8, slot="gloss")
    for i in range(5):
        z = 0.875 + i * 0.090
        s.tube([(2.715, -0.49, z), (2.765, -0.22, z), (2.775, 0, z), (2.765, 0.22, z), (2.715, 0.49, z)], 0.026, STEEL, sides=8, slot="gloss")
    s.tube([(2.62, -0.98, 0.60), (2.82, -0.84, 0.60), (2.875, -0.40, 0.60), (2.885, 0, 0.60), (2.875, 0.40, 0.60), (2.82, 0.84, 0.60), (2.62, 0.98, 0.60)], 0.088, STEEL, sides=12, slot="gloss", flat=0.55)
    for y in (-0.46, 0.46):
        s.box((0.090, 0.095, 0.27), (2.915, y, 0.63), STEEL, bevel=0.036, segments=3, slot="gloss")
    s.box((0.022, 0.46, 0.20), (2.945, 0, 0.625), "#E8DDB8", bevel=0.008)
    for i, w in enumerate((0.05, 0.03, 0.05, 0.0, 0.05, 0.05)):
        if w:
            s.box((0.012, w, 0.105), (2.957, -0.175 + i * 0.070, 0.625), HIS_RED_DARK, bevel=0.004)

    # The bed, planked. The slats are for passengers.
    grain = lambda co: 0.94 + 0.13 * math.sin(co.x * 7 + co.z * 31 + co.y * 13)  # noqa: E731
    for i in range(9):
        s.box((2.42, 0.196, 0.075), (-1.55, -0.824 + i * 0.206, 1.055 + 0.005 * math.sin(i * 7)), (WOOD_DARK, "#8A5C37", "#724A2B")[i % 3], bevel=0.010, segments=1, shade=grain)
    s.box((2.42, 1.70, 0.10), (-1.55, 0, 0.96), RUBBER, bevel=0.01)
    for side in (-0.90, 0.90):
        for i, z in enumerate((1.28, 1.58, 1.88, 2.18)):
            tone = (WOOD, "#A66F3D", "#BC8450", "#AB7440")[(i + (side > 0)) % 4]
            s.box((2.44, 0.052, 0.170), (-1.55, side, z), tone, bevel=0.012, rot=(0, 0.6 * math.sin(i * 5 + side), 0), shade=grain)
        for x in (-2.68, -1.93, -1.17, -0.42):
            s.box((0.105, 0.085, 1.34), (x, side * 1.045, 1.645), WOOD_DARK, bevel=0.015, shade=grain)
            s.box((0.135, 0.105, 0.085), (x, side * 1.045, 1.075), INK, bevel=0.010)
            for z in (1.28, 1.58, 1.88, 2.18):
                s.ball(0.020, (x, side * 1.105, z), STEEL_DARK, scale=(1, 0.5, 1), seg=8, slot="gloss")
    for i, z in enumerate((1.28, 1.58, 1.88, 2.18)):
        s.box((0.055, 1.80, 0.170), (-0.42, 0, z), (WOOD, "#A66F3D")[i % 2], bevel=0.012, shade=grain)
    s.box((0.09, 1.80, 0.16), (-2.74, 0, 1.13), WOOD, bevel=0.015, shade=grain)
    # A chain across the back.
    for i in range(17):
        t = i / 16 * 2 - 1
        s.ring(0.040, 0.012, (-2.73, t * 0.86, 1.80 - 0.20 * (1 - t * t)), STEEL_DARK, rot=(90, 0, 0) if i % 2 else (0, 0, 90), scale=(1, 1, 1), seg=8, sides=5, slot="gloss")
    for y in (-0.76, 0.76):
        s.box((0.07, 0.17, 0.12), (-2.80, y, 0.94), "#C22F25", bevel=0.024, slot="gloss")
        s.box((0.03, 0.34, 0.34), (-2.42, y * 1.18, 0.42), RUBBER, bevel=0.01)
    s.tube([(0.9, -0.55, 0.52), (-1.2, -0.62, 0.46), (-2.55, -0.62, 0.48), (-2.90, -0.62, 0.45)], 0.050, "#6E5A4C", sides=8)
    # Straw, from the last lot.
    for i in range(54):
        x, y = -1.55 + 1.05 * math.sin(i * 2.1), 0.76 * math.cos(i * 1.3)
        z = 1.104 + 0.012 * (i % 3)
        s.tube([(x, y, z), (x + 0.10 * math.cos(i), y + 0.10 * math.sin(i), z + 0.022), (x + 0.20 * math.cos(i + 0.3), y + 0.20 * math.sin(i + 0.3), z + 0.006)], 0.011, (STRAW, STRAW_DARK)[i % 2], sides=4)
    s.done()

    w = Shape("truck_wheel", size=TRUCK)
    w.lathe([(0.250, -0.115), (0.300, -0.146), (0.400, -0.152), (0.440, -0.128), (0.448, -0.06), (0.450, 0.0), (0.448, 0.06), (0.440, 0.128), (0.400, 0.152), (0.300, 0.146), (0.250, 0.115)], (0, 0, 0), RUBBER, seg=36, rot=(90, 0, 0), crisp=60)
    for i in range(26):
        a = math.tau * i / 26
        for side in (-1, 1):
            w.box((0.034, 0.115, 0.064), (math.sin(a) * 0.442, side * 0.066, math.cos(a) * 0.442), "#232529", bevel=0, rot=(0, math.degrees(a), side * 16))
    for side in (-1, 1):
        dish = [(0.258, -0.02, "#E9DFC6"), (0.262, 0.030), (0.236, 0.034), (0.205, -0.012), (0.150, 0.000, STEEL), (0.140, 0.040), (0.085, 0.066), (0.0, 0.074)]
        w.lathe(dish, (0, -side * 0.112, 0), BONE, seg=28, rot=(90 * side, 0, 0), slot="gloss")
        for i in range(6):
            a = math.tau * i / 6
            w.ball(0.019, (math.cos(a) * 0.180, -side * 0.112, math.sin(a) * 0.180), STEEL_DARK, seg=6, slot="gloss")
    w.done(hard=False)

    g = Shape("truck_lights", size=TRUCK)
    for y in (-0.80, 0.80):
        g.lathe([(0.176, 0.0), (0.160, 0.030), (0.110, 0.052), (0.0, 0.064)], (2.372, y, 1.155), "#FFF1C4", seg=22, rot=(0, 90, 0), slot="glow", crisp=90, shade=lambda co: 0.92 + 0.08 * math.sin(co.y * 120))
    g.done(hard=False)
