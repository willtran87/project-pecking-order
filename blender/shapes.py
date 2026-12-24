"""Small modelling vocabulary for build_kit.py.

Everything is vertex-coloured. Four material slots cover the whole game:
  paint  matte, coloured by vertex colour
  gloss  the same but shinier (beaks, enamel, chrome)
  glow   lit from inside (screens, headlights); the game sets the brightness
  glass  clear; the game decides how clear

Blender is Z-up and models face -Y, which three.js sees as Y-up and facing +Z.
"""

import math

import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

SLOTS = ("paint", "gloss", "glow", "glass")


def linear(hex_color):
    """'#rrggbb' in sRGB to linear RGBA."""
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


def make_materials():
    for name in SLOTS:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        attr = nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Color"
        mat.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.35 if name == "gloss" else 0.85
        if name == "glow":
            mat.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.0
        if name == "glass":
            bsdf.inputs["Alpha"].default_value = 0.3


def ramp(x, a, b):
    """0 below a, 1 above b, and a smooth climb between them."""
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def curve(points, per=4):
    """A smooth line through these points, for anything that should not have corners."""
    pts = [Vector(p) for p in points]
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(per):
            t = k / per
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return [*out, pts[-1]]


def oval(x, half, low, high, n=3.2, count=28):
    """A rounded-off rectangle standing across X, for `loft`. A bigger `n` is squarer."""
    out = []
    for i in range(count):
        a = math.tau * i / count
        c, d = math.cos(a), math.sin(a)
        out.append((x, half * math.copysign(abs(c) ** (2 / n), c), (low + high) / 2 + (high - low) / 2 * math.copysign(abs(d) ** (2 / n), d)))
    return out


