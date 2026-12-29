"""Grounds, mountains, planets: low-poly landscapes made of single tinted facets.

A ground is one slice of a round world. The slice is centred on +Y (away from the centre of the world),
the map puts equal slices side by side."""
import math
import random
import bpy  # noqa: must come before mathutils
from mathutils import Matrix, Vector, noise
from kit import at, rot

LANDS = {}


def land(collide=False):
    def wrap(fn):
        LANDS[fn.__name__] = (fn, "collide" if collide else ())
        return fn
    return wrap


def ground(a, deg, radii, step, height, paint, seed=0, bottom=-16, jitter=.24, zone=lambda k, c: k // 3 * 2 + (c.x > 0)):
    """height(r, t) -> z and paint(x, y, z, steepness, random) -> colour; t: degrees from the middle of the slice."""
    rnd, sides = random.Random(seed), random.Random(1)
    a.cut = bottom + 2
    rings = []
    for k, r in enumerate(radii):
        if r == 0:
            rings.append([(0, 0, height(0, 0))])
            continue
        n = max(1, round(r * math.radians(deg) / step))
        gap = min([abs(r - q) for q in radii if q != r] or [step])
        side = r + (sides.uniform(-jitter, jitter) * gap if 0 < k < len(radii) - 1 else 0)
        row = []
        for i in range(n + 1):
            edge = i in (0, n)
            t = -deg / 2 + deg * i / n + (0 if edge else rnd.uniform(-jitter, jitter) * deg / n)
            q = side if edge else r + (rnd.uniform(-jitter, jitter) * gap if 0 < k < len(radii) - 1 else 0)
            # both edges get the same height: neighbours fit together
            row.append((t, q, height(q, deg / 2 if edge else t)))
        rings.append(row)

    def p(v):
        t = math.radians(v[0])
        return Vector((-v[1] * math.sin(t), v[1] * math.cos(t), v[2]))
    for k, (low, high) in enumerate(zip(rings, rings[1:])):
        i = j = 0
        while i < len(low) - 1 or j < len(high) - 1:
            if j == len(high) - 1 or (i < len(low) - 1 and low[i + 1][0] + low[i][0] < high[j + 1][0] + high[j][0]):
                tri = [p(low[i]), p(low[i + 1]), p(high[j])]
                i += 1
            else:
                tri = [p(low[i]), p(high[j + 1]), p(high[j])]
                j += 1
            c = (tri[0] + tri[1] + tri[2]) / 3
            normal = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
            a.zone = zone(k, c) if zone else 0
            a.hull(paint(c.x, c.y, c.z, 1 - abs(normal.z), rnd), tri + foot(tri, bottom))


def foot(tri, z, lean=.06):
    """The lower corners of a facet. Its sides lean outwards, so that neighbours overlap under the ground and join into one solid."""
    sides = []
    for p, q in zip(tri, tri[1:] + tri[:1]):
        out = Vector((q.y - p.y, p.x - q.x, 0)).normalized()
        if out.dot(sum(tri, Vector()) / 3 - p) > 0:
            out.negate()
        n = (q - p).cross(out * lean - Vector((0, 0, 1)))
        sides.append((n.x, n.y, n.dot(p) - n.z * z))
    corners = []
    for (a, b, c), (d, e, f) in zip(sides, sides[1:] + sides[:1]):
        k = a * e - b * d
        corners.append(Vector(((c * e - b * f) / k, (a * f - c * d) / k, z)))
    return corners


def bump(x, y, cx, cy, r, h):
    d = math.hypot(x - cx, y - cy) / r
    return h * (1 - d * d) ** 2 if d < 1 else 0


def smooth(v, lo, hi):
    k = min(max((v - lo) / (hi - lo), 0), 1)
    return k * k * (3 - 2 * k)


def place(r, t):
    """x to the right of the slice, y away from the centre."""
    return r * math.sin(math.radians(t)), r * math.cos(math.radians(t))


def peak(a, r, h, m=None, seed=0, seg=9, mats=("Rock", "Rock-", "Rock+"), snow=("Snow", "Light+"), line=.62, lean=.12):
    """A ridged mountain of tinted facets with a cap of snow."""
    rnd = random.Random(seed)
    m = m or Matrix.Identity(4)
    top = Vector((rnd.uniform(-lean, lean) * r, rnd.uniform(-lean, lean) * r, h))
    levels = [(0, 1), (.22, .72), (.46, .46), (line, .3), (1, 0)]
    rings = []
    for k, (z, w) in enumerate(levels):
        ring = []
        for i in range(seg):
            t = 2 * math.pi * (i + rnd.uniform(-.18, .18)) / seg
            q = r * w * ((1.16 if i % 2 else .82) + rnd.uniform(-.09, .09))
            zz = h * (z + (rnd.uniform(-.05, .05) if 0 < k < 3 else ((-.07 if i % 2 else .05) if k == 3 else 0)))
            ring.append(Vector((top.x * z + q * math.cos(t), top.y * z + q * math.sin(t), zz)) if w else top)
        rings.append(ring)
    for k in range(len(levels) - 1):
        list_ = snow if k == len(levels) - 2 and snow else mats
        for i in range(seg):
            j = (i + 1) % seg
            axis = [Vector((top.x * levels[q][0], top.y * levels[q][0], h * max(0, levels[q][0] - .08 * (0 < q < 4)))) for q in (k, k + 1)]
            a.hull(list_[(i + k + (rnd.random() < .25)) % len(list_)], [rings[k][i], rings[k][j], rings[k + 1][i], rings[k + 1][j], *axis], m)


_faces = {}


def globe_faces(sub):
    """Triangles of a round ball: [(three corners, direction)]"""
    if sub not in _faces:
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        _faces[sub] = [([v.co.copy() for v in f.verts], sum((v.co for v in f.verts), Vector()).normalized()) for f in bm.faces]
        bm.free()
    return _faces[sub]


def globe(a, R, surface, sub=3, m=None):
    """surface(direction) -> (colour, height in radii): one raised or sunken tile per triangle."""
    tiles = [(corners, d, *surface(d)) for corners, d in globe_faces(sub)]
    for corners, d, colour, height in tiles:
        # wider below than above: neighbours overlap under the surface and join without walls inside
        middle = sum(corners, Vector()) / 3
        a.hull(colour, [q * (R * (1 + height)) for q in corners] + [(middle + (q - middle) * 1.25) * (R * .86) for q in corners], m)
    a.ball(max((t[2] for t in tiles), key=[t[2] for t in tiles].count), R * .93, m, 2, 1)


def field(v, scale, seed):
    return noise.noise(Vector(v) * scale + Vector((seed * 7.3, seed * 1.7, -seed * 3.1)))


def inner(t, deg=60, width=9):
    """1 inside a slice, 0 on its edges: whatever is multiplied by it does not break the neighbour."""
    return smooth(deg / 2 - abs(t), 0, width)


def crater(x, y, cx, cy, r, depth, rim):
    d = math.hypot(x - cx, y - cy) / r
    if d < .86:
        return -depth + (depth + rim) * smooth(d, .45, .86)
    return rim * (1 - smooth(d, 1, 1.55)) if d < 1.55 else 0


# ------------------------------------------------------------------ EARTH: an island in a warm sea
BASE_R = 230
YARD, HANGAR = (31, 79, -28, 20), (-73, -28, -25, 17)  # what stands beside the floor of a base: x and y from its middle


def to_buildings(x, y):
    """Distance to the nearest yard or hangar, of the base in this slice or of a neighbour."""
    best = 99
    for turn in (-45, 0, 45):
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        u, v = x * c - y * s, x * s + y * c - BASE_R
        for x0, x1, y0, y1 in (YARD, HANGAR):
            best = min(best, math.hypot(max(x0 - u, 0, u - x1), max(y0 - v, 0, v - y1)))
    return best


def island_height(r, t):
    x, y = place(r, t)
    gx, gy = place(BASE_R + 32, 22.5)  # hills between the bases
    z = bump(abs(x), y, gx, gy, 40, 9)
    z += smooth(abs(x), 50, 66) * smooth(r, 150, 190) * 1.6 * (1 + math.sin(x * .11) * math.cos(y * .09)) * (1 - smooth(r, 280, 300))
    z *= smooth(to_buildings(x, y), 5, 17)
    z -= smooth(r, 288, 352) * 13
    return z - .4


@land(True)
def EarthGround(a):
    def paint(x, y, z, steep, rnd):
        if z < -3.2:
            return rnd.choice(("Sand", "Sand-", "Sand+"))
        if steep > .16:
            return rnd.choice(("Grass-", "Grass--"))
        return rnd.choice(("Grass", "Grass", "Grass+", "Grass-"))
    ground(a, 45, [112, 134, 158, 182, 203, 218, 233, 248, 262, 278, 298, 318, 340, 362], 20, island_height, paint, 3, -22)


@land()
def EarthPlaza(a):
    """Ring road like on the art reference: blue and white tiles with yellow ones."""
    rows = [(58, 66, "White", "Light+", 12), (66, 78, "Sky+", "White", 12), (78, 80, "NeonCyan", "NeonCyan", 6), (80, 92, "Blue+", "Blue", 10),
            (92, 94, "White", "White", 6), (94, 106, "White", "Light+", 14), (106, 110, "Yellow", "White", 18), (110, 114, "Blue", "Blue", 6)]
    for r0, r1, m1, m2, n in rows:
        lift = .42 if m1 == "NeonCyan" else .4
        for i in range(n):
            t0, t1 = -22.5 + 45 * i / n, -22.5 + 45 * (i + 1) / n
            a.wedge(m1 if i % 2 else m2, r0, r1, t0, t1, -1.6, lift)
    for t in (-15, -5, 5, 15):
        a.wedge("Yellow", 83, 89, t - 1.6, t + 1.6, 0, .5)


@land()
def EarthCentre(a):
    """The middle of the plaza: eight flower beds, the paths between them and a podium for the globe."""
    a.cyl("Light+", 47, 2, at(z=-1.6), 48, angle=1)
    for i in range(48):
        a.wedge("White" if i % 2 else "Light", 46.8, 58.4, i * 7.5, i * 7.5 + 7.5, -1.6, .37)
    a.cyl("Blue", 58.6, 1.7, at(z=-1.6), 48, angle=1)
    for k in range(8):
        with a.move(rz=45 * k):
            for i, y in enumerate((23.2, 28.4, 33.6, 38.8, 44)):  # tiles of a path
                a.box("Sky+" if i % 2 else "White", 7.4, 4.6, .3, at(0, y, .32), 0)
        with a.move(rz=45 * k + 22.5):
            def bed(r0, r1, gap, z0, z1, mat):
                pts = []
                for r, turn in ((r0, 1), (r1, -1)):
                    side = 22.5 - math.degrees(math.asin(gap / r))
                    pts += [(r * math.sin(math.radians(turn * side * q)), r * math.cos(math.radians(side * q))) for q in ((-1, 1) if r == r0 else (-1, -.33, .33, 1))]
                a.plate(mat, pts, z0, z1)
            bed(26, 45.6, 5, -.4, 1.2, "White")
            bed(28, 43.8, 6.6, 0, 1.35, "Grass")
            bed(30, 41.8, 8.4, 0, 1.55, "Grass+")
    a.lathe("Blue", [(20.6, 0), (20.6, 1), (19.6, 1.4)], 32, None, 1)
    a.cyl("NeonCyan", 19.2, .5, at(z=1.45), 32, angle=1)
    a.lathe("White", [(18.4, 1.2), (18.4, 2.2), (17.6, 2.6)], 32, None, 1)


@land()
def EarthSea(a):
    """Sea around the island, up to the flat water of the horizon."""
    def height(r, t):
        x, y = place(r, t)
        return 1.1 * smooth(r, 330, 470) * inner(t, 45, 6) * (math.sin(x * .021 + y * .017) + math.cos(y * .026 - x * .013))

    def paint(x, y, z, steep, rnd):
        r = math.hypot(x, y)
        if r < 309 + 2.4 * math.sin(math.atan2(x, y) * 16) and r > 296:
            return rnd.choice(("White", "#E9FBFF"))
        if r < 330:
            return rnd.choice(("#7DE3FF", "#8BE9FF", "#6FDAFB"))
        if r < 372:
            return rnd.choice(("#4CC6F8", "#59CFFB", "#43BDF2"))
        return rnd.choice(("#2FA5EE", "#37AEF4", "#2B9BE4", "#43B6F6", "#319FE8"))
    ground(a, 45, [286, 303, 309, 318, 334, 354, 384, 424, 470, 522, 580, 644, 710, 780], 40, height, paint, 61, -9, .2, None)


@land()
def EarthPeaks(a):
    """A mountain island on the horizon."""
    peak(a, 60, 92, at(0, 0, 0), 4, 10)
    peak(a, 44, 58, at(58, -14, 0), 5, 9)
    peak(a, 40, 46, at(-56, 10, 0), 6, 8)
    peak(a, 30, 26, at(-90, -20, 0), 7, 8, snow=None, mats=("Grass-", "Grass", "Grass--"))
    peak(a, 34, 24, at(96, 6, 0), 8, 8, snow=None, mats=("Grass-", "Grass", "Grass--"))
    for k in range(9):
        t = 2 * math.pi * k / 9
        a.rock("Grass-" if k % 2 else "Grass", 26, at(74 * math.cos(t) * 1.25, 40 * math.sin(t), -4), k, 1, .2, (1.5, 1, .55))


@land()
def EarthHills(a):
    peak(a, 52, 34, at(0, 0, 0), 14, 9, snow=None, mats=("Grass-", "Grass", "Grass--"))
    peak(a, 34, 52, at(-34, 12, 0), 15, 9)
    peak(a, 40, 22, at(52, 8, 0), 16, 8, snow=None, mats=("Grass", "Grass+", "Grass-"))
    for k in range(7):
        t = 2 * math.pi * k / 7
        a.rock("Sand" if k % 2 else "Grass", 20, at(58 * math.cos(t) * 1.2, 34 * math.sin(t), -5), k + 20, 1, .2, (1.5, 1, .5))


# ------------------------------------------------------------------ PLANETS: slices of 60 degrees, two kinds take turns
RINGS = [0, 22, 46, 70, 94, 118, 142, 166, 190, 214, 238, 262, 284, 304, 322, 338, 352]


def pair(name, fn):
    LANDS[name] = (lambda a: fn(a, 0), "collide")
    LANDS[name + "2"] = (lambda a: fn(a, 1), "collide")


def moon(a, kind):
    holes = [[(150, -12, 26, 5, 5), (206, 11, 38, 9, 8), (252, -15, 22, 4, 4), (128, 14, 13, 2.4, 2.4)],
             [(176, 2, 44, 10, 9), (246, 17, 24, 5, 5), (250, -14, 27, 5, 5), (126, -16, 15, 3, 3)]][kind]

    def height(r, t):
        x, y = place(r, t)
        w = inner(t)
        z = -.2 + smooth(r, 288, 344) * 44
        z += w * smooth(r, 104, 140) * 2.2 * (math.sin(x * .05 + kind) + math.cos(y * .043 + x * .02))
        z += w * smooth(r, 296, 340) * (12 * math.sin(t * .33 + kind * 2) + 9 * math.sin(t * .81))
        for cr, ct, size, depth, rim in holes:
            cx, cy = place(cr, ct)
            z += w * crater(x, y, cx, cy, size, depth, rim)
        return z

    def paint(x, y, z, steep, rnd):
        if z < -3:
            return rnd.choice(("#8389AC", "#7A80A4"))
        if z > 30:
            return rnd.choice(("#E2E6F2", "#D3D8E9", "#C3C9DF"))
        if steep > .1:
            return rnd.choice(("#A0A6C4", "#9399B9", "#ABB1CD"))
        return rnd.choice(("#C3C8DC", "#B9BFD6", "#CDD2E4", "#B0B6CF"))
    ground(a, 60, [*range(0, 352, 16), 352], 17, height, paint, 11 + kind, -24)


def mars(a, kind):
    steps = [(262, 0), (268, 20), (286, 22), (292, 44), (312, 46), (318, 66), (352, 70)]

    def height(r, t):
        x, y = place(r, t)
        w = inner(t)
        q = r + w * (11 * math.sin(t * .27 + kind * 2.1) + 6 * math.sin(t * .9 + kind))
        z = 0
        for (r0, z0), (r1, z1) in zip(steps, steps[1:]):
            if q > r0:
                z = z0 + (z1 - z0) * min(1, (q - r0) / (r1 - r0))
        dunes = 2.6 * math.sin(y * .075 + math.sin(x * .03 + kind) * 1.4) + 1.6 * math.sin(x * .06 + kind)
        return z - .2 + w * smooth(r, 104, 140) * (1 - smooth(r, 236, 262)) * (dunes + 2)

    def paint(x, y, z, steep, rnd):
        if steep > .3:
            return rnd.choice((("#A8412F", "#B84A33"), ("#D9623A", "#CB5735"), ("#F2A268", "#E8935A"))[min(2, int(max(z, 0) / 23))])
        if z > 14:
            return rnd.choice(("#E8794A", "#DE6C40", "#F08D55"))
        return rnd.choice(("#E2703F", "#D9623A", "#EC8250", "#D05A36") if z < 3 else ("#F0935A", "#F5A56C", "#EC8250"))
    ground(a, 60, [0, 22, 46, 70, 94, 118, 142, 166, 190, 214, 238, 256, 264, 280, 290, 306, 316, 334, 352], 25, height, paint, 21 + kind, -24)


def crystal(a, kind):
    def height(r, t):
        x, y = place(r, t)
        w = inner(t)
        z = -.2 + smooth(r, 282, 342) * 36
        z += w * smooth(r, 104, 150) * (3 * math.sin(x * .045 + kind * 2) * math.cos(y * .05) + 1.5)
        z += w * smooth(r, 290, 340) * (15 * math.sin(t * .4 + kind) + 8 * math.sin(t * 1.1))
        if vein(x, y, r, t):
            z -= 1.4
        return z

    def vein(x, y, r, t):
        return 112 < r < 270 and abs(t) < 26 and abs(math.sin(x * .021 + kind * 1.9) + math.cos(y * .026 + x * .012)) < .3

    def paint(x, y, z, steep, rnd):
        r, t = math.hypot(x, y), math.degrees(math.atan2(-x, y))
        if vein(-x, y, r, t):
            return "NeonCyan--"
        if z > 24:
            return rnd.choice(("#B07CFF", "#9A66F2", "#C48DFF"))
        if steep > .12:
            return rnd.choice(("#4A2DA6", "#54349F", "#5F3DBE"))
        return rnd.choice(("#6343CF", "#6E4CDB", "#5A3BC2", "#7B55E6"))
    ground(a, 60, RINGS, 24, height, paint, 31 + kind, -24)


def ice(a, kind):
    lakes = [[(190, -4, 46), (246, 18, 22)], [(166, 13, 28), (232, -10, 44)]][kind]

    def lake(x, y):
        return any(math.hypot(x - cx, y - cy) < size for cx, cy, size in ((*place(cr, ct), size) for cr, ct, size in lakes))

    def height(r, t):
        x, y = place(r, t)
        w = inner(t)
        if lake(x, y):
            return -1.6
        z = -.2 + smooth(r, 280, 340) * 52
        z += w * smooth(r, 104, 140) * (2.6 * math.sin(x * .05 + kind) * math.sin(y * .06) + 2)
        return z + w * smooth(r, 288, 336) * (20 * math.sin(t * .37 + kind * 1.7) + 9 * math.sin(t * 1.05))

    def paint(x, y, z, steep, rnd):
        if z < -1.2:
            return rnd.choice(("#8ED8FF", "#7CCBF7", "#A4E2FF"))
        if z > 44:
            return rnd.choice(("Snow", "#EEF8FF"))
        if steep > .16:
            return rnd.choice(("#9CD2F5", "#B4E0FA", "#86C4EF"))
        return rnd.choice(("#F2FAFF", "#E4F3FF", "#D6ECFC", "#EAF6FF"))
    ground(a, 60, RINGS, 25, height, paint, 41 + kind, -24)


def golden(a, kind):
    def height(r, t):
        x, y = place(r, t)
        w = inner(t)
        z = -.2 + w * smooth(r, 104, 140) * (1 - smooth(r, 262, 284)) * (2.4 * math.sin(x * .05 + kind) * math.cos(y * .045) + 1.6)
        z += 7 * smooth(r, 282, 304) * (1 - smooth(r, 312, 322))
        return z - 46 * smooth(r, 318, 352) + w * smooth(r, 326, 350) * 8 * math.sin(t * .7)

    def paint(x, y, z, steep, rnd):
        r = math.hypot(x, y)
        if r > 330 or z < -4:
            return rnd.choice(("#C98A3A", "#B97A30", "#A86A34"))
        if r > 292:
            return rnd.choice(("Gold", "#FFD25E", "DeepGold+"))
        if rnd.random() < .07:
            return "Gold"
        return rnd.choice(("#F6E3B8", "#EFD7A2", "#FBEFD2", "#E8CB8C"))
    ground(a, 60, [0, 22, 46, 70, 94, 118, 142, 166, 190, 214, 238, 262, 284, 300, 314, 330, 352], 25, height, paint, 51 + kind, -70)


for name, fn in (("MoonGround", moon), ("MarsGround", mars), ("CrystalGround", crystal), ("IceGround", ice), ("GoldenGround", golden)):
    pair(name, fn)


@land()
def StarIsland(a):
    """A floating stone of the galaxy zone, 20 studs in radius."""
    a.facets(["#5A3BC2", "#6E4CDB", "#4A2DA6"], [(0, -16), (7, -9), (15, -3.4), (20, -1)], 11, None, 3, .08)
    a.facets(["#7B55E6", "#6E4CDB", "#8A62F2"], [(20, -1), (19, 0)], 11, None, 4)
    a.cyl("NeonCyan", 15.4, .1, None, 11, angle=1)
    a.cyl("#6343CF", 14.6, .2, None, 11, angle=1)
    for i, s in a.ring(11, 16.8, 9):
        with s:
            if i % 3 == 0:
                a.crystal("NeonPink" if i % 2 else "Violet", 1.3, 6 + i % 4, at(ry=14), 5)


# ------------------------------------------------------------------ PLANETS of the sky
def patches(seed, scale=1.5):
    return lambda d: field(d, scale, seed) + .5 * field(d, scale * 2.3, seed + 5)


def star_map(land_, sea, low, height, seed, poles=None, scale=1.5):
    """Colours of a globe: land above the level `low`, sea below it."""
    n, rnd = patches(seed, scale), random.Random(seed)

    def surface(d):
        if poles and abs(d.z) > .88:
            return poles, height * 1.2
        v = n(d)
        if v > low:
            k = min(len(land_) - 1, int((v - low) / .16))
            return rnd.choice(land_[k]), height * (1 + .55 * k)
        return rnd.choice(sea), 0
    return surface


@land()
def PlanetEarth(a):
    globe(a, 10, star_map((("Sand", "Grass", "Grass+"), ("Grass", "Grass-", "Green"), ("Grass-", "Rock+")), ("#3E8BFF", "#397BFF", "#4C98FF"), -.07, .035, 4, "Snow"), 3)
    rnd = random.Random(8)
    for i in range(9):
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, .6))).normalized()
        turn = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        for k in range(3):
            a.ball("White", (1.5, 1.15, .95)[k], turn @ at(-1.5 + k * 1.6, .3 * (k % 2), 11.3, s=(1, .8, .5)), 1, 1)


