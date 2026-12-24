"""The rooms, and the lobby with the egg tank in it."""

import math

from palette import *  # noqa: F403
from shapes import Shape, ramp


TAN_TAPE = "#CDB98B"


def building():
    """Wall panels are 3 wide and 3.6 tall, and face the office."""
    def shell(name):
        s = Shape(name)
        s.box((3.0, 0.36, 0.20), (0, 0.03, 3.62), CONCRETE, bevel=0.02)  # the floor above, cut away
        return s

    def plaster(s, x, w, z0=0.0, z1=3.54):
        s.box((w, 0.12, z1 - z0), (x, 0, (z0 + z1) / 2), "#D3D8D8", bevel=0.008, segments=1)

    def skirting(s, x, w):
        s.box((w, 0.04, 0.16), (x, -0.07, 0.08), INK_SOFT, bevel=0.008)
        s.box((w, 0.052, 0.022), (x, -0.07, 0.165), "#54636F", bevel=0.006)

    s = shell("wall")
    for x in (-0.75, 0.75):
        plaster(s, x, 1.49)
        s.box((1.47, 0.03, 1.02), (x, -0.07, 0.62), "#8FA3AC", bevel=0.01)  # scuff panel
        s.box((1.27, 0.018, 0.78), (x, -0.086, 0.64), "#98ACB5", bevel=0.008)
    s.box((3.0, 0.075, 0.075), (0, -0.080, 1.15), STEEL, bevel=0.022, segments=3, slot="gloss")
    s.box((3.0, 0.030, 0.028), (0, -0.068, 3.02), "#E3E7E6", bevel=0.008)  # a picture rail, for later
    # Somewhere to plug in a kettle.
    s.box((0.17, 0.014, 0.115), (1.02, -0.098, 0.40), BONE, bevel=0.010)
    for x in (0.985, 1.055):
        for dx in (-0.012, 0.012):
            s.box((0.008, 0.006, 0.030), (x + dx, -0.106, 0.40), INK, bevel=0)
    skirting(s, 0, 3.0)
    s.done()

    s = shell("wall_window")
    s.box((3.0, 0.03, 3.42), (0, 0.02, 1.78), GLASS, bevel=0, slot="glass")
    for x in (-1.46, -0.5, 0.5, 1.46):
        s.box((0.07, 0.20, 3.46), (x, 0, 1.80), FRAME, bevel=0.012, slot="gloss")
    for z, h in ((0.07, 0.14), (0.95, 0.06), (3.02, 0.06)):
        s.box((3.0, 0.18, h), (0, 0, z), FRAME, bevel=0.01, slot="gloss")
    for x in (-1.46, -0.5, 0.5, 1.46):
        s.box((0.030, 0.225, 3.40), (x, 0, 1.80), "#52656F", bevel=0, slot="gloss")
    for x in (-0.98, 0.0, 0.98):  # rubber round every pane
        for dx in (-0.435, 0.435):
            s.box((0.018, 0.05, 2.0), (x + dx, 0.0, 1.985), INK, bevel=0, segments=1)
    s.box((0.03, 0.05, 0.16), (0.055 + 0.5, -0.115, 1.55), STEEL, bevel=0.010, slot="gloss")  # it does not open
    s.box((2.96, 0.35, 0.05), (0, -0.14, 0.525), PUTTY, bevel=0.016, segments=3)  # the heater, and its shelf
    s.box((2.80, 0.24, 0.38), (0, -0.13, 0.30), BONE, bevel=0.030, segments=3)
    for i in range(20):
        s.box((0.055, 0.030, 0.25), (-1.24 + i * 0.125, -0.252, 0.285), "#E1E1DA", bevel=0)
    for i in range(11):
        s.box((0.17, 0.018, 0.008), (-1.20 + i * 0.24, -0.245, 0.553), PUTTY_DARK, bevel=0)
    s.cyl(0.030, 0.05, (1.33, -0.265, 0.40), INK_SOFT, seg=12, bevel=0.008, rot=(90, 0, 0), slot="gloss")
    # vertical blinds, drawn back
    s.box((2.9, 0.12, 0.10), (0, -0.14, 3.46), BONE, bevel=0.020, segments=3)
    for i in range(8):
        lean = 58 + 5 * math.sin(i * 2.3)
        s.box((0.098, 0.012, 3.04), (-1.365 + i * 0.068, -0.15, 1.88), (PUTTY, "#E4E2D9")[i % 2], bevel=0, rot=(0, 0, lean), shade=lambda co: 0.93 + 0.09 * ramp(co.z, 0.4, 2.6))
        s.box((0.092, 0.020, 0.045), (-1.365 + i * 0.068, -0.15, 0.375), PUTTY_DARK, bevel=0, rot=(0, 0, lean))
    s.tube([(-0.82, -0.175, 3.42), (-0.82, -0.175, 1.35)], 0.006, PUTTY_DARK, sides=4)
    s.lathe([(0.0, -0.05), (0.020, -0.045), (0.012, 0.03), (0.0, 0.035)], (-0.82, -0.175, 1.33), PUTTY_DARK, seg=8)
    s.done()

    s = shell("wall_feature")  # behind the front desk; the company's name is a canvas texture
    for x in (-0.75, 0.75):
        for z in (0.62, 1.80, 2.98):
            s.box((1.47, 0.12, 1.15), (x, 0, z), (PETROL, "#2B5564")[(x > 0) != (z > 1 and z < 2)], bevel=0.022, segments=3, shade=lambda co: 0.95 + 0.07 * ramp(co.z, 0.1, 3.4))
            for dx in (-0.665, 0.665):
                for dz in (-0.505, 0.505):
                    s.ball(0.017, (x + dx, -0.062, z + dz), STEEL, scale=(1, 0.5, 1), seg=8, slot="gloss")
    s.box((3.0, 0.05, 3.5), (0, 0.05, 1.78), STEEL, bevel=0)
    s.done()

    s = shell("elevator")
    plaster(s, -1.22, 0.56)
    plaster(s, 1.22, 0.56)
    plaster(s, 0, 1.88, 3.12)
    skirting(s, -1.22, 0.56)
    skirting(s, 1.22, 0.56)
    s.box((1.90, 0.06, 3.12), (0, 0.06, 1.56), INK, bevel=0)
    for x in (-0.455, 0.455):
        s.box((0.88, 0.05, 3.00), (x, -0.01, 1.51), "#A9B3B8", bevel=0.01, slot="gloss", shade=lambda co: 0.95 + 0.05 * math.sin(co.x * 160) + 0.06 * ramp(co.z, 0.2, 2.8))
        for z, h in ((0.80, 1.24), (2.22, 1.36)):
            s.box((0.70, 0.016, h), (x, -0.038, z), "#B5BEC2", bevel=0.010, slot="gloss")
        s.box((0.022, 0.022, 2.96), (math.copysign(0.030, x), -0.036, 1.51), "#C5CDD0", bevel=0.006, slot="gloss")
    s.box((1.90, 0.20, 0.030), (0, -0.06, 0.012), STEEL_DARK, bevel=0.006, slot="gloss")  # mind the gap
    for y in (-0.03, -0.09):
        s.box((1.86, 0.014, 0.034), (0, y, 0.013), INK, bevel=0)
    for x in (-0.98, 0.98):
        s.box((0.12, 0.20, 3.16), (x, -0.02, 1.58), STEEL, bevel=0.026, segments=3, slot="gloss")
    s.box((2.08, 0.20, 0.12), (0, -0.02, 3.17), STEEL, bevel=0.026, segments=3, slot="gloss")
    s.box((0.66, 0.06, 0.27), (0, -0.07, 3.385), STEEL, bevel=0.014, slot="gloss")
    s.box((0.58, 0.05, 0.20), (0, -0.083, 3.385), INK, bevel=0.012, slot="gloss")
    for z, w in ((3.435, 0.10), (3.385, 0.10), (3.335, 0.10)):  # the floor it is on is three bars of light
        s.box((w, 0.014, 0.024), (-0.12, -0.110, z), YOLK, bevel=0, slot="glow")
    s.box((0.024, 0.014, 0.12), (-0.082, -0.110, 3.385), YOLK, bevel=0, slot="glow")
    s.cyl(0.068, 0.02, (0.13, -0.10, 3.372), YOLK, r2=0.068, seg=3, rot=(90, 0, 0), bevel=0, slot="glow")
    s.box((0.15, 0.03, 0.34), (1.24, -0.075, 1.22), STEEL, bevel=0.012, slot="gloss")
    for z, tone, slot in ((1.29, YOLK, "glow"), (1.17, BONE, "gloss")):
        s.ring(0.036, 0.007, (1.24, -0.092, z), STEEL_DARK, rot=(90, 0, 0), seg=16, sides=6, slot="gloss")
        s.cyl(0.029, 0.03, (1.24, -0.095, z), tone, seg=14, rot=(90, 0, 0), bevel=0, slot=slot)
    s.done()

    s = Shape("clock")  # on the wall, facing the office. The game turns the hands
    s.lathe([(0.0, 0.045), (0.455, 0.045), (0.465, 0.010), (0.462, -0.045), (0.440, -0.062), (0.412, -0.058), (0.402, -0.044)], (0, 0, 0), INK, seg=44, rot=(-90, 0, 0), slot="gloss")
    s.cyl(0.405, 0.02, (0, -0.045, 0), BONE, seg=44, bevel=0, rot=(90, 0, 0))
    for i in range(60):
        a = math.radians(i * 6)
        if i % 5:
            s.box((0.008, 0.010, 0.022), (math.sin(a) * 0.372, -0.056, math.cos(a) * 0.372), INK_SOFT, bevel=0, rot=(0, i * 6, 0))
            continue
        quarter = i % 15 == 0
        s.box((0.045 if quarter else 0.026, 0.012, 0.095 if quarter else 0.055), (math.sin(a) * 0.335, -0.058, math.cos(a) * 0.335), HIS_RED if i == 25 else INK, bevel=0, rot=(0, i * 6, 0))
    s.box((0.12, 0.010, 0.016), (0, -0.056, 0.165), SLATE, bevel=0)
    s.done()
    s = Shape("clock_hour")
    s.box((0.046, 0.014, 0.23), (0, -0.066, 0.085), INK, bevel=0.006, taper=(0.62, 1))
    s.done()
    s = Shape("clock_minute")
    s.box((0.032, 0.014, 0.36), (0, -0.080, 0.12), INK, bevel=0.005, taper=(0.55, 1))
    s.cyl(0.035, 0.03, (0, -0.075, 0), YOLK, seg=14, bevel=0.004, rot=(90, 0, 0), slot="gloss")
    s.done()

    s = Shape("prints")  # three certificates, hung by somebody with a ruler
    for i, tone in enumerate((TEAL, YOLK, FOAM)):
        x = (i - 1) * 0.78
        s.box((0.62, 0.05, 0.80), (x, 0, 0), INK, bevel=0.020, segments=3, slot="gloss")
        s.box((0.54, 0.012, 0.72), (x, -0.026, 0), "#DFE3E1", bevel=0)
        s.box((0.46, 0.010, 0.64), (x, -0.029, 0), "#F8F7F1", bevel=0)
        for dz in (-0.300, 0.300):
            s.box((0.42, 0.012, 0.008), (x, -0.032, dz), GOLD, bevel=0)
        for dx in (-0.206, 0.206):
            s.box((0.008, 0.012, 0.60), (x + dx, -0.032, 0), GOLD, bevel=0)
        for k in range(5):  # the company mark
            half = (0.09, 0.14, 0.165, 0.15, 0.10)[k]
            s.box((half * 2, 0.012, 0.034), (x, -0.032, 0.20 - k * 0.062), tone, bevel=0)
        s.box((0.34, 0.012, 0.022), (x, -0.032, -0.20), SLATE, bevel=0)
        s.box((0.20, 0.012, 0.018), (x - 0.06, -0.032, -0.250), PUTTY_DARK, bevel=0)
        s.cyl(0.034, 0.014, (x + 0.130, -0.034, -0.235), HIS_RED, seg=14, bevel=0, rot=(90, 0, 0))
    s.done()

    s = Shape("post")
    s.box((0.40, 0.40, 3.74), (0, 0, 1.87), "#C3C9CA", bevel=0.03)
    s.box((0.46, 0.46, 0.20), (0, 0, 0.10), INK_SOFT, bevel=0.02)
    for x in (-0.19, 0.19):  # steel on the corners, against trolleys
        for y in (-0.19, 0.19):
            s.box((0.055, 0.055, 1.25), (x, y, 0.82), STEEL, bevel=0.012, slot="gloss")
    s.box((0.44, 0.44, 0.10), (0, 0, 3.68), "#D3D8D8", bevel=0.025)
    s.done()

    s = Shape("lamp")  # a strip light, hung from y = 0
    for x in (-0.72, 0.72):
        s.cyl(0.008, 1.0, (x, 0, -0.5), STEEL_DARK, seg=5, bevel=0)
        s.cyl(0.026, 0.03, (x, 0, -0.975), STEEL, seg=10, bevel=0.006, slot="gloss")
    s.box((1.90, 0.22, 0.09), (0, 0, -1.025), BONE, bevel=0.030, segments=3, taper=(0.99, 0.70))
    s.box((1.80, 0.13, 0.03), (0, 0, -1.075), "#F2FAFF", bevel=0.008, slot="glow")
    for y in (-0.092, 0.092):
        s.box((1.88, 0.014, 0.050), (0, y, -1.085), BONE, bevel=0.004, segments=1)
    for i in range(13):  # an egg-crate louvre. That is what they are called
        s.box((0.010, 0.18, 0.034), (-0.90 + i * 0.15, 0, -1.092), PUTTY, bevel=0)
    s.done()

    s = Shape("plant")
    s.lathe([(0.0, 0.0), (0.205, 0.0), (0.225, 0.015), (0.268, 0.385), (0.292, 0.392), (0.296, 0.432), (0.276, 0.440), (0.258, 0.425), (0.250, 0.405, "#3B322B"), (0.0, 0.415)], (0, 0, 0), BONE, seg=26, slot="gloss")
    s.ring(0.250, 0.010, (0, 0, 0.260), PUTTY, seg=26, sides=5, slot="gloss")
    for i in range(9):  # gravel, and one cigarette end
        a = i * 2.4
        s.ball(0.022, (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.418), (STEEL_DARK, PUTTY_DARK, "#8B7B6B")[i % 3], scale=(1.2, 1, 0.6), seg=6)
    for i in range(3):
        a = 0.6 + i * 2.1
        s.tube([(math.cos(a) * 0.05, math.sin(a) * 0.05, 0.40), (math.cos(a) * 0.07, math.sin(a) * 0.07, 0.62), (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.80)], [0.022, 0.018, 0.012], "#6B7F3F", sides=6)
    for i in range(17):
        a = i * 2.399
        low = i / 16
        up = 1.5 - 1.25 * low
        root = (math.cos(a) * 0.055, math.sin(a) * 0.055, 0.78 - 0.30 * low)
        s.feather(root, (math.cos(a), math.sin(a), up), (-math.cos(a) * up, -math.sin(a) * up, 1.0), 0.46 + 0.07 * math.sin(i * 4), 0.165, (LEAF, LEAF_DARK, "#6F9E48")[i % 3], curl=-0.20 - 0.05 * (i % 2), point=0.75, solid=True, dark=0.68, light=1.08)
    s.done(hard=False)

    s = Shape("files")  # two archive boxes, waiting for a department
    for x, turn in ((-0.33, 2), (0.34, -3)):
        s.box((0.60, 0.76, 0.52), (x, 0, 0.26), "#8CA3AF", bevel=0.012, rot=(0, 0, turn))
        s.box((0.64, 0.80, 0.15), (x, 0, 0.59), "#E6E9E6", bevel=0.014, rot=(0, 0, turn))
        s.box((0.34, 0.012, 0.20), (x, -0.387, 0.25), WHITE, bevel=0.003, rot=(0, 0, turn))
        s.box((0.26, 0.014, 0.03), (x, -0.392, 0.29), INK_SOFT, bevel=0, rot=(0, 0, turn))
        s.box((0.18, 0.014, 0.03), (x - 0.03, -0.392, 0.22), INK_SOFT, bevel=0, rot=(0, 0, turn))
        s.box((0.17, 0.012, 0.055), (x, -0.387, 0.425), INK, bevel=0.01, rot=(0, 0, turn))
        s.box((0.66, 0.82, 0.022), (x, 0, 0.532), "#CDD3D1", bevel=0.006, rot=(0, 0, turn))
        s.box((0.075, 0.79, 0.006), (x + 0.02, 0, 0.667), TAN_TAPE, bevel=0, rot=(0, 0, turn))
        s.box((0.075, 0.006, 0.09), (x + 0.03, -0.402, 0.625), TAN_TAPE, bevel=0, rot=(0, 0, turn))
    s.done()


