"""Desks, and everything that can be bought to stand round them.

The office draws up to 48 desks, so what stands on every one is kept light. The
big purchases stand alone and can afford their details.
"""

import math

from mathutils import Vector

from palette import *  # noqa: F403
from shapes import Shape, curve, ramp

PORCELAIN = "#F4F2EA"
TAN = "#D8C9A3"


def mug(s, x, y, z, color, turn=0.0, seg=14, full=True):
    s.lathe([(0.0, 0.0), (0.040, 0.0), (0.045, 0.012), (0.047, 0.090), (0.042, 0.092), (0.040, 0.070, "#4A2A18" if full else color), (0.0, 0.070)], (x, y, z), color, seg=seg, slot="gloss")
    c, d = math.cos(turn), math.sin(turn)
    s.tube([(x + c * r, y + d * r, z + h) for r, h in ((0.043, 0.074), (0.074, 0.068), (0.076, 0.034), (0.044, 0.022))], 0.0085, color, sides=5, slot="gloss")


def workstation():
    """One hen-sized cell. She sits at the origin and faces -Y (camera-left)."""
    d = Shape("desk")
    d.box((1.62, 0.74, 0.050), (0, -0.78, 0.605), LAMINATE, bevel=0.018)
    d.box((1.635, 0.755, 0.018), (0, -0.78, 0.600), STEEL_DARK, bevel=0.006, segments=1)  # the edging strip
    d.box((1.56, 0.03, 0.34), (0, -1.10, 0.41), SLATE, bevel=0.01, segments=1)
    d.box((0.42, 0.64, 0.50), (0.56, -0.78, 0.325), SLATE, bevel=0.02, segments=1)
    d.box((0.36, 0.56, 0.07), (0.56, -0.78, 0.040), INK, bevel=0, segments=1)
    for z, h in ((0.155, 0.150), (0.325, 0.150), (0.490, 0.140)):
        d.box((0.37, 0.02, h), (0.56, -0.455, z), "#73838E", bevel=0.010, segments=1)
        d.box((0.13, 0.024, 0.020), (0.56, -0.436, z + 0.028), STEEL, bevel=0.006, segments=1, slot="gloss")
        d.box((0.10, 0.006, 0.028), (0.56, -0.443, z - 0.022), PORCELAIN, bevel=0)
    d.box((0.05, 0.64, 0.57), (-0.755, -0.78, 0.285), SLATE, bevel=0.015, segments=1)
    # A keyboard with keys she can hit with a beak.
    d.box((0.54, 0.215, 0.030), (0.02, -0.605, 0.645), TAN, bevel=0.010, rot=(5, 0, 0))
    for row in range(4):
        y = -0.677 + row * 0.044
        z = 0.670 - 0.0040 * row
        if row == 3:
            d.box((0.24, 0.034, 0.018), (0.00, y, z), PORCELAIN, bevel=0.005, segments=1, rot=(5, 0, 0))
            for x in (-0.19, 0.19):
                d.box((0.08, 0.034, 0.018), (x + 0.01, y, z), PUTTY_DARK, bevel=0.005, segments=1, rot=(5, 0, 0))
            continue
        for i in range(9):
            tone = PUTTY_DARK if i in (0, 8) else HIS_RED if (row, i) == (0, 0) else PORCELAIN
            d.box((0.043, 0.034, 0.018), (-0.180 + i * 0.050 + 0.008 * row - 0.008, y, z), tone, bevel=0, rot=(5, 0, 0))
    # Mouse and mat, a tray of claims, and a mug.
    d.box((0.16, 0.18, 0.008), (0.305, -0.590, 0.634), PETROL, bevel=0.003, segments=1)
    d.ball(0.030, (0.305, -0.585, 0.642), TAN, scale=(0.85, 1.35, 0.75), seg=10)
    for y in (-0.975, -0.625):
        d.box((0.30, 0.012, 0.055), (0.57, y, 0.662), INK_SOFT, bevel=0.004, segments=1)
    for x in (0.425, 0.715):
        d.box((0.012, 0.35, 0.055), (x, -0.80, 0.662), INK_SOFT, bevel=0.004, segments=1)
    for i, (rot, tone) in enumerate(((3, WHITE), (-4, "#F3E3B4"), (2, WHITE), (-2, "#DCE8EC"), (1, WHITE))):
        d.box((0.235, 0.300, 0.010), (0.57, -0.80, 0.645 + i * 0.012), tone, bevel=0, rot=(0, 0, rot))
    for i in range(4):
        d.box((0.15 - 0.03 * (i % 2), 0.010, 0.003), (0.555, -0.90 + i * 0.036, 0.7000), INK_SOFT, bevel=0, rot=(0, 0, 1))
    mug(d, 0.33, -0.90, 0.630, TEAL, turn=-0.6, seg=12)
    d.done()

    # What people bring from home. One to a desk, after her first night: see DESK_EXTRAS in the game.
    k = Shape("desk_cactus")
    k.lathe([(0.0, 0.0), (0.050, 0.0), (0.066, 0.068), (0.074, 0.070), (0.075, 0.092), (0.066, 0.093), (0.062, 0.080, "#5A4636"), (0.0, 0.082)], (0, 0, 0), "#C9714A", seg=16)
    ribs = lambda co: 0.80 + 0.28 * (0.5 + 0.5 * math.cos(math.atan2(co.y, co.x) * 9))  # noqa: E731
    k.ball(0.062, (0, 0, 0.140), LEAF, scale=(1, 1, 1.35), seg=18, shade=ribs)
    k.tube([(0.040, 0, 0.130), (0.082, 0, 0.140), (0.088, 0, 0.190)], [0.022, 0.024, 0.020], LEAF, sides=8)
    k.ball(0.020, (0.088, 0, 0.192), LEAF, seg=8)
    k.tube([(-0.042, 0.01, 0.150), (-0.076, 0.01, 0.160), (-0.080, 0.01, 0.195)], [0.018, 0.020, 0.016], LEAF_DARK, sides=8)
    k.ball(0.016, (-0.080, 0.01, 0.197), LEAF_DARK, seg=8)
    for i in range(6):
        a = math.tau * i / 6
        k.feather((math.cos(a) * 0.004, math.sin(a) * 0.004, 0.220), (math.cos(a), math.sin(a), 0.75), (0, 0, 1), 0.032, 0.022, "#EE7FA0", coarse=True, solid=True, dark=0.85, light=1.1)
    k.ball(0.009, (0, 0, 0.228), YOLK, seg=6)
    k.done(hard=False)

    k = Shape("desk_photo")  # the family, in order of size
    tilt = (-14, 0, 0)
    for x in (-0.092, 0.092):
        k.box((0.018, 0.026, 0.170), (x, 0, 0.088), GOLD, bevel=0.006, rot=tilt, slot="gloss")
    for z, y in ((0.012, -0.018), (0.164, 0.019)):
        k.box((0.200, 0.026, 0.018), (0, y, z), GOLD, bevel=0.006, rot=tilt, slot="gloss")
    k.box((0.172, 0.010, 0.140), (0, 0.002, 0.088), "#AFD6E4", bevel=0, rot=tilt)
    k.box((0.172, 0.011, 0.045), (0, -0.010, 0.040), "#8DB36C", bevel=0, rot=tilt)
    for x, r, tone in ((-0.040, 0.032, PORCELAIN), (0.012, 0.024, "#C06E3E"), (0.046, 0.017, "#FFD84F"), (0.070, 0.013, "#FFD84F")):
        k.ball(r, (x, -0.018, 0.034 + r), tone, scale=(1, 0.30, 1.05), seg=12)
        k.ball(r * 0.66, (x - r * 0.12, -0.014, 0.034 + r * 2.35), tone, scale=(1, 0.30, 1), seg=10)
        k.ball(r * 0.26, (x - r * 0.12, -0.020, 0.034 + r * 2.30), BEAK, scale=(1, 0.5, 0.7), seg=6)
        if r > 0.02:
            k.ball(r * 0.30, (x - r * 0.10, -0.011, 0.034 + r * 3.05), RED, scale=(1, 0.4, 0.8), seg=6)
    k.box((0.050, 0.10, 0.010), (0, 0.055, 0.060), INK, bevel=0.002, rot=(48, 0, 0))
    k.done()

    k = Shape("desk_lamp")
    k.lathe([(0.0, 0.0), (0.084, 0.0), (0.088, 0.010), (0.080, 0.022), (0.030, 0.034), (0.0, 0.036)], (0, 0, 0), PETROL, seg=20, slot="gloss")
    for a, b in (((0, 0.004, 0.03), (0.0, 0.080, 0.190)), ((0.0, 0.080, 0.190), (0.0, -0.030, 0.350))):
        for x in (-0.010, 0.010):
            k.tube([(x, a[1], a[2]), (x, b[1], b[2])], 0.0065, STEEL, sides=5, slot="gloss")
    k.cyl(0.017, 0.040, (0, 0.080, 0.190), INK, seg=10, bevel=0.004, rot=(0, 90, 0), slot="gloss")
    k.lathe([(0.082, 0.0), (0.100, 0.0), (0.098, 0.016), (0.070, 0.070), (0.040, 0.098), (0.026, 0.120), (0.0, 0.124)], (0, -0.080, 0.300), PETROL, seg=22, rot=(-22, 0, 0), slot="gloss")
    k.cyl(0.084, 0.010, (0, -0.082, 0.305), "#FFE9B8", seg=18, bevel=0, rot=(-22, 0, 0), slot="glow")
    k.done(hard=False)

    k = Shape("desk_binders")
    for i, (tone, h, lean) in enumerate(((TEAL, 0.24, 0), ("#C9A24C", 0.22, 0), (SLATE, 0.24, 0), (BONE, 0.23, 9))):
        x = -0.09 + i * 0.062
        k.box((0.056, 0.19, h), (x, 0, h / 2), tone, bevel=0.008, segments=1, rot=(0, lean, 0))
        k.box((0.040, 0.175, 0.010), (x + math.sin(math.radians(lean)) * h * 0.5, 0.004, h - 0.002), PORCELAIN, bevel=0, rot=(0, lean, 0))
        k.box((0.036, 0.006, 0.070), (x, -0.097, h * 0.64), PORCELAIN, bevel=0, rot=(0, lean, 0))
        for z in (0.68, 0.60):
            k.box((0.024, 0.006, 0.006), (x, -0.101, h * z), INK_SOFT, bevel=0, rot=(0, lean, 0))
        k.ring(0.013, 0.0035, (x, -0.098, h * 0.26), STEEL, rot=(90, 0, 0), seg=10, sides=4, slot="gloss")
    k.done()

    # A telephone for every desk, where the office is all telephones.
    k = Shape("desk_phone")
    k.box((0.21, 0.25, 0.055), (0, 0, 0.030), TAN, bevel=0.016, rot=(8, 0, 0))
    k.box((0.115, 0.045, 0.012), (0.048, 0.085, 0.074), "#27434A", bevel=0.004, segments=1, rot=(8, 0, 0), slot="gloss")
    for row in range(4):
        for col in range(3):
            k.box((0.025, 0.022, 0.014), (0.014 + col * 0.034, -0.072 + row * 0.032, 0.052 + row * 0.0045), (PORCELAIN, "#8FB6C2")[row == 0], bevel=0.003, segments=1)
    k.box((0.050, 0.20, 0.034), (-0.062, 0, 0.094), INK_SOFT, bevel=0.015, rot=(8, 0, 0), slot="gloss")
    for y in (-0.092, 0.092):
        k.box((0.064, 0.064, 0.046), (-0.062, y, 0.080 + y * 0.14), INK_SOFT, bevel=0.018, segments=3, slot="gloss")
    k.tube([(-0.075 + 0.014 * math.cos(i * 1.9), -0.125 - i * 0.0055, 0.046 - i * 0.0016 + 0.014 * math.sin(i * 1.9)) for i in range(18)], 0.0055, INK, sides=4)
    k.done()

    monitor()

    c = Shape("chair")
    for i in range(5):
        a = math.tau * i / 5
        c.box((0.25, 0.046, 0.034), (math.cos(a) * 0.12, math.sin(a) * 0.12, 0.072), INK, bevel=0.012, segments=1, rot=(0, 5, math.degrees(a)))
        c.cyl(0.031, 0.040, (math.cos(a) * 0.245, math.sin(a) * 0.245, 0.032), RUBBER, seg=10, bevel=0.008, rot=(90, 0, math.degrees(a)))
    c.cyl(0.042, 0.11, (0, 0, 0.12), INK, seg=12)
    c.cyl(0.026, 0.14, (0, 0, 0.21), STEEL, seg=12, slot="gloss")
    c.lathe([(0.10, 0.255), (0.30, 0.262), (0.335, 0.285), (0.338, 0.315), (0.31, 0.345), (0.0, 0.350)], (0, 0, 0), INK_SOFT, seg=26)
    c.done()

    # Facilities does not allow straw. This is the approved ergonomic cushion.
    n = Shape("nest")
    plump = 9
    seg = plump * 4
    rows = []
    for i in range(seg):
        a = math.tau * i / seg
        # Drawn in at each seam.
        tuck = 1 - 0.16 * math.exp(-(((i / 4) % 1) / 0.12) ** 2)
        rows.append([(math.cos(a) * (0.258 + 0.112 * tuck * math.cos(b)), math.sin(a) * (0.258 + 0.112 * tuck * math.cos(b)), 0.405 + 0.094 * tuck * math.sin(b)) for b in [math.tau * j / 8 for j in range(8)]])
    n.loft([*rows, rows[0]], FOAM, caps=False, crisp=180, shade=lambda co: 0.88 + 0.16 * ramp(co.z, 0.36, 0.49))
    n.cyl(0.20, 0.03, (0, 0, 0.365), "#7F97A4", seg=18, bevel=0.01)
    n.done(hard=False)

    p = Shape("partition")  # white: tinted per department
    p.box((1.90, 0.060, 0.98), (0, 0.62, 0.55), WHITE, bevel=0.012, segments=1, shade=lambda co: 0.86)
    p.box((0.060, 1.95, 0.98), (-0.97, -0.34, 0.55), WHITE, bevel=0.012, segments=1, shade=lambda co: 0.86)
    # Padded, in panels, so that nobody hears anybody.
    for x in (-0.465, 0.465):
        for z, h in ((0.31, 0.42), (0.785, 0.46)):
            p.box((0.905, 0.090, h), (x, 0.62, z), WHITE, bevel=0.022)
    for y in (-0.825, 0.140):
        for z, h in ((0.31, 0.42), (0.785, 0.46)):
            p.box((0.090, 0.940, h), (-0.97, y, z), WHITE, bevel=0.022)
    p.done()
    trim = Shape("partition_trim")
    trim.box((1.98, 0.10, 0.045), (0, 0.62, 1.05), STEEL, bevel=0.012, slot="gloss")
    trim.box((0.10, 1.98, 0.045), (-0.97, -0.34, 1.05), STEEL, bevel=0.012, slot="gloss")
    for x, y in ((-0.97, 0.62), (0.97, 0.62), (-0.97, -1.31)):
        trim.box((0.09, 0.09, 1.05), (x, y, 0.535), STEEL, bevel=0.015, slot="gloss")
        trim.box((0.12, 0.12, 0.03), (x, y, 0.015), STEEL_DARK, bevel=0.008, segments=1)
    # Pinned up: this month, a note to self, and a drawing of an egg.
    trim.box((0.25, 0.012, 0.20), (0.44, 0.568, 0.80), PORCELAIN, bevel=0.003, segments=1, rot=(0, 3, 0))
    trim.box((0.25, 0.014, 0.042), (0.436, 0.566, 0.879), PETROL, bevel=0, rot=(0, 3, 0))
    for i in range(4):
        for j in range(6):
            trim.box((0.022, 0.006, 0.018), (0.350 + j * 0.036, 0.561, 0.845 - i * 0.032 - j * 0.002), HIS_RED if (i, j) == (2, 4) else "#A9B4BA", bevel=0, rot=(0, 3, 0))
    for x, z, tone, lean in ((0.105, 0.755, "#FFD94A", -6), (-0.120, 0.835, "#F2A08C", 4), (-0.065, 0.665, "#A9D9C4", 9)):
        trim.box((0.135, 0.008, 0.135), (x, 0.569, z), tone, bevel=0, rot=(-5, lean, 0))
        for k2 in range(3):
            trim.box((0.080 - 0.018 * k2, 0.006, 0.008), (x - 0.008, 0.561, z + 0.030 - k2 * 0.028), INK_SOFT, bevel=0, rot=(-5, lean, 0))
    for x, z, tone in ((0.44, 0.905, RED), (0.105, 0.810, STEEL_DARK), (-0.120, 0.890, STEEL_DARK), (-0.065, 0.722, RED)):
        trim.ball(0.013, (x, 0.556, z), tone, seg=8, slot="gloss")
    trim.done()

    b = Shape("belongings")  # left on the desk of a hen who was taken
    worn = lambda co: 0.90 + 0.10 * math.sin(co.x * 21 + co.z * 17)  # noqa: E731
    b.box((0.42, 0.32, 0.235), (0, 0, 0.118), CARD, bevel=0.008, segments=1, shade=worn)
    b.box((0.39, 0.29, 0.02), (0, 0, 0.232), "#4F3622", bevel=0)
    b.box((0.424, 0.075, 0.008), (0, -0.124, 0.0), CARD, bevel=0)
    b.box((0.060, 0.324, 0.150), (0, -0.001, 0.160), TAN, bevel=0, shade=lambda co: 1.08)
    for y, tip in ((-0.160, 34), (0.160, -30)):
        b.box((0.42, 0.012, 0.13), (0, y + (0.034 if y > 0 else -0.034), 0.285), CARD, bevel=0, rot=(tip, 0, 0), shade=lambda co: 1.10)
    b.box((0.012, 0.32, 0.12), (0.245, 0, 0.270), CARD, bevel=0, rot=(0, 42, 0), shade=lambda co: 1.10)
    mug(b, 0.115, 0.085, 0.215, TEAL, turn=0.5, seg=12, full=False)
    b.lathe([(0.0, 0.0), (0.040, 0.0), (0.052, 0.075), (0.045, 0.078), (0.0, 0.070, "#4A382B")], (-0.120, 0.045, 0.220), "#C9714A", seg=12)
    for i in range(7):
        t = math.tau * i / 7
        b.feather((-0.120, 0.045, 0.285), (math.cos(t) * 0.8, math.sin(t) * 0.8, 1.0 - 0.4 * (i % 2)), (-math.cos(t), -math.sin(t), 0.6), 0.14 - 0.02 * (i % 3), 0.040, (LEAF, LEAF_DARK)[i % 2], curl=-0.040, point=0.8, solid=True, coarse=True, dark=0.75, light=1.05)
    # Her photograph, face up on top.
    b.box((0.145, 0.018, 0.180), (0.045, -0.060, 0.300), GOLD, bevel=0.006, segments=1, rot=(-24, 0, 14), slot="gloss")
    b.box((0.110, 0.010, 0.145), (0.048, -0.071, 0.303), "#AFD6E4", bevel=0, rot=(-24, 0, 14))
    b.ball(0.034, (0.052, -0.083, 0.285), "#FFD84F", scale=(1, 0.35, 1.05), rot=(-24, 0, 14), seg=10)
    b.ball(0.024, (0.050, -0.070, 0.325), "#FFD84F", scale=(1, 0.35, 1), rot=(-24, 0, 14), seg=10)
    b.done()


