"""Eggs: one for every level of every world, Egg<World><level>. Origin at the bottom, front is -Y, 3 studs tall."""
import math
import random
from mathutils import Matrix, Vector
from kit import area, at, clean, split, star

EGGS = {}
TALL, WIDE = 3, 1.12


def egg(fn):
    EGGS["Egg" + fn.__name__] = (fn, ())
    return fn


# ---------------------------------------------------------------- the shell
def radius(h):
    """h: 0 at the bottom, 1 at the top."""
    c = 1 - 2 * min(max(h, 0), 1)
    return WIDE * math.sqrt(max(1 - c * c, 0)) * (1 + .15 * c)


def surface(angle, h, out=0):
    """A point of the shell; angle 0 is the front, 90 the right side."""
    t, r = math.radians(angle), radius(h) + out
    return Vector((r * math.sin(t), -r * math.cos(t), h * TALL))


def on(angle, h, out=0, spin=0):
    """A place on the shell: Z points outwards, Y up along the shell."""
    e = .004
    up = (surface(angle, h + e) - surface(angle, h - e)).normalized()
    side = Vector((math.cos(math.radians(angle)), math.sin(math.radians(angle)), 0))
    n = side.cross(up).normalized()
    p = surface(angle, h) + n * out
    return Matrix(((side.x, up.x, n.x, p.x), (side.y, up.y, n.y, p.y), (side.z, up.z, n.z, p.z), (0, 0, 0, 1))) @ Matrix.Rotation(math.radians(spin), 4, "Z")


def heights(low, high, rows):
    """Heights spread evenly along the outline of the shell."""
    a, b = (math.acos(1 - 2 * h) for h in (low, high))
    return [(1 - math.cos(a + (b - a) * i / rows)) / 2 for i in range(rows + 1)]


def band(a, mat, low=0, high=1, out=0, seg=20, rows=None):
    """The part of the shell between two heights."""
    rows = rows or max(3 if low == 0 or high == 1 else 1, round((high - low) * 12))
    a.lathe(mat, [(max(radius(h) + out, 0) if 0 < h < 1 else 0, h * TALL + (out if h == 1 else -out if h == 0 else 0)) for h in heights(low, high, rows)], seg)


def patch(a, mat, points, angle, h, out=.03, spin=0, deep=.12):
    """A flat picture laid on the shell: outline in studs around the place."""
    p = clean(list(points))
    if area(p) < 0:
        p.reverse()
    m = on(angle, h, 0, spin)
    for part, _ in split(p):
        # long edges get points in between: they have to follow the round shell
        part = [((x * (k - i) + u * i) / k, (y * (k - i) + v * i) / k) for (x, y), (u, v) in zip(part, part[1:] + part[:1]) for k in [math.ceil(math.dist((x, y), (u, v)) / .24)] for i in range(k)]
        n = len(part)
        middle = (sum(q[0] for q in part) / n, sum(q[1] for q in part) / n)
        rows = [part, [((x + middle[0]) / 2, (y + middle[1]) / 2) for x, y in part], [middle]] if max(math.dist(q, middle) for q in part) > .3 else [part, [middle]]
        pts = []
        for x, y in (q for row in rows for q in row):
            v = m @ Vector((x, y, 0))
            k = min(max(v.z / TALL, .002), .998)
            for d in (out, -deep):
                r = max(radius(k) + d, .02)
                f = math.hypot(v.x, v.y) or 1
                pts.append((v.x / f * r, v.y / f * r, k * TALL))
        a.hull(mat, pts, None, False)


def spot(a, mat, angle, h, r, out=.03, tall=1, n=10):
    patch(a, mat, [(r * math.cos(2 * math.pi * i / n), r * tall * math.sin(2 * math.pi * i / n)) for i in range(n)], angle, h, out)


def teeth(a, mat, h, size, n, out=.03, up=True, start=0, wide=1.0):
    """Triangles in a ring around the shell."""
    w = 180 / n * wide
    k = size / TALL * (1 if up else -1)
    for i in range(n):
        t = start + 360 / n * i
        tri = [(t - w, h), (t, h + k * .5), (t + w, h), (t, h), (t, h + k)]
        a.hull(mat, [surface(x, z, d) for x, z in tri for d in (out, -.1)], None, False)


def line(a, mat, points, width=.05, out=.03):
    """A line on the shell through [(angle, height)...]."""
    for (t0, h0), (t1, h1) in zip(points, points[1:]):
        p, q = surface(t0, h0), surface(t1, h1)
        mid = surface((t0 + t1) / 2, (h0 + h1) / 2)
        n = Vector((mid.x, mid.y, 0)).normalized()
        side = (q - p).cross(n).normalized() * width
        a.hull(mat, [v + s * side + n * d for v in (p, mid, q) for s in (1, -1) for d in (out, -.1)], None, False)


