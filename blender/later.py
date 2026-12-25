"""What the later offices sell, and Downtown does not.

These stand out in the room, in front of what lines the wall, so all but a few of
them are low. The farmer's red and straw are his, here as everywhere else.
"""

import math

from office import PORCELAIN, TAN
from palette import *  # noqa: F403
from shapes import Shape, curve, ramp

BRASS = "#C98A1E"
FELT = "#4E8B4A"
FELT_LIGHT = "#5F9E57"


def later():
    speakers()
    parking()
    wallboard()
    switchboard()
    tennis()
    noise()
    vending()
    polisher()
    ticker()
    green()
    statue()


def speakers():
    """An amplifier with a microphone on it, and three horns up a pole."""
    s = Shape("asset_speakers")
    s.box((0.98, 0.62, 0.08), (0, 0, 0.04), INK, bevel=0.012)
    s.box((0.94, 0.58, 0.86), (0, 0, 0.51), SLATE, bevel=0.030, segments=3)
    s.box((1.00, 0.64, 0.050), (0, 0, 0.965), PETROL_DARK, bevel=0.018, segments=3, slot="gloss")
    # Two units and a drawer, screwed in at the corners.
    for z, h, tone in ((0.750, 0.250, INK), (0.480, 0.250, INK), (0.215, 0.230, SLATE_DARK)):
        s.box((0.82, 0.030, h), (0, -0.290, z), tone, bevel=0.010, slot="gloss")
        for x in (-0.385, 0.385):
            for dz in (-1, 1):
                s.cyl(0.012, 0.010, (x, -0.308, z + dz * (h / 2 - 0.030)), STEEL, seg=8, bevel=0, rot=(90, 0, 0), slot="gloss")
    # Six knobs, one of them further round than the rest, and a pair of needles.
    for i in range(6):
        x = -0.300 + i * 0.075
        s.cyl(0.026, 0.034, (x, -0.318, 0.700), PORCELAIN, seg=14, bevel=0.006, rot=(90, 0, 0), slot="gloss")
        a = math.radians(-40 + 34 * ((i * 3) % 4) if i != 4 else 130)
        s.box((0.005, 0.006, 0.020), (x + math.sin(a) * 0.014, -0.337, 0.700 + math.cos(a) * 0.014), INK, bevel=0, rot=(0, math.degrees(a), 0))
    for x in (0.190, 0.320):
        s.box((0.105, 0.012, 0.080), (x, -0.308, 0.790), "#FFE3A0", bevel=0.005, slot="glow")
        s.box((0.005, 0.006, 0.058), (x + 0.012, -0.317, 0.785), INK, bevel=0, rot=(0, 24, 0))
    for i in range(8):
        s.box((0.026, 0.010, 0.018 + 0.010 * ((i * 5) % 4)), (-0.300 + i * 0.040, -0.309, 0.800), ("#7BE08C", YOLK)[i > 5], bevel=0, slot="glow")
    # Which departments can hear it.
    for i in range(6):
        s.box((0.080, 0.022, 0.045), (-0.290 + i * 0.116, -0.312, 0.520), (TEAL, TEAL, YOLK, TEAL, TEAL, TEAL)[i], bevel=0.008, slot="gloss")
        s.box((0.070, 0.006, 0.020), (-0.290 + i * 0.116, -0.307, 0.440), PORCELAIN, bevel=0)
    s.box((0.26, 0.024, 0.022), (0, -0.316, 0.250), STEEL, bevel=0.008, slot="gloss")
    # Good morning, everybody.
    s.lathe([(0.0, 0.0), (0.105, 0.0), (0.108, 0.014), (0.085, 0.036), (0.0, 0.042)], (-0.12, -0.10, 0.990), INK, seg=22, slot="gloss")
    s.box((0.052, 0.030, 0.018), (-0.12, -0.175, 1.018), YOLK, bevel=0.006, rot=(20, 0, 0), slot="gloss")
    s.tube(curve([(-0.12, -0.08, 1.020), (-0.12, -0.05, 1.150), (-0.12, -0.08, 1.270), (-0.12, -0.17, 1.330)], 4), 0.011, STEEL, sides=8, slot="gloss")
    s.ball(0.043, (-0.12, -0.200, 1.342), STEEL_DARK, scale=(0.9, 1.25, 0.9), rot=(18, 0, 0), seg=14)
    s.ring(0.040, 0.007, (-0.12, -0.176, 1.336), STEEL, rot=(108, 0, 0), seg=16, sides=6, slot="gloss")
    # The pole, and its horns.
    s.cyl(0.042, 2.12, (0.30, 0.14, 2.03), STEEL, seg=12, slot="gloss")
    s.lathe([(0.0, 0.0), (0.095, 0.0), (0.095, 0.014), (0.055, 0.050), (0.046, 0.060)], (0.30, 0.14, 0.990), STEEL_DARK, seg=16, slot="gloss")
    s.ball(0.055, (0.30, 0.14, 3.10), STEEL_DARK, seg=12, slot="gloss")
    horn = [(0.0, -0.300), (0.070, -0.295), (0.078, -0.230), (0.040, -0.190), (0.036, -0.120), (0.060, -0.040), (0.115, 0.060), (0.205, 0.140), (0.285, 0.178), (0.292, 0.190), (0.280, 0.188), (0.195, 0.130), (0.100, 0.040), (0.030, -0.060, INK_SOFT), (0.0, -0.070)]
    for turn, z, tip in ((-28, 2.86, 80), (52, 2.62, 78), (-112, 2.52, 76)):
        r = math.radians(turn)
        # It points down at the desks a little.
        s.lathe(horn, (0.30 + math.sin(r) * 0.30, 0.14 - math.cos(r) * 0.30, z), PUTTY, seg=22, rot=(tip + 22, 0, turn), slot="gloss", crisp=60)
        s.box((0.050, 0.18, 0.040), (0.30 + math.sin(r) * 0.09, 0.14 - math.cos(r) * 0.09, z + 0.01), STEEL_DARK, bevel=0.008, rot=(0, 0, turn))
    s.tube(curve([(0.34, 0.17, 2.50), (0.42, 0.20, 1.90), (0.38, 0.22, 1.30), (0.34, 0.24, 0.98)], 4), 0.012, INK, sides=6)
    s.done()


