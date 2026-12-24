"""The flock: a hen in separate moving parts, a foreman, and what each rank wears.

A hen's face is made of parts so that she can use it. The game turns the eyes,
closes and slants the lids, and drops the jaw: see src/scene/faces.ts.
Hens are white here and tinted in the game.
"""

import math

from mathutils import Vector

from palette import *  # noqa: F403
from shapes import Shape, ramp

NECK = (0, -0.13, 0.60)
HEAD = Vector((0, -0.19, 0.895))
HEAD_R = 0.186
EYE = (0.096, -0.312, 0.925)
EYE_R = 0.069
EYE_OUT = 20  # degrees each eye looks outwards
JAW = (0, -0.325, 0.868)

LASH = "#3A2A26"
BEAK_DARK = "#D07A1C"
MOUTH = "#8E2B2B"
COMB = "#D93A2C"


def plumage(co):
    """Pale breast, darker back and tail. Multiplied by each hen's colour."""
    k = 0.97 - 0.17 * ramp(co.y, 0.02, 0.50)
    return k - 0.10 * (1 - ramp(co.z, 0.12, 0.34))


def hen():
    skin = body()
    head()
    face()
    wings(skin)
    legs()


def body():
    s = Shape("hen_body")
    s.blob([
        (0.30, (0, 0.03, 0.42), (1.02, 1.18, 0.95)),
        (0.25, (0, -0.14, 0.43), (1.05, 0.95, 1.05)),
        (0.185, (0, -0.13, 0.61), (0.95, 0.9, 1.0)),
        (0.17, (0, 0.27, 0.53), (0.78, 1.10, 0.85), (30, 0, 0)),
    ], WHITE, voxel=0.030, tris=460, shade=lambda co: plumage(co) * 0.93)
    skin = s.skin()

    # Rows of feathers running away from the neck, each row over the roots of the next.
    middle = Vector((0, 0.03, 0.44))
    pole = Vector((0, -0.62, 0.78)).normalized()
    side = Vector((1, 0, 0))
    front = side.cross(pole)
    rows = ((46, 12, 0.135), (62, 14, 0.150), (79, 15, 0.158), (96, 15, 0.158), (113, 13, 0.150), (131, 10, 0.135))
    for row, (angle, count, long) in enumerate(rows):
        a = math.radians(angle)
        for i in range(count):
            turn = math.tau * (i + 0.5 * (row % 2)) / count
            look = pole * math.cos(a) + (side * math.cos(turn) + front * math.sin(turn)) * math.sin(a)
            hit, out, _, _ = skin.ray_cast(middle + look * 2, -look)
            # Not where she sits, and not under a wing.
            if hit is None or hit.z < 0.20 or (abs(hit.x) > 0.255 and -0.06 < hit.y < 0.22 and hit.z < 0.55):
                continue
            along = (look * math.cos(a) - pole) / max(0.2, math.sin(a))
            along = (along - out * along.dot(out)).normalized()
            s.feather(hit - along * long * 0.35 + out * 0.001, along, out, long, long * 1.02, WHITE, lift=0.012, curl=-0.006, coarse=True, dark=0.78, light=1.05, scale=plumage)

    # The tail stands on edge, like a tent: broad feathers fanned from low to upright on each side.
    for side in (-1, 1):
        for i, (lean, long, wide) in enumerate(((16, 0.24, 0.130), (34, 0.29, 0.145), (52, 0.32, 0.150), (69, 0.30, 0.140))):
            r = math.radians(lean)
            root = Vector((side * (0.050 - 0.009 * i), 0.300 - 0.014 * i, 0.520 + 0.030 * i))
            s.feather(root, (side * (0.16 - 0.03 * i), math.cos(r), math.sin(r)), (side, -0.12, 0.16), long, wide, WHITE, curl=0.022, solid=True, coarse=True, dark=0.70, light=0.98)
        for i, (lean, long) in enumerate(((22, 0.16), (44, 0.18), (64, 0.17))):
            r = math.radians(lean)
            s.feather((side * (0.092 - 0.010 * i), 0.245 - 0.012 * i, 0.545 + 0.030 * i), (side * 0.10, math.cos(r), math.sin(r)), (side, -0.15, 0.3), long, 0.125, WHITE, lift=0.004, solid=True, coarse=True, dark=0.80, light=1.04)
    s.done(hard=False)
    return skin