def flower(a, angle, h, r, petals="White", heart="Yellow", n=5):
    for i in range(n):
        t = 2 * math.pi * i / n
        m = on(angle, h, .02) @ at(r * .62 * math.sin(t), r * .62 * math.cos(t), 0, s=(1, 1, .3))
        a.ball(petals, r * .42, m, 1)
    a.ball(heart, r * .36, on(angle, h, .05) @ at(s=(1, 1, .5)), 1)


def crater(a, angle, h, r, rim="MoonLight", hole="MoonDark"):
    spot(a, rim, angle, h, r * 1.3, .035)
    spot(a, hole, angle, h, r, .05)


def star5(r, k=.46):
    return star(5, r, r * k)


def shards(a, mats, angle, h, list_, flat=5):
    """Crystals standing out of the shell: [(sideways, up, lean sideways, lean up, radius, height)...]."""
    for i, (x, y, rx, ry, r, tall) in enumerate(list_):
        a.crystal(mats[i % len(mats)], r, tall, on(angle, h, -.12) @ at(x, y, 0, rx=-ry, ry=rx), flat)


def crown(a, mat, h, r, tall, n=5, gem=None, wide=1.12):
    """A crown around the top of the shell."""
    z = h * TALL
    a.revolve(mat, [(r, z), (r * 1.06, z), (r * wide, z + tall * .55), (r * wide - .1, z + tall * .55)], n * 3)
    for i in range(n):
        t = 360 / n * i
        with a.move(at(rz=t)):
            q = r * wide - .05
            w = q * math.tan(math.pi / n) * .86
            a.hull(mat, [(s * w, -q + d, z + tall * .5) for s in (1, -1) for d in (-.05, .05)] + [(0, -q - .1 + d, z + tall) for d in (-.04, .04)])
            a.ball(gem or mat, .1, at(0, -q - .1, z + tall + .04), 1)
            if gem:
                a.ball(gem, .1, at(0, -r * 1.1 - .02, z + tall * .28, s=(1, .5, 1)), 1)


# ---------------------------------------------------------------- EARTH
@egg
def Earth1(a):  # a meadow
    band(a, "#FFF6DF")
    for t, h, r, mat in ((8, .6, .33, "Green"), (62, .42, .26, "#7FE07A"), (-48, .38, .36, "#7FE07A"), (30, .24, .2, "Green"), (-30, .78, .2, "#7FE07A"), (70, .74, .24, "Green"),
                         (-92, .62, .28, "Green"), (118, .55, .34, "#7FE07A"), (165, .7, .3, "Green"), (180, .35, .34, "#7FE07A"), (-135, .33, .28, "Green"), (-10, .13, .22, "#7FE07A")):
        spot(a, mat, t, h, r)


@egg
def Earth2(a):  # the sky
    band(a, "#6CCBFF")
    band(a, "#A9E4FF", 0, .2, .02)
    for t, h, k in ((-26, .38, 1.35), (40, .6, 1.1), (128, .42, 1.3), (-108, .64, 1.1), (195, .74, 1), (60, .2, .9)):
        for x, y, r in ((-.32, 0, .2), (0, .1, .28), (.34, 0, .22)):
            a.ball("White", r * k, on(t, h, -.02) @ at(x * k, y * k, 0, s=(1, .85, .45)), 1)
    spot(a, "Yellow", -28, .76, .24, .05)
    for i in range(8):
        r = math.radians(45 * i)
        patch(a, "Yellow", [(.3 * math.cos(r + s), .3 * math.sin(r + s)) for s in (-.2, .2)] + [(.43 * math.cos(r), .43 * math.sin(r))], -28, .76, .04)


@egg
def Earth3(a):  # flowers
    band(a, "#FF9DCE")
    band(a, "#5FD36B", 0, .2, .025)
    teeth(a, "#5FD36B", .195, .34, 14, .025)
    band(a, "White", .49, .55, .025)
    teeth(a, "White", .545, .22, 14, .025)
    teeth(a, "White", .495, .22, 14, .025, False, 360 / 28)
    for t, h, r in ((-20, .75, .34), (52, .7, .26), (30, .37, .28), (-42, .34, .24), (120, .74, .3), (-105, .72, .3), (180, .36, .3), (-120, .36, .28), (108, .34, .24)):
        flower(a, t, h, r)


@egg
def Earth4(a):  # a rainbow
    colors = ("#5A6BFF", "#3FB8FF", "#4FD16B", "#FFD93A", "#FF9A2B", "#FF4F4F")
    cuts = [0, .2, .34, .47, .6, .74, 1]
    for mat, low, high in zip(colors, cuts, cuts[1:]):
        band(a, mat, low, high)
    patch(a, "White", star5(.62), 0, .53, .04)
    patch(a, "Yellow", star5(.48), 0, .53, .075)
    for i in range(9):
        a.ball("White", .34, surface_ball(40 * i + 20, .07, .1), 1)