def parking():
    """The sign. The bay itself is painted on the road: see office.ts."""
    s = Shape("asset_parking")
    s.box((0.74, 0.74, 0.40), (0, 0, 0.20), CONCRETE, bevel=0.030, taper=(0.88, 0.88))
    s.box((0.60, 0.60, 0.030), (0, 0, 0.402), "#3B322B", bevel=0)
    for i in range(11):
        a, r = i * 2.399, 0.10 + 0.17 * ((i * 7) % 5) / 4
        s.ball(0.085, (math.cos(a) * r, math.sin(a) * r, 0.440 + 0.020 * (i % 3)), (LEAF, LEAF_DARK)[i % 2], scale=(1, 1, 0.85), seg=10)
    s.cyl(0.048, 1.75, (0, 0, 1.24), STEEL, seg=14, slot="gloss")
    s.ball(0.060, (0, 0, 2.13), STEEL_DARK, seg=12, slot="gloss")
    # The lettering is a canvas texture, on the front of this.
    s.box((1.36, 0.070, 0.92), (0, -0.040, 1.62), PORCELAIN, bevel=0.050, segments=4, slot="gloss")
    for z in (1.36, 1.88):
        s.box((0.16, 0.050, 0.050), (0, 0.030, z), STEEL_DARK, bevel=0.010)
    # Two posts and a chain, for anybody who does not read.
    for x in (-1.55, 1.55):
        s.lathe([(0.0, 0.0), (0.120, 0.0), (0.120, 0.030), (0.078, 0.050), (0.074, 0.560), (0.086, 0.575), (0.086, 0.615), (0.060, 0.660), (0.0, 0.675)], (x, 0, 0), INK, seg=18, slot="gloss")
        s.cyl(0.080, 0.075, (x, 0, 0.470), YOLK, seg=18, bevel=0, slot="gloss")
        side = 1 if x > 0 else -1
        for i in range(13):
            t = (i + 0.5) / 13
            z = 0.565 - 0.235 * (1 - (2 * t - 1) ** 2) * 0.9
            s.ring(0.034, 0.0095, (side * (0.38 + 1.10 * t), 0, z), STEEL, rot=(90 if i % 2 else 0, 0, 0), scale=(1.35, 1, 1), seg=10, sides=5, slot="gloss")
    s.done()


def wallboard():
    """Hangs over the meeting room. What it says is a canvas texture."""
    s = Shape("asset_wallboard")
    s.box((4.40, 0.16, 1.06), (0, 0.02, 3.06), INK, bevel=0.034, segments=3, slot="gloss")
    s.box((4.20, 0.030, 0.86), (0, -0.062, 3.06), BLACK, bevel=0.010)
    for x in (-1.6, 1.6):
        s.box((0.12, 0.10, 0.14), (x, 0.06, 3.60), STEEL_DARK, bevel=0.016)
        s.cyl(0.018, 0.20, (x, 0.05, 3.70), STEEL, seg=8, bevel=0, slot="gloss")
    # Three lamps along the bottom, for how things stand.
    for i, c in enumerate(("#7BE08C", YOLK, "#6FC3DA")):
        s.cyl(0.026, 0.026, (1.80 + i * 0.105, -0.070, 2.585), c, seg=12, bevel=0.006, rot=(90, 0, 0), slot="glow")
    s.box((0.34, 0.012, 0.045), (-1.94, -0.066, 2.585), STEEL, bevel=0.004, slot="gloss")
    s.done()