def head():
    s = Shape("hen_head", NECK)
    s.blob([
        (0.165, (0, -0.13, 0.60), (0.95, 0.9, 1.0)),
        (0.145, (0, -0.16, 0.74), (0.95, 0.95, 1.0)),
        (HEAD_R, HEAD, (1.0, 0.98, 0.98)),
        # cheeks
        (0.085, (0.085, -0.265, 0.845), (1, 1, 0.9)), (0.085, (-0.085, -0.265, 0.845), (1, 1, 0.9)),
    ], WHITE, voxel=0.024, tris=500, smooth=5, shade=lambda co: 1.0 - 0.07 * (1 - ramp(co.z, 0.62, 0.80)))
    skin = s.skin()
    # A cape of narrow feathers hangs from the neck and covers the join.
    for rank, (z, count, long, lift) in enumerate(((0.675, 13, 0.130, 0.030), (0.735, 12, 0.120, 0.018))):
        for i in range(count):
            a = math.tau * (i + 0.5 * rank) / count
            look = Vector((math.cos(a), math.sin(a), 0))
            hit, out, _, _ = skin.ray_cast(Vector((0, -0.145, z)) + look, -look)
            if hit is None:
                continue
            down = Vector((look.x * 0.42, look.y * 0.42, -1))
            s.feather(hit + out * 0.002, down, out, long, 0.092, WHITE, lift=lift, curl=0.012, point=0.55, coarse=True, dark=0.80, light=1.0)
    # Three that will not lie down.
    for x, lean, long in ((0.0, 0.5, 0.075), (0.028, 0.9, 0.055), (-0.028, 0.85, 0.058)):
        s.feather((x, -0.095, 1.040), (x * 6, lean, 0.85), (0, 1, -0.6), long, 0.036, WHITE, point=0.7, curl=-0.012, solid=True, dark=0.86, light=1.0)
    s.done(hard=False)


def face():
    s = Shape("hen_face", NECK)
    # The top of the beak, with a ridge and a hook.
    s.tube([(0, -0.300, 0.888), (0, -0.370, 0.892), (0, -0.425, 0.880), (0, -0.468, 0.858), (0, -0.488, 0.832)],
           [0.066, 0.058, 0.043, 0.024, 0.005], BEAK, sides=10, slot="gloss", flat=0.62, shade=lambda co: 1.06 - 0.22 * ramp(-co.y, 0.36, 0.49))
    for side in (-1, 1):
        s.ball(0.0075, (side * 0.022, -0.412, 0.903), "#A35A14", scale=(0.7, 1.5, 0.7), seg=6)
        # Bare red skin behind the eye, and an ear lobe.
        s.ball(0.034, (side * 0.166, -0.222, 0.845), "#F3DCCB", scale=(0.42, 0.85, 1.25), seg=8)
        # The rim that keeps an eye an eye from across the room.
        s.ring(EYE_R * 0.97, 0.0095, (side * (EYE[0] + 0.003), EYE[1] - 0.010, EYE[2]), LASH, rot=(90, 0, side * EYE_OUT), seg=20, sides=5)
    s.done(hard=False)

    # Hinged behind the corner of the mouth. The wattles hang from it, so they shake when she talks.
    j = Shape("hen_jaw", JAW)
    j.tube([(0, -0.305, 0.858), (0, -0.375, 0.855), (0, -0.425, 0.847), (0, -0.452, 0.842)],
           [0.050, 0.043, 0.027, 0.005], BEAK_DARK, sides=8, slot="gloss", flat=0.42)
    j.ball(0.036, (0, -0.352, 0.868), MOUTH, scale=(1.0, 1.55, 0.32), seg=8)
    j.ball(0.019, (0, -0.375, 0.878), "#D9626A", scale=(0.9, 1.9, 0.35), seg=8)
    for side in (-1, 1):
        j.blob([(0.030, (side * 0.034, -0.340, 0.812), (0.75, 0.8, 1.1)), (0.036, (side * 0.038, -0.345, 0.768), (0.72, 0.78, 1.15))],
               COMB, voxel=0.011, tris=90, smooth=3, shade=lambda co: 0.86 + 0.2 * (1 - ramp(co.z, 0.74, 0.82)))
    j.done(hard=False)

    # One eye, looking straight ahead. Both of hers are this one.
    e = Shape("hen_eye", (EYE[0], EYE[1], EYE[2]))
    rim = lambda deg: (math.sin(math.radians(deg)) * EYE_R, math.cos(math.radians(deg)) * EYE_R)  # noqa: E731
    e.lathe([(*rim(112), "#F7F4EC"), rim(84), (*rim(55), "#C9782A"), (*rim(46), "#17120F"), rim(24), (0, EYE_R)], EYE, WHITE, seg=20, rot=(90, 0, 0), slot="gloss", crisp=90)
    # The window she is sitting by, on the eye and not over it, so that a lid can close on it.
    for look, size, tone in (((0.36, -0.80, 0.46), 0.0185, WHITE), ((-0.34, -0.86, -0.36), 0.0085, "#CFC6BB")):
        look = Vector(look).normalized()
        turn = [math.degrees(a) for a in look.to_track_quat("Z", "Y").to_euler()]
        e.lathe([(size, -0.002), (size * 0.7, 0.0015), (0, 0.0028)], Vector(EYE) + look * EYE_R, tone, seg=10, rot=turn, slot="gloss", crisp=90)
    e.done(hard=False)

    # Half a shell, shut: it faces straight ahead. The game rolls it back up over the eye to open it,
    # tips it to one side to make her cross or worried, and brings a second one up from below to smile.
    r = EYE_R * 1.095
    lid = Shape("hen_lid", (EYE[0], EYE[1], EYE[2]))
    lid.lathe([(math.sin(math.radians(d)) * r, math.cos(math.radians(d)) * r) for d in (92, 72, 50, 26)] + [(0, r)], EYE, WHITE, seg=18, rot=(90, 0, 0), crisp=90, shade=lambda co: 0.90)
    lid.ring(r * 0.992, 0.0080, EYE, "#4A3A35", rot=(90, 0, 0), seg=18, sides=4)
    lid.done(hard=False)

    c = Shape("hen_comb", (0, -0.19, 1.03))
    points = ((-0.315, 1.060, 0.036, 0.9), (-0.262, 1.112, 0.044, 1.35), (-0.195, 1.135, 0.048, 1.55), (-0.125, 1.120, 0.045, 1.45), (-0.062, 1.078, 0.038, 1.1))
    c.blob([(0.050, (0, y, 1.045), (0.55, 1.1, 0.95)) for y in (-0.29, -0.23, -0.17, -0.11)]
           + [(r, (0, y, z - 0.012), (0.50, 0.80, tall)) for y, z, r, tall in points],
           COMB, voxel=0.013, tris=320, smooth=3, shade=lambda co: 0.80 + 0.28 * ramp(co.z, 1.03, 1.16))
    c.done(hard=False)