def surface_ball(angle, h, out):
    return Matrix.Translation(surface(angle, h, out))


@egg
def Earth5(a):  # the blue planet
    band(a, "#2C86FF")
    band(a, "White", .9, 1, .03)
    band(a, "White", 0, .07, .03)
    land = "#4FD16B"
    for t, h, pts in (
        (-22, .62, [(-.5, .1), (-.3, .42), (.1, .5), (.42, .3), (.3, .02), (.42, -.2), (.12, -.5), (-.1, -.62), (-.18, -.24), (-.4, -.14)]),
        (46, .4, [(-.3, .3), (.1, .42), (.4, .16), (.28, -.2), (.1, -.52), (-.12, -.36), (-.34, -.05)]),
        (112, .62, [(-.5, .1), (-.1, .42), (.5, .32), (.66, 0), (.3, -.3), (-.1, -.18), (-.36, -.34)]),
        (175, .42, [(-.4, .2), (0, .4), (.4, .2), (.3, -.3), (-.1, -.44)]),
        (-112, .5, [(-.42, .36), (.2, .5), (.44, .1), (.12, -.2), (.2, -.5), (-.2, -.4), (-.34, 0)]),
        (-55, .22, [(-.3, .1), (.1, .24), (.34, .02), (.06, -.2), (-.24, -.14)])):
        patch(a, land, pts, t, h, .045)
    for t, h, k in ((18, .74, .8), (-50, .44, .7), (150, .74, .8), (80, .24, .7)):
        for x, r in ((-.26, .16), (0, .22), (.28, .15)):
            a.ball("White", r * k, on(t, h, .05) @ at(x * k, 0, 0, s=(1.1, .7, .4)), 1)
    with a.move(at(z=1.5, rx=16, ry=-14)):
        a.torus("NeonGold", 1.62, .05, seg=28, tseg=5)
        a.ball("Moon", .26, at(1.15, -1.14, 0), 2)
        a.ball("MoonDark", .09, at(1.2, -1.36, .08), 1)


# ---------------------------------------------------------------- MOON
@egg
def Moon1(a):  # craters
    band(a, "Moon")
    for t, h, r in ((-14, .56, .3), (38, .7, .17), (46, .36, .24), (-50, .32, .2), (-62, .7, .2), (4, .24, .14), (110, .56, .3), (165, .72, .2), (178, .36, .28), (-125, .5, .26), (12, .86, .14)):
        crater(a, t, h, r, "#D9DDEC", "#9AA0BC")


@egg
def Moon2(a):  # cheese
    band(a, "#FFD23F")
    band(a, "#FFE27D", 0, .16, .025)
    for t, h, r in ((-18, .6, .34), (34, .42, .22), (24, .8, .16), (62, .66, .26), (-58, .4, .24), (-44, .8, .13), (2, .3, .16), (112, .44, .34), (150, .72, .24), (190, .42, .2), (-110, .64, .3), (-140, .34, .22)):
        spot(a, "#D98F1C", t, h, r, .012)
        spot(a, "#F2B22B", t + 2.5, h - .012, r * .8, .03)


@egg
def Moon3(a):  # the night
    band(a, "#27307F")
    band(a, "#3C48B0", 0, .24, .02)
    teeth(a, "#3C48B0", .235, .26, 12, .02)
    moon = [(.5 * math.sin(math.radians(t)), .5 * math.cos(math.radians(t))) for t in range(-150, 31, 20)]
    moon += [(.2 + .42 * math.sin(math.radians(t)), .1 + .42 * math.cos(math.radians(t))) for t in range(5, -136, -20)]
    patch(a, "NeonGold", moon, 0, .57, .05, 20)
    for t, h, r in ((30, .74, .17), (-40, .76, .13), (52, .5, .13), (-52, .5, .17), (24, .36, .1), (90, .66, .17), (125, .5, .13), (165, .7, .17), (200, .5, .13), (-90, .72, .13), (-115, .5, .17), (4, .88, .1)):
        patch(a, "#FFE9A8", star5(r), t, h, .035)


@egg
def Moon4(a):  # an astronaut
    band(a, "White")
    band(a, "Orange", .13, .2, .03)
    oval = lambda w, h, n=14: [(w * math.cos(2 * math.pi * i / n), h * math.sin(2 * math.pi * i / n)) for i in range(n)]
    patch(a, "Orange", oval(.84, .62), 0, .61, .05)
    patch(a, "Navy", oval(.72, .5), 0, .61, .085)
    patch(a, "Sky", [(-.42, .1), (-.26, .3), (-.1, .36), (-.2, .22), (-.32, .04)], 0, .63, .11)
    a.box("Light", .7, .16, .36, at(0, -1.06, .72), .06)
    for x, mat in ((-.2, "Red"), (0, "Yellow"), (.2, "Green")):
        a.ball(mat, .08, at(x, -1.15, .92), 1)
    a.cyl("Grey", .05, .34, at(z=2.94), 6)
    a.ball("NeonRed", .13, at(z=3.36), 1)
    for s in (1, -1):
        a.cyl("Orange", .3, .18, at(s * .98, 0, 1.75, ry=s * 90), 12, bevel=.05)


