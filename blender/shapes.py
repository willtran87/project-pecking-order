"""Small modelling vocabulary for build_kit.py.

Everything is vertex-coloured. Four material slots cover the whole game:
  paint  matte, coloured by vertex colour
  gloss  the same but shinier (beaks, enamel, chrome)
  glow   lit from inside (screens, headlights); the game sets the brightness
  glass  clear; the game decides how clear

Blender is Z-up and models face -Y, which three.js sees as Y-up and facing +Z.
"""

import math

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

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


class Shape:
    """Collects primitives into one mesh object."""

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
        tint = linear(color)
        index = SLOTS.index(slot)
        verts = {v: self.bm.verts.new(v.co) for v in src.verts}
        for f in src.faces:
            try:
                nf = self.bm.faces.new([verts[v] for v in f.verts])
            except ValueError:
                continue
            nf.material_index = index
            nf.smooth = smooth
            for loop in nf.loops:
                k = shade(loop.vert.co) if shade else 1.0
                loop[self.col] = (tint[0] * k, tint[1] * k, tint[2] * k, 1.0)
        src.free()
        return self

    def box(self, size, loc, color, bevel=0.02, rot=(0, 0, 0), slot="paint", segments=2, taper=None):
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
        return self._add(bm, color, loc, rot, (1, 1, 1), slot, True, None)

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

    def ball(self, r, loc, color, scale=(1, 1, 1), rot=(0, 0, 0), seg=16, slot="paint", shade=None):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, seg * 2 // 3), radius=r)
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
