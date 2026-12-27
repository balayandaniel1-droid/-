"""Rocket Escape — modelling kit on top of Blender's bmesh.

An asset is a function that receives an Asset and adds primitives to it. Every
primitive goes to a palette entry, and each palette entry becomes one MeshPart
in Roblox (one colour + one material), so no textures are needed.
Units: 1 Blender unit = 1 stud, Z is up and -Y is the front.
"""
import math
import random
import bpy
import bmesh
from mathutils import Matrix, Vector

# name: (hex colour, Roblox material, transparency)
PALETTE = {
    "White": ("F4F7FF", "SmoothPlastic", 0), "Light": ("C9D3E8", "SmoothPlastic", 0),
    "Grey": ("8490AB", "SmoothPlastic", 0), "Dark": ("2B3350", "SmoothPlastic", 0),
    "Black": ("171B2B", "SmoothPlastic", 0), "Metal": ("A9B4C9", "SmoothPlastic", 0),
    "Red": ("F0413F", "SmoothPlastic", 0), "DeepRed": ("B3262F", "SmoothPlastic", 0),
    "Orange": ("FF8A2B", "SmoothPlastic", 0), "Yellow": ("FFC93A", "SmoothPlastic", 0),
    "Gold": ("FFC53D", "SmoothPlastic", 0), "DeepGold": ("D98A1F", "SmoothPlastic", 0),
    "Green": ("4FD16B", "SmoothPlastic", 0), "DeepGreen": ("23875A", "SmoothPlastic", 0),
    "Blue": ("397BFF", "SmoothPlastic", 0), "DeepBlue": ("2350C9", "SmoothPlastic", 0),
    "Navy": ("1C2C6B", "SmoothPlastic", 0), "Sky": ("65DFFF", "SmoothPlastic", 0),
    "Violet": ("824DFF", "SmoothPlastic", 0), "DeepViolet": ("4B2AA8", "SmoothPlastic", 0),
    "Pink": ("FF6FC1", "SmoothPlastic", 0), "DeepPink": ("D43C94", "SmoothPlastic", 0),
    "Cream": ("FFE9CC", "SmoothPlastic", 0), "Brown": ("8A5638", "SmoothPlastic", 0),
    "Stem": ("6A4A63", "SmoothPlastic", 0), "CapOrange": ("FF6A3C", "SmoothPlastic", 0),
    "CapLight": ("FFA05A", "SmoothPlastic", 0), "CapPink": ("F05AA8", "SmoothPlastic", 0),
    "CapViolet": ("8D5BFF", "SmoothPlastic", 0),
    "Moon": ("B9BED2", "SmoothPlastic", 0), "MoonDark": ("8C92AE", "SmoothPlastic", 0),
    "Mars": ("D9623A", "SmoothPlastic", 0), "MarsDark": ("A8412F", "SmoothPlastic", 0),
    "MarsLight": ("F08D55", "SmoothPlastic", 0),
    "Ice": ("BDEBFF", "SmoothPlastic", 0), "IceDeep": ("6CB9F2", "SmoothPlastic", 0),
    "Snow": ("F7FCFF", "SmoothPlastic", 0), "Skin": ("8CE36B", "SmoothPlastic", 0),
    "Glass": ("8FE4FF", "Glass", 0.35), "GlassViolet": ("B48BFF", "Glass", 0.35),
    "Window": ("6FD6FF", "SmoothPlastic", 0),
    "NeonCyan": ("65DFFF", "Neon", 0), "NeonBlue": ("397BFF", "Neon", 0),
    "NeonViolet": ("A06BFF", "Neon", 0), "NeonPink": ("FF6FD0", "Neon", 0),
    "NeonOrange": ("FF8A2B", "Neon", 0), "NeonGold": ("FFD34E", "Neon", 0),
    "NeonGreen": ("6BFF9C", "Neon", 0), "NeonRed": ("FF4A4A", "Neon", 0),
    "NeonWhite": ("FFFFFF", "Neon", 0),
}


def rot(x=0, y=0, z=0):
    r = math.radians
    return Matrix.Rotation(r(z), 4, "Z") @ Matrix.Rotation(r(y), 4, "Y") @ Matrix.Rotation(r(x), 4, "X")