def monitor():
    """A tube in a box, turned to face the hen and the camera at once."""
    yaw = 62
    r = math.radians(yaw)
    right, out = Vector((math.cos(r), math.sin(r), 0)), Vector((math.sin(r), -math.cos(r), 0))
    foot = Vector((-0.46, -0.84, 0))

    def at(x, z, forward):
        return foot + right * x + out * forward + Vector((0, 0, z))
    turn = (0, 0, yaw)
    m = Shape("monitor", (-0.46, -0.84, 0.63))
    m.lathe([(0.0, 0.0), (0.150, 0.0), (0.155, 0.014), (0.120, 0.030), (0.070, 0.045), (0.0, 0.050)], at(0, 0.630, -0.02), TAN, seg=20)
    m.box((0.50, 0.30, 0.42), at(0, 0.890, -0.03), PUTTY, bevel=0.035, rot=turn, segments=2)
    m.box((0.38, 0.16, 0.31), at(0, 0.885, -0.240), PUTTY_DARK, bevel=0.04, rot=turn)
    # A frame proud of the glass, wider at the chin.
    for x in (-0.229, 0.229):
        m.box((0.066, 0.115, 0.440), at(x, 0.890, 0.180), PUTTY, bevel=0.016, rot=turn)
    for z, h in ((1.085, 0.050), (0.707, 0.074)):
        m.box((0.500, 0.115, h), at(0, z, 0.180), PUTTY, bevel=0.016, rot=turn)
    for i in range(5):
        m.box((0.26, 0.012, 0.012), at(0, 1.112, -0.12 + i * 0.030), STEEL_DARK, bevel=0, rot=turn)
    m.box((0.075, 0.010, 0.018), at(-0.150, 0.707, 0.240), PETROL, bevel=0, rot=turn)
    for x in (0.105, 0.140):
        m.cyl(0.0125, 0.016, at(x, 0.707, 0.240), PUTTY_DARK, seg=8, bevel=0, rot=(90, 0, yaw))
    m.box((0.022, 0.010, 0.012), at(0.185, 0.707, 0.240), "#6BE08A", bevel=0, rot=turn, slot="gloss")
    m.done()
    s = Shape("screen", (-0.46, -0.84, 0.63))
    s.box((0.40, 0.03, 0.33), at(0, 0.905, 0.205), WHITE, bevel=0.012, segments=1, rot=turn, slot="glow")
    s.done()