class Shape:
    """Collects primitives into one mesh object.

    A `shade` is a function of position. It returns how bright the colour is
    there, or an (r, g, b) to multiply it by.
    """

    def __init__(self, name, origin=(0, 0, 0), size=1.0):
        """`size` enlarges the finished object, pivot included, about the world origin."""
        self.name = name
        self.size = size
        self.origin = Vector(origin)
        self.bm = bmesh.new()
        self.col = self.bm.loops.layers.float_color.new("Color")

    def _add(self, src, color, loc, rot, scale, slot, smooth, shade):
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        m = m @ Matrix.Diagonal((*scale, 1))
        src.transform(m)
        if m.determinant() < 0:
            bmesh.ops.reverse_faces(src, faces=src.faces[:])
        # One colour for all of it, or one for every face.
        tints = [linear(c) for c in color] if isinstance(color, list) else None
        tint = None if tints else linear(color)
        index = SLOTS.index(slot)
        verts = {v: self.bm.verts.new(v.co) for v in src.verts}
        for n, f in enumerate(src.faces):
            if tints:
                tint = tints[n]
            try:
                nf = self.bm.faces.new([verts[v] for v in f.verts])
            except ValueError:
                continue
            nf.material_index = index
            nf.smooth = smooth
            for loop in nf.loops:
                k = shade(loop.vert.co) if shade else 1.0
                r, g, b = k if isinstance(k, tuple) else (k, k, k)
                loop[self.col] = (tint[0] * r, tint[1] * g, tint[2] * b, 1.0)
        src.free()
        return self

    def box(self, size, loc, color, bevel=0.02, rot=(0, 0, 0), slot="paint", segments=2, taper=None, shade=None):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if taper and v.co.z > 0:
                v.co.x *= taper[0]
                v.co.y *= taper[1]
        if bevel > 0:
            width = min(bevel, min(size) * 0.45)
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=width, segments=segments, profile=0.5, affect="EDGES", clamp_overlap=True)
        return self._add(bm, color, loc, rot, (1, 1, 1), slot, True, shade)

    def cyl(self, r, h, loc, color, r2=None, seg=18, bevel=0.012, rot=(0, 0, 0), slot="paint", caps=True):
        bm = bmesh.new()
        top = r if r2 is None else r2
        bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r, radius2=top, depth=h)
        if bevel > 0 and caps:
            rim = [e for e in bm.edges if any(len(f.verts) > 4 for f in e.link_faces)]
            limit = min(x for x in (r, top, h) if x > 0) * 0.45
            if top > 0.001:
                bmesh.ops.bevel(bm, geom=rim, offset=min(bevel, limit), segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
        return self._add(bm, color, loc, rot, (1, 1, 1), slot, True, None)

    def ball(self, r, loc, color, scale=(1, 1, 1), rot=(0, 0, 0), seg=16, slot="paint", shade=None, keep=None):
        """`keep` leaves out every face whose middle, on a ball of radius 1, it says no to."""
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg * 2 // 3), radius=r)
        if keep:
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if not keep(f.calc_center_median() / r)], context="FACES")
        return self._add(bm, color, loc, rot, scale, slot, True, shade)

    def ring(self, major, minor, loc, color, rot=(0, 0, 0), scale=(1, 1, 1), seg=24, sides=8, slot="paint"):
        bm = bmesh.new()
        rows = []
        for i in range(seg):
            a = math.tau * i / seg
            row = []
            for j in range(sides):
                b = math.tau * j / sides
                d = major + minor * math.cos(b)
                row.append(bm.verts.new((d * math.cos(a), d * math.sin(a), minor * math.sin(b))))
            rows.append(row)
        for i in range(seg):
            for j in range(sides):
                n, k = (i + 1) % seg, (j + 1) % sides
                bm.faces.new((rows[i][j], rows[n][j], rows[n][k], rows[i][k]))
        return self._add(bm, color, loc, rot, scale, slot, True, None)

    def tube(self, points, radii, color, sides=8, slot="paint", flat=1.0, shade=None):
        """A swept tube through points: cords, handles, sickle feathers."""
        bm = bmesh.new()
        pts = [Vector(p) for p in points]
        if not hasattr(radii, "__len__"):
            radii = [radii] * len(pts)
        rows = []
        for i, p in enumerate(pts):
            ahead = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            ahead.normalize()
            side = ahead.cross(Vector((1, 0, 0)))
            if side.length < 0.1:
                side = ahead.cross(Vector((0, 1, 0)))
            side.normalize()
            up = side.cross(ahead).normalized()
            rows.append([
                bm.verts.new(p + (side * math.cos(math.tau * j / sides) + up * math.sin(math.tau * j / sides) * flat) * radii[i])
                for j in range(sides)
            ])
        for a, b in zip(rows, rows[1:]):
            for j in range(sides):
                bm.faces.new((a[j], a[(j + 1) % sides], b[(j + 1) % sides], b[j]))
        bm.faces.new(rows[0])
        bm.faces.new(list(reversed(rows[-1])))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        return self._add(bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1), slot, True, shade)

    def blob(self, balls, color, voxel=0.03, tris=700, smooth=6, shade=None, slot="paint"):
        """Fuse ellipsoids into one soft skin: (radius, location, scale[, rotation])."""
        tmp = bmesh.new()
        for spec in balls:
            r, loc, scale = spec[:3]
            rot = spec[3] if len(spec) > 3 else (0, 0, 0)
            m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
            bmesh.ops.create_uvsphere(tmp, u_segments=20, v_segments=14, radius=r, matrix=m @ Matrix.Diagonal((*scale, 1)))
        mesh = bpy.data.meshes.new("tmp_blob")
        tmp.to_mesh(mesh)
        tmp.free()
        obj = bpy.data.objects.new("tmp_blob", mesh)
        bpy.context.collection.objects.link(obj)
        remesh = obj.modifiers.new("remesh", "REMESH")
        remesh.mode = "VOXEL"
        remesh.voxel_size = voxel
        soft = obj.modifiers.new("soft", "SMOOTH")
        soft.factor = 0.5
        soft.iterations = smooth
        thin = obj.modifiers.new("thin", "DECIMATE")
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        full = len(obj.evaluated_get(graph).data.loop_triangles) or 1
        thin.ratio = min(1.0, tris / full)
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        bm = bmesh.new()
        bm.from_mesh(obj.evaluated_get(graph).data)
        for layer in list(bm.loops.layers.float_color):
            bm.loops.layers.float_color.remove(layer)
        bpy.data.objects.remove(obj, do_unlink=True)
        return self._add(bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1), slot, True, shade)

    def loft(self, sections, color, slot="paint", shade=None, crisp=50, caps=True):
        """A skin stretched over a row of outlines, each with as many points as the next."""
        bm = bmesh.new()
        rows = [[bm.verts.new(p) for p in points] for points in sections]
        n = len(rows[0])
        for a, b in zip(rows, rows[1:]):
            for j in range(n):
                bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if caps:
            bm.faces.new(rows[0])
            bm.faces.new(rows[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(crisp)])
        return self._add(bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1), slot, True, shade)

    def drape(self, grid, color, slot="paint", shade=None, thick=0.02):
        """A patch of cloth: a grid of points, facing you when they run left to right and then up."""
        bm = bmesh.new()
        rows = [[bm.verts.new(p) for p in row] for row in grid]
        for a, b in zip(rows, rows[1:]):
            for j in range(len(a) - 1):
                bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
        bm.normal_update()
        rim = [e for e in bm.edges if len(e.link_faces) == 1]
        out = bmesh.ops.extrude_edge_only(bm, edges=rim)
        for v in [g for g in out["geom"] if isinstance(g, bmesh.types.BMVert)]:
            near = min((f for row in rows for q in row for f in q.link_faces), key=lambda f: (f.calc_center_median() - v.co).length)
            v.co -= near.normal * thick
        bm.normal_update()
        bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(50)])
        return self._add(bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1), slot, True, shade)

    def lathe(self, profile, loc, color, seg=24, rot=(0, 0, 0), scale=(1, 1, 1), slot="paint", shade=None, crisp=38):
        """Turned on a lathe: (radius, height) from the bottom up the outside, and down
        the inside if it is hollow. (radius, height, colour) also changes the colour from
        there on. Corners sharper than `crisp` degrees stay corners."""
        bm = bmesh.new()
        rows, bands, colors = [], [], []
        for p in profile:
            r, z = p[0], p[1]
            rows.append([bm.verts.new((math.cos(math.tau * j / seg) * r, math.sin(math.tau * j / seg) * r, z)) for j in range(seg if r > 1e-5 else 1)])
            bands.append(p[2] if len(p) > 2 else bands[-1] if bands else color)
        for i, (low, top) in enumerate(zip(rows, rows[1:])):
            for j in range(seg):
                k = (j + 1) % seg
                ring = []
                for v in (low[j % len(low)], low[k % len(low)], top[k % len(top)], top[j % len(top)]):
                    if v not in ring:
                        ring.append(v)
                if len(ring) > 2:
                    bm.faces.new(ring)
                    colors.append(bands[i])
        bm.normal_update()
        bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(crisp)])
        return self._add(bm, colors, loc, rot, scale, slot, True, shade)

    def feather(self, root, along, out, length, width, color, curl=0.0, lift=0.0, point=0.0, solid=False, coarse=False, dark=0.78, light=1.04, slot="paint", scale=None):
        """One feather, lying on `out` and running `along`. `point` 0 is round, 1 is sharp.
        Its root is darker than its tip, which is what makes a row of them read."""
        root, along, out = Vector(root), Vector(along).normalized(), Vector(out).normalized()
        out = (out - along * out.dot(along)).normalized()
        side = along.cross(out)
        rows = [(0.0, 0.42), (0.30, 0.86), (0.62, 1.0), (0.86, 0.72 - 0.30 * point), (1.0, 0.24 * (1 - point))]
        if coarse:
            rows[1:3] = [(0.48, 1.0)]
        bm = bmesh.new()
        spine, left, right = [], [], []
        for t, w in rows:
            p = root + along * (length * t) + out * (lift * t + curl * t * t)
            half = width * 0.5 * w
            spine.append(bm.verts.new(p + out * width * 0.10))
            left.append(bm.verts.new(p + side * half))
            right.append(bm.verts.new(p - side * half))
        for i in range(len(rows) - 1):
            bm.faces.new((left[i], left[i + 1], spine[i + 1], spine[i]))
            bm.faces.new((spine[i], spine[i + 1], right[i + 1], right[i]))
        if solid:
            under = [bm.verts.new(v.co - out * width * 0.16) for v in spine]
            for i in range(len(rows) - 1):
                bm.faces.new((left[i + 1], left[i], under[i], under[i + 1]))
                bm.faces.new((under[i + 1], under[i], right[i], right[i + 1]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
        bm.normal_update()
        if sum(f.normal.dot(out) for f in bm.faces if not solid) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        if solid:
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])

        def shade(co):
            t = max(0.0, min(1.0, (co - root).dot(along) / length))
            k = dark + (light - dark) * ramp(t, 0.15, 0.85)
            return k * (scale(co) if scale else 1.0)
        return self._add(bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1), slot, True, shade)

    def skin(self):
        """What has been built so far, to lay things on."""
        self.bm.verts.index_update()
        self.bm.faces.index_update()
        self.bm.normal_update()
        return BVHTree.FromBMesh(self.bm)

    def done(self, hard=True):
        """Finish: origin moved to the pivot, soft bevels via weighted normals."""
        self.bm.transform(Matrix.Scale(self.size, 4) @ Matrix.Translation(-self.origin))
        mesh = bpy.data.meshes.new(self.name)
        used = sorted({f.material_index for f in self.bm.faces})
        for f in self.bm.faces:
            f.material_index = used.index(f.material_index)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for i in used:
            mesh.materials.append(bpy.data.materials[SLOTS[i]])
        mesh.color_attributes.active_color_index = 0
        mesh.color_attributes.render_color_index = 0
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = self.origin * self.size
        bpy.context.collection.objects.link(obj)
        if hard:
            wn = obj.modifiers.new("weighted", "WEIGHTED_NORMAL")
            wn.mode = "FACE_AREA"
            wn.weight = 100
        return obj