def wings(skin):
    """Folded against her sides, following them."""
    for tag, s in (("l", 1), ("r", -1)):
        w = Shape(f"hen_wing_{tag}", (s * 0.25, -0.10, 0.54))

        def side(y, z, off):
            """The point on her side at this height, and which way it faces."""
            hit, out, _, _ = skin.ray_cast(Vector((s * 2, y, z)), Vector((-s, 0, 0)))
            return hit + out * off, out

        w.blob([
            (0.125, side(-0.05, 0.480, -0.012)[0], (0.40, 1.05, 0.98), (15, 0, 0)),
            (0.100, side(0.06, 0.455, -0.006)[0], (0.36, 1.20, 0.82), (20, 0, 0)),
        ], WHITE, voxel=0.024, tris=140, smooth=4, shade=lambda co: 0.88)

        def lay(y, z, tilt, long, wide, off, **look):
            root, out = side(y, z, off)
            _, there = side(min(y + long * 0.6, 0.26), z, 0)
            out = (out + there).normalized()
            along = Vector((0, math.cos(tilt), math.sin(tilt)))
            w.feather(root, along - out * along.dot(out) * 0.85, out, long, wide, WHITE, **look)

        # Long ones folded like a hand of cards, then two rows of short ones over their roots.
        for i in range(6):
            t = i / 5
            lay(0.045 - 0.012 * i, 0.375 + 0.034 * i, 0.04 + 0.30 * t, 0.30 - 0.018 * abs(i - 2.5), 0.092, 0.018 + 0.004 * i, curl=0.012, solid=True, coarse=True, dark=0.62, light=0.90)
        for i in range(5):
            t = i / 4
            lay(-0.050 - 0.008 * i, 0.372 + 0.047 * i, -0.06 + 0.32 * t, 0.175, 0.102, 0.046 - 0.004 * abs(i - 2), lift=0.004, coarse=True, dark=0.74, light=0.98)
        for i in range(4):
            t = i / 3
            lay(-0.135, 0.400 + 0.050 * i, -0.10 + 0.30 * t, 0.150, 0.104, 0.048 - 0.006 * abs(i - 1.5), lift=0.008, coarse=True, dark=0.84, light=1.05)
        w.done(hard=False)