# ---------------------------------------------------------------- the assets

def coffee():
    s = Shape("asset_coffee")
    s.box((2.24, 0.60, 0.10), (0, 0.02, 0.05), INK, bevel=0)
    s.box((2.30, 0.70, 0.78), (0, 0, 0.48), BONE, bevel=0.020)
    speck = lambda co: 1.0 + 0.10 * math.sin(co.x * 91) * math.sin(co.y * 77)  # noqa: E731
    s.box((2.40, 0.80, 0.065), (0, 0, 0.900), SLATE_DARK, bevel=0.022, segments=3, slot="gloss", shade=speck)
    s.box((2.40, 0.045, 0.16), (0, 0.375, 1.00), SLATE_DARK, bevel=0.012, slot="gloss")
    for i, x in enumerate((-0.76, 0, 0.76)):
        s.box((0.71, 0.030, 0.70), (x, -0.358, 0.485), PUTTY, bevel=0.012)
        s.box((0.55, 0.018, 0.54), (x, -0.374, 0.485), "#E6E4DC", bevel=0.010)
        s.box((0.030, 0.045, 0.17), (x + (0.29, 0.29, -0.29)[i], -0.392, 0.66), STEEL, bevel=0.010, slot="gloss")
    # The machine: a tower, a hood, two hot plates and a pot that is never washed.
    s.box((0.60, 0.44, 0.085), (-0.60, 0.02, 0.975), INK, bevel=0.028, segments=3, slot="gloss")
    s.box((0.56, 0.17, 0.68), (-0.60, 0.165, 1.31), STEEL, bevel=0.035, segments=3, slot="gloss")
    s.box((0.60, 0.46, 0.20), (-0.60, 0.02, 1.630), INK, bevel=0.050, segments=3, slot="gloss")
    s.box((0.52, 0.020, 0.105), (-0.60, -0.210, 1.630), STEEL, bevel=0.010, slot="gloss")
    for i, c in enumerate(("#58B26A", RED, YOLK)):
        s.cyl(0.018, 0.02, (-0.76 + i * 0.065, -0.226, 1.630), c, seg=10, bevel=0.004, rot=(90, 0, 0), slot="gloss")
    s.box((0.12, 0.012, 0.045), (-0.48, -0.224, 1.630), "#9BE8A8", bevel=0.004, slot="glow")
    s.lathe([(0.030, -0.09), (0.085, 0.0), (0.090, 0.012)], (-0.60, -0.04, 1.520), INK, seg=16, slot="gloss")
    s.cyl(0.150, 0.016, (-0.60, -0.05, 1.024), "#8E3426", seg=24, bevel=0.004, slot="gloss")
    s.lathe([(0.0, 0.0), (0.125, 0.0), (0.150, 0.030), (0.158, 0.075, "#3B1F12"), (0.146, 0.130), (0.140, 0.140, "#C9D3D6"), (0.112, 0.185), (0.092, 0.205, INK), (0.100, 0.225), (0.098, 0.245), (0.0, 0.252)], (-0.60, -0.05, 1.032), "#4A2A18", seg=26, slot="gloss")
    s.tube(curve([(-0.505, -0.085, 1.250), (-0.400, -0.125, 1.262), (-0.375, -0.135, 1.180), (-0.400, -0.125, 1.090), (-0.455, -0.105, 1.075)], 3), 0.017, INK, sides=8, slot="gloss")
    # Mugs nobody will own up to.
    for i, (x, y, c, turn) in enumerate(((0.00, -0.16, TEAL, 0.4), (0.15, -0.05, PORCELAIN, -0.8), (0.29, -0.18, "#E88C76", -0.3), (0.06, 0.10, YOLK, 2.4), (0.24, 0.12, TEAL, 0.9))):
        s.lathe([(0.0, 0.0), (0.050, 0.0), (0.056, 0.014), (0.058, 0.112), (0.052, 0.114), (0.050, 0.090, ("#4A2A18", c)[i % 2]), (0.0, 0.090)], (x, y, 0.933), c, seg=18, slot="gloss")
        s.tube([(x + math.cos(turn) * r, y + math.sin(turn) * r, 0.933 + h) for r, h in ((0.054, 0.092), (0.092, 0.084), (0.094, 0.042), (0.055, 0.028))], 0.0105, c, sides=6, slot="gloss")
    s.cyl(0.050, 0.15, (0.42, 0.20, 1.008), "#C9D7DB", seg=16, bevel=0.01, slot="gloss")
    s.lathe([(0.052, 0.0), (0.054, 0.02), (0.020, 0.050), (0.0, 0.052)], (0.42, 0.20, 1.080), STEEL, seg=16, slot="gloss")
    # Doughnuts. Eleven to begin with.
    s.box((0.50, 0.36, 0.022), (0.84, -0.02, 0.945), "#F0B8A8", bevel=0.006)
    for x in (-0.24, 0.24):
        s.box((0.016, 0.36, 0.085), (0.84 + x, -0.02, 0.975), "#E88C76", bevel=0.005)
    for y in (-0.18, 0.18):
        s.box((0.50, 0.016, 0.085), (0.84, -0.02 + y, 0.975), "#E88C76", bevel=0.005)
    s.box((0.50, 0.34, 0.016), (0.84, 0.240, 1.150), "#E88C76", bevel=0.005, rot=(74, 0, 0))
    glaze = ("#8A4B2C", "#F49AB0", "#F6E9CF", "#8A4B2C", "#F6E9CF", "#F49AB0")
    for i in range(6):
        x, y = 0.695 + (i % 3) * 0.145, -0.095 + (i // 3) * 0.150
        if i == 4:
            continue
        s.ring(0.045, 0.027, (x, y, 0.984), "#D29A55", seg=16, sides=8)
        s.ring(0.045, 0.0265, (x, y, 0.991), glaze[i], scale=(1, 1, 0.92), seg=16, sides=8, slot="gloss")
        for j in range(7):
            a = math.tau * j / 7 + i
            s.box((0.013, 0.005, 0.005), (x + math.cos(a) * 0.046, y + math.sin(a) * 0.046, 1.0155), (RED, YOLK, TEAL, WHITE)[(i + j) % 4], bevel=0, rot=(0, 0, a * 90))
    s.done()


def cooler():
    s = Shape("asset_cooler")
    s.box((0.62, 0.58, 0.98), (0, 0, 0.55), BONE, bevel=0.060, segments=4)
    s.box((0.56, 0.52, 0.06), (0, 0, 0.040), INK, bevel=0.01)
    s.box((0.66, 0.62, 0.060), (0, 0, 1.045), PUTTY, bevel=0.026, segments=3)
    s.box((0.44, 0.05, 0.40), (0, -0.276, 0.700), INK_SOFT, bevel=0.030, segments=3)
    s.box((0.48, 0.17, 0.035), (0, -0.335, 0.500), STEEL_DARK, bevel=0.012, slot="gloss")
    for i in range(6):
        s.box((0.38, 0.010, 0.008), (0, -0.395 + i * 0.022, 0.520), INK, bevel=0)
    for x, c in ((-0.10, RED), (0.10, "#3E7FB8")):
        s.tube([(x, -0.29, 0.770), (x, -0.365, 0.765), (x, -0.375, 0.710)], [0.024, 0.022, 0.017], PORCELAIN, sides=10, slot="gloss")
        s.box((0.072, 0.080, 0.026), (x, -0.375, 0.795), c, bevel=0.012, slot="gloss")
        s.cyl(0.017, 0.01, (x, -0.303, 0.860), c, seg=12, bevel=0, rot=(90, 0, 0), slot="gloss")
    s.box((0.36, 0.012, 0.18), (0, -0.292, 0.265), PUTTY, bevel=0.006)
    for i in range(5):
        s.box((0.28, 0.010, 0.010), (0, -0.299, 0.205 + i * 0.030), PUTTY_DARK, bevel=0)
    # The bottle: ribs, a waterline, and one bubble on its way up.
    water, clear = "#6FB4D6", "#B9DDEB"
    s.lathe([(0.075, 0.0, water), (0.100, 0.055), (0.225, 0.125), (0.252, 0.165), (0.256, 0.225), (0.246, 0.240), (0.246, 0.256), (0.256, 0.272), (0.256, 0.350), (0.246, 0.366), (0.246, 0.382), (0.256, 0.398),
             (0.256, 0.455, clear), (0.250, 0.540), (0.215, 0.595), (0.140, 0.612), (0.0, 0.606)], (0, 0, 1.065), water, seg=30, slot="gloss", crisp=70)
    for x, y, z, r in ((0.10, -0.238, 1.42, 0.022), (0.13, -0.226, 1.47, 0.015), (0.085, -0.245, 1.50, 0.011)):
        s.ball(r, (x, y, z), "#E6F6FB", scale=(1, 0.45, 1), seg=10, slot="gloss")
    # Paper cups, and one that missed.
    s.box((0.05, 0.12, 0.10), (0.335, -0.05, 0.80), STEEL, bevel=0.01)
    s.cyl(0.074, 0.34, (0.410, -0.05, 0.86), "#DCE6E9", r2=0.074, seg=18, slot="gloss")
    s.lathe([(0.030, 0.0), (0.058, 0.11), (0.063, 0.112), (0.055, 0.106), (0.028, 0.004)], (0.410, -0.05, 0.590), PORCELAIN, seg=16)
    s.lathe([(0.0, 0.0), (0.040, 0.0), (0.058, 0.12), (0.052, 0.12), (0.036, 0.01), (0.0, 0.01)], (0.40, -0.36, 0.058), PORCELAIN, seg=14, rot=(90, 0, 40))
    s.done()


def poster():
    s = Shape("asset_poster")  # the artwork itself is a canvas texture
    s.box((1.60, 0.060, 1.94), (0, 0.010, 1.75), INK, bevel=0.012)
    for x in (-0.775, 0.775):
        s.box((0.085, 0.105, 1.98), (x, 0, 1.75), INK, bevel=0.028, segments=3, slot="gloss")
    for z in (0.803, 2.697):
        s.box((1.63, 0.105, 0.085), (0, 0, z), INK, bevel=0.028, segments=3, slot="gloss")
    s.box((1.48, 0.02, 1.82), (0, -0.045, 1.75), BONE, bevel=0.004)
    for x in (-0.775, 0.775):
        for z in (0.803, 2.697):
            s.box((0.12, 0.115, 0.12), (x, 0, z), GOLD, bevel=0.024, segments=3, slot="gloss")
    # Easel legs, a tray, and pens for anyone with a suggestion.
    for x in (-0.62, 0.62):
        s.tube([(x, 0.06, 1.70), (x * 1.06, 0.02, 0.80), (x * 1.12, -0.10, 0.03)], 0.032, STEEL, sides=10, slot="gloss")
        s.ball(0.045, (x * 1.12, -0.10, 0.030), INK, scale=(1, 1, 0.65), seg=12)
        s.tube([(x * 0.70, 0.08, 1.55), (x * 0.74, 0.34, 0.80), (x * 0.76, 0.52, 0.03)], 0.026, STEEL, sides=8, slot="gloss")
        s.ball(0.040, (x * 0.76, 0.52, 0.026), INK, scale=(1, 1, 0.65), seg=12)
    s.tube([(-0.62, 0.02, 0.45), (0.62, 0.02, 0.45)], 0.018, STEEL_DARK, sides=8)
    s.box((1.30, 0.15, 0.022), (0, -0.095, 0.735), STEEL, bevel=0.008, slot="gloss")
    s.box((1.30, 0.018, 0.045), (0, -0.165, 0.750), STEEL, bevel=0.007, slot="gloss")
    for i, c in enumerate((PETROL, TEAL, "#58B26A")):
        s.cyl(0.016, 0.15, (-0.42 + i * 0.19, -0.105, 0.762), PORCELAIN, seg=10, bevel=0.004, rot=(0, 90, 6 * (-1) ** i))
        s.cyl(0.018, 0.055, (-0.37 + i * 0.19, -0.105 + 0.006 * (-1) ** i, 0.762), c, seg=10, bevel=0.004, rot=(0, 90, 6 * (-1) ** i), slot="gloss")
    s.box((0.17, 0.065, 0.045), (0.42, -0.100, 0.768), INK_SOFT, bevel=0.012)
    s.done()


def copier():
    s = Shape("asset_copier")
    for x in (-0.54, 0.54):
        for y in (-0.30, 0.30):
            s.cyl(0.042, 0.05, (x, y, 0.040), RUBBER, seg=12, bevel=0.01, rot=(90, 0, 0))
    s.box((1.30, 0.80, 0.76), (0, 0, 0.45), BONE, bevel=0.045, segments=3)
    s.box((1.36, 0.86, 0.17), (0, 0, 0.905), PUTTY, bevel=0.050, segments=4)
    # Paper drawers, one not quite shut.
    for i, (z, out) in enumerate(((0.175, 0), (0.355, 0.05), (0.535, 0))):
        s.box((1.10, 0.03 + out, 0.160), (0, -0.392 - out / 2, z), PUTTY, bevel=0.014)
        s.box((0.30, 0.018, 0.045), (0, -0.408 - out, z + 0.018), INK_SOFT, bevel=0.012)
        s.box((0.10, 0.008, 0.050), (0.44, -0.410 - out, z + 0.020), ("#8FB6C2", "#F3E3B4", PORCELAIN)[i], bevel=0)
    s.box((0.985, 0.045, 0.012), (0, -0.395, 0.438), WHITE, bevel=0)
    # Glass, a lid held open by habit, and light coming out from under it.
    s.box((0.82, 0.70, 0.060), (-0.18, 0.02, 1.010), INK_SOFT, bevel=0.022)
    s.box((0.66, 0.54, 0.018), (-0.18, 0.0, 1.044), "#CFF5E4", bevel=0.004, slot="glow")
    s.box((0.050, 0.54, 0.022), (-0.02, 0.0, 1.046), WHITE, bevel=0.004, slot="glow")
    s.box((0.82, 0.72, 0.055), (-0.18, 0.300, 1.290), INK, bevel=0.022, segments=3, rot=(-62, 0, 0), slot="gloss")
    s.box((0.72, 0.60, 0.014), (-0.18, 0.268, 1.274), PORCELAIN, bevel=0.004, rot=(-62, 0, 0))
    for x in (-0.46, 0.10):
        s.cyl(0.035, 0.12, (x, 0.375, 1.050), STEEL_DARK, seg=12, bevel=0.01, rot=(0, 90, 0))
    # Controls: a keypad, a display, one green button.
    s.box((0.32, 0.50, 0.050), (0.455, -0.10, 1.005), INK, bevel=0.016, rot=(8, 0, 0))
    s.box((0.22, 0.075, 0.012), (0.455, 0.070, 1.055), "#9BE8A8", bevel=0.004, rot=(8, 0, 0), slot="glow")
    for r in range(4):
        for c in range(3):
            s.box((0.040, 0.036, 0.018), (0.375 + c * 0.052, -0.020 - r * 0.050, 1.043 - r * 0.0070), PORCELAIN, bevel=0.005, rot=(8, 0, 0))
    s.cyl(0.038, 0.022, (0.555, -0.200, 1.018), "#58B26A", seg=18, bevel=0.006, rot=(8, 0, 0), slot="gloss")
    s.cyl(0.024, 0.020, (0.555, -0.115, 1.030), RED, seg=14, bevel=0.005, rot=(8, 0, 0), slot="gloss")
    s.box((0.16, 0.012, 0.055), (-0.52, -0.425, 0.905), PETROL, bevel=0.004)
    for i in range(7):
        s.box((0.008, 0.50, 0.018), (-0.655, 0.0, 0.42 + i * 0.045), PUTTY_DARK, bevel=0)
    # What comes out of it.
    s.box((0.48, 0.58, 0.030), (0.870, 0.0, 0.660), PUTTY, bevel=0.012, rot=(0, -12, 0))
    for y in (-0.285, 0.285):
        s.box((0.46, 0.022, 0.080), (0.870, y, 0.685), PUTTY, bevel=0.008, rot=(0, -12, 0))
    s.box((0.025, 0.58, 0.090), (1.100, 0.0, 0.745), PUTTY, bevel=0.008, rot=(0, -12, 0))
    egg = [(0.0, -0.078), (0.040, -0.066), (0.062, -0.034), (0.066, 0.0), (0.057, 0.036), (0.036, 0.066), (0.014, 0.080), (0.0, 0.082)]
    for i, (x, y, rot) in enumerate(((0.80, -0.15, (70, 0, 20)), (0.95, 0.0, (80, 0, 100)), (0.80, 0.14, (74, 0, 250)), (0.98, 0.17, (62, 0, 10)))):
        s.lathe(egg, (x, y, 0.738 + (x - 0.8) * 0.21), "#FBF3E2", seg=16, rot=rot, crisp=90, slot="gloss")
    s.done()


def phone():
    s = Shape("asset_phone")
    s.box((1.84, 0.60, 0.10), (0, 0.02, 0.05), INK, bevel=0)
    s.box((1.90, 0.66, 0.84), (0, 0, 0.50), BONE, bevel=0.030)
    s.box((2.02, 0.80, 0.07), (0, 0, 0.955), PETROL, bevel=0.024, segments=3, slot="gloss")
    # Fluted, like something with a doorman.
    for i in range(21):
        s.cyl(0.036, 0.66, (-0.88 + i * 0.088, -0.330, 0.52), PUTTY, seg=8, bevel=0)
    for z in (0.185, 0.875):
        s.box((1.94, 0.055, 0.050), (0, -0.345, z), STEEL, bevel=0.014, slot="gloss")
    s.lathe([(0.0, 0.0), (0.098, 0.0), (0.098, 0.018), (0.080, 0.026, GOLD), (0.076, 0.046), (0.055, 0.074), (0.022, 0.088), (0.012, 0.090), (0.012, 0.108), (0.0, 0.110)], (0.70, -0.14, 0.990), INK, seg=26, slot="gloss", crisp=50)
    # The visitors' book. One name, over and over.
    s.box((0.54, 0.38, 0.020), (-0.56, -0.05, 1.000), HIS_RED_DARK, bevel=0.006)
    for x, tip in ((-0.690, 3), (-0.430, -3)):
        s.box((0.250, 0.340, 0.022), (x, -0.05, 1.018), "#F6EFDD", bevel=0.004, rot=(0, tip, 0))
        for i in range(6):
            s.box((0.18 - 0.02 * (i % 2), 0.008, 0.003), (x, 0.060 - i * 0.042, 1.0315), INK_SOFT, bevel=0, rot=(0, tip, 0))
    s.cyl(0.050, 0.020, (-0.24, 0.13, 1.000), INK, seg=16, bevel=0.005, slot="gloss")
    s.tube([(-0.24, 0.13, 1.010), (-0.215, 0.10, 1.170)], [0.010, 0.012], GOLD, sides=8, slot="gloss")
    s.box((0.22, 0.030, 0.085), (0.40, -0.26, 1.030), INK, bevel=0.008, rot=(-18, 0, 0))
    s.box((0.19, 0.010, 0.055), (0.40, -0.276, 1.030), GOLD, bevel=0, rot=(-18, 0, 0), slot="gloss")
    s.done()

    p = Shape("phone_base", (0.12, -0.05, 0.99))
    p.loft([[(0.12 + x * w, -0.05 + y * w2 + shift, z) for x, y in ((-1, -1), (-0.6, -1.12), (0, -1.16), (0.6, -1.12), (1, -1), (1.08, -0.4), (1.08, 0.4), (1, 1), (0.5, 1.06), (-0.5, 1.06), (-1, 1), (-1.08, 0.4), (-1.08, -0.4))]
            for w, w2, shift, z in ((0.190, 0.150, 0, 0.992), (0.205, 0.165, 0, 1.012), (0.200, 0.160, 0.004, 1.040), (0.165, 0.120, 0.028, 1.095), (0.135, 0.085, 0.040, 1.140), (0.120, 0.070, 0.042, 1.152))], RED, slot="gloss", crisp=70)
    face = (0.12, -0.140, 1.098)
    tilt = (47, 0, 0)
    p.lathe([(0.100, -0.012), (0.102, 0.006), (0.090, 0.012)], face, STEEL, seg=26, rot=tilt, slot="gloss")
    p.lathe([(0.094, 0.0), (0.092, 0.012), (0.040, 0.014, RED), (0.034, 0.020), (0.0, 0.022)], face, PORCELAIN, seg=26, rot=tilt, slot="gloss")
    r = math.radians(47)
    for i in range(10):
        a = math.radians(-50 + i * 30)
        u, v = math.cos(a) * 0.067, math.sin(a) * 0.067
        p.cyl(0.0125, 0.006, (face[0] + u, face[1] + v * math.cos(r) - 0.013 * -math.sin(r) * -1, face[2] + v * math.sin(r) + 0.013 * math.cos(r)), INK, seg=10, bevel=0, rot=tilt)
    for x in (0.005, 0.235):
        for y in (-0.030, 0.045):
            p.box((0.030, 0.018, 0.060), (x, y, 1.165), RED, bevel=0.007, slot="gloss")
    # A cord with a life of its own.
    p.tube([(-0.085 - 0.004 * i + 0.017 * math.cos(i * 1.7), 0.04 + 0.0035 * i, 1.030 - 0.0009 * i + 0.017 * math.sin(i * 1.7)) for i in range(40)], 0.0060, HIS_RED_DARK, sides=5, slot="gloss")
    p.done()

    h = Shape("phone_handset", (0.12, 0.0, 1.19))
    h.tube(curve([(-0.085, 0.0, 1.196), (-0.040, 0.0, 1.226), (0.035, 0.0, 1.242), (0.12, 0.0, 1.246), (0.205, 0.0, 1.242), (0.280, 0.0, 1.226), (0.325, 0.0, 1.196)], 3), 0.031, RED, sides=12, slot="gloss")
    for x, lean in ((-0.095, 14), (0.335, -14)):
        h.lathe([(0.0, -0.046, INK), (0.040, -0.046, RED), (0.062, -0.040), (0.066, -0.020), (0.052, 0.012), (0.030, 0.030), (0.0, 0.034)], (x, 0.0, 1.186), RED, seg=20, rot=(0, lean, 0), slot="gloss", crisp=60)
    h.done()


def cabinet():
    s = Shape("asset_cabinet")
    for i, (x, c, d) in enumerate(((-0.62, SLATE, "#788893"), (0.0, PUTTY, "#CDCBC1"), (0.62, SLATE, "#788893"))):
        s.box((0.58, 0.66, 1.56), (x, 0, 0.84), c, bevel=0.022)
        s.box((0.54, 0.60, 0.08), (x, 0.01, 0.040), INK, bevel=0)
        for j in range(4):
            z = 0.255 + j * 0.385
            out = 0.28 if (i, j) == (1, 2) else 0.0
            s.box((0.520, 0.030, 0.350), (x, -0.335 - out, z), d, bevel=0.014, slot="gloss")
            if out:
                for side in (-0.235, 0.235):
                    s.box((0.014, out, 0.26), (x + side, -0.335 - out / 2, z - 0.02), PUTTY_DARK, bevel=0)
                s.box((0.47, out, 0.014), (x, -0.335 - out / 2, z - 0.15), PUTTY_DARK, bevel=0)
            # Label holder, card, and a cup handle under it.
            s.box((0.170, 0.014, 0.080), (x, -0.355 - out, z + 0.075), STEEL, bevel=0.005, slot="gloss")
            s.box((0.140, 0.010, 0.052), (x, -0.362 - out, z + 0.075), PORCELAIN, bevel=0)
            s.box((0.080 - 0.012 * (j % 3), 0.006, 0.010), (x - 0.010, -0.368 - out, z + 0.082), INK_SOFT, bevel=0)
            s.box((0.190, 0.045, 0.026), (x, -0.370 - out, z - 0.020), STEEL, bevel=0.012, slot="gloss")
            s.cyl(0.013, 0.012, (x + 0.205, -0.354 - out, z + 0.120), STEEL_DARK, seg=10, bevel=0, rot=(90, 0, 0), slot="gloss")
            if out:
                for k in range(8):
                    tone = (CARD, WHITE, TAN, WHITE)[k % 4]
                    s.box((0.42, 0.012, 0.27), (x + 0.010 * (-1) ** k, -0.350 - out + 0.040 + k * 0.034, z + 0.06 + 0.012 * (k % 3)), tone, bevel=0, rot=(9 - k * 2.6, 0, 2 * (-1) ** k))
                    if k % 2 == 0:
                        s.box((0.095, 0.013, 0.045), (x - 0.14 + 0.09 * (k // 2), -0.350 - out + 0.040 + k * 0.034, z + 0.215), ("#E88C76", YOLK, TEAL, "#8BAA7C")[k // 2], bevel=0, rot=(9 - k * 2.6, 0, 0))
    # A pile that was going to be filed on Friday.
    for i in range(13):
        tone = (WHITE, "#F3E3B4", "#DCE8EC", WHITE, "#F2C6B8")[i % 5]
        s.box((0.41, 0.31, 0.021), (-0.60 + 0.026 * math.sin(i * 5), 0.02 + 0.014 * math.cos(i * 3), 1.632 + i * 0.022), tone, bevel=0, rot=(0, 0, 10 * math.sin(i * 3.3)))
    s.lathe([(0.0, 0.0), (0.045, 0.0), (0.050, 0.012), (0.052, 0.100), (0.046, 0.102), (0.044, 0.075, "#4A2A18"), (0.0, 0.075)], (-0.60, 0.02, 1.905), "#E88C76", seg=16, slot="gloss")
    # A box with a lid, and a fern doing better than anybody.
    s.box((0.42, 0.34, 0.24), (0.64, 0.02, 1.740), CARD, bevel=0.010)
    s.box((0.45, 0.37, 0.075), (0.64, 0.02, 1.850), "#C99A62", bevel=0.010)
    s.box((0.11, 0.012, 0.040), (0.64, -0.152, 1.755), INK, bevel=0.012)
    s.lathe([(0.0, 0.0), (0.085, 0.0), (0.115, 0.130), (0.125, 0.135), (0.122, 0.150), (0.105, 0.145), (0.0, 0.130, "#4A382B")], (0.0, 0.06, 1.625), PORCELAIN, seg=20, slot="gloss")
    for i in range(16):
        a = math.tau * i / 16 + 0.2 * math.sin(i * 5)
        up = (0.95, 0.45, 0.15)[i % 3]
        s.feather((math.cos(a) * 0.03, 0.06 + math.sin(a) * 0.03, 1.755), (math.cos(a), math.sin(a), up), (-math.cos(a) * up, -math.sin(a) * up, 1), 0.30 - 0.03 * (i % 4), 0.062, (LEAF, LEAF_DARK, "#6F9E48")[i % 3], curl=-0.12, point=0.85, solid=True, dark=0.70, light=1.08)
    s.done()


def seatpad(s, x, y, turn, color, high=0.42):
    """A meeting-room chair, facing away from `turn`."""
    r = math.radians(turn)
    c, d = math.cos(r), math.sin(r)
    s.lathe([(0.0, -0.055), (0.225, -0.050), (0.262, -0.025), (0.268, 0.010), (0.245, 0.042), (0.12, 0.050), (0.0, 0.046)], (x, y, high), color, seg=26)
    s.ring(0.262, 0.012, (x, y, high + 0.012), color, seg=26, sides=6)
    s.cyl(0.032, high - 0.10, (x, y, high / 2), STEEL, seg=12, slot="gloss")
    for i in range(5):
        a = math.tau * i / 5 + r
        s.tube([(x, y, 0.075), (x + math.cos(a) * 0.12, y + math.sin(a) * 0.12, 0.062), (x + math.cos(a) * 0.215, y + math.sin(a) * 0.215, 0.035)], [0.026, 0.021, 0.015], STEEL_DARK, sides=6, slot="gloss")
        s.ball(0.022, (x + math.cos(a) * 0.220, y + math.sin(a) * 0.220, 0.022), RUBBER, seg=8)
    s.box((0.075, 0.46, 0.42), (x + c * 0.255, y + d * 0.255, high + 0.33), color, bevel=0.034, segments=4, rot=(0, 7, turn))
    s.box((0.030, 0.10, 0.26), (x + c * 0.285, y + d * 0.285, high + 0.10), STEEL_DARK, bevel=0.010, rot=(0, 7, turn))


def table():
    """A glass meeting room for four. One chair is always kept for the farmer."""
    s = Shape("asset_table")
    s.lathe([(0.0, -0.030), (0.80, -0.030), (0.845, -0.012, STEEL), (0.850, 0.012, PETROL_DARK), (0.835, 0.032), (0.0, 0.034)], (0, 0, 0.74), PETROL_DARK, seg=44, slot="gloss", crisp=30)
    s.lathe([(0.0, 0.0), (0.42, 0.0), (0.43, 0.020), (0.38, 0.045), (0.15, 0.075), (0.085, 0.14), (0.080, 0.55), (0.16, 0.66), (0.30, 0.71)], (0, 0, 0.005), STEEL, seg=28, slot="gloss")
    for a, c in ((200, INK_SOFT), (340, INK_SOFT), (90, RED)):
        r = math.radians(a)
        seatpad(s, math.cos(r) * 1.12, math.sin(r) * 1.12, a, c)
    # Agendas. They say the same thing.
    for x, y, turn in ((-0.42, -0.26, 22), (0.44, -0.22, -26), (0.02, 0.56, 176)):
        t = math.radians(turn)
        s.box((0.24, 0.32, 0.010), (x, y, 0.780), WHITE, bevel=0, rot=(0, 0, turn))
        for i in range(5):
            off = 0.10 - i * 0.045
            s.box((0.16 - 0.03 * (i % 2), 0.010, 0.003), (x - math.sin(t) * off, y + math.cos(t) * off, 0.7865), (HIS_RED, INK_SOFT)[i > 0], bevel=0, rot=(0, 0, turn))
        s.tube([(x + math.cos(t) * 0.17 - math.sin(t) * 0.09, y + math.sin(t) * 0.17 + math.cos(t) * 0.09, 0.786), (x + math.cos(t) * 0.17 + math.sin(t) * 0.08, y + math.sin(t) * 0.17 - math.cos(t) * 0.08, 0.786)], 0.009, YOLK, sides=6)
    # The conference phone, listening.
    for a in (90, 210, 330):
        r = math.radians(a)
        s.box((0.27, 0.11, 0.042), (math.cos(r) * 0.12, 0.10 + math.sin(r) * 0.12, 0.800), INK, bevel=0.020, segments=3, rot=(0, 0, a), slot="gloss")
        s.cyl(0.036, 0.006, (math.cos(r) * 0.18, 0.10 + math.sin(r) * 0.18, 0.823), INK_SOFT, seg=16, bevel=0)
    s.lathe([(0.075, 0.0), (0.072, 0.012), (0.0, 0.020)], (0, 0.10, 0.818), INK_SOFT, seg=20, slot="gloss")
    s.cyl(0.018, 0.012, (0, 0.10, 0.842), "#7BE08C", seg=12, slot="glow")
    # Glass on the two sides away from the camera, with a frosted band so nobody walks into it.
    for x, y, w, turn in ((0.0, 1.36, 2.72, 0), (-1.36, 0.0, 2.72, 90)):
        s.box((w, 0.03, 2.10), (x, y, 1.13), GLASS, bevel=0, rot=(0, 0, turn), slot="glass")
        for z, h in ((0.05, 0.075), (2.20, 0.075)):
            s.box((w + 0.06, 0.075, h), (x, y, z), STEEL, bevel=0.014, rot=(0, 0, turn), slot="gloss")
        for i in range(9):
            at = -1.2 + i * 0.3
            s.box((0.21, 0.034, 0.050), (x + (at if turn == 0 else 0), y + (at if turn else 0), 1.34), "#EAF2F3", bevel=0, rot=(0, 0, turn))
    for x, y in ((-1.36, 1.36), (1.36, 1.36), (-1.36, -1.36)):
        s.box((0.085, 0.085, 2.24), (x, y, 1.12), STEEL, bevel=0.018, slot="gloss")
    s.done()


def manager():
    """By the door: hers is the desk with a bell on it, and the red chair is his."""
    b = Shape("manager_bell")
    # Its foot goes a little way into the desk, or the bell would show underneath.
    b.lathe([(0.0, -0.034), (0.078, -0.034), (0.080, 0.006), (0.072, 0.018), (0.064, 0.020, GOLD), (0.063, 0.030), (0.054, 0.052), (0.030, 0.068), (0.010, 0.072), (0.010, 0.088), (0.018, 0.092), (0.016, 0.104), (0.0, 0.106)], (0, 0, 0), INK, seg=26, slot="gloss", crisp=50)
    b.done(hard=False)
    p = Shape("manager_plate")
    p.box((1.18, 0.035, 0.29), (0, 0, 0), GOLD, bevel=0.012, segments=3, slot="gloss")
    for x in (-0.555, 0.555):
        for z in (-0.112, 0.112):
            p.ball(0.012, (x, -0.018, z), "#B8811F", scale=(1, 0.5, 1), seg=8, slot="gloss")
    p.done()
    c = Shape("visitor_chair")
    c.lathe([(0.0, -0.070), (0.33, -0.066), (0.390, -0.035), (0.402, 0.010), (0.375, 0.046), (0.20, 0.058), (0.0, 0.052)], (0, 0, 0.50), RED, seg=32)
    c.ring(0.392, 0.013, (0, 0, 0.514), HIS_RED_DARK, seg=32, sides=6)
    c.box((0.78, 0.115, 0.64), (0, 0.38, 0.93), RED, bevel=0.056, segments=5, rot=(-6, 0, 0))
    for row, z in enumerate((0.80, 0.96, 1.12)):
        for i in range(3 + row % 2):
            x = (i - (2 + row % 2) / 2) * 0.19
            c.ball(0.016, (x, 0.312 + (z - 0.93) * 0.10, z), HIS_RED_DARK, scale=(1, 0.5, 1), seg=8, slot="gloss")
    c.box((0.09, 0.05, 0.46), (0, 0.40, 0.60), STEEL_DARK, bevel=0.012, rot=(-6, 0, 0))
    c.cyl(0.042, 0.40, (0, 0, 0.24), STEEL, seg=14, slot="gloss")
    c.lathe([(0.0, 0.0), (0.31, 0.0), (0.315, 0.014), (0.26, 0.036), (0.08, 0.060), (0.0, 0.062)], (0, 0, 0.004), STEEL, seg=28, slot="gloss")
    c.done()


def golden_nest():
    s = Shape("asset_nest")
    s.box((1.10, 1.10, 0.14), (0, 0, 0.07), INK, bevel=0.030, segments=3, slot="gloss")
    s.box((0.84, 0.84, 0.72), (0, 0, 0.50), BONE, bevel=0.024, taper=(0.86, 0.86))
    s.box((0.92, 0.92, 0.055), (0, 0, 0.165), "#D9D7CD", bevel=0.016)
    for h, w in ((0.850, 0.80), (0.885, 0.88), (0.925, 0.94)):
        s.box((w, w, 0.045), (0, 0, h), INK if w > 0.9 else "#D9D7CD", bevel=0.014, slot="gloss" if w > 0.9 else "paint")
    s.box((0.46, 0.022, 0.19), (0, -0.398, 0.52), GOLD, bevel=0.010, segments=3, rot=(-5, 0, 0), slot="gloss")
    for i, w in enumerate((0.30, 0.22, 0.26)):
        s.box((w, 0.010, 0.014), (0, -0.410 + i * -0.003, 0.565 - i * 0.042), "#8A5E12", bevel=0, rot=(-5, 0, 0))
    # Woven from gold wire, by someone with a grant.
    for i in range(44):
        a = math.tau * (i * 0.381966)
        ring, lift = 0.285 + 0.075 * ((i * 7) % 5) / 4, 0.975 + 0.155 * (i / 44)
        long = 1.15 + 0.35 * math.sin(i * 3)
        path = []
        for k in range(7):
            t = a + long * (k / 6 - 0.5)
            path.append((math.cos(t) * (ring + 0.018 * math.sin(k * 2.4 + i)), math.sin(t) * (ring + 0.018 * math.sin(k * 2.4 + i)), lift + 0.026 * math.sin(k * 1.8 + i * 2)))
        s.tube(path, [0.007, 0.019, 0.022, 0.023, 0.022, 0.019, 0.006], (GOLD, "#C98A1E", "#F2C14E", "#D99A28")[i % 4], sides=6, slot="gloss")
    s.lathe([(0.0, 0.0), (0.22, 0.02), (0.30, 0.10)], (0, 0, 0.965), "#8A5E12", seg=24, slot="gloss")
    s.lathe([(0.0, -0.255), (0.10, -0.232), (0.185, -0.160), (0.226, -0.060), (0.230, 0.020), (0.208, 0.120), (0.160, 0.215), (0.100, 0.280), (0.045, 0.312), (0.0, 0.320)], (0, 0, 1.285), YOLK, seg=34, rot=(0, 8, 0), slot="gloss", crisp=90)
    s.done(hard=False)


def mainframe():
    s = Shape("asset_mainframe")
    for i, x in enumerate((-1.0, 0.0, 1.0)):
        case, low = (PUTTY, PUTTY_DARK) if i != 1 else (PETROL, PETROL_DARK)
        s.box((0.96, 0.78, 2.02), (x, 0, 1.09), case, bevel=0.030, segments=3)
        s.box((0.90, 0.72, 0.09), (x, 0.01, 0.045), INK, bevel=0)
        s.box((0.86, 0.030, 0.98), (x, -0.385, 1.48), INK, bevel=0.018, slot="gloss")
        for z in (0.985, 1.975):
            s.box((0.88, 0.040, 0.022), (x, -0.388, z), STEEL, bevel=0.007, slot="gloss")
        s.box((0.86, 0.030, 0.68), (x, -0.385, 0.57), low, bevel=0.015)
        for z in range(9):
            s.box((0.66, 0.018, 0.022), (x, -0.402, 0.33 + z * 0.052), INK, bevel=0)
        s.box((0.026, 0.040, 0.18), (x + 0.385, -0.405, 0.80), STEEL, bevel=0.010, slot="gloss")
        s.box((0.24, 0.010, 0.050), (x - 0.26, -0.403, 0.855), PORCELAIN if i != 1 else GOLD, bevel=0)
        # Vents on top, and cables that somebody understands.
        for k in range(6):
            s.box((0.70, 0.040, 0.020), (x, -0.22 + k * 0.085, 2.106), INK_SOFT, bevel=0)
    # Tape runs from reel to reel past a head. The reels turn: see office.ts.
    for x in (-1.0, 1.0):
        for dx, z in ((-0.19, 1.68), (0.19, 1.30)):
            s.lathe([(0.205, 0.0), (0.212, 0.006), (0.205, 0.012)], (x + dx, -0.398, z), STEEL_DARK, seg=26, rot=(90, 0, 0), slot="gloss")
        s.tube([(x - 0.37, -0.412, 1.62), (x - 0.35, -0.415, 1.12), (x - 0.06, -0.415, 1.08), (x + 0.02, -0.412, 1.25)], 0.007, "#7A4B34", sides=4)
        s.box((0.17, 0.045, 0.080), (x - 0.18, -0.410, 1.095), STEEL, bevel=0.012, slot="gloss")
        for k in range(4):
            s.box((0.050, 0.022, 0.030), (x + 0.12 + k * 0.070, -0.408, 1.885), (RED, PORCELAIN, PORCELAIN, "#58B26A")[k], bevel=0.007, slot="gloss")
    # A console to stand at, with paper coming out.
    s.box((0.78, 0.26, 0.045), (0, -0.500, 0.985), PUTTY, bevel=0.016, rot=(7, 0, 0))
    for r in range(3):
        for k in range(11):
            s.box((0.040, 0.036, 0.016), (-0.255 + k * 0.051 + r * 0.008, -0.450 - r * 0.046, 1.016 - r * 0.0055), (PORCELAIN, HIS_RED)[(r, k) == (0, 0)], bevel=0, rot=(7, 0, 0))
    s.box((0.50, 0.012, 0.090), (0, -0.404, 1.085), PORCELAIN, bevel=0.004)
    for i in range(3):
        s.tube(curve([(-0.62 + i * 0.09, 0.30, 2.09), (-0.50 + i * 0.09, 0.20 - i * 0.03, 2.24 + i * 0.03), (0.35 + i * 0.09, 0.20 - i * 0.03, 2.24 + i * 0.03), (0.50 + i * 0.09, 0.30, 2.09)], 4), 0.022, (INK, HIS_RED_DARK, TEAL)[i], sides=8)
    s.done()

    lamp = Shape("mainframe_lights")
    for r in range(5):
        for c in range(7):
            if (r * 3 + c * 5) % 4 != 0:
                lamp.box((0.062, 0.02, 0.050), (-0.30 + c * 0.10, -0.412, 1.22 + r * 0.135), (RED, YOLK, "#7BE08C", "#8FD6F0")[(r * 2 + c) % 4], bevel=0.012, segments=1, slot="glow")
    lamp.done()

    reel = Shape("mainframe_reel")
    flat = (90, 0, 0)
    reel.lathe([(0.178, -0.014, "#6B4230"), (0.178, 0.004), (0.062, 0.006)], (0, 0, 0), "#6B4230", seg=30, rot=flat)
    for a in (0, 120, 240):
        r = math.radians(a + 60)
        for k in (-26, 0, 26):
            q = math.radians(a + k)
            reel.box((0.046, 0.010, 0.135), (math.sin(q) * 0.122, -0.012, math.cos(q) * 0.122), PORCELAIN, bevel=0.003, segments=1, rot=(0, a + k, 0), slot="gloss")
        reel.box((0.020, 0.012, 0.10), (math.sin(r) * 0.105, -0.010, math.cos(r) * 0.105), INK, bevel=0, rot=(0, a + 60, 0))
    reel.ring(0.186, 0.011, (0, -0.010, 0), PORCELAIN, rot=flat, seg=30, sides=6, slot="gloss")
    reel.lathe([(0.066, 0.0), (0.066, 0.018), (0.040, 0.026, STEEL), (0.034, 0.036), (0.0, 0.038)], (0, 0, 0), TEAL, seg=20, rot=flat, slot="gloss")
    reel.done()


def bust(s, x, y, z, color, size=1.0, wears=None):
    """A hen of note, head and shoulders, flat enough to hang."""
    k = size
    s.ball(0.115 * k, (x, y, z - 0.095 * k), color, scale=(1.15, 0.30, 0.85), seg=18, shade=lambda co: 0.90)
    s.ball(0.076 * k, (x, y - 0.008, z + 0.035 * k), color, scale=(1, 0.42, 1.05), seg=18)
    for side in (-1, 1):
        s.ball(0.021 * k, (x + side * 0.031 * k, y - 0.036 * k, z + 0.052 * k), PORCELAIN, scale=(1, 0.45, 1), seg=12, slot="gloss")
        s.ball(0.0125 * k, (x + side * 0.029 * k, y - 0.044 * k, z + 0.052 * k), BLACK, scale=(1, 0.40, 1), seg=10, slot="gloss")
    s.ball(0.021 * k, (x, y - 0.044 * k, z + 0.020 * k), BEAK, scale=(0.75, 0.8, 1.05), seg=10, slot="gloss")
    s.ball(0.014 * k, (x, y - 0.040 * k, z - 0.012 * k), RED, scale=(1.1, 0.5, 1.3), seg=8)
    if wears == "hat":
        s.box((0.16 * k, 0.05, 0.014 * k), (x, y - 0.010, z + 0.105 * k), INK, bevel=0.004)
        s.box((0.100 * k, 0.05, 0.10 * k), (x, y - 0.010, z + 0.155 * k), INK, bevel=0.006)
        s.box((0.102 * k, 0.052, 0.018 * k), (x, y - 0.010, z + 0.122 * k), RED, bevel=0)
        return
    for i, (dx, h) in enumerate(((-0.030, 0.019), (-0.010, 0.025), (0.012, 0.024), (0.032, 0.017))):
        s.ball(h * k, (x + dx * k, y - 0.006, z + 0.112 * k + (0.010 if i in (1, 2) else 0) * k), RED, scale=(0.80, 0.45, 1.25), seg=8)
    if wears == "specs":
        for side in (-1, 1):
            s.ring(0.026 * k, 0.0045 * k, (x + side * 0.031 * k, y - 0.050 * k, z + 0.052 * k), INK, rot=(90, 0, 0), seg=16, sides=5, slot="gloss")


def honours_wall():
    s = Shape("asset_wall")  # the portrait is a canvas texture
    s.box((2.30, 0.14, 1.80), (0, 0.10, 1.50), STEEL, bevel=0.030, segments=3, slot="gloss")
    s.box((2.14, 0.04, 1.64), (0, 0.02, 1.50), PETROL, bevel=0.010)
    # A moulded gold frame round the hen of the moment.
    for w, h, y, tone in ((0.88, 1.08, -0.020, "#C98A1E"), (0.84, 1.04, -0.040, GOLD)):
        s.box((w, 0.045, h), (0, y, 1.56), tone, bevel=0.018, segments=3, slot="gloss")
    for x in (-0.405, 0.405):
        for z in (1.055, 2.065):
            s.ball(0.050, (x, -0.055, z), "#F2C14E", scale=(1, 0.5, 1), seg=14, slot="gloss")
    s.box((0.44, 0.030, 0.085), (0, -0.040, 0.925), GOLD, bevel=0.010, slot="gloss")
    s.box((0.30, 0.010, 0.016), (0, -0.058, 0.925), "#8A5E12", bevel=0)
    # Those who came before her.
    for (x, z), (tone, wears) in zip(((-0.76, 1.86), (0.76, 1.86), (-0.76, 1.28), (0.76, 1.28)), (("#F0E3BE", "hat"), ("#A5673E", "specs"), ("#93A9B6", None), ("#F0E3BE", "specs"))):
        s.box((0.44, 0.045, 0.48), (x, -0.012, z), INK, bevel=0.014, segments=3, slot="gloss")
        s.box((0.35, 0.020, 0.38), (x, -0.032, z), "#E9E5D8", bevel=0.004)
        s.box((0.31, 0.012, 0.34), (x, -0.040, z), ("#B9CFD6", "#D9CBB4")[(x > 0) == (z > 1.5)], bevel=0)
        bust(s, x, -0.048, z - 0.030, tone, 0.95, wears)
    # A picture light over each pair.
    for x in (-0.76, 0, 0.76):
        s.tube([(x, 0.0, 2.24), (x, -0.10, 2.27), (x, -0.16, 2.24)], 0.012, GOLD, sides=8, slot="gloss")
        s.cyl(0.026, 0.30, (x, -0.17, 2.225), GOLD, seg=12, bevel=0.008, rot=(0, 90, 0), slot="gloss")
    # The shelf, and what they won.
    s.box((2.30, 0.44, 0.070), (0, -0.10, 0.600), SLATE_DARK, bevel=0.022, segments=3, slot="gloss")
    for x in (-0.95, 0.95):
        s.box((0.10, 0.36, 0.56), (x, -0.06, 0.28), STEEL, bevel=0.020)
    s.box((1.80, 0.030, 0.10), (0, -0.05, 0.42), STEEL, bevel=0.010)
    for i, (x, k) in enumerate(((-0.66, 0.86), (0.0, 1.15), (0.66, 0.76))):
        s.box((0.21 * k, 0.21 * k, 0.085), (x, -0.12, 0.675), INK, bevel=0.012, slot="gloss")
        s.box((0.13 * k, 0.010, 0.040), (x, -0.12 - 0.106 * k, 0.675), GOLD, bevel=0, slot="gloss")
        s.lathe([(0.070 * k, 0.0), (0.062 * k, 0.016 * k), (0.022 * k, 0.040 * k), (0.017 * k, 0.110 * k), (0.032 * k, 0.125 * k), (0.080 * k, 0.165 * k), (0.105 * k, 0.225 * k), (0.112 * k, 0.290 * k), (0.104 * k, 0.292 * k), (0.090 * k, 0.225 * k), (0.0, 0.180 * k)], (x, -0.12, 0.717), GOLD, seg=26, slot="gloss", crisp=55)
        for side in (-1, 1):
            s.tube(curve([(x + side * 0.106 * k, -0.12, 0.717 + 0.270 * k), (x + side * 0.165 * k, -0.12, 0.717 + 0.262 * k), (x + side * 0.158 * k, -0.12, 0.717 + 0.190 * k), (x + side * 0.080 * k, -0.12, 0.717 + 0.165 * k)], 3), 0.0105 * k, GOLD, sides=6, slot="gloss")
        s.lathe([(0.0, -0.085), (0.036, -0.074), (0.062, -0.040), (0.068, 0.0), (0.058, 0.042), (0.034, 0.080), (0.0, 0.096)], (x, -0.12, 0.717 + 0.310 * k), "#F8E3A0", seg=18, scale=(k, k, k), slot="gloss", crisp=90)
    s.done()