def switchboard():
    """An operator's position, and nobody sitting at it."""
    s = Shape("asset_switchboard")
    s.box((1.92, 0.64, 0.10), (0, 0.04, 0.05), INK, bevel=0)
    s.box((1.96, 0.60, 0.64), (0, 0.06, 0.42), PETROL, bevel=0.030, segments=3)
    s.box((1.96, 0.34, 1.12), (0, 0.19, 1.27), PETROL, bevel=0.030, segments=3)
    s.box((2.04, 0.42, 0.070), (0, 0.19, 1.860), PETROL_DARK, bevel=0.022, segments=3, slot="gloss")
    for x in (-0.60, 0.0, 0.60):
        s.box((0.53, 0.020, 0.44), (x, -0.245, 0.42), PETROL_DARK, bevel=0.010)
    # The jacks: a hole for every desk, with a lamp over it.
    s.box((1.80, 0.030, 0.98), (0, 0.010, 1.300), "#D9D7CD", bevel=0.012)
    for r in range(4):
        z = 1.690 - r * 0.235
        s.box((1.72, 0.010, 0.026), (0, -0.008, z + 0.078), TAN, bevel=0)
        for c in range(12):
            x = -0.770 + c * 0.140
            s.lathe([(0.026, 0.0), (0.028, 0.012), (0.017, 0.016), (0.014, 0.004, BLACK), (0.0, 0.004)], (x, -0.005, z - 0.030), BRASS, seg=10, rot=(90, 0, 0), slot="gloss")
            s.cyl(0.013, 0.010, (x, -0.008, z + 0.032), "#8E7B52", seg=8, bevel=0, rot=(90, 0, 0), slot="gloss")
    # A desk with keys on it, and cords that come up out of it.
    s.box((1.92, 0.50, 0.060), (0, -0.220, 0.770), LAMINATE, bevel=0.018, rot=(6, 0, 0))
    for c in range(12):
        x = -0.770 + c * 0.140
        s.box((0.030, 0.050, 0.040), (x, -0.330, 0.795), (PORCELAIN, YOLK)[c in (3, 8)], bevel=0.008, rot=(-14, 0, 0), slot="gloss")
        if c not in (1, 2, 4, 6, 9, 11):
            s.cyl(0.015, 0.070, (x, -0.120, 0.840), BRASS, seg=8, bevel=0.003, slot="gloss")
            s.cyl(0.019, 0.050, (x, -0.120, 0.812), INK, seg=8, bevel=0.003)
    for i, (a, c, r) in enumerate(((1, 4, 0), (2, 0, 2), (4, 7, 1), (6, 3, 3), (9, 11, 0), (11, 8, 2))):
        x0, x1, z = -0.770 + a * 0.140, -0.770 + c * 0.140, 1.660 - r * 0.235
        tone = (TEAL, YOLK, INK, "#8BAA7C", INK, TEAL)[i]
        low = min(z, 1.0) - 0.05
        s.tube(curve([(x0, -0.120, 0.800), (x0 * 0.8 + x1 * 0.2, -0.200, low + 0.10), (x0 * 0.3 + x1 * 0.7, -0.190, (low + z) / 2), (x1, -0.095, z)], 5), 0.0115, tone, sides=6, slot="gloss")
        s.cyl(0.018, 0.085, (x1, -0.055, z), INK, seg=8, bevel=0.004, rot=(90, 0, 0), slot="gloss")
    # Her headset, on its hook. There is no her.
    s.tube(curve([(0.985, -0.02, 1.36), (0.995, -0.02, 1.50), (0.995, 0.09, 1.57), (0.995, 0.20, 1.50), (0.985, 0.20, 1.36)], 3), 0.012, INK, sides=6, slot="gloss")
    for y in (-0.02, 0.20):
        s.cyl(0.046, 0.034, (0.998, y, 1.345), INK_SOFT, seg=14, bevel=0.010, rot=(0, 90, 0))
    # A stool, tucked nearly in.
    s.lathe([(0.0, -0.040), (0.205, -0.036), (0.225, -0.010), (0.215, 0.026), (0.12, 0.036), (0.0, 0.034)], (-0.20, -0.660, 0.560), TEAL, seg=24)
    s.cyl(0.028, 0.46, (-0.20, -0.660, 0.300), STEEL, seg=12, slot="gloss")
    s.lathe([(0.0, 0.0), (0.200, 0.0), (0.205, 0.014), (0.07, 0.050), (0.0, 0.052)], (-0.20, -0.660, 0.004), STEEL, seg=24, slot="gloss")
    s.done()

    lamp = Shape("switchboard_lights")
    for r in range(4):
        for c in range(12):
            if (r * 5 + c * 7) % 6 == 0:
                lamp.ball(0.019, (-0.770 + c * 0.140, -0.016, 1.722 - r * 0.235), "#FFD166", scale=(1, 0.6, 1), seg=8, slot="glow")
    lamp.done()