def legs():
    for tag, s in (("l", 1), ("r", -1)):
        x = s * 0.12
        g = Shape(f"hen_leg_{tag}", (x, 0.02, 0.24))
        g.lathe([(0.022, 0.018), (0.024, 0.045), (0.021, 0.052), (0.0235, 0.082), (0.0205, 0.089), (0.023, 0.119), (0.020, 0.126), (0.024, 0.160), (0.031, 0.240)], (x, 0.02, 0), BEAK, seg=8, shade=lambda co: 0.92 + 0.1 * math.sin(co.z * 170))
        for a, long in ((-34, 0.125), (0, 0.145), (34, 0.125)):
            r = math.radians(a)
            step = lambda d, z: (x + math.sin(r) * d, 0.02 - math.cos(r) * d, z)  # noqa: E731, B023
            g.tube([step(0, 0.030), step(long * 0.30, 0.034), step(long * 0.55, 0.020), step(long * 0.80, 0.025), step(long, 0.014)], [0.022, 0.018, 0.016, 0.017, 0.010], BEAK, sides=6)
            g.tube([step(long - 0.008, 0.017), step(long + 0.028, 0.006)], [0.009, 0.001], "#5E4326", sides=4)
        g.tube([(x, 0.02, 0.032), (x, 0.075, 0.022), (x, 0.105, 0.012)], [0.020, 0.014, 0.003], BEAK, sides=6)
        g.done(hard=False)


def rooster():
    """What makes the foreman a foreman: the tail, and a copper cape."""
    s = Shape("rooster_tail")
    greens = ("#1F6A56", "#17474A", "#2F8060", "#123A44", "#276F5C", "#1B4F58")
    # Long sickles arching over, drooping further the further out they are.
    for i in range(9):
        t = i / 4 - 1
        high = 1 - abs(t)
        x = lambda k: t * k  # noqa: E731, B023
        path = [(x(0.05), 0.29, 0.57), (x(0.10), 0.40, 0.76 + high * 0.10), (x(0.17), 0.55, 0.91 + high * 0.21), (x(0.23), 0.74, 0.92 + high * 0.24),
                (x(0.28), 0.90, 0.78 + high * 0.20), (x(0.31), 0.99, 0.58 + high * 0.17)]
        s.tube(path, [0.030, 0.048, 0.060, 0.056, 0.038, 0.004], greens[i % 6], sides=8, flat=0.34, slot="gloss",
               shade=lambda co: 0.70 + 0.75 * ramp(co.z, 0.60, 1.20))
    # Short ones fill in the root.
    for i in range(7):
        t = i / 3 - 1
        s.feather((t * 0.09, 0.27, 0.60), (t * 0.55, 0.85, 0.62 - 0.35 * abs(t)), (t, -0.7, 0.9), 0.24, 0.10, "#B4521F", curl=-0.05, point=0.6, solid=True, dark=0.7, light=1.2)
    s.done(hard=False)

    c = Shape("rooster_cape", NECK)
    for rank, (z, r, count, long, tone) in enumerate(((0.70, 0.168, 24, 0.17, "#C9602A"), (0.76, 0.158, 22, 0.17, "#EFA23A"))):
        for i in range(count):
            a = math.tau * (i + 0.5 * rank) / count
            look = Vector((math.cos(a), math.sin(a), 0))
            # Open at the front, so the tie can be seen.
            if look.y < -0.62:
                continue
            c.feather(Vector((0, -0.150, z)) + look * r, (look.x * 0.70, look.y * 0.70, -1), look, long, 0.066, tone, lift=0.010, curl=0.016, point=0.75, dark=0.66, light=1.14)
    c.done(hard=False)


# ---------------------------------------------------------------- what they wear