@egg
def Moon5(a):  # an eclipse
    band(a, "#1D1840")
    band(a, "#2C2560", 0, .3, .02)
    ring = [(.62 * math.sin(math.radians(t)), .62 * math.cos(math.radians(t))) for t in range(0, 360, 24)]
    patch(a, "NeonWhite", ring, 0, .56, .04)
    patch(a, "#0E0B22", [(x * .86 + .05, y * .86 - .05) for x, y in ring], 0, .56, .075)
    with a.move(at(z=1.35, rx=18, ry=16)):
        a.torus("NeonViolet", 1.6, .06, seg=28, tseg=5)
        a.torus("*C9B4FF", 1.82, .03, seg=28, tseg=4)
    for i in range(5):
        a.crystal("*C9B4FF" if i % 2 else "NeonViolet", .16, .8 if i == 0 else .6, on(72 * i, .9, -.1) @ at(rx=-14), 5)
    for t, h, r in ((62, .7, .12), (-60, .74, .15), (70, .4, .13), (-66, .4, .1), (130, .6, .15), (-130, .6, .13), (180, .72, .13)):
        patch(a, "NeonWhite", star(4, r, r * .35), t, h, .03)


# ---------------------------------------------------------------- MARS
@egg
def Mars1(a):  # dunes
    colors = ("#B8452F", "#D9623A", "#F08D55", "#E0743F", "#FFB277", "#D9623A", "#F08D55")
    cuts = [0, .17, .33, .45, .58, .7, .84, 1]
    for i, (mat, low, high) in enumerate(zip(colors, cuts, cuts[1:])):
        band(a, mat, low, high, .006 * (i % 2))
        if 0 < i:
            for k in range(7):
                t = 360 / 7 * k + i * 23
                a.hull(mat, [surface(t + x, low + z, d) for x, z in ((-24, .01), (-12, -.03), (0, -.045), (12, -.03), (24, .01)) for d in (.02, -.1)], None, False)


@egg
def Mars2(a):  # an alien
    band(a, "#7EE35C")
    band(a, "#A7F27F", 0, .2, .02)
    for t, h, r in ((64, .66, .2), (-66, .3, .24), (50, .26, .17), (110, .5, .28), (150, .74, .2), (180, .44, .28), (-110, .62, .26), (-145, .34, .2), (100, .24, .18)):
        spot(a, "Violet", t, h, r)
    for t, h, r in ((-21, .6, .36), (24, .56, .29)):
        a.ball("White", r, on(t, h, -.02) @ at(s=(1, 1, .5)), 2)
        a.ball("Black", r * .52, on(t * .9, h, r * .36) @ at(s=(1, 1.1, .4)), 2)
        a.ball("White", r * .17, on(t * .9 - 5, h + .04, r * .52), 1)
    patch(a, "#2B6B2A", [(-.34, .1), (-.18, -.05), (0, -.1), (.18, -.05), (.34, .1), (.2, .04), (0, 0), (-.2, .04)], 2, .36, .04)
    for s in (1, -1):
        a.tube("#7EE35C", [(s * .3, 0, 2.75), (s * .48, 0, 3.15), (s * .66, 0, 3.35)], .06, 6)
        a.ball("NeonPink", .15, at(s * .68, 0, 3.42), 1)


@egg
def Mars3(a):  # a stone
    a.facets(["#7A4A40", "#8E5647", "#6A3E38", "#9C6350"], [(radius(h) * 1.02, h * TALL) for h in heights(0, 1, 8)], 11, seed=4, rough=.05)
    for t, h, list_ in ((16, .6, [(0, 0, 0, 10, .2, .66), (.24, -.12, 26, -8, .14, .46), (-.2, -.1, -28, 0, .13, .42)]),
                        (-64, .36, [(0, 0, 0, 0, .17, .5), (.18, .14, 20, 24, .11, .36)]), (76, .3, [(0, 0, 0, 0, .15, .46), (-.16, .1, -24, 16, .11, .34)]),
                        (150, .6, [(0, 0, 0, 0, .2, .56), (.2, .1, 24, 14, .12, .4)]), (-140, .55, [(0, 0, 0, 0, .18, .5)]), (-20, .22, [(0, 0, 0, 0, .13, .36)])):
        shards(a, ("NeonOrange", "Orange"), t, h, list_)


