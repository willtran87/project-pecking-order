"""Downtown, as far as the kerb and a little beyond.

There are forty trees and forty cars at the edges of the picture, so both have to
look right from a long way off and cost very little.
"""

import math

from palette import *  # noqa: F403
from shapes import Shape, oval, ramp


def street():
    tree()
    planter()
    streetlamp()
    car()
    rooftop()


def tree():
    s = Shape("tree", size=TREE)
    # An iron grate, a trunk with a fork in it, and a crown in clumps.
    s.lathe([(0.0, 0.004), (0.20, 0.004), (0.22, 0.026, INK_SOFT), (0.60, 0.026), (0.62, 0.0)], (0, 0, 0), "#3B322B", seg=24)
    for i in range(12):
        a = math.tau * i / 12
        s.box((0.30, 0.022, 0.006), (math.cos(a) * 0.41, math.sin(a) * 0.41, 0.029), INK, bevel=0, rot=(0, 0, math.degrees(a)))
    bark = lambda co: 0.86 + 0.16 * math.sin(math.atan2(co.y, co.x) * 5 + co.z * 4)  # noqa: E731
    s.tube([(0, 0, 0), (0.025, 0, 0.25), (0.05, 0.01, 0.9), (0.02, 0, 1.55), (0.0, 0.0, 2.1)], [0.175, 0.125, 0.105, 0.098, 0.07], "#6A594E", sides=9, shade=bark)
    s.tube([(0.03, 0, 1.45), (0.22, 0.06, 1.85), (0.40, 0.10, 2.25)], [0.070, 0.055, 0.035], "#6A594E", sides=6, shade=bark)
    s.tube([(0.03, 0, 1.55), (-0.18, 0.05, 1.95), (-0.38, 0.10, 2.35)], [0.065, 0.050, 0.030], "#6A594E", sides=6, shade=bark)
    clumps = [
        (0.62, (0.0, 0.0, 2.70)), (0.50, (0.52, 0.10, 2.48)), (0.48, (-0.54, 0.10, 2.58)), (0.47, (0.08, -0.52, 2.46)), (0.46, (-0.02, 0.52, 2.56)),
        (0.45, (0.36, -0.28, 2.98)), (0.44, (-0.36, -0.24, 3.05)), (0.42, (0.28, 0.34, 3.14)), (0.40, (-0.30, 0.30, 3.18)), (0.44, (0.02, 0.0, 3.46)),
    ]

    def leaves(co):
        # Every clump has its own shadow under it.
        near = min(clumps, key=lambda c: (co.x - c[1][0]) ** 2 + (co.y - c[1][1]) ** 2 + (co.z - c[1][2]) ** 2 - c[0] ** 2)
        under = ramp(co.z - near[1][2], -near[0] * 0.95, near[0] * 0.75)
        k = (0.56 + 0.44 * under) * (0.80 + 0.30 * ramp(co.z, 2.0, 3.8))
        return (k * (1.0 + 0.16 * under), k * 1.02, k * 0.92)
    s.blob([(r, at, (1, 1, 0.92)) for r, at in clumps], LEAF, voxel=0.085, tris=980, smooth=1, shade=leaves)
    s.done(hard=False)


def planter():
    s = Shape("planter")  # 3 wide
    s.box((3.0, 0.90, 0.46), (0, 0, 0.23), CONCRETE, bevel=0.03, shade=lambda co: 0.90 + 0.10 * ramp(co.z, 0.0, 0.25))
    s.box((3.08, 0.98, 0.09), (0, 0, 0.475), "#BCC1C0", bevel=0.026, segments=3)
    s.box((2.80, 0.72, 0.04), (0, 0, 0.512), "#3B322B", bevel=0)
    for x in (-0.75, 0.75):
        s.box((1.30, 0.012, 0.25), (x, -0.452, 0.225), "#A3A9A9", bevel=0.006)
    clumps = [(0.40 + 0.03 * math.sin(i * 5), (-1.1 + i * 0.55, 0.03 * (-1) ** i, 0.70 + 0.03 * math.cos(i * 3))) for i in range(5)]
    s.blob([(r, at, (0.95, 0.86, 0.95)) for r, at in clumps], LEAF_DARK, voxel=0.055, tris=900, smooth=2, shade=lambda co: 0.62 + 0.52 * ramp(co.z, 0.55, 1.06))
    # Something in season.
    for i in range(22):
        r, (cx, cy, cz) = clumps[i % 5]
        a, up = i * 2.399, 0.35 + 0.55 * ((i * 7) % 5) / 4
        out = math.sqrt(max(0.0, 1 - up * up))
        s.ball(0.046, (cx + math.cos(a) * out * r * 0.93, cy + math.sin(a) * out * r * 0.84, cz + up * r * 0.93), ("#F3E3B4", "#E88C76", WHITE)[i % 3], scale=(1, 1, 0.7), seg=6)
    s.done()