def accessories():
    a = Shape("acc_lanyard")
    for s in (-1, 1):
        a.tube([(s * 0.150, -0.115, 0.735), (s * 0.155, -0.215, 0.690), (s * 0.115, -0.350, 0.585), (s * 0.050, -0.412, 0.490), (0.0, -0.428, 0.448)], 0.0135, RED, sides=6, flat=0.5)
    a.cyl(0.013, 0.030, (0, -0.432, 0.440), STEEL, seg=8, slot="gloss")
    a.box((0.150, 0.014, 0.185), (0, -0.436, 0.340), WHITE, bevel=0.012, rot=(-7, 0, 0), slot="gloss")
    a.box((0.150, 0.016, 0.040), (0, -0.444, 0.412), RED, bevel=0.008, rot=(-7, 0, 0))
    # her own picture
    a.box((0.066, 0.010, 0.072), (-0.030, -0.444, 0.348), "#9CC3D0", bevel=0.004, rot=(-7, 0, 0))
    a.ball(0.021, (-0.030, -0.449, 0.342), "#FFD84F", scale=(1, 0.35, 1.05), seg=10)
    a.ball(0.007, (-0.030, -0.457, 0.340), BEAK, seg=6)
    for z, w in ((0.366, 0.040), (0.348, 0.034), (0.330, 0.040)):
        a.box((w, 0.010, 0.008), (0.036, -0.444, z), INK_SOFT, bevel=0, rot=(-7, 0, 0))
    a.box((0.110, 0.010, 0.012), (0, -0.436, 0.282), INK_SOFT, bevel=0, rot=(-7, 0, 0))
    a.done()

    v = Shape("acc_visor", NECK)
    v.lathe([(0.180, -0.026), (0.187, -0.020), (0.187, 0.020), (0.180, 0.026), (0.172, 0.0)], (0, -0.190, 1.000), INK, seg=26, rot=(-8, 0, 0))
    # A short peak of green celluloid, brighter where the light comes through its edge.
    # It turns up: the camera is above her, and it is her eyes that people look at.
    peak = []
    for j in range(4):
        out = 1 - j / 3
        row = []
        for i in range(19):
            a = math.radians(-74 + 148 * i / 18)
            long = 0.092 * math.cos(a / 74 * 90) ** 0.6 if abs(i - 9) < 9 else 0.004
            r = 0.184 + long * out
            row.append((math.sin(a) * r, -0.190 - math.cos(a) * r, 1.000 + 0.026 * math.cos(a) + out * (0.030 * math.cos(a) - 0.022 * math.sin(a) ** 2)))
        peak.append(row)
    glow = lambda co: 0.66 + 0.70 * ramp(math.hypot(co.x, co.y + 0.190), 0.20, 0.27)  # noqa: E731
    v.drape(peak, "#36A060", slot="gloss", thick=0.009, shade=glow)
    v.drape([[(x, y, z - 0.008) for x, y, z in reversed(row)] for row in peak], "#2A8049", slot="gloss", thick=0.002, shade=glow)
    v.done(hard=False)

    g = Shape("acc_glasses", NECK)
    for s in (-1, 1):
        g.ring(0.084, 0.0135, (s * 0.101, -0.378, 0.925), INK, rot=(90, 0, s * 20), seg=26, sides=8, slot="gloss")
        g.tube([(s * 0.180, -0.350, 0.935), (s * 0.200, -0.270, 0.945), (s * 0.192, -0.150, 0.940), (s * 0.176, -0.105, 0.905)], 0.0105, INK, sides=6, slot="gloss")
        g.ball(0.012, (s * 0.180, -0.352, 0.935), GOLD, seg=8, slot="gloss")
    g.tube([(-0.026, -0.402, 0.940), (0, -0.412, 0.950), (0.026, -0.402, 0.940)], 0.0115, INK, sides=6, slot="gloss")
    g.done(hard=False)

    h = Shape("acc_headset", NECK)
    arc = [math.pi * i / 14 for i in range(15)]
    h.tube([(math.cos(t) * 0.206, -0.175, 0.905 + math.sin(t) * 0.196) for t in arc], 0.0155, INK, sides=8, slot="gloss")
    h.tube([(math.cos(t) * 0.196, -0.175, 0.905 + math.sin(t) * 0.186) for t in arc[4:11]], 0.020, INK_SOFT, sides=6, flat=1.5)
    for s in (-1, 1):
        h.cyl(0.062, 0.030, (s * 0.193, -0.180, 0.895), INK, seg=20, bevel=0.012, rot=(0, 90, 0))
        h.cyl(0.050, 0.030, (s * 0.213, -0.180, 0.895), GOLD, seg=20, bevel=0.008, rot=(0, 90, 0), slot="gloss")
        h.cyl(0.020, 0.012, (s * 0.231, -0.180, 0.895), INK, seg=12, bevel=0.003, rot=(0, 90, 0))
    h.tube([(0.215, -0.200, 0.868), (0.205, -0.300, 0.812), (0.150, -0.400, 0.784), (0.088, -0.446, 0.782)], 0.0095, INK, sides=6, slot="gloss")
    h.ball(0.026, (0.078, -0.450, 0.783), INK_SOFT, scale=(1.25, 1, 1), seg=12)
    h.done(hard=False)

    t = Shape("acc_tie")
    # Collar points, a knot, and a blade that hangs over the breast, with stripes.
    # The collar stands clear of her neck feathers, or they come through it.
    t.lathe([(0.226, -0.040), (0.236, -0.034), (0.212, 0.036), (0.200, 0.040), (0.190, 0.0)], (0, -0.150, 0.676), WHITE, seg=30, rot=(14, 0, 0), scale=(1.0, 1.02, 1))
    for s in (-1, 1):
        t.box((0.105, 0.016, 0.075), (s * 0.060, -0.352, 0.618), WHITE, bevel=0.006, rot=(-24, s * 32, s * -12))
    t.box((0.074, 0.046, 0.066), (0, -0.372, 0.600), RED, bevel=0.016, rot=(-26, 0, 0), taper=(1.25, 1))
    for i in range(9):
        z = 0.556 - i * 0.030
        w = 0.030 + 0.0045 * i
        y = -0.404 - 0.030 * math.sin(min(1.0, i / 6) * math.pi * 0.5)
        t.box((w * 2, 0.018, 0.031), (0, y, z), (RED, RED, "#F3D9A8")[i % 3], bevel=0.002, rot=(-6, 0, 0), segments=1)
    t.box((0.055, 0.017, 0.055), (0, -0.434, 0.300), RED, bevel=0.002, rot=(0, 45, 0), segments=1)
    t.done()

    top = Shape("acc_tophat", NECK)
    at = (0, -0.185, 1.030)
    top.lathe([(0.0, -0.006), (0.20, -0.004), (0.238, 0.014), (0.243, 0.022), (0.236, 0.024), (0.200, 0.010), (0.139, 0.012, RED), (0.140, 0.060, INK), (0.139, 0.062),
               (0.136, 0.13), (0.142, 0.20), (0.158, 0.262), (0.156, 0.270), (0.140, 0.274), (0.0, 0.270)], at, INK, seg=32, slot="gloss")
    top.ring(0.080, 0.0105, (0.101, -0.382, 0.925), GOLD, rot=(90, 0, 20), seg=26, sides=8, slot="gloss")  # a monocle, on a chain
    top.tube([(0.176, -0.355, 0.905), (0.210, -0.300, 0.800), (0.205, -0.240, 0.690), (0.175, -0.215, 0.640)], 0.0055, GOLD, sides=5, slot="gloss")
    top.done(hard=False)

    # The ranks that come with bigger offices. None of them wears red, straw or denim until the last.
    b = Shape("acc_bowler", NECK)
    b.lathe([(0.0, -0.006), (0.18, -0.004), (0.214, 0.020), (0.226, 0.038), (0.217, 0.044), (0.190, 0.022), (0.156, 0.010, INK), (0.157, 0.052, SLATE_DARK), (0.155, 0.055),
             (0.153, 0.095), (0.138, 0.140), (0.108, 0.172), (0.060, 0.190), (0.0, 0.195)], at, SLATE_DARK, seg=32, crisp=50)
    b.box((0.030, 0.050, 0.040), (0.158, -0.185, 1.061), INK, bevel=0.008)
    b.tube([(0.160, -0.180, 1.065), (0.186, -0.150, 1.130), (0.182, -0.105, 1.180)], [0.007, 0.022, 0.003], PETROL, sides=6, flat=0.4)
    b.done(hard=False)

    p = Shape("acc_pearls")
    for rank, (r, drop, size, count) in enumerate(((0.178, 0.125, 0.0225, 19), (0.186, 0.205, 0.0255, 23))):
        for i in range(count):
            t = math.pi * (0.03 + 0.94 * i / (count - 1))
            d = math.sin(t)
            p.ball(size * (0.85 + 0.25 * d), (math.cos(t) * r, -0.130 - d * (0.285 + 0.012 * rank), 0.700 - d * drop), "#F8F2E4", seg=10, slot="gloss")
    p.ball(0.020, (0, -0.452, 0.462), GOLD, seg=10, slot="gloss")
    p.done(hard=False)

    f = Shape("acc_stole")
    fur = lambda co: 0.80 + 0.12 * math.sin(co.x * 58 + co.z * 21) * math.sin(co.z * 66 - co.y * 30) + 0.16 * ramp(co.z, 0.52, 0.68)  # noqa: E731
    f.blob([(0.082, (math.cos(t) * 0.210, -0.12 + math.sin(t) * 0.230, 0.60 + math.sin(t) * 0.035), (1, 1, 0.95)) for t in [math.tau * i / 12 for i in range(12)]]
           + [(0.078, (s * 0.080, -0.372, 0.535), (1, 0.8, 1.1)) for s in (-1, 1)], "#F2EADB", voxel=0.022, tris=1100, smooth=2, shade=fur)
    # Tufts, so that it is fur and not a cushion.
    for rank, (z, reach, long) in enumerate(((0.590, 0.268, 0.085), (0.640, 0.262, 0.080))):
        for i in range(30):
            t = math.tau * (i + 0.5 * rank) / 30
            look = Vector((math.cos(t), math.sin(t) * 1.05, 0))
            f.feather(Vector((0, -0.12, z)) + look * (reach + 0.008 * math.sin(i * 5)), (look.x * 0.30, look.y * 0.30, -1), look, long * (0.85 + 0.2 * math.sin(i * 3.7)), 0.058, "#F2EADB", lift=0.004, curl=0.006, point=0.6, dark=0.86, light=1.0)
    f.lathe([(0.040, 0.0), (0.040, 0.012), (0.030, 0.022), (0.026, 0.016, PETROL), (0.018, 0.030), (0.0, 0.034)], (0, -0.448, 0.545), GOLD, seg=18, rot=(82, 0, 0), slot="gloss")
    f.done(hard=False)

    p = Shape("acc_stovepipe", NECK)
    p.lathe([(0.0, -0.006), (0.205, -0.004), (0.240, 0.012), (0.246, 0.020), (0.238, 0.023), (0.205, 0.011), (0.143, 0.012, GOLD), (0.144, 0.070, INK), (0.142, 0.072),
             (0.139, 0.20), (0.143, 0.375), (0.141, 0.385), (0.126, 0.389), (0.0, 0.386)], at, INK, seg=32, slot="gloss")
    p.box((0.046, 0.022, 0.046), (0, -0.332, 1.070), GOLD, bevel=0.006, slot="gloss")
    p.box((0.026, 0.024, 0.026), (0, -0.335, 1.070), INK, bevel=0.004, slot="gloss")
    p.done(hard=False)

    m = Shape("acc_chain")
    for i in range(17):
        t = math.pi * (0.04 + 0.92 * i / 16)
        drop = math.sin(t)
        m.ring(0.0235, 0.0085, (math.cos(t) * 0.190, -0.13 - drop * 0.290, 0.70 - drop * 0.190), GOLD, rot=(90 if i % 2 else 25, 0, 90 - math.degrees(t)), scale=(1.25, 0.9, 1), seg=10, sides=6, slot="gloss")
    m.lathe([(0.066, 0.0), (0.069, 0.010), (0.062, 0.020), (0.050, 0.018, PETROL), (0.044, 0.024), (0.030, 0.026, GOLD), (0.022, 0.034), (0.0, 0.037)], (0, -0.428, 0.430), GOLD, seg=24, rot=(84, 0, 0), slot="gloss", crisp=60)
    for i in range(10):
        a = math.tau * i / 10
        m.ball(0.013, (math.cos(a) * 0.072, -0.434, 0.430 + math.sin(a) * 0.072), GOLD, seg=6, slot="gloss")
    m.done(hard=False)

    # The Chair has one. It comes to her desk with her.
    w = Shape("acc_wingback")
    hide, seam = "#6A4030", "#4C2C20"
    sheen = lambda co: 0.82 + 0.30 * ramp(co.z, 0.4, 1.3)  # noqa: E731
    w.box((0.80, 0.16, 1.00), (0, 0.45, 0.80), hide, bevel=0.07, segments=4, rot=(-6, 0, 0), slot="gloss", shade=sheen)
    w.blob([(0.105, (x, 0.495, 1.300 - 0.30 * x * x), (1.3, 0.76, 0.85)) for x in (-0.31, -0.2, -0.1, 0, 0.1, 0.2, 0.31)], hide, voxel=0.03, tris=320, slot="gloss", shade=sheen)
    for s in (-1, 1):
        w.box((0.12, 0.36, 0.54), (s * 0.41, 0.30, 0.98), hide, bevel=0.055, segments=4, slot="gloss", shade=sheen)
        w.box((0.15, 0.58, 0.26), (s * 0.43, 0.14, 0.40), seam, bevel=0.05, segments=3, slot="gloss")
        w.cyl(0.085, 0.60, (s * 0.43, 0.135, 0.535), hide, seg=18, bevel=0.02, rot=(90, 0, 0), slot="gloss")
        w.lathe([(0.060, 0.0), (0.058, 0.008), (0.015, 0.012, GOLD), (0.012, 0.018), (0, 0.02)], (s * 0.43, -0.165, 0.535), seam, seg=16, rot=(90, 0, 0), slot="gloss")
        w.cyl(0.030, 0.16, (s * 0.40, -0.08, 0.20), WOOD_DARK, r2=0.045, seg=10)
        w.cyl(0.030, 0.16, (s * 0.36, 0.46, 0.20), WOOD_DARK, r2=0.045, seg=10)
    # Buttoned leather.
    for row, z in enumerate((0.66, 0.84, 1.02, 1.18)):
        for i in range(3 + row % 2):
            x = (i - (2 + row % 2) / 2) * 0.20
            w.ball(0.021, (x, 0.345 + (z - 0.8) * 0.1, z), GOLD, scale=(1, 0.6, 1), seg=8, slot="gloss")
    w.done()

    # Hers in the end, at a hen's size. His is the same hat: see world.ts.
    s = Shape("acc_strawhat", NECK)
    strawhat(s, (0, -0.185, 1.035), 0.275, 0.142, 0.135, tilt=5, weave=6, seg=32)
    s.done(hard=False)

    c = Shape("acc_clipboard", (0.25, -0.10, 0.54))
    turn = (-14, 0, 14)
    c.box((0.25, 0.02, 0.33), (0.33, -0.27, 0.46), WOOD, bevel=0.010, rot=turn)
    c.box((0.21, 0.012, 0.27), (0.327, -0.286, 0.452), WHITE, bevel=0.004, rot=turn)
    for i in range(6):
        z = 0.545 - i * 0.034
        y = -0.302 + (z - 0.452) * -0.25
        c.box((0.018, 0.008, 0.018), (0.258, y - 0.016, z), (HIS_RED, INK_SOFT)[i > 1], bevel=0, rot=turn)
        c.box((0.115 - 0.02 * (i % 3), 0.006, 0.008), (0.340 - 0.01 * (i % 3), y + 0.004, z), INK_SOFT, bevel=0, rot=turn)
    c.box((0.10, 0.030, 0.035), (0.345, -0.243, 0.600), STEEL, bevel=0.006, rot=turn, slot="gloss")
    c.cyl(0.020, 0.12, (0.345, -0.243, 0.620), STEEL, seg=10, bevel=0.004, rot=(0, 90, 14), slot="gloss")
    c.tube([(0.470, -0.262, 0.56), (0.478, -0.275, 0.40)], [0.012, 0.012], YOLK, sides=6)
    c.tube([(0.478, -0.275, 0.40), (0.480, -0.278, 0.375)], [0.012, 0.001], WOOD, sides=6)
    c.done()