def lobby():
    s = Shape("hopper")  # the egg tank. Glass is added in the game; the eggs are real instances
    s.lathe([(0.0, 0.0), (1.56, 0.0), (1.58, 0.020), (1.58, 0.085), (1.55, 0.115), (1.42, 0.125), (1.40, 0.150, PETROL), (1.40, 0.960), (0.0, 0.960)], (0, 0, 0), INK, seg=56)
    for z in (0.20, 0.92):
        s.ring(1.405, 0.030, (0, 0, z), STEEL, seg=56, sides=8, slot="gloss")
    for i in range(16):  # panels, bolted
        a = math.radians(i * 22.5 + 11.25)
        s.box((0.045, 0.050, 0.68), (math.cos(a) * 1.400, math.sin(a) * 1.400, 0.56), STEEL_DARK, bevel=0.012, segments=1, rot=(0, 0, i * 22.5 + 11.25), slot="gloss")
        for z in (0.32, 0.56, 0.80):
            s.ball(0.021, (math.cos(a) * 1.428, math.sin(a) * 1.428, z), STEEL, seg=6, slot="gloss")
    s.lathe([(1.30, 0.960), (1.44, 0.960), (1.475, 0.985), (1.480, 1.080), (1.455, 1.110), (1.34, 1.112), (1.30, 1.100)], (0, 0, 0), STEEL, seg=56, slot="gloss")
    s.lathe([(1.275, 4.23), (1.300, 4.205), (1.400, 4.205), (1.425, 4.235), (1.425, 4.330), (1.400, 4.358), (1.300, 4.358), (1.275, 4.33), (1.275, 4.23)], (0, 0, 0), STEEL, seg=56, slot="gloss")
    for a in range(4):
        r = math.radians(a * 90 + 45)
        s.box((0.075, 0.095, 3.16), (math.cos(r) * 1.365, math.sin(r) * 1.365, 2.66), STEEL, bevel=0.024, segments=3, rot=(0, 0, a * 90 + 45), slot="gloss")
        for z in (1.17, 4.17):
            s.box((0.11, 0.17, 0.11), (math.cos(r) * 1.370, math.sin(r) * 1.370, z), STEEL_DARK, bevel=0.018, rot=(0, 0, a * 90 + 45), slot="gloss")
        # Every upright is marked, so nobody can say they did not know.
        for k in range(13):
            long = k % 3 == 0
            q = r + (0.050 if long else 0.040)
            s.box((0.012, 0.085 if long else 0.050, 0.016), (math.cos(q) * 1.372, math.sin(q) * 1.372, 1.36 + k * 0.215), INK, bevel=0, rot=(0, 0, math.degrees(q)))
    # A dial and a wheel, at the front.
    for x, z in ((-0.36, 0.56), (0.36, 0.56)):
        y = -math.sqrt(1.40 ** 2 - x * x)
        lean = math.degrees(math.atan2(x, -y))
        if x < 0:
            s.lathe([(0.0, 0.0), (0.175, 0.0), (0.185, 0.030), (0.170, 0.055), (0.152, 0.050), (0.148, 0.040, BONE), (0.0, 0.040)], (x, y + 0.015, z), INK, seg=28, rot=(90, 0, lean), slot="gloss")
            for i in range(9):
                t = math.radians(-120 + i * 30)
                s.box((0.012, 0.010, 0.034), (x + math.sin(t) * 0.118, y - 0.028, z + math.cos(t) * 0.118), HIS_RED if i > 6 else INK, bevel=0, rot=(0, -120 + i * 30, lean))
            s.box((0.014, 0.012, 0.13), (x + 0.028, y - 0.034, z + 0.028), HIS_RED, bevel=0, rot=(0, 45, lean))
        else:
            s.cyl(0.040, 0.13, (x, y - 0.03, z), STEEL_DARK, seg=12, rot=(90, 0, lean), slot="gloss")
            s.ring(0.135, 0.022, (x + 0.02, y - 0.090, z), RED, rot=(90, 0, lean), seg=24, sides=8, slot="gloss")
            for i in range(3):
                s.box((0.26, 0.018, 0.026), (x + 0.02, y - 0.090, z), RED, bevel=0.006, rot=(0, i * 60, lean), slot="gloss")
    s.done()

    s = Shape("hopper_line")  # the target, at the height the game calls 100%
    s.ring(1.37, 0.055, (0, 0, 0), RED, seg=56, sides=10, slot="gloss")
    for a in range(4):  # clamped on, and has only ever been moved up
        r = math.radians(a * 90 + 45)
        s.box((0.15, 0.15, 0.17), (math.cos(r) * 1.385, math.sin(r) * 1.385, 0), HIS_RED, bevel=0.026, segments=3, rot=(0, 0, a * 90 + 45), slot="gloss")
    s.done()

    # Pneumatic tubes. The glass is drawn in the game: see src/scene/tubes.ts.
    s = Shape("tube_joint")  # a collar round a tube that runs up through it
    s.lathe([(0.172, -0.060), (0.205, -0.060), (0.220, -0.046), (0.220, -0.018), (0.208, -0.010, STEEL_DARK), (0.208, 0.010), (0.220, 0.018, STEEL), (0.220, 0.046), (0.205, 0.060), (0.172, 0.060)], (0, 0, 0), STEEL, seg=18, slot="gloss")
    s.done()

    s = Shape("tube_intake")  # sits on a partition, over a tube running along X
    s.box((0.10, 0.08, 0.12), (0, 0, -0.17), STEEL, bevel=0.01, slot="gloss")
    s.cyl(0.225, 0.30, (0, 0, 0), STEEL, seg=18, bevel=0.02, rot=(0, 90, 0), slot="gloss")
    for x in (-0.125, 0.125):
        s.ring(0.226, 0.013, (x, 0, 0), STEEL_DARK, rot=(0, 90, 0), seg=18, sides=6, slot="gloss")
    s.cyl(0.12, 0.12, (0, 0, 0.22), STEEL, seg=16, bevel=0.01, slot="gloss")
    s.cyl(0.12, 0.12, (0, 0, 0.32), STEEL, r2=0.19, seg=20, bevel=0.005, slot="gloss")
    s.cyl(0.165, 0.01, (0, 0, 0.378), SLATE, seg=20, bevel=0)
    s.ring(0.182, 0.018, (0, 0, 0.38), YOLK, seg=22, sides=6, slot="gloss")
    s.done()

    s = Shape("tube_outlet")  # over the middle of the tank, held by its top ring
    s.cyl(0.225, 0.26, (0, 0, 0.10), PETROL, seg=20, bevel=0.02, slot="gloss")
    s.lathe([(0.185, 0.0), (0.205, -0.020), (0.225, -0.080), (0.290, -0.165), (0.312, -0.172), (0.312, -0.190), (0.285, -0.188), (0.200, -0.080, INK), (0.0, -0.060)], (0, 0, 0), STEEL, seg=26, slot="gloss")
    for a in range(3):
        r = math.radians(a * 120 + 30)
        s.tube([(math.cos(r) * 0.2, math.sin(r) * 0.2, -0.02), (math.cos(r) * 1.34, math.sin(r) * 1.34, -0.22)], [0.028, 0.028], STEEL, sides=6, slot="gloss")
    s.done()

    s = Shape("egg")
    # Egg-shaped. The game stacks 640 of them, so no more than it takes.
    s.lathe([(0.0, -0.132), (0.052, -0.118), (0.090, -0.078), (0.105, -0.022), (0.098, 0.038), (0.074, 0.092), (0.040, 0.128), (0.0, 0.142)], (0, 0, 0), WHITE, seg=14, crisp=90, shade=lambda co: 0.95 + 0.05 * ramp(co.z, -0.10, 0.02))
    s.done(hard=False)

    s = Shape("sign")
    s.lathe([(0.0, 0.0), (0.395, 0.0), (0.400, 0.016), (0.340, 0.036), (0.110, 0.056), (0.060, 0.085), (0.046, 0.140), (0.046, 1.500), (0.0, 1.500)], (0, 0.06, 0), STEEL, seg=30, slot="gloss")
    s.box((1.94, 0.08, 1.00), (0, 0, 1.55), STEEL, bevel=0.030, segments=4)
    for x in (-0.905, 0.905):
        for z in (1.115, 1.985):
            s.ball(0.020, (x, -0.040, z), STEEL_DARK, scale=(1, 0.5, 1), seg=8, slot="gloss")
    s.done()