def tennis():
    s = Shape("asset_tennis")
    top, z = "#2F6A72", 0.735
    s.box((2.70, 1.46, 0.045), (0, 0, z), top, bevel=0.012, slot="gloss")
    s.box((2.66, 1.42, 0.060), (0, 0, z - 0.045), INK, bevel=0.010)
    for x in (-1.325, 1.325):
        s.box((0.032, 1.44, 0.004), (x, 0, z + 0.0235), WHITE, bevel=0)
    for y in (-0.705, 0.0, 0.705):
        s.box((2.68, 0.030 if y else 0.014, 0.004), (0, y, z + 0.0235), WHITE, bevel=0)
    # The net, made of net.
    for y in (-0.80, 0.80):
        s.cyl(0.014, 0.21, (0, y, z + 0.100), INK, seg=8, bevel=0.003, slot="gloss")
        s.box((0.050, 0.10, 0.030), (0, y * 0.955, z - 0.020), INK, bevel=0.008)
    s.box((0.012, 1.60, 0.022), (0, 0, z + 0.190), WHITE, bevel=0.003)
    for i in range(33):
        s.box((0.004, 0.004, 0.155), (0, -0.785 + i * 0.049, z + 0.105), "#DCE3E2", bevel=0)
    for i in range(4):
        s.box((0.004, 1.58, 0.004), (0, 0, z + 0.040 + i * 0.037), "#DCE3E2", bevel=0)
    # Legs that fold, on wheels that do not go straight.
    for x in (-0.92, 0.92):
        for y in (-0.55, 0.55):
            s.tube([(x, y, 0.68), (x * 1.06, y, 0.07)], 0.024, STEEL, sides=8, slot="gloss")
            s.cyl(0.046, 0.030, (x * 1.06, y, 0.047), RUBBER, seg=12, bevel=0.008, rot=(90, 0, 0))
        s.tube([(x * 1.03, -0.55, 0.36), (x * 1.03, 0.55, 0.36)], 0.016, STEEL, sides=8, slot="gloss")
        s.tube([(x * 1.03, 0, 0.36), (x * 0.35, 0, 0.66)], 0.013, STEEL_DARK, sides=6, slot="gloss")
    # Somebody has only just put these down.
    for x, y, turn, tone in ((-0.82, -0.34, 28, TEAL), (0.74, 0.30, 205, YOLK)):
        r = math.radians(turn)
        s.cyl(0.115, 0.020, (x, y, z + 0.036), tone, seg=22, bevel=0.005, slot="gloss")
        s.cyl(0.111, 0.024, (x, y, z + 0.035), TAN, seg=22, bevel=0.002)
        s.box((0.115, 0.038, 0.028), (x + math.cos(r) * 0.160, y + math.sin(r) * 0.160, z + 0.038), WOOD, bevel=0.011, rot=(0, 0, turn))
    s.ball(0.030, (-0.48, 0.18, z + 0.052), WHITE, seg=14, slot="gloss")
    s.done()


def noise():
    """It makes a sound like nothing at all, as loudly as it can."""
    s = Shape("asset_noise")
    s.lathe([(0.0, 0.0), (0.330, 0.0), (0.335, 0.020), (0.290, 0.050), (0.090, 0.085), (0.070, 0.120), (0.070, 0.560), (0.130, 0.620), (0.0, 0.625)], (0, 0, 0), STEEL_DARK, seg=28, slot="gloss")
    s.lathe([(0.0, 0.0), (0.350, 0.0), (0.385, 0.030), (0.395, 0.070), (0.385, 0.100)], (0, 0, 0.610), INK_SOFT, seg=36)
    s.lathe([(0.375, 0.0), (0.372, 0.040), (0.360, 0.300), (0.325, 0.420), (0.250, 0.500), (0.130, 0.540), (0.0, 0.548)], (0, 0, 0.700), BONE, seg=36, slot="gloss", crisp=70)
    # Slots all round, and a collar to turn that changes nothing.
    for i in range(26):
        a = math.tau * i / 26
        for z, r, h in ((0.850, 0.370, 0.150), (1.030, 0.352, 0.085)):
            s.box((0.030, 0.016, h), (math.sin(a) * r, -math.cos(a) * r, z), INK, bevel=0.005, segments=1, rot=(0, 0, math.degrees(a)))
    s.ring(0.292, 0.020, (0, 0, 1.165), TEAL, seg=36, sides=8, slot="gloss")
    for i in range(12):
        a = math.tau * i / 12
        s.box((0.018, 0.014, 0.036), (math.sin(a) * 0.310, -math.cos(a) * 0.310, 1.165), PETROL, bevel=0.004, segments=1, rot=(0, 0, math.degrees(a)))
    s.cyl(0.018, 0.012, (0.0, -0.388, 0.690), "#7BE08C", seg=10, bevel=0, rot=(90, 0, 0), slot="glow")
    s.tube(curve([(0.10, 0.12, 0.09), (0.24, 0.30, 0.03), (0.42, 0.34, 0.014), (0.50, 0.50, 0.014)], 4), 0.012, INK, sides=6)
    s.done()