def at(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    sc = Matrix.Diagonal((s, s, s, 1)) if isinstance(s, (int, float)) else Matrix.Diagonal((*s, 1))
    return Matrix.Translation((x, y, z)) @ rot(rx, ry, rz) @ sc


class Asset:
    def __init__(self, name):
        self.name = name
        self.groups = {}  # palette name -> [(bmesh, smooth angle)]
        self.stack = [Matrix.Identity(4)]

    # transform stack: with a.move(...): ...
    def move(self, *args, **kw):
        m = args[0] if args and isinstance(args[0], Matrix) else at(*args, **kw)
        outer = self

        class Scope:
            def __enter__(s):
                outer.stack.append(outer.stack[-1] @ m)

            def __exit__(s, *e):
                outer.stack.pop()
        return Scope()

    def ring(self, n, r=0, start=0, z=0):
        """Yields (index, scope) for n copies around the Z axis; +X points outwards."""
        for i in range(n):
            yield i, self.move(rot(z=start + 360 / n * i) @ at(r, 0, z))

    def _add(self, bm, mat, m, angle):
        assert mat in PALETTE, mat
        full = self.stack[-1] @ (m or Matrix.Identity(4))
        bm.transform(full)
        if full.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        self.groups.setdefault(mat, []).append((bm, angle))

    # ---- primitives ----
    def lathe(self, mat, profile, seg=14, m=None, angle=40, caps=True):
        """profile: [(radius, z)...] bottom to top."""
        bm = bmesh.new()
        rings = []
        for r, z in profile:
            if r <= 1e-4:
                rings.append([bm.verts.new((0, 0, z))])
            else:
                rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z)) for i in range(seg)])
        for a, b in zip(rings, rings[1:]):
            for i in range(seg):
                j = (i + 1) % seg
                if len(a) == 1 and len(b) == 1:
                    continue
                if len(a) == 1:
                    bm.faces.new((a[0], b[j], b[i]))
                elif len(b) == 1:
                    bm.faces.new((a[i], a[j], b[0]))
                else:
                    bm.faces.new((a[i], a[j], b[j], b[i]))
        if caps:
            if len(rings[0]) > 1:
                bm.faces.new(list(reversed(rings[0])))
            if len(rings[-1]) > 1:
                bm.faces.new(rings[-1])
        self._add(bm, mat, m, angle)

    def cyl(self, mat, r, h, m=None, seg=14, r2=None, bevel=0, angle=40):
        r2 = r if r2 is None else r2
        if bevel:
            b = min(bevel, h * .45)
            p = [(r - b, 0), (r, b), (r2, h - b), (r2 - b, h)]
        else:
            p = [(r, 0), (r2, h)]
        self.lathe(mat, p, seg, m, angle)

    def cone(self, mat, r, h, m=None, seg=14, angle=40):
        self.lathe(mat, [(r, 0), (0, h)], seg, m, angle)

    def box(self, mat, x, y, z, m=None, bevel=.12, angle=30):
        """Centred on X/Y, standing on Z=0."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        bm.transform(Matrix.Translation((0, 0, z / 2)) @ Matrix.Diagonal((x, y, z, 1)))
        b = min(bevel, min(x, y, z) * .4)
        if b > .01:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect="EDGES", profile=.5)
        self._add(bm, mat, m, angle)

    def ball(self, mat, r, m=None, sub=2, angle=60, squash=(1, 1, 1)):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        bm.transform(Matrix.Diagonal((*squash, 1)))
        self._add(bm, mat, m, angle)

    def dome(self, mat, r, m=None, seg=14, rows=4, squash=1, angle=60):
        p = [(r * math.cos(math.pi / 2 * i / rows), r * squash * math.sin(math.pi / 2 * i / rows)) for i in range(rows)]
        self.lathe(mat, p + [(0, r * squash)], seg, m, angle)

    def torus(self, mat, r, t, m=None, seg=20, tseg=8, angle=60, arc=360, squash=1):
        bm = bmesh.new()
        full = arc >= 360
        n = seg if full else seg + 1
        rings = []
        for i in range(n):
            a = math.radians(arc) * i / seg
            ring = []
            for j in range(tseg):
                b = 2 * math.pi * j / tseg
                d = r + t * math.cos(b)
                ring.append(bm.verts.new((d * math.cos(a), d * math.sin(a), t * squash * math.sin(b))))
            rings.append(ring)
        for i in range(seg):
            a, b = rings[i], rings[(i + 1) % n]
            for j in range(tseg):
                k = (j + 1) % tseg
                bm.faces.new((a[j], b[j], b[k], a[k]))
        if not full:
            bm.faces.new(rings[0])
            bm.faces.new(list(reversed(rings[-1])))
        self._add(bm, mat, m, angle)

    def slab(self, mat, pts, t, m=None, bevel=.08, angle=30):
        """Extruded polygon: points in the X/Z plane, thickness t along Y."""
        bm = bmesh.new()
        area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))
        if area < 0:
            pts = list(reversed(pts))
        f = [bm.verts.new((x, -t / 2, z)) for x, z in pts]
        k = [bm.verts.new((x, t / 2, z)) for x, z in pts]
        bm.faces.new(f)
        bm.faces.new(list(reversed(k)))
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((f[j], f[i], k[i], k[j]))
        if bevel:
            edges = [e for e in bm.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
            bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, t * .4), segments=1, affect="EDGES", profile=.5)
        bm.normal_update()  # concave outlines need a normal to triangulate correctly
        bmesh.ops.triangulate(bm, faces=[x for x in bm.faces if len(x.verts) > 4], ngon_method="EAR_CLIP")
        self._add(bm, mat, m, angle)

    def tube(self, mat, path, r, seg=8, angle=60, m=None):
        """Tube along a list of points; r is a number or a list per point."""
        bm = bmesh.new()
        pts = [Vector(p) for p in path]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        up = Vector((0, 0, 1))
        rings, prev = [], None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            side = prev if prev else (d.cross(up) if abs(d.dot(up)) < .95 else d.cross(Vector((1, 0, 0))))
            side = (side - d * side.dot(d)).normalized()
            prev = side
            o = d.cross(side)
            rings.append([bm.verts.new(p + (side * math.cos(2 * math.pi * j / seg) + o * math.sin(2 * math.pi * j / seg)) * max(rs[i], .01)) for j in range(seg)])
        for a, b in zip(rings, rings[1:]):
            for j in range(seg):
                k = (j + 1) % seg
                bm.faces.new((a[j], a[k], b[k], b[j]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        self._add(bm, mat, m, angle)

    def crystal(self, mat, r, h, m=None, seg=6, tip=.32, base=.75):
        self.lathe(mat, [(r * base, 0), (r, h * .3), (r * .82, h * (1 - tip)), (0, h)], seg, m, angle=1)

    def rock(self, mat, r, m=None, seed=0, sub=2, rough=.22, squash=(1, 1, .8), flat_bottom=True):
        rnd = random.Random(seed)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in bm.verts:
            v.co *= 1 + rnd.uniform(-rough, rough)
            v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2]))
            if flat_bottom and v.co.z < -r * .25:
                v.co.z = -r * .25
        self._add(bm, mat, m, 1)

    # ---- output ----
    def finish(self):
        """Returns {palette name: bpy mesh} with sharp edges set by angle."""
        out = {}
        for mat, items in self.groups.items():
            me = bpy.data.meshes.new(f"{self.name}__{mat}")
            total = bmesh.new()
            for bm, angle in items:
                bm.normal_update()
                bmesh.ops.triangulate(bm, faces=bm.faces[:], ngon_method="EAR_CLIP")
                bm.normal_update()
                lim = math.radians(angle)
                for f in bm.faces:
                    f.smooth = angle > 1
                for e in bm.edges:
                    e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) <= lim
                tmp = bpy.data.meshes.new("tmp")
                bm.to_mesh(tmp)
                total.from_mesh(tmp)
                bpy.data.meshes.remove(tmp)
                bm.free()
            total.to_mesh(me)
            total.free()
            out[mat] = me
        return out