def streetlamp():
    s = Shape("streetlamp", size=LAMPPOST)  # the arm reaches over the road
    s.lathe([(0.0, 0.0), (0.200, 0.0), (0.205, 0.040), (0.165, 0.075), (0.150, 0.420), (0.165, 0.440), (0.165, 0.485), (0.105, 0.530), (0.080, 0.600), (0.0, 0.600)], (0, 0, 0), INK, seg=18)
    s.box((0.15, 0.03, 0.22), (0, 0.145, 0.25), INK_SOFT, bevel=0.010)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        s.ball(0.022, (math.cos(a) * 0.182, math.sin(a) * 0.182, 0.055), STEEL_DARK, seg=6)
    s.cyl(0.075, 5.1, (0, 0, 3.05), INK_SOFT, r2=0.055, seg=14)
    s.ring(0.070, 0.016, (0, 0, 2.60), INK, seg=14, sides=6)
    s.tube([(0, 0, 5.50), (0, -0.06, 5.68), (0, -0.25, 5.80), (0, -0.65, 5.85), (0, -1.15, 5.86)], [0.056, 0.054, 0.050, 0.047, 0.045], INK_SOFT, sides=10)
    s.tube([(0, 0, 5.15), (0, -0.30, 5.55), (0, -0.62, 5.83)], 0.018, INK_SOFT, sides=6)
    s.box((0.32, 0.84, 0.13), (0, -1.40, 5.85), INK_SOFT, bevel=0.050, segments=4, taper=(0.66, 0.86))
    s.box((0.22, 0.62, 0.03), (0, -1.42, 5.775), "#FFF1C4", bevel=0.01, slot="glow")
    s.done()


def car():
    s = Shape("car", size=SEDAN)  # a company sedan pointing at +X. White: painted in the game
    trim, dark = "#3A4248", "#24313A"
    n, count = 5.5, 20
    s.loft([oval(x, half, low, high, n, count) for x, half, low, high in (
        (-2.150, 0.700, 0.460, 0.800), (-2.120, 0.765, 0.410, 0.850), (-1.960, 0.802, 0.370, 0.888), (-1.20, 0.815, 0.360, 0.912), (0.0, 0.820, 0.360, 0.915),
        (0.95, 0.812, 0.360, 0.900), (1.70, 0.795, 0.370, 0.850), (2.030, 0.770, 0.390, 0.812), (2.130, 0.735, 0.420, 0.775), (2.155, 0.680, 0.460, 0.735))], WHITE, slot="gloss")
    # Glass all round, with a roof on it and a pillar at every corner.
    s.loft([oval(x, half, 0.80, high, 5.0, count) for x, half, high in ((-1.50, 0.700, 0.900), (-1.02, 0.665, 1.315), (0.36, 0.665, 1.315), (0.98, 0.710, 0.900))], dark, slot="gloss", crisp=25)
    s.loft([oval(x, half, 1.285, high, 4.0, count) for x, half, high in ((-1.10, 0.585, 1.318), (-1.02, 0.640, 1.352), (-0.35, 0.655, 1.385), (0.28, 0.645, 1.362), (0.42, 0.595, 1.322))], WHITE, slot="gloss")
    for y in (-1, 1):
        for a, b, w in (((-1.50, 0.700, 0.880), (-1.04, 0.640, 1.320), 0.060), ((0.99, 0.708, 0.880), (0.37, 0.640, 1.320), 0.042), ((-0.34, 0.735, 0.880), (-0.34, 0.662, 1.330), 0.036)):
            s.tube([(a[0], y * a[1], a[2]), (b[0], y * b[1], b[2])], w, WHITE, sides=6, slot="gloss", flat=0.6)
        for x in (-1.32, 1.32):  # arches
            s.cyl(0.385, 0.06, (x, y * 0.796, 0.36), dark, seg=16, bevel=0, rot=(90, 0, 0))
        for x in (-1.10, -0.34, 0.80):
            s.box((0.010, 0.012, 0.44), (x, y * 0.818, 0.665), "#8C969B", bevel=0, segments=1)
        for x in (-0.50, 0.24):
            s.box((0.14, 0.030, 0.030), (x + 0.02, y * 0.826, 0.790), trim, bevel=0)
        s.box((3.90, 0.022, 0.050), (0, y * 0.822, 0.600), trim, bevel=0)
        s.box((0.075, 0.13, 0.095), (0.80, y * 0.805, 0.955), WHITE, bevel=0.028, segments=2, slot="gloss")
        # Lamps, front and back.
        s.box((0.07, 0.34, 0.135), (2.125, y * 0.520, 0.665), "#EEF4F6", bevel=0.022, segments=1, slot="gloss")
        s.box((0.07, 0.09, 0.135), (2.095, y * 0.725, 0.665), "#F0A03C", bevel=0.018, segments=1, slot="gloss")
        s.box((0.07, 0.40, 0.140), (-2.125, y * 0.500, 0.700), RED, bevel=0.020, segments=1, slot="gloss")
        for x in (-1.32, 1.32):
            s.lathe([(0.210, -0.10), (0.300, -0.10), (0.330, -0.070), (0.330, 0.070), (0.300, 0.100), (0.205, 0.092), (0.195, 0.066, STEEL), (0.120, 0.082), (0.060, 0.098), (0.0, 0.100)], (x, y * 0.745, 0.33), RUBBER, seg=16, rot=(90 * -y, 0, 0), slot="gloss")
            for i in range(5):
                a = math.tau * i / 5
                s.box((0.036, 0.010, 0.055), (x + math.sin(a) * 0.135, y * 0.828, 0.33 + math.cos(a) * 0.135), INK, bevel=0, rot=(0, math.degrees(a), 0))
    for x in (-2.13, 2.13):
        s.box((0.17, 1.60, 0.165), (x, 0, 0.455), trim, bevel=0.050)
        s.box((0.020, 0.36, 0.10), (math.copysign(2.222, x), 0, 0.470), "#F3F0DC", bevel=0)
    s.box((0.05, 0.62, 0.105), (2.135, 0, 0.665), INK, bevel=0, slot="gloss")
    for i in range(3):
        s.box((0.03, 0.58, 0.012), (2.162, 0, 0.635 + i * 0.030), STEEL, bevel=0)
    s.tube([(-1.35, 0.52, 0.88), (-1.42, 0.54, 1.50)], [0.009, 0.004], trim, sides=4)
    s.done()