def vending():
    s = Shape("asset_vending")
    for x in (-0.58, 0.58):
        for y in (-0.32, 0.32):
            s.cyl(0.050, 0.07, (x, y, 0.035), RUBBER, seg=10, bevel=0.008)
    body = TEAL
    # A case with a hole in the front of it, for the glass.
    s.box((1.44, 0.10, 2.26), (0, 0.40, 1.19), body, bevel=0.030)
    s.box((0.10, 0.86, 2.26), (-0.67, 0.0, 1.19), body, bevel=0.034, segments=3)
    s.box((0.44, 0.86, 2.26), (0.50, 0.0, 1.19), body, bevel=0.034, segments=3)
    s.box((1.44, 0.86, 0.36), (0, 0.0, 2.14), body, bevel=0.034, segments=3)
    s.box((1.44, 0.86, 0.50), (0, 0.0, 0.31), body, bevel=0.034, segments=3)
    s.box((0.92, 0.04, 1.42), (-0.17, 0.33, 1.26), "#F6F1DE", bevel=0)
    s.box((0.90, 0.030, 0.040), (-0.17, -0.360, 1.935), "#FFF4D2", bevel=0.006, slot="glow")
    # Six shelves of things a hen might want at four in the morning.
    tones = (YOLK, "#8BAA7C", "#E88C76", "#6E93CB", "#F3E3B4", "#9384B6", "#58B26A")
    for r in range(5):
        z = 0.610 + r * 0.268
        s.box((0.90, 0.66, 0.016), (-0.17, -0.02, z), STEEL, bevel=0, slot="gloss")
        s.box((0.90, 0.012, 0.042), (-0.17, -0.352, z + 0.004), PORCELAIN, bevel=0)
        for c in range(5):
            x = -0.530 + c * 0.180
            tone = tones[(r * 3 + c * 2) % len(tones)]
            s.box((0.050, 0.006, 0.026), (x, -0.360, z + 0.004), INK, bevel=0)
            if (r, c) in ((1, 3), (3, 1)):
                continue  # sold out
            for k in range(2):
                if r % 2 == 0:
                    s.box((0.135, 0.050, 0.180), (x, -0.280 + k * 0.19, z + 0.100), tone, bevel=0.018, rot=(-5, 0, 3 * (-1) ** c))
                    s.box((0.085, 0.054, 0.060), (x, -0.282 + k * 0.19, z + 0.110), PORCELAIN, bevel=0.008, rot=(-5, 0, 3 * (-1) ** c))
                else:
                    s.cyl(0.052, 0.165, (x, -0.275 + k * 0.19, z + 0.092), tone, seg=12, bevel=0.012, slot="gloss")
                    s.cyl(0.0535, 0.050, (x, -0.275 + k * 0.19, z + 0.095), PORCELAIN, seg=12, bevel=0)
    s.box((0.94, 0.016, 1.42), (-0.17, -0.395, 1.250), GLASS, bevel=0, slot="glass")
    for z in (0.548, 1.952):
        s.box((0.98, 0.050, 0.034), (-0.17, -0.400, z), STEEL, bevel=0.010, slot="gloss")
    for x in (-0.645, 0.305):
        s.box((0.034, 0.050, 1.42), (x, -0.400, 1.250), STEEL, bevel=0.010, slot="gloss")
    # What it costs, and where to put it.
    s.box((0.25, 0.026, 0.52), (0.510, -0.432, 1.420), INK, bevel=0.016, slot="gloss")
    s.box((0.19, 0.012, 0.072), (0.510, -0.448, 1.610), "#9BE8A8", bevel=0.004, slot="glow")
    for r in range(4):
        for c in range(3):
            s.box((0.044, 0.016, 0.044), (0.455 + c * 0.055, -0.449, 1.515 - r * 0.056), PORCELAIN, bevel=0.008, slot="gloss")
    s.box((0.070, 0.022, 0.014), (0.510, -0.450, 1.225), STEEL, bevel=0.004, slot="gloss")
    s.box((0.13, 0.036, 0.13), (0.510, -0.440, 0.960), INK_SOFT, bevel=0.018)
    s.box((0.090, 0.014, 0.090), (0.510, -0.455, 0.955), STEEL_DARK, bevel=0.010, slot="gloss")
    s.box((0.72, 0.030, 0.20), (-0.17, -0.432, 0.330), INK, bevel=0.022, slot="gloss")
    s.box((0.62, 0.020, 0.115), (-0.17, -0.447, 0.335), INK_SOFT, bevel=0.012, rot=(8, 0, 0), slot="gloss")
    # An egg with the sun behind it, over the top.
    s.box((1.30, 0.018, 0.27), (0, -0.432, 2.135), "#FFF4D2", bevel=0.010, slot="glow")
    for i in range(9):
        a = math.radians(-80 + i * 20)
        s.box((0.016, 0.010, 0.105), (math.sin(a) * 0.170, -0.444, 2.075 + math.cos(a) * 0.110), YOLK, bevel=0, rot=(0, math.degrees(a), 0))
    s.ball(0.078, (0, -0.444, 2.105), BRASS, scale=(0.80, 0.14, 1.05), seg=18, slot="gloss")
    for x in (-0.42, 0.42):
        s.box((0.30, 0.008, 0.030), (x, -0.443, 2.160), PETROL, bevel=0)
        s.box((0.22, 0.008, 0.022), (x, -0.443, 2.105), TEAL, bevel=0)
    s.done()