@egg
def Mars4(a):  # lava
    a.facets(["#3B2733", "#46303B", "#30202C"], [(radius(h) * 1.02, h * TALL) for h in heights(0, 1, 8)], 12, seed=8, rough=.02)
    lines = [[(-6, .95), (4, .84), (-12, .74), (6, .62), (-8, .5), (10, .38), (0, .24), (12, .1)], [(6, .62), (28, .66), (44, .58), (66, .62)], [(-8, .5), (-32, .46), (-46, .54), (-68, .5)],
             [(10, .38), (34, .32), (52, .38)], [(-46, .54), (-54, .68), (-44, .78)], [(44, .58), (50, .72), (42, .82)], [(0, .24), (-26, .22), (-44, .3)],
             [(110, .9), (118, .74), (104, .6), (120, .44), (108, .28), (118, .14)], [(104, .6), (84, .54)], [(120, .44), (146, .5), (160, .42)],
             [(200, .88), (190, .72), (206, .56), (192, .4), (204, .22)], [(206, .56), (232, .6), (246, .52)], [(192, .4), (172, .34)]]
    for i, way in enumerate(lines):
        line(a, "NeonOrange", way, .055 if len(way) > 4 else .042, .035)
    for t, h, r in ((6, .62, .15), (-8, .5, .13), (104, .6, .14), (206, .56, .14)):
        spot(a, "NeonGold", t, h, r, .045)


@egg
def Mars5(a):  # fire
    for mat, low, high in (("#B3262F", 0, .26), ("#E5402F", .26, .5), ("#FF7A2B", .5, .74), ("#FFB53A", .74, 1)):
        band(a, mat, low, high)
    teeth(a, "#E5402F", .27, .3, 9, .015, False)
    teeth(a, "#FF7A2B", .51, .3, 9, .015, False, 20)
    teeth(a, "#FFB53A", .75, .3, 9, .015, False)
    flame = lambda k: [(.12 * k, 0), (.24 * k, .34 * k), (.18 * k, .7 * k), (0, 1.3 * k)]
    for i in range(9):
        t = 40 * i
        big = 1 if i % 2 == 0 else .72
        m = Matrix.Translation(surface(t, .1, .04)) @ at(rz=t) @ at(rx=14)
        a.lathe("NeonOrange", flame(big), 5, m, 1)
        a.lathe("NeonGold", flame(big * .6), 5, Matrix.Translation(surface(t, .1, .2)) @ at(rz=t) @ at(rx=16), 1)
    for x, r, k in ((0, 0, 1), (-.24, -24, .72), (.24, 24, .72)):
        a.lathe("NeonOrange", flame(k), 5, at(x, 0, 2.72, ry=r), 1)
    a.lathe("NeonGold", flame(.62), 5, at(0, -.2, 2.76, rx=8), 1)


# ---------------------------------------------------------------- CRYSTAL
@egg
def Crystal1(a):  # an amethyst
    a.facets(["#8D5BFF", "#7A48EC", "#A27BFF", "#6A3BD6", "#B596FF"], [(radius(h) * 1.03, h * TALL) for h in heights(0, 1, 7)], 10, seed=2)


@egg
def Crystal2(a):  # a mushroom
    band(a, "#FFE9D2", 0, .56)
    cap = [(1.0, 1.36), (1.36, 1.5), (1.34, 1.74), (1.17, 2.22), (.86, 2.64), (.46, 2.94), (0, 3.06)]
    a.lathe("#F05AC8", cap, 20)
    a.lathe("#C93BA6", [(.96, 1.3), (1.3, 1.46)], 20)
    for t, z, r in ((-6, 2.18, .34), (52, 1.86, .22), (-54, 1.92, .25), (104, 2.2, .3), (-112, 2.2, .32), (170, 1.95, .28), (34, 2.66, .22), (-140, 2.68, .2), (150, 2.66, .18)):
        k = max(i for i, q in enumerate(cap) if q[1] <= z)
        (r0, z0), (r1, z1) = cap[k], cap[k + 1]
        q = r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        lean = math.degrees(math.atan2(z1 - z0, r0 - r1))
        a.ball("White", r, at(rz=t) @ at(0, -q, z, rx=lean) @ at(s=(1, 1, .3)), 2)
    for s in (1, -1):
        a.ball("Black", .12, at(s * .36, -1.03, 1.02, s=(.8, .5, 1.3)), 1)
        spot(a, "#FFB3C9", s * 36, .27, .13, .02)
    line(a, "Black", [(-7, .285), (0, .27), (7, .285)], .025, .025)