def rooftop():
    s = Shape("rooftop")  # air handling, about 6 by 4
    s.box((2.6, 2.2, 1.5), (-1.5, 0.4, 0.75), CONCRETE, bevel=0.04)
    s.box((2.74, 2.34, 0.13), (-1.5, 0.4, 1.50), "#BDC2C2", bevel=0.03)
    s.box((0.72, 0.05, 1.16), (-1.95, -0.715, 0.60), INK_SOFT, bevel=0.02)
    s.ball(0.035, (-1.70, -0.755, 0.60), STEEL, seg=8, slot="gloss")
    for i in range(6):
        s.box((0.80, 0.040, 0.035), (-0.85, -0.715, 0.62 + i * 0.085), STEEL_DARK, bevel=0, rot=(28, 0, 0))
    for x, y in ((0.9, 0.9), (0.9, -0.9), (2.5, 0.9)):
        s.box((1.3, 1.3, 0.72), (x, y, 0.47), STEEL, bevel=0.05, segments=3)
        s.box((1.12, 1.12, 0.12), (x, y, 0.07), INK_SOFT, bevel=0)
        for i in range(5):
            s.box((1.08, 0.020, 0.045), (x, y - 0.655, 0.26 + i * 0.10), STEEL_DARK, bevel=0)
            s.box((0.020, 1.08, 0.045), (x + 0.655, y, 0.26 + i * 0.10), STEEL_DARK, bevel=0)
        s.lathe([(0.0, 0.0, INK), (0.455, 0.0), (0.470, 0.075, STEEL), (0.525, 0.080), (0.535, 0.0)], (x, y, 0.83), INK, seg=24)
        for k in range(5):
            s.box((0.42, 0.13, 0.014), (x + math.cos(k * 1.2566) * 0.23, y + math.sin(k * 1.2566) * 0.23, 0.862), STEEL_DARK, bevel=0, rot=(16, 0, k * 72))
        s.cyl(0.075, 0.05, (x, y, 0.875), STEEL, seg=12, bevel=0.012)
    s.tube([(2.5, 0.2, 0.3), (2.5, -0.9, 0.3), (2.42, -1.12, 0.3), (2.2, -1.2, 0.3), (1.6, -1.2, 0.3)], 0.12, STEEL_DARK, sides=10)
    # Somebody's television.
    s.tube([(-2.4, 1.1, 1.5), (-2.4, 1.1, 3.0)], 0.028, STEEL_DARK, sides=6)
    for i in range(4):
        s.tube([(-2.4 - 0.36 + 0.05 * i, 1.1, 2.45 + i * 0.16), (-2.4 + 0.36 - 0.05 * i, 1.1, 2.45 + i * 0.16)], 0.016, STEEL_DARK, sides=5)
    s.done()