def strawhat(s, at, brim, crown, high, tilt=5, weave=9, seg=40, band=HIS_RED_DARK, dent=0.0):
    """Straw, plaited in rounds: the ridges are what catch the light. It dips fore and aft."""
    plait = []
    for i in range(weave + 1):
        t = i / weave
        r = brim + (crown * 1.02 - brim) * t
        droop = brim * 0.10 * (1 - t) ** 2
        plait.append((r, 0.024 * brim / 0.3 - droop + 0.006, (STRAW, "#D3AC4E")[i % 2]))
        if i < weave:
            plait.append((r + (crown - brim) / weave * 0.5, 0.034 * brim / 0.3 - droop * 0.9 + 0.006))
    under = [(0.0, -0.004, STRAW_DARK), (crown, -0.006), (brim * 0.80, -0.010), (brim, -brim * 0.095)]
    side = [(crown * 1.05, 0.012, band), (crown * 1.035, high * 0.36, "#D3AC4E"), (crown * 0.985, high * 0.37)]
    for i in range(1, 5):
        t = i / 4
        side.append((crown * (0.985 - 0.13 * t * t), high * (0.37 + 0.50 * t), (STRAW, "#D3AC4E")[i % 2]))
    side += [(crown * 0.72, high * 0.985, STRAW), (crown * 0.45, high * (1.0 - dent)), (0.0, high * (0.99 - dent * 1.5))]
    roll = lambda co: 1.0  # noqa: E731
    s.lathe(under + plait + side, at, STRAW, seg=seg, rot=(tilt, 0, 0), scale=(1.0, 1.05, 1.0), crisp=70, shade=roll)
    # Loose ends round the edge.
    for i in range(seg // 3):
        a = math.tau * (i + 0.45 * math.sin(i * 7)) / (seg // 3)
        edge = Vector((math.cos(a) * brim, math.sin(a) * brim * 1.05, -brim * 0.085 + math.sin(math.radians(tilt)) * math.sin(a) * brim))
        s.tube([Vector(at) + edge * 0.965, Vector(at) + edge * (1.030 + 0.016 * math.sin(i * 3)) + Vector((0, 0, -0.012 * abs(math.sin(i * 5))))], [brim * 0.013, brim * 0.005], STRAW, sides=4)