@egg
def Crystal3(a):  # a geode
    a.facets(["#6B6486", "#5C5578", "#7A7396"], [(radius(h) * 1.03, h * TALL) for h in heights(0, 1, 8)], 11, seed=5, rough=.035)
    hole = [(.56 * math.sin(t) * k, .8 * math.cos(t) * k) for t, k in ((math.radians(30 * i), 1 + .1 * (-1) ** i) for i in range(12))]
    patch(a, "#C9A6FF", [(x * 1.24, y * 1.16) for x, y in hole], 0, .54, .06)
    patch(a, "#7A2BC4", hole, 0, .54, .09)
    shards(a, ("NeonPink", "#D97BFF", "*FFC4F0", "#A855F0"), 0, .54, [(0, .02, 0, 0, .2, .78), (.24, .3, 26, 28, .15, .56), (-.26, .26, -28, 26, .16, .62), (.24, -.26, 26, -26, .16, .6), (-.22, -.32, -22, -30, .14, .54), (0, .56, 0, 38, .12, .44), (.02, -.6, 0, -38, .12, .44)])
    for t, h in ((100, .6), (170, .4), (-110, .5)):
        shards(a, ("NeonViolet",), t, h, [(0, 0, 0, 0, .14, .4), (.17, .08, 26, 12, .09, .3)])


@egg
def Crystal4(a):  # neon
    band(a, "#1E1446")
    for h, mat in ((.2, "NeonPink"), (.4, "NeonViolet"), (.6, "NeonCyan"), (.78, "NeonPink")):
        band(a, mat, h - .011, h + .011, .035, 20, 1)
    for i in range(10):
        t = 36 * i + 18
        line(a, ("NeonCyan", "NeonPink")[i % 2], [(t, .02), (t, .2), (t + 18, .4), (t, .6), (t + 18, .78), (t + 18, .9)], .032, .03)
    for i in range(5):
        patch(a, "*D9C8FF", star(4, .2, .07), 72 * i, .5, .04)
    a.crystal("NeonCyan", .2, .66, at(z=2.86), 6)


@egg
def Crystal5(a):  # a diamond
    tones = ["#9BE8FF", "#C8F4FF", "#7FD2FF", "#E4D6FF", "#FFFFFF", "#B9C4FF"]
    a.facets(tones, [(radius(h) * 1.0, h * TALL) for h in heights(0, 1, 6)], 9, seed=9)
    for i in range(9):
        t = 40 * i
        a.crystal(("NeonCyan", "NeonPink", "*E4D6FF")[i % 3], .2, 1.02 if i % 2 == 0 else .74, Matrix.Translation(surface(t, .1, -.06)) @ at(rz=t) @ at(rx=26), 5)
    for i in range(6):
        t = 60 * i
        a.crystal(("NeonPink", "NeonCyan")[i % 2], .15, .82, Matrix.Translation(surface(t, .88, -.05)) @ at(rz=t) @ at(rx=16), 5)
    a.crystal("*FFFFFF", .24, 1.1, at(z=2.76), 6)


# ---------------------------------------------------------------- ICE
@egg
def Ice1(a):  # a snowman
    band(a, "Snow")
    for s in (1, -1):
        a.ball("Black", .13, on(s * 19, .69, .02) @ at(s=(1, 1, .6)), 1)
        spot(a, "#FFC2CF", s * 34, .6, .13, .02)
    a.cone("Orange", .13, .62, on(0, .62, -.04), 8)
    a.torus("Red", 1.13, .17, at(z=1.27), 20, 7, squash=.9)
    a.box("Red", .34, .16, .72, at(.42, -1.1, .5, ry=-6), .05)
    a.box("DeepRed", .35, .17, .1, at(.45, -1.105, .62, ry=-6), .02)
    for h in (.31, .2):
        a.ball("Black", .1, on(-8, h, .02) @ at(s=(1, 1, .6)), 1)
    a.cyl("Navy", .66, .1, at(z=2.72), 14, bevel=.03)
    a.cyl("Navy", .42, .52, at(z=2.76), 14, bevel=.05)
    a.cyl("Red", .435, .14, at(z=2.84), 14)


@egg
def Ice2(a):  # ice under snow
    a.facets(["#8FDCFF", "#A9E6FF", "#74CDF8", "#C3F0FF"], [(radius(h) * 1.0, h * TALL) for h in heights(0, 1, 7)], 10, seed=6)
    band(a, "Snow", .7, 1, .075, 18)
    for i in range(9):
        t, k = 40 * i, (.34, .2, .27)[i % 3]
        a.ball("Snow", .24, Matrix.Translation(surface(t, .7, -.06)) @ at(s=(1, 1, .9)), 1)
        a.lathe("#DDF7FF", [(0, -k * 1.5 - .1), (.12, 0)], 5, Matrix.Translation(surface(t + 18, .685, .0)), 1)
    for i in range(7):
        a.ball("Snow", .33, Matrix.Translation(surface(51.4 * i, .06, .05)) @ at(s=(1.2, 1.2, .7)), 1)


def flake(a, mat, angle, h, r, out=.045):
    for i in range(6):
        t = math.radians(60 * i)
        c, s = math.cos(t), math.sin(t)
        turn = lambda x, y: (x * c - y * s, x * s + y * c)
        patch(a, mat, [turn(*p) for p in ((-.045, 0), (.045, 0), (.045, r), (-.045, r))], angle, h, out)
        for k in (1, -1):
            patch(a, mat, [turn(*p) for p in ((0, r * .5), (0, r * .66), (k * r * .3, r * .92), (k * r * .34, r * .8))], angle, h, out)


