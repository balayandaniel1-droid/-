"""Rocket Escape: modelling kit.

Every primitive is stored as convex pieces. Blender draws the pieces for previews, and
tools/models.py sends them to a Roblox server, which joins them into solid models (PartOperation).
Those live inside the place file, so the game needs no uploaded meshes and no extra permissions.
Units: 1 Blender unit = 1 stud, Z is up and -Y is the front.
A colour is a name of PALETTE, "#RRGGBB" or "*RRGGBB" (glowing); it may end with + (lighter) or - (darker): "Green--".
"""
import math
import random
import bpy
import bmesh
import numpy as np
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
    "Grass": ("72CF4C", "SmoothPlastic", 0), "Sand": ("FFE0A0", "SmoothPlastic", 0),
    "Rock": ("8F8BB0", "SmoothPlastic", 0), "Sea": ("3FA8F6", "SmoothPlastic", 0),
    "Crystal": ("5C3CC4", "SmoothPlastic", 0), "Dune": ("F4DCA4", "SmoothPlastic", 0),
}

def look(name):
    """(hex colour, Roblox material, transparency) of a colour name."""
    base = name.rstrip("+-")
    n = name.count("+") - name.count("-")
    hx, mat, tr = (base[1:], "Neon" if base[0] == "*" else "SmoothPlastic", 0) if base[0] in "#*" else PALETTE[base]
    c = [int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    for _ in range(abs(n)):
        c = [x + (1 - x) * .16 for x in c] if n > 0 else [x * .85 for x in c]
    return "".join(f"{round(x * 255):02X}" for x in c), mat, tr


SMOOTH = 40  # degrees: neighbouring faces closer than this share a soft edge


def rot(x=0, y=0, z=0):
    r = math.radians
    return Matrix.Rotation(r(z), 4, "Z") @ Matrix.Rotation(r(y), 4, "Y") @ Matrix.Rotation(r(x), 4, "X")


def at(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    sc = Matrix.Diagonal((s, s, s, 1)) if isinstance(s, (int, float)) else Matrix.Diagonal((*s, 1))
    return Matrix.Translation((x, y, z)) @ rot(rx, ry, rz) @ sc


def star(n, outer, inner, start=0):
    """Points of a flat star in the X/Z plane."""
    return [((outer if i % 2 == 0 else inner) * math.sin(math.pi * i / n + start), (outer if i % 2 == 0 else inner) * math.cos(math.pi * i / n + start)) for i in range(2 * n)]


# ---------------------------------------------------------------- 2D helpers
def cross(o, a, b):
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def area(p):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) / 2


def clean(p, eps=1e-6):
    p = [q for q, r in zip(p, p[1:] + p[:1]) if math.dist(q, r) > eps]
    return [b for a, b, c in zip(p[-1:] + p[:-1], p, p[1:] + p[:1]) if abs(cross(a, b, c)) > eps]


def convex(p):
    return all(cross(a, b, c) > -1e-7 for a, b, c in zip(p, p[1:] + p[:1], p[2:] + p[:2]))


def split(poly):
    """Convex parts of a counter-clockwise outline: [(points, [is an edge of the outline])]."""
    n = len(poly)
    if convex(poly):
        return [(poly, [True] * n)]
    idx = list(range(n))
    tris = []
    while len(idx) > 3:
        for k in range(len(idx)):
            i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = poly[i], poly[j], poly[l]
            if cross(a, b, c) <= 1e-9:
                continue
            if any(q not in (i, j, l) and cross(a, b, poly[q]) >= 0 and cross(b, c, poly[q]) >= 0 and cross(c, a, poly[q]) >= 0 for q in idx):
                continue
            tris.append([i, j, l])
            idx.pop(k)
            break
        else:
            raise ValueError("outline crosses itself")
    tris.append(idx)
    parts = tris
    merged = True
    while merged:  # join neighbours while the result stays convex
        merged = False
        for x in range(len(parts)):
            for y in range(x + 1, len(parts)):
                p, q = parts[x], parts[y]
                for k in range(len(p)):
                    a, b = p[k], p[(k + 1) % len(p)]
                    if b in q and a in q and q[(q.index(b) + 1) % len(q)] == a:
                        w = q.index(a)
                        joined = p[:k + 1] + [q[(w + 1 + s) % len(q)] for s in range(len(q) - 2)] + p[k + 1:]
                        if convex([poly[i] for i in joined]):
                            parts[x] = joined
                            parts.pop(y)
                            merged = True
                        break
                if merged:
                    break
            if merged:
                break
    return [([poly[i] for i in p], [(p[(k + 1) % len(p)] - p[k]) % n == 1 for k in range(len(p))]) for p in parts]


def inset(poly, outer, d):
    """Moves the outline edges of a convex part inwards by d."""
    out = poly
    for (a, b), o in zip(zip(poly, poly[1:] + poly[:1]), outer):
        if not o:
            continue
        l = math.dist(a, b)
        nx, ny = -(b[1] - a[1]) / l, (b[0] - a[0]) / l
        dist = [(p[0] - a[0]) * nx + (p[1] - a[1]) * ny - d for p in out]
        new = []
        for k in range(len(out)):
            p, q, dp, dq = out[k], out[(k + 1) % len(out)], dist[k], dist[(k + 1) % len(out)]
            if dp >= 0:
                new.append(p)
            if (dp > 0) != (dq > 0) and abs(dp - dq) > 1e-9:
                t = dp / (dp - dq)
                new.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
        out = new
    return out


class Piece:
    """A convex solid: points in its own axes, a rotation and an origin."""
    __slots__ = ("pts", "rot", "pos", "zone")

    def __init__(self, pts, full):
        p = np.array(pts, dtype=float).reshape(-1, 3)
        f = np.array(full, dtype=float)
        a, t = f[:3, :3], f[:3, 3]
        k = np.linalg.norm(a, axis=0)
        r = a / k
        if np.abs(r.T @ r - np.eye(3)).max() > 1e-6:  # sheared: keep the final shape instead
            p, r, k = p @ a.T, np.eye(3), np.ones(3)
        if np.linalg.det(r) < 0:
            k = k * (-1, 1, 1)
            r = r * (-1, 1, 1)
        self.pts, self.rot, self.pos, self.zone = p * k, r, t, 0

    def world(self):
        return self.pts @ self.rot.T + self.pos


class Asset:
    def __init__(self, name):
        self.name = name
        self.groups = {}  # (colour name, flat shading) -> [Piece]
        self.stack = [Matrix.Identity(4)]
        self.cut = None  # height at which the finished solid gets a flat bottom
        self.zone = 0  # pieces of different zones stay separate parts
        self.tint = None  # colour name -> colour name: the same drawing for another world, see themes.py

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

    def hull(self, mat, pts, m=None, flat=True):
        """The convex solid around the points."""
        look(mat)  # stops at an unknown colour
        if self.tint:
            mat = self.tint(mat)
        piece = Piece(pts, self.stack[-1] @ (m or Matrix.Identity(4)))
        piece.zone = self.zone
        self.groups.setdefault((mat, bool(flat)), []).append(piece)

    # ---- primitives ----
    def lathe(self, mat, profile, seg=16, m=None, angle=40, caps=True):
        """profile: [(radius, z)...] bottom to top. A profile that turns back down makes a hollow shape."""
        flat = angle <= 1
        if any(b[1] < a[1] - 1e-9 for a, b in zip(profile, profile[1:])):
            return self.revolve(mat, profile, seg, m, angle)
        circle = [(math.cos(2 * math.pi * i / seg), math.sin(2 * math.pi * i / seg)) for i in range(seg)]
        run = [profile[0]]
        slope = math.inf
        for p in profile[1:]:
            q = run[-1]
            dz, dr = p[1] - q[1], p[0] - q[0]
            s = dr / dz if dz > 1e-9 else math.copysign(math.inf, dr)
            if s > slope + 1e-6:
                self._rings(mat, run, circle, m, flat)
                run, slope = [q], math.inf
            run.append(p)
            slope = s
        self._rings(mat, run, circle, m, flat)

    def _rings(self, mat, run, circle, m, flat):
        if len(run) < 2 or run[-1][1] - run[0][1] < 1e-6:
            return
        pts = []
        for r, z in run:
            pts += [(0, 0, z)] if r <= 1e-4 else [(r * c, r * s, z) for c, s in circle]
        self.hull(mat, pts, m, flat)

    def revolve(self, mat, outline, seg=20, m=None, angle=40, arc=360, start=0):
        """Turns a closed outline [(radius, z)...] around Z: rings, bowls, pipes."""
        p = clean(list(outline))
        if area(p) < 0:
            p.reverse()
        step = arc / seg
        c, s = math.cos(math.radians(step / 2)), math.sin(math.radians(step / 2))
        for part, _ in split(p):
            pts = [(r * c, r * s * k, z) for r, z in part for k in ((1, -1) if r > 1e-4 else (1,))]
            if min(r for r, _ in part) > 1e-4:  # a tongue inside the next segment: they join without walls inside
                mr, mz = (sum(q) / len(part) for q in zip(*part))
                t = math.radians(step * .75)
                pts += [((mr + (r - mr) * .5) * math.cos(t), (mr + (r - mr) * .5) * math.sin(t), mz + (z - mz) * .5) for r, z in part]
            for i in range(seg):
                self.hull(mat, pts, (m or Matrix.Identity(4)) @ rot(z=start + step * (i + .5)), angle <= 1)

    def facets(self, mats, profile, seg=12, m=None, seed=0, rough=0):
        """Like lathe, but every facet has a colour of its own: mats is a list to pick from or a function(layer, side)."""
        rnd = random.Random(seed)
        pick = mats if callable(mats) else lambda *_: rnd.choice(mats)
        m = m or Matrix.Identity(4)
        half = math.pi / seg
        wave = [[r * (1 + rnd.uniform(-rough, rough)) for _ in range(seg)] for r, _ in profile]
        zs, last = [z for _, z in profile], len(profile) - 2
        for k, (z0, z1) in enumerate(zip(zs, zs[1:])):
            # neighbours reach into each other around the axis, so that they join without walls inside
            low = z0 if k == 0 else z0 - .4 * (z0 - zs[k - 1])
            high = z1 if k == last else z1 + .4 * (zs[k + 2] - z1)
            w = .12 * max(profile[k][0], profile[k + 1][0])
            for i in range(seg):
                pts = [(0, y, z) for z, r in ((low, profile[k][0]), (high, profile[k + 1][0])) for y in ((-w, w) if r > 1e-4 or z not in (z0, z1) else (0,))]
                for z, ring in ((z0, wave[k]), (z1, wave[k + 1])):
                    pts += [(q * math.cos(half), side * q * math.sin(half), z) for q, side in ((ring[i], -1), (ring[(i + 1) % seg], 1)) if q > 1e-4]
                self.hull(pick(k, i), pts, m @ rot(z=360 / seg * (i + .5)))

    def plate(self, mat, pts, z0, z1, m=None):
        """A flat slab: the outline lies in the X/Y plane."""
        p = clean(list(pts))
        if area(p) < 0:
            p.reverse()
        for part, _ in split(p):
            self.hull(mat, [(x, y, z) for x, y in part for z in (z0, z1)], m)

    def wedge(self, mat, r0, r1, a0, a1, z0, z1, m=None):
        """Tile of a ring road between the radii r0, r1 and the angles a0, a1 (degrees from +Y)."""
        pts = [(-r * math.sin(math.radians(t)), r * math.cos(math.radians(t)), z) for r in (r0, r1) for t in (a0, a1) for z in (z0, z1)]
        self.hull(mat, pts, m)

    def cyl(self, mat, r, h, m=None, seg=16, r2=None, bevel=0, angle=40):
        r2 = r if r2 is None else r2
        if bevel:
            b = min(bevel, h * .45)
            p = [(r - b, 0), (r, b), (r2, h - b), (r2 - b, h)]
        else:
            p = [(r, 0), (r2, h)]
        self.lathe(mat, p, seg, m, angle)

    def cone(self, mat, r, h, m=None, seg=16, angle=40):
        self.lathe(mat, [(r, 0), (0, h)], seg, m, angle)

    def box(self, mat, x, y, z, m=None, bevel=.12, angle=30):
        """Centred on X/Y, standing on Z=0."""
        b = min(bevel, min(x, y, z) * .4)
        if b <= .01:
            sizes = [(x, y, z)]
        else:
            sizes = [(x - 2 * b, y - 2 * b, z), (x - 2 * b, y, z - 2 * b), (x, y - 2 * b, z - 2 * b)]
        self.hull(mat, [(i * u / 2, j * v / 2, z / 2 + k * w / 2) for u, v, w in sizes for i in (1, -1) for j in (1, -1) for k in (1, -1)], m, angle <= 1)

    def ball(self, mat, r, m=None, sub=2, angle=60, squash=(1, 1, 1)):
        self.hull(mat, [(x * r * squash[0], y * r * squash[1], z * r * squash[2]) for x, y, z in icosphere(sub)], m, angle <= 1)

    def dome(self, mat, r, m=None, seg=16, rows=4, squash=1, angle=60):
        p = [(r * math.cos(math.pi / 2 * i / rows), r * squash * math.sin(math.pi / 2 * i / rows)) for i in range(rows)]
        self.lathe(mat, p + [(0, r * squash)], seg, m, angle)

    def torus(self, mat, r, t, m=None, seg=20, tseg=8, angle=60, arc=360, squash=1):
        o = [(r + t * math.cos(2 * math.pi * j / tseg), t * squash * math.sin(2 * math.pi * j / tseg)) for j in range(tseg)]
        self.revolve(mat, o, seg, m, angle, arc)

    def slab(self, mat, pts, t, m=None, bevel=.08, angle=30):
        """Extruded outline: points in the X/Z plane, thickness t along Y."""
        p = clean(list(pts))
        if area(p) < 0:
            p.reverse()
        b = min(bevel, t * .4)
        for part, outer in split(p):
            small = inset(part, outer, b) if b > .01 else part
            sides = [(part, t / 2 - b), (small, t / 2)] if b > .01 else [(part, t / 2)]
            self.hull(mat, [(x, k * y, z) for q, y in sides for x, z in q for k in (1, -1)], m, angle <= 1)

    def tube(self, mat, path, r, seg=8, angle=60, m=None):
        """Tube along a list of points; r is a number or a list per point."""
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
            rings.append([p + (side * math.cos(2 * math.pi * j / seg) + o * math.sin(2 * math.pi * j / seg)) * max(rs[i], .01) for j in range(seg)])
        for a, b in zip(rings, rings[1:]):
            self.hull(mat, a + b, m, angle <= 1)

    def crystal(self, mat, r, h, m=None, seg=6, tip=.32, base=.75):
        self.lathe(mat, [(r * base, 0), (r, h * .3), (r * .82, h * (1 - tip)), (0, h)], seg, m, angle=1)

    def rock(self, mat, r, m=None, seed=0, sub=2, rough=.22, squash=(1, 1, .8), flat_bottom=True):
        rnd = random.Random(seed)
        pts = []
        for x, y, z in icosphere(sub):
            k = r * (1 + rnd.uniform(-rough, rough))
            pts.append((x * k * squash[0], y * k * squash[1], max(z * k * squash[2], -r * .25) if flat_bottom else z * k * squash[2]))
        self.hull(mat, pts, m)

    # ---- output ----
    def bounds(self):
        w = np.concatenate([p.world() for g in self.groups.values() for p in g])
        return w.min(0), w.max(0)

    def finish(self):
        """Returns {colour name: bpy mesh} for previews; both shadings of a colour share one mesh."""
        out = {}
        for (mat, flat), pieces in self.groups.items():
            bm = bmesh.new()
            for p in pieces:
                hull_mesh(bm, p.world(), 0 if flat else SMOOTH)
            me = bpy.data.meshes.new(f"{self.name}__{mat}")
            bm.to_mesh(me)
            bm.free()
            if mat in out:
                both = bmesh.new()
                both.from_mesh(out[mat])
                both.from_mesh(me)
                both.to_mesh(out[mat])
                both.free()
            else:
                out[mat] = me
        return out


def hull_mesh(bm, pts, smooth):
    """Adds the convex hull of the points to a bmesh."""
    vs = [bm.verts.new(p) for p in np.unique(np.round(pts, 5), axis=0)]
    geom = bmesh.ops.convex_hull(bm, input=vs)
    bmesh.ops.delete(bm, geom=[v for v in set(geom["geom_interior"] + geom["geom_unused"]) if isinstance(v, bmesh.types.BMVert)], context="VERTS")
    faces = [f for f in geom["geom"] if isinstance(f, bmesh.types.BMFace) and f.is_valid]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    for f in faces:
        f.normal_update()
        f.smooth = smooth > 0
    lim = math.radians(smooth)
    for e in {e for f in faces for e in f.edges}:
        e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) <= lim


_ico = {}


def icosphere(sub):
    if sub not in _ico:
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        _ico[sub] = [tuple(v.co) for v in bm.verts]
        bm.free()
    return _ico[sub]