def polisher():
    """Where it lives, and the machine, which goes out by itself."""
    s = Shape("asset_polisher")
    s.box((1.04, 0.94, 0.030), (0, 0, 0.015), INK_SOFT, bevel=0.012)
    s.box((0.92, 0.82, 0.012), (0, 0, 0.033), INK, bevel=0.004)
    for i in range(7):
        s.box((0.88, 0.020, 0.006), (0, -0.33 + i * 0.11, 0.041), INK_SOFT, bevel=0)
    s.box((0.30, 0.13, 0.92), (0, 0.40, 0.46), PUTTY, bevel=0.024, segments=3)
    s.box((0.21, 0.018, 0.20), (0, 0.332, 0.700), INK, bevel=0.010, slot="gloss")
    s.box((0.15, 0.010, 0.050), (0, 0.322, 0.745), "#7BE08C", bevel=0.004, slot="glow")
    s.box((0.10, 0.030, 0.060), (0, 0.325, 0.300), STEEL, bevel=0.010, slot="gloss")
    s.done()

    m = Shape("polisher_machine")
    # A brush, a motor, and a handle at the height of nobody.
    m.cyl(0.345, 0.050, (0, 0, 0.040), "#D9C9A0", seg=34, bevel=0.012)
    m.lathe([(0.355, 0.0), (0.380, 0.012), (0.385, 0.060), (0.350, 0.098), (0.225, 0.122), (0.0, 0.126)], (0, 0, 0.058), TEAL, seg=36, slot="gloss", crisp=45)
    m.ring(0.384, 0.017, (0, 0, 0.088), RUBBER, seg=36, sides=8)
    m.lathe([(0.190, 0.0), (0.196, 0.030), (0.185, 0.190), (0.150, 0.245), (0.0, 0.262)], (0, 0.02, 0.170), PUTTY, seg=26, slot="gloss", crisp=50)
    for i in range(10):
        a = math.tau * i / 10
        m.box((0.022, 0.012, 0.105), (math.sin(a) * 0.187, 0.02 - math.cos(a) * 0.187, 0.280), INK, bevel=0.003, segments=1, rot=(0, 0, math.degrees(a)))
    m.cyl(0.020, 0.012, (0, -0.375, 0.120), "#7BE08C", seg=10, bevel=0, rot=(90, 0, 0), slot="glow")
    m.box((0.12, 0.09, 0.09), (0, 0.20, 0.215), STEEL_DARK, bevel=0.016)
    for x in (-0.050, 0.050):
        m.tube([(x, 0.21, 0.22), (x, 0.46, 0.96)], 0.018, STEEL, sides=10, slot="gloss")
    m.box((0.20, 0.090, 0.110), (0, 0.475, 1.000), INK, bevel=0.024, segments=3, rot=(-18, 0, 0), slot="gloss")
    m.tube(curve([(-0.24, 0.45, 0.985), (-0.15, 0.49, 1.030), (0, 0.50, 1.045), (0.15, 0.49, 1.030), (0.24, 0.45, 0.985)], 3), 0.017, STEEL, sides=8, slot="gloss")
    for side in (-1, 1):
        m.tube([(side * 0.17, 0.483, 1.020), (side * 0.25, 0.445, 0.980)], 0.026, RUBBER, sides=10)
    # Its flex, wound up. It has not been plugged in for years.
    for i in range(4):
        m.ring(0.088, 0.013, (0, 0.335 + i * 0.012, 0.600 + i * 0.020), INK, rot=(72, 0, 0), scale=(0.75, 1.25, 1), seg=20, sides=6)
    # A tray in front, with room for one egg.
    m.lathe([(0.0, 0.0), (0.105, 0.004), (0.132, 0.040), (0.136, 0.062), (0.126, 0.060), (0.098, 0.022), (0.0, 0.016)], (0, -0.10, 0.428), STEEL, seg=22, slot="gloss")
    m.done()