@egg
def Ice3(a):  # a warm sweater
    band(a, "#3E8CF0")
    band(a, "White", .1, .14, .03, 20, 1)
    band(a, "Red", .17, .3, .02)
    teeth(a, "White", .18, .24, 16, .035)
    band(a, "White", .33, .36, .03, 20, 1)
    band(a, "White", .76, .79, .03, 20, 1)
    band(a, "Red", .82, 1, .02)
    teeth(a, "White", .815, .2, 12, .035)
    for t in (0, 90, 180, 270):
        flake(a, "White", t, .56, .46)
        for h in (.45, .67):
            patch(a, "White", [(0, .11), (.09, 0), (0, -.11), (-.09, 0)], t + 45, h, .035)
    a.ball("White", .27, at(z=3.06), 2)


@egg
def Ice4(a):  # frozen in crystals
    band(a, "#2F6FD0")
    band(a, "#4C9BEE", .5, 1, .004)
    teeth(a, "#4C9BEE", .505, .34, 9, .02, False)
    for i in range(10):
        t = 36 * i
        a.crystal(("#BDEBFF", "#8FD8FF", "*C9F4FF")[i % 3], .25, 1.35 if i % 2 == 0 else .92, Matrix.Translation(surface(t, .1, -.02)) @ at(rz=t) @ at(rx=17), 5)
    for t, h, list_ in ((28, .74, [(0, 0, 0, 10, .15, .5), (.15, -.1, 28, 0, .1, .34)]), (-46, .66, [(0, 0, 0, 10, .13, .44), (-.13, -.06, -28, 4, .09, .3)]), (140, .72, [(0, 0, 0, 10, .15, .5)]), (-130, .74, [(0, 0, 0, 8, .14, .46)])):
        shards(a, ("*C9F4FF", "#BDEBFF"), t, h, list_)
    flake(a, "White", -6, .62, .3)


@egg
def Ice5(a):  # northern lights
    band(a, "#131B4E")
    band(a, "Snow", 0, .13, .03)
    teeth(a, "Snow", .125, .22, 11, .03)
    for mat, h, k, w in (("*5CFFB0", .38, .05, .085), ("*4FE3FF", .5, .055, .075), ("*A27BFF", .62, .045, .06)):
        line(a, mat, [(15 * i, h + k * math.sin(math.radians(60 * i + h * 700))) for i in range(25)], w, .035)
    for t, h, r in ((10, .75, .12), (-40, .78, .09), (60, .76, .1), (120, .76, .12), (180, .78, .1), (-100, .76, .11), (-20, .28, .08), (40, .27, .09), (150, .28, .09), (-130, .28, .08)):
        patch(a, "NeonWhite", star(4, r, r * .35), t, h, .03)
    for i in range(7):
        t = 360 / 7 * i
        a.crystal("*C9F4FF" if i % 2 else "#BDEBFF", .17, 1 if i == 0 else .72, Matrix.Translation(surface(t, .87, -.05)) @ at(rz=t) @ at(rx=15), 5)
    a.crystal("*FFFFFF", .2, .95, at(z=2.8), 6)


# ---------------------------------------------------------------- GOLDEN
@egg
def Golden1(a):  # honey
    band(a, "#F2A21E")
    n = 9
    for row, h in enumerate((.12, .255, .39, .525, .66)):
        w = radius(h) * math.sin(math.pi / n) * .9
        tile = [(w * x, .235 * y) for x, y in ((0, 1), (1, .5), (1, -.5), (0, -1), (-1, -.5), (-1, .5))]
        for i in range(n):
            patch(a, ("#FFC94A", "#FFD978", "#FFBE33")[(i * 2 + row) % 3], tile, 360 / n * (i + .5 * (row % 2)), h, .04)
    band(a, "#C96F12", .73, 1, .05, 18)
    for i in range(9):
        t, k = 40 * i, (.5, .22, .36)[i % 3]
        a.tube("#C96F12", [surface(t, .74, 0), surface(t, .74 - k * .2, .03), surface(t, .74 - k * .4, .03)], [.17, .13, .12], 6)
        a.ball("#C96F12", .15, Matrix.Translation(surface(t, .74 - k * .42, .03)), 1)