@land()
def PlanetMoon(a):
    globe(a, 10, star_map((("#9CA2C0", "#9096B6"), ("#878DAE",)), ("#C3C8DC", "#B9BFD6", "#CDD2E4"), .14, -.035, 9, None, 1.9), 3)


@land()
def PlanetMars(a):
    globe(a, 10, star_map((("#C9553A", "#B84A33"), ("#A8412F",)), ("#E2703F", "#EC8250", "#D9623A", "#F08D55"), .1, .03, 3, "Cream", 1.4), 3)
    a.rock("MarsLight", 1.3, at(11.5, -6, 6), 2, 1)
    a.rock("MoonDark", .9, at(-12.4, -3, -4), 4, 1)


@land()
def PlanetCrystal(a):
    globe(a, 10, star_map((("#7B55E6", "#8A62F2"), ("#B07CFF", "#C48DFF")), ("#4A2DA6", "#5A3BC2", "NeonCyan-"), .06, .04, 7, None, 1.5), 3)
    rnd = random.Random(3)
    for i in range(15):
        a.crystal(("NeonCyan", "Pink", "NeonPink")[i % 3], .8, rnd.uniform(2.6, 4.4), rot(x=rnd.uniform(0, 360), z=rnd.uniform(0, 360)) @ at(z=9.2), 5)