def settle(groups, reach=0.30, depth=0.55, rays=22):
    """Darken what is tucked in. Every vertex looks about it, and the less it sees the
    darker it gets, so creases, undersides and joints read without a texture.
    Each group is the objects that stand together, in the places they were built."""
    rng = random.Random(7)
    ball = []
    for i in range(rays):
        z = 1 - (i + 0.5) / rays
        r, a = math.sqrt(1 - z * z), i * 2.39996
        ball.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    graph = bpy.context.evaluated_depsgraph_get()
    finished = set()
    for names in groups:
        objects = [bpy.data.objects[n] for n in names]
        verts, faces = [], []
        for obj in objects:
            base = len(verts)
            verts += [obj.location + v.co for v in obj.data.vertices]
            slots = [m.name for m in obj.data.materials]
            faces += [[base + i for i in p.vertices] for p in obj.data.polygons if slots[p.material_index] != "glass"]
        tree = BVHTree.FromPolygons(verts, faces)
        for obj in objects:
            if obj.name in finished:
                continue
            finished.add(obj.name)
            mesh = obj.evaluated_get(graph).data
            normals = [n.vector.copy() for n in mesh.corner_normals]
            colors = obj.data.color_attributes["Color"].data
            lit = {i for i, m in enumerate(obj.data.materials) if m.name in ("glow", "glass")}
            seen = {}
            for p in obj.data.polygons:
                if p.material_index in lit:
                    continue
                for corner in p.loop_indices:
                    n = normals[corner]
                    i = obj.data.loops[corner].vertex_index
                    key = (i, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                    k = seen.get(key)
                    if k is None:
                        at = obj.location + obj.data.vertices[i].co + n * 0.006
                        turn = n.to_track_quat("Z", "Y").to_matrix() @ Matrix.Rotation(rng.random() * math.tau, 3, "Z")
                        shut = 0.0
                        for ray in ball:
                            hit = tree.ray_cast(at, turn @ ray, reach)
                            if hit[0] is not None:
                                shut += (1 - hit[3] / reach) ** 0.7
                        k = seen[key] = 1 - depth * shut / rays
                    c = colors[corner].color
                    colors[corner].color = (c[0] * k, c[1] * k, c[2] * k, 1.0)