@egg
def Golden2(a):  # coins
    band(a, "Gold")
    band(a, "DeepGold", .46, .52, .02, 20, 1)
    disc = lambda r, n=12: [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    for i in range(6):
        for t, h, r in ((60 * i, .32, .4), (60 * i + 30, .68, .36)):
            patch(a, "#FFE07A", disc(r), t, h, .05)
            patch(a, "DeepGold", disc(r * .82), t, h, .065)
            patch(a, "#FFF0B0", star5(r * .6), t, h, .09)
    spot(a, "#FFE07A", 0, .99, .3, .03)


@egg
def Golden3(a):  # a pharaoh
    cuts = [0, .12, .22, .32, .42, .52, .62, .72, .82, .92, 1]
    for i, (low, high) in enumerate(zip(cuts, cuts[1:])):
        band(a, ("Gold", "#2A55D6")[i % 2], low, high, .012 * (i % 2 == 0))
    face = [(.6 * math.cos(math.radians(t)), .66 * math.sin(math.radians(t)) if t > 180 else .52 * math.sin(math.radians(t))) for t in range(0, 360, 24)]
    patch(a, "#FFE9C0", face, 0, .5, .05)
    for s in (1, -1):
        a.ball("White", .17, on(s * 14, .53, .03) @ at(s=(1.1, .7, .4)), 1)
        a.ball("Black", .1, on(s * 14, .53, .09) @ at(s=(1, 1, .4)), 1)
        line(a, "Black", [(s * 4, .565), (s * 14, .585), (s * 25, .555), (s * 31, .54)], .032, .075)
    line(a, "#8A3B2A", [(-7, .415), (0, .405), (7, .415)], .03, .07)
    a.lathe("#2A55D6", [(.11, 0), (.15, .4), (.07, .52)], 8, at(0, -.96, .62, rx=-6))
    patch(a, "NeonRed", [(0, .17), (.13, 0), (0, -.17), (-.13, 0)], 0, .73, .1)
    a.tube("Gold", [(0, -.72, 2.42), (0, -1.02, 2.66), (0, -.86, 2.92), (0, -1.08, 3.06)], [.1, .09, .1, .05], 6)
    a.ball("NeonRed", .06, at(0, -1.06, 3.1), 1)


@egg
def Golden4(a):  # the sun
    band(a, "#FFC02E")
    band(a, "#FF9A2B", 0, .22, .02)
    teeth(a, "#FF9A2B", .215, .3, 12, .02)
    disc = lambda r, n=14: [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    patch(a, "NeonGold", disc(.56), 0, .56, .05)
    for i in range(10):
        t = math.radians(36 * i)
        patch(a, "NeonOrange", [(.6 * math.cos(t - .2), .6 * math.sin(t - .2)), (.6 * math.cos(t + .2), .6 * math.sin(t + .2)), (.84 * math.cos(t), .84 * math.sin(t))], 0, .56, .045)
    for s in (1, -1):
        a.ball("#8A4A10", .075, on(s * 12, .6, .06) @ at(s=(1, 1.3, .6)), 1)
        spot(a, "#FF8A2B", s * 20, .515, .08, .06)
    line(a, "#8A4A10", [(-11, .52), (-4, .495), (4, .495), (11, .52)], .03, .075)
    with a.move(at(0, .42, 1.62)):
        for i in range(16):
            big = i % 2 == 0
            with a.move(at(ry=22.5 * i)):
                a.hull("NeonOrange" if big else "Gold", [(x, y, z) for x, z in ((-.24, .9), (.24, .9), (0, 2 if big else 1.66)) for y in ((-.07, .07) if z < 1 else (0,))])
        a.cyl("DeepGold", 1.24, .1, at(0, .05, 0, rx=90), 20)


@egg
def Golden5(a):  # the king of eggs
    band(a, "#6A35D9")
    band(a, "#8250F0", .5, 1, .004)
    band(a, "Gold", .1, .15, .035, 20, 1)
    band(a, "Gold", .47, .53, .035, 20, 1)
    teeth(a, "Gold", .525, .3, 10, .03)
    teeth(a, "Gold", .475, .3, 10, .03, False)
    for i in range(10):
        a.ball(("NeonRed", "NeonCyan", "NeonGreen", "NeonPink", "NeonWhite")[i % 5], .1, on(36 * i + 18, .5, .03) @ at(s=(1, 1, .6)), 1)
        patch(a, "NeonGold", star(4, .14, .05), 36 * i, .28, .03)
    crown(a, "Gold", .87, .72, .92, 5, "NeonRed")
    patch(a, "NeonGold", star5(.36), 0, .5, .09)
    for s in (1, -1):
        for k, (tip, low, wide) in enumerate((((2.5, 2.75), 1.75, .34), ((2.6, 2.1), 1.45, .3), ((2.3, 1.5), 1.18, .26))):
            a.slab(("#FFE07A", "Gold", "DeepGold")[k], [(s * .9, low), (s * 1.6, low + (tip[1] - low) * .5 + wide), (s * tip[0], tip[1]), (s * 1.75, low + (tip[1] - low) * .5 - wide * .5), (s * 1.0, low - wide * .8)], .13, at(0, .3 + .07 * k, 0), bevel=0)