def ticker():
    """What the shares are worth, on paper. All of it goes in the basket."""
    s = Shape("asset_ticker")
    s.box((0.66, 0.66, 0.09), (0, 0, 0.045), INK, bevel=0.020, segments=3, slot="gloss")
    s.box((0.50, 0.50, 0.74), (0, 0, 0.45), PETROL_DARK, bevel=0.020, taper=(0.88, 0.88), slot="gloss")
    for x in (-1, 1):
        s.box((0.018, 0.34, 0.50), (x * 0.236, 0, 0.44), PETROL, bevel=0.006)
    s.box((0.34, 0.018, 0.50), (0, -0.236, 0.44), PETROL, bevel=0.006)
    s.box((0.20, 0.012, 0.075), (0, -0.244, 0.56), GOLD, bevel=0.005, slot="gloss")
    s.box((0.56, 0.56, 0.055), (0, 0, 0.845), INK, bevel=0.018, segments=3, slot="gloss")
    s.lathe([(0.0, 0.0), (0.235, 0.0), (0.240, 0.018), (0.215, 0.040), (0.0, 0.044)], (0, 0, 0.872), GOLD, seg=32, slot="gloss")
    # The works.
    for x in (-0.085, 0.085):
        s.box((0.020, 0.17, 0.19), (x, 0.02, 1.010), BRASS, bevel=0.007, slot="gloss")
    s.cyl(0.070, 0.050, (-0.012, -0.010, 1.070), GOLD, seg=22, bevel=0.005, rot=(0, 90, 0), slot="gloss")
    s.cyl(0.074, 0.020, (0.040, -0.010, 1.070), PORCELAIN, seg=22, bevel=0.004, rot=(0, 90, 0), slot="gloss")
    for i in range(14):
        a = math.tau * i / 14
        s.box((0.014, 0.012, 0.012), (-0.050, -0.010 + math.cos(a) * 0.066, 1.070 + math.sin(a) * 0.066), BRASS, bevel=0, slot="gloss")
    s.cyl(0.034, 0.17, (0, 0.085, 1.000), BRASS, seg=14, bevel=0.005, rot=(0, 90, 0), slot="gloss")
    s.cyl(0.105, 0.022, (0.128, 0.030, 1.035), GOLD, seg=26, bevel=0.005, rot=(0, 90, 0), slot="gloss")
    s.cyl(0.062, 0.026, (0.128, 0.030, 1.035), PORCELAIN, seg=22, bevel=0.003, rot=(0, 90, 0), slot="gloss")
    s.lathe([(0.0, 0.0), (0.020, 0.0), (0.014, 0.030), (0.020, 0.046), (0.0, 0.060)], (0, 0.02, 1.105), GOLD, seg=12, slot="gloss")
    # Under glass, except for the slot the tape comes out of.
    s.lathe([(0.205, 0.0), (0.205, 0.260), (0.185, 0.345), (0.130, 0.405), (0.050, 0.432), (0.0, 0.435)], (0, 0, 0.905), GLASS, seg=32, slot="glass", crisp=80)
    s.ring(0.206, 0.012, (0, 0, 0.912), GOLD, seg=32, sides=8, slot="gloss")
    s.ball(0.024, (0, 0, 1.352), GOLD, seg=12, slot="gloss")
    # Tape, and a great deal more tape.
    paper = "#F3EEDC"
    tape = [(-0.02, -0.070, 1.060), (-0.02, -0.165, 1.040), (-0.02, -0.250, 0.985), (-0.03, -0.335, 0.860), (-0.02, -0.400, 0.660), (0.01, -0.445, 0.500), (0.0, -0.470, 0.400)]
    path = curve(tape, 4)
    s.drape([[(p.x + w, p.y, p.z) for p in reversed(path)] for w in (0.026, -0.026)], paper, thick=0.004)
    s.lathe([(0.0, 0.0), (0.150, 0.0), (0.155, 0.010), (0.205, 0.330), (0.215, 0.335), (0.205, 0.345), (0.196, 0.332), (0.146, 0.016), (0.0, 0.014)], (0.0, -0.520, 0.004), STEEL_DARK, seg=24)
    for i in range(15):
        a = i * 2.4
        r = 0.045 + 0.095 * ((i * 7) % 5) / 4
        s.ring(0.050 + 0.012 * (i % 3), 0.010, (math.cos(a) * r, -0.520 + math.sin(a) * r, 0.300 + 0.030 * (i % 4)), paper, rot=(50 + 31 * i, 20 * i, 40 * i), scale=(1, 1, 1.9), seg=12, sides=4)
    for x, y, turn in ((0.255, -0.700, 20), (-0.300, -0.560, 75)):
        s.ring(0.060, 0.010, (x, y, 0.014), paper, rot=(0, 0, turn), scale=(1.3, 0.8, 0.7), seg=14, sides=4)
    s.done()