@land()
def PlanetIce(a):
    globe(a, 10, star_map((("Snow", "#E4F3FF"), ("Snow", "Light+")), ("#7CCBF7", "#8ED8FF", "IceDeep"), 0, .045, 5, "Snow", 1.6), 3)
    rnd = random.Random(5)
    with a.move(rx=18, ry=10):
        for i in range(34):
            a.crystal(("Ice", "Snow", "#8ED8FF")[i % 3], rnd.uniform(.4, .8), rnd.uniform(1.6, 2.8), rot(z=i * 360 / 34) @ at(rnd.uniform(14.2, 16), 0, rnd.uniform(-.3, .3), rx=rnd.uniform(60, 120), rz=rnd.uniform(-30, 30)), 5)


@land()
def PlanetGolden(a):
    globe(a, 10, star_map((("White", "Cream"), ("White", "Cream+")), ("Gold", "#FFD25E", "DeepGold+"), .06, .035, 6, None, 1.5), 3)
    with a.move(rx=22, ry=-8):
        a.revolve("NeonGold", [(13, -.18), (13.7, -.18), (13.7, .18), (13, .18)], 40, None, 1)
        a.revolve("White", [(14.4, -.14), (16.6, -.14), (16.6, .14), (14.4, .14)], 40, None, 1)
        a.revolve("Gold", [(17, -.1), (17.6, -.1), (17.6, .1), (17, .1)], 40, None, 1)