def green():
    """Somewhere for him to spend the afternoon."""
    s = Shape("asset_green")

    def mown(co):
        return 0.94 + 0.10 * (math.floor((co.x + 9) / 0.40) % 2)
    s.box((4.10, 1.34, 0.050), (0, 0, 0.025), "#3E6B45", bevel=0.014)
    grid = [[(-1.99 + i * 0.1, -0.61 + j * 0.122, 0.056 + 0.115 * ramp(-1.99 + i * 0.1, 0.75, 1.55)) for i in range(40)] for j in range(11)]
    s.drape(grid, FELT, thick=0.02, shade=mown)
    s.box((0.050, 1.34, 0.20), (1.98, 0, 0.130), WOOD, bevel=0.012)
    for y in (-0.645, 0.645):
        s.box((4.02, 0.050, 0.090), (0, y, 0.060), WOOD, bevel=0.012)
        s.box((1.24, 0.046, 0.190), (1.36, y, 0.110), WOOD, bevel=0.012)
    # The hole, and a flag to say so. Yellow.
    s.cyl(0.088, 0.010, (1.64, 0.02, 0.172), BLACK, seg=22, bevel=0)
    s.ring(0.090, 0.008, (1.64, 0.02, 0.175), PORCELAIN, seg=22, sides=6, slot="gloss")
    s.cyl(0.011, 1.02, (1.64, 0.02, 0.680), PORCELAIN, seg=8, bevel=0, slot="gloss")
    s.drape([[(1.65 + 0.034 * i, 0.02 + 0.016 * math.sin(i * 0.9), 0.930 + 0.230 * j * (1 - i / 10) + 0.115 * i / 10) for i in range(10)] for j in range(2)], YOLK, thick=0.008)
    # Three balls, none of them in it.
    for x, y in ((1.24, -0.20), (1.50, 0.36), (-0.88, 0.02)):
        s.ball(0.034, (x, y, 0.090 + 0.115 * ramp(x, 0.75, 1.55)), WHITE, seg=12, slot="gloss")
    # His putter, left lying, and the rest of them in a bag.
    s.tube([(-1.10, -0.30, 0.082), (-0.05, -0.42, 0.082)], 0.011, STEEL, sides=8, slot="gloss")
    s.tube([(-0.38, -0.382, 0.084), (-0.02, -0.423, 0.084)], 0.017, INK, sides=8)
    s.box((0.050, 0.150, 0.045), (-1.12, -0.250, 0.085), STEEL_DARK, bevel=0.012, rot=(0, 0, -6), slot="gloss")
    bx, by = -1.70, 0.28
    s.lathe([(0.0, 0.0), (0.150, 0.0), (0.156, 0.020), (0.156, 0.120), (0.146, 0.130, TAN), (0.146, 0.700), (0.160, 0.710, PETROL), (0.164, 0.800), (0.150, 0.802), (0.142, 0.720, INK), (0.0, 0.700)], (bx, by, 0.060), PETROL, seg=24, slot="gloss")
    s.box((0.16, 0.075, 0.27), (bx - 0.01, by - 0.150, 0.360), PETROL, bevel=0.028, segments=3)
    s.box((0.12, 0.020, 0.030), (bx - 0.01, by - 0.192, 0.430), GOLD, bevel=0.006, slot="gloss")
    s.tube(curve([(bx + 0.12, by - 0.09, 0.760), (bx + 0.24, by - 0.14, 0.560), (bx + 0.22, by - 0.13, 0.330), (bx + 0.12, by - 0.10, 0.200)], 4), 0.018, INK, sides=6, flat=1.8)
    for i, (dx, dy, h) in enumerate(((-0.070, 0.050, 1.16), (0.055, 0.065, 1.22), (0.075, -0.040, 1.08), (-0.045, -0.055, 1.12), (0.0, 0.010, 1.26))):
        s.tube([(bx + dx * 0.6, by + dy * 0.6, 0.700), (bx + dx, by + dy, h)], 0.0095, STEEL, sides=6, slot="gloss")
        if i % 2:
            s.ball(0.052, (bx + dx, by + dy - 0.012, h + 0.025), (INK, TEAL)[i % 4 == 1], scale=(0.85, 1.25, 0.80), seg=12)
        else:
            s.box((0.030, 0.100, 0.062), (bx + dx, by + dy - 0.030, h + 0.020), STEEL, bevel=0.010, rot=(14, 0, 24 * i), slot="gloss")
    s.done()


def statue():
    """Only what she stands on. She is cast from the same mould as the rest: see still.ts."""
    s = Shape("asset_statue")
    marble, vein = "#E9E6DC", lambda co: 0.95 + 0.05 * math.sin(co.x * 7 + co.z * 11 + math.sin(co.y * 9) * 2)
    s.box((2.20, 2.20, 0.16), (0, 0, 0.08), "#C9C6BB", bevel=0.026, segments=3, shade=vein)
    s.box((1.76, 1.76, 0.16), (0, 0, 0.24), "#DAD7CC", bevel=0.026, segments=3, shade=vein)
    s.box((1.18, 1.18, 0.96), (0, 0, 0.80), marble, bevel=0.024, segments=3, taper=(0.92, 0.92), shade=vein)
    for z, w, h in ((0.360, 1.30, 0.080), (1.290, 1.20, 0.060), (1.345, 1.30, 0.060)):
        s.box((w, w, h), (0, 0, z), marble, bevel=0.020, segments=3, shade=vein)
    # The lettering is a canvas texture, on the front of this.
    s.box((0.86, 0.030, 0.46), (0, -0.565, 0.840), BRASS, bevel=0.012, segments=3, rot=(-3, 0, 0), slot="gloss")
    for x in (-0.390, 0.390):
        for z in (0.655, 1.025):
            s.ball(0.017, (x, -0.590 + (z - 0.84) * 0.05, z), "#8A5E12", scale=(1, 0.5, 1), seg=8, slot="gloss")
    # A bed of something in season.
    for i in range(36):
        a = math.tau * i / 36
        k = 1 / max(abs(math.cos(a)), abs(math.sin(a)))
        s.ball(0.082 + 0.012 * (i % 3), (math.cos(a) * k * 0.755, math.sin(a) * k * 0.755, 0.355), (LEAF, LEAF_DARK)[i % 2], scale=(1, 1, 0.80), seg=9)
        if i % 3 == 0:
            s.ball(0.032, (math.cos(a) * k * 0.775, math.sin(a) * k * 0.775, 0.430), ("#F3E3B4", YOLK, WHITE)[(i // 3) % 3], seg=7)
    s.done()
