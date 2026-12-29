"""World scenery, flight objects, planets, capsules and UI icons.

solid: collision boxes for the server map: (x, y, z of the bottom centre, sx, sy, sz).
"""
import math
import random
import bpy  # noqa: must come before mathutils
from mathutils import Vector
from kit import at, rot, star

PROPS = {}


def prop(*solid):
    def wrap(fn):
        PROPS[fn.__name__] = (fn, solid)
        return fn
    return wrap


def cap(a, mat, under, r, h, z, seg=11, m=None, spots=None, seed=0):
    """Faceted mushroom cap like on the art reference: every facet has its own tint."""
    m = m or at(z=z)
    a.facets([mat, mat + "+", mat + "-", mat], [(r * .97, 0), (r, h * .16), (r * .9, h * .48), (r * .62, h * .8), (0, h)], seg, m, seed)
    a.facets([under, under + "-"], [(r * .2, -h * .12), (r * .95, 0), (r * .6, h * .12)], seg, m, seed)
    if spots:
        rnd = random.Random(seed)
        for i in range(7):
            t, u = 360 / 7 * i + rnd.uniform(-16, 16), rnd.uniform(.3, .74)
            zz = h * math.sqrt(max(0, 1 - u * u)) * .93
            q = r * rnd.uniform(.07, .13)
            a.lathe(spots, [(q, -q * .4), (q * .7, q * .34)], 7, m @ rot(z=t) @ at(r * u, 0, zz, ry=math.degrees(math.atan2(u * h, r * .85))), 1)


def stem(a, mat, r, h, bend=0, seg=8, foot=1.7):
    a.facets([mat, mat + "+", mat + "-"], [(r * foot, 0), (r * 1.15, h * .12), (r * .8, h * .5), (r * .95, h * .85), (r * 1.3, h)], seg, None, 5)


# ------------------------------------------------------------------ EARTH
@prop((0, 0, 0, 9, 9, 34))
def MushroomGiant(a):
    stem(a, "Stem", 4.2, 34, seg=9)
    for k, (x, y, r) in enumerate(((6, -2, 4), (-5, 3, 5), (1, 6, 3.4), (-2, -6, 3))):
        a.rock("Stem-" if k % 2 else "Stem", r, at(x, y, 0), k + 3, 1, .2, (1.2, 1, .7))
    cap(a, "CapOrange", "DeepPink", 24, 13, 31, 13, spots="CapLight+", seed=2)
    cap(a, "CapOrange", "DeepPink", 8, 5, 13, 9, at(9.5, -5, 14, ry=10), spots="CapLight+", seed=4)
    a.tube("Stem", [(3, -1.5, 8), (7, -3.6, 10), (9.4, -5, 15)], [1.8, 1.4, 1.2], 7, 1)


@prop((0, 0, 0, 8, 8, 40))
def MushroomPink(a):
    stem(a, "Stem", 3.6, 44, seg=9)
    a.rock("Stem", 5.4, at(-4, 2, 0), 4, 1, .2, (1.2, 1, .6))
    cap(a, "CapPink", "Violet", 19, 14, 40, 12, spots="Pink+", seed=5)
    cap(a, "CapPink", "Violet", 11, 6, 24, 10, at(-5, 2, 25, ry=-9), seed=8)


@prop((0, 0, 0, 6, 6, 30))
def MushroomFlat(a):
    stem(a, "DeepViolet", 2.8, 30, foot=2)
    cap(a, "CapPink", "Violet", 20, 5.5, 28, 12, spots="Pink", seed=5)
    cap(a, "CapPink", "Violet", 9, 3.6, 15, 9, at(5, 1, 14, ry=14))
    a.rock("Stem", 5.4, at(0, 0, .8), 4, 1, .2, (1.3, 1.2, .55))


@prop((0, 0, 0, 3, 3, 9))
def MushroomSmall(a):
    stem(a, "Cream", 1.1, 7.5)
    cap(a, "CapOrange", "DeepPink", 5.6, 4.2, 6.6, 9, spots="CapLight", seed=1)
    with a.move(4.4, -1.5, 0, s=.5):
        stem(a, "Cream", 1.1, 6)
        cap(a, "CapLight", "DeepPink", 5, 3.8, 5.4, 9)


@prop()
def GrassTuft(a):
    rnd = random.Random(4)
    for i in range(8):
        t, l = rnd.uniform(0, 360), rnd.uniform(1.2, 2.3)
        a.lathe(("Grass-", "Grass", "DeepGreen+")[i % 3], [(.22, 0), (.18, l * .5), (0, l)], 3, rot(z=t) @ at(rnd.uniform(.1, .9), 0, 0, ry=rnd.uniform(8, 34)), 1)


@prop()
def Flowers(a):
    rnd = random.Random(9)
    for i, m in enumerate(("Pink", "Yellow", "White", "CapOrange", "Violet+")):
        x, y, h = 1.7 * math.cos(i * 1.3), 1.7 * math.sin(i * 1.3), rnd.uniform(1, 1.8)
        a.cyl("Grass--", .11, h, at(x, y), 3)
        with a.move(x, y, h, rx=rnd.uniform(-20, 20), ry=rnd.uniform(-20, 20), rz=i * 30):
            a.slab(m, star(5, .95, .42), .16, rot(x=90), bevel=0)
            a.cone("Orange" if m == "Yellow" else "Yellow", .32, .3, at(z=.04), 5, 1)
    for i in range(4):
        a.cone("Grass-", .3, 1, at(rnd.uniform(-1.2, 1.2), rnd.uniform(-1.2, 1.2), 0, ry=rnd.uniform(-25, 25)), 3, 1)


@prop()
def Bush(a):
    for k, (x, y, r, m) in enumerate(((0, 0, 2.6, "DeepGreen+"), (2.4, .6, 1.9, "Grass-"), (-2.2, -.4, 2, "DeepGreen++"), (.4, -2, 1.7, "Grass--"))):
        a.lathe(m, [(r * .8, 0), (r, r * .5), (r * .74, r * 1.15), (0, r * 1.5)], 7, at(x, y, -.2, rz=k * 25), 1)
    for x, y, z in ((1.2, -2.4, 2), (-1.7, -2, 1.9), (2.9, -.9, 1.9), (.1, -1.1, 3.4)):
        a.ball("Pink", .4, at(x, y, z), 1, 1)


@prop((0, 0, 0, 2.4, 2.4, 14))
def Tree(a):
    a.facets(["Brown", "Brown-"], [(1.5, 0), (.9, 2.4), (.8, 9)], 6, None, 1)
    for k, (x, y, z, r) in enumerate(((0, 0, 7.4, 6), (3.6, 1, 6.6, 3.8), (-3.4, -1.2, 7, 4), (.4, 0, 12, 4.4))):
        a.facets(["Green", "Grass", "Green-", "Grass+"], [(r * .5, 0), (r, r * .42), (r * .92, r * .9), (r * .5, r * 1.35), (0, r * 1.5)], 8, at(x, y, z, rz=k * 20), k + 3, .07)


@prop((0, 0, 0, 10, 10, 6))
def RockBig(a):
    a.facets(["Rock", "Rock-", "Rock+"], [(6.6, -1), (7, 1.6), (5.2, 5), (2.4, 6.6), (0, 7)], 8, at(s=(1.15, 1, 1)), 11, .12)
    a.facets(["Rock-", "Rock"], [(3.4, -1), (3.6, 1), (2.2, 3), (0, 3.8)], 7, at(6.6, -3, 0), 12, .12)


@prop()
def RockSmall(a):
    a.facets(["Rock", "Rock-", "Rock+"], [(1.8, -.4), (1.9, .5), (1.2, 1.5), (0, 1.9)], 7, None, 21, .12)
    a.facets(["Rock-", "Rock"], [(1, -.3), (1.1, .3), (.6, .9), (0, 1.1)], 6, at(2.1, -.8, 0), 22, .12)


@prop()
def FloatingIsland(a):
    a.lathe("Stem", [(0, -26), (5, -19), (11, -9), (17, -2), (18, 0)], 9, at(), 1)
    a.lathe("Violet", [(18.4, -1), (18.6, .8), (16, 1.8)], 9, at(), 1)
    for x, y, s in ((-4, 2, .55), (7, -3, .4), (2, 9, .3)):
        with a.move(x, y, 1.6, s=s):
            stem(a, "DeepViolet", 3, 24)
            cap(a, "CapOrange", "DeepPink", 18, 10, 22, 10)


@prop((0, 0, 0, 13, 13, 9))
def DomeRib(a):
    """One white rib of the open dome over the plaza: the foot stands at the origin, the top hangs over the centre (-Y)."""
    n, R, H = 13, 100, 112
    path = []
    for i in range(n + 1):
        t = math.pi / 2 * i / n
        path.append((-R * (1 - math.cos(t)), H * math.sin(t)))
    with a.move(rz=90):
        for i in range(n):
            (x0, z0), (x1, z1) = path[i], path[i + 1]
            w0, w1 = 4.6 - 2.4 * i / n, 4.6 - 2.4 * (i + 1) / n
            d = math.atan2(z1 - z0, x1 - x0)
            nx, nz = math.sin(d), -math.cos(d)
            for mat, k0, k1, t in (("White", -1, 1, 3.2), ("Light", 1, 1.35, 1.9), ("NeonCyan", 1.35, 1.6, 1)):
                pts = [(x0 + nx * w0 * k0, z0 + nz * w0 * k0), (x0 + nx * w0 * k1, z0 + nz * w0 * k1), (x1 + nx * w1 * k1, z1 + nz * w1 * k1), (x1 + nx * w1 * k0, z1 + nz * w1 * k0)]
                a.hull(mat, [(x, y * t, z) for x, z in pts for y in (1, -1)])
            if i % 2 == 1:
                a.box("Blue", 9 - 4 * i / n, 7.6, 1.6, at(x0, 0, z0, ry=90 - math.degrees(d)), .2)
    a.lathe("Light", [(8.6, 0), (8.6, 2.4), (6.6, 3.6)], 8, rot(z=22.5), 1)
    a.lathe("Blue", [(6.8, 3.4), (6.2, 8), (5, 9.4)], 8, rot(z=22.5), 1)
    a.cyl("NeonCyan", 8.7, .5, at(z=1.4) @ rot(z=22.5), 8, angle=1)


@prop()
def DomeRing(a):
    """The ring at the top of the dome."""
    a.revolve("White", [(39, -2.4), (46, -2.4), (46, 2.4), (39, 2.4)], 32, None, 1)
    a.revolve("Blue", [(45.8, -1.2), (47.4, -1.2), (47.4, 1.2), (45.8, 1.2)], 32, None, 1)
    a.revolve("NeonCyan", [(39.6, -3.2), (43, -3.2), (43, -2.3), (39.6, -2.3)], 32, None, 1)
    for i, s_ in a.ring(16, 47.4):
        with s_:
            a.ball("NeonGold", .9, None, 1)


@prop((0, 0, 0, 26, 26, 14), (0, 0, 14, 12, 12, 64))
def ControlTower(a):
    a.cyl("Light", 15, 4, at(), 10, bevel=.8, angle=1)
    a.lathe("White", [(12, 4), (9, 14), (6, 20), (5.4, 56), (8, 62)], 10, at(), 1)
    for z in (24, 34, 44):
        a.cyl("NeonCyan", 6.1, 1, at(z=z), 10, angle=1)
    a.lathe("Navy", [(8, 62), (15, 67), (15.6, 69)], 10, at(), 1)
    a.lathe("Window", [(15, 69), (17, 76)], 10, at(), 1)
    a.lathe("White", [(18, 76), (18.6, 78), (12, 83), (5, 85)], 10, at(), 1)
    for i, s in a.ring(10, 16.2, 0, 69):
        with s:
            a.box("White", .9, .9, 7.4, at(ry=12), .1)
    a.cyl("Metal", .7, 24, at(z=85), 6)
    a.ball("NeonRed", 1.6, at(z=110), 1)
    a.torus("Sky", 7, .7, at(z=93), 18, 6)
    a.torus("Sky", 4.5, .6, at(z=99), 18, 6)
    for i, s in a.ring(4, 10.5, 45):
        with s:
            a.slab("Light", [(-1, 4), (6, 4), (2, 16), (-3, 24)], 2.4, bevel=.2)
    a.box("Navy", 7, 2, 9, at(0, -11.8, 4), .3)
    a.box("NeonCyan", 5, 2.2, .5, at(0, -11.9, 13.4), 0)


@prop((-19, 0, 0, 4, 40, 20), (19, 0, 0, 4, 40, 20), (0, 19, 0, 40, 3, 22), (0, 0, 20, 34, 40, 4))
def Hangar(a):
    pts = [(21, 0), (21, 13), (16, 20), (7, 24), (-7, 24), (-16, 20), (-21, 13), (-21, 0)]
    inn = [(-17.5, 0), (-17.5, 12), (-13, 17.5), (-5, 20.5), (5, 20.5), (13, 17.5), (17.5, 12), (17.5, 0)]
    a.slab("White", pts + inn, 40, bevel=.0, angle=1)
    for y in (-20, -7, 6, 19):
        o = [(x * 1.04, z * 1.03 if z else 0) for x, z in pts]
        a.slab("Blue", o + [(x * 1.12, z * 1.1 if z else 0) for x, z in inn], 2.2, at(0, y, 0), bevel=0, angle=1)
    a.slab("Navy", [(x, z) for x, z in pts], 1, at(0, 20, 0), bevel=0, angle=1)
    a.slab("NeonCyan", [(x * 1.0, z * 1.0) for x, z in reversed(inn)] + [(x * .97, z * .975 if z else 0) for x, z in inn], .8, at(0, -20.4, 0), bevel=0, angle=1)
    for sx in (1, -1):
        for y in (-11, 0, 11):
            a.box("Window", .8, 6, 4, at(21 * sx, y, 6), .2)
    a.box("Yellow", 30, 1.4, .3, at(0, -21.4, 0), 0)


def tank(a, main, trim):
    a.lathe(main, [(1.4, 1.4), (2.8, 2.4), (3.1, 4), (3.1, 9.4), (2.7, 11.4), (1.4, 12.8), (0, 13.2)], 14)
    for z in (4.2, 8.8):
        a.cyl(trim, 3.22, .9, at(z=z), 14, bevel=.12)
    for i, s in a.ring(4, 2.5, 45):
        with s:
            a.box("Dark", .7, .7, 4, bevel=.05)
    a.cyl("Metal", .8, .8, at(z=12.8), 8)
    a.tube("Metal", [(2.8, 0, 10), (4, 0, 10), (4, 0, .4)], .36, 6)
    a.slab(trim, star(4, 1.1, .4), .3, at(0, -3.1, 6.9), bevel=0)


def shop_base(a, main, accent, neon):
    a.box("Light", 31, 25, 1.4, bevel=.3)
    a.box(accent, 29, 23, 2, bevel=.3)
    a.lathe(main, [(11.6, 2), (12.4, 4), (12.4, 11.4), (11.4, 13.6)], 8, rot(z=22.5), 1)
    a.cyl(accent + "-", 12.7, 1.6, at(z=2) @ rot(z=22.5), 8, angle=1)
    a.facets([accent, accent + "+", accent, accent + "-"], [(15, 13.2), (15.4, 14.8), (11, 17.4), (5.6, 18.6)], 16, None, 3)
    a.cyl(neon, 14.9, .6, at(z=13) @ rot(z=11.25), 16, angle=1)
    # counter with a striped awning
    a.box("Navy", 12, 2, 8, at(0, -11, 2), .3)
    a.box("Window", 10, 2.4, 4.6, at(0, -11, 5), .2)
    a.box(accent, 14, 5, 3.2, at(0, -13.6, 1.6), .4)
    a.box("White", 15, 5.8, .8, at(0, -13.6, 4.7), .2)
    for i in range(9):
        a.hull("White" if i % 2 else accent, [(-9 + 2 * i + dx, y, z + dz) for dx in (0, 2) for y, z in ((-10.6, 13.2), (-18.4, 10)) for dz in (0, .5)])
        a.lathe("White" if i % 2 else accent, [(0, -1), (1, 0)], 8, at(-8 + 2 * i, -18.35, 10.1, s=(1, .16, 1)), 1)
    for k in (1, -1):
        a.cyl("White", .5, 9, at(8.4 * k, -17.6, 1), 8)
        a.box("White", 1.4, 1.4, 1, at(8.4 * k, -17.6, .6), .1)
        a.box("Window", .6, 6, 4.4, at(12 * k, 0, 6), .2)
        a.box("White", .5, 7, .6, at(12.1 * k, 0, 5.4), .1)


@prop((0, 1, 0, 24, 22, 16), (0, -13, 0, 13, 5, 6))
def ShopRockets(a):
    shop_base(a, "White", "Red", "NeonOrange")
    with a.move(0, 0, 18, s=.95):
        a.lathe("White", [(1.7, 1.6), (2.6, 3.2), (3.15, 6), (3.1, 8.6), (2.55, 11.2), (1.95, 12.8)], 12)
        a.lathe("Red", [(2.02, 12.7), (1.2, 14.6), (0, 16.4)], 12)
        a.ball("Window", 1.3, at(0, -2.6, 8.4, s=(1, .5, 1)), 1)
        for i, s in a.ring(3, 0, 30):
            with s:
                a.slab("Red", [(2.4, 5.4), (4.4, 3), (4.7, -.6), (3, 1.4), (2.1, 2)], .8)


@prop((0, 1, 0, 24, 22, 16), (0, -13, 0, 13, 5, 6))
def ShopUpgrades(a):
    shop_base(a, "Light", "Blue", "NeonCyan")
    with a.move(0, 0, 26, rx=90):
        gear(a, "Yellow", "Dark", 7, 2.4)


@prop((0, 1, 0, 24, 22, 16), (0, -13, 0, 13, 5, 6))
def ShopPets(a):
    shop_base(a, "Cream", "Violet", "NeonPink")
    with a.move(0, 0, 18):
        for sx, sy, r in ((0, 0, 4),):
            a.ball("Violet", r, at(0, 0, 4.6, s=(1.15, .7, .95)), 2)
        for x, z, r in ((-5, 8.6, 1.9), (-1.9, 10.6, 2), (1.9, 10.6, 2), (5, 8.6, 1.9)):
            a.ball("Violet", r, at(x, 0, z, s=(.85, .7, 1.15)), 2)


def gear(a, mat, hub, r, t):
    pts = []
    n = 8
    for i in range(n):
        for d, k in ((-.32, .8), (-.2, 1), (.2, 1), (.32, .8)):
            t0 = 2 * math.pi * (i + d) / n
            pts.append((r * k * math.cos(t0), r * k * math.sin(t0)))
    a.slab(mat, pts, t, at(rx=-90), bevel=t * .12)
    a.cyl(hub, r * .4, t * 1.15, at(z=-t * .575), 12)
    a.cyl("NeonCyan", r * .2, t * 1.3, at(z=-t * .65), 10)


def kiosk(a, main):
    a.box("Dark", 6.4, 5.4, .9, bevel=.25)
    a.box(main, 5.6, 4.6, 1.2, bevel=.2)
    a.slab("White", [(-1.8, 1), (2, 1), (2, 5.4), (-.2, 6.4), (-1.8, 4)], 4.6, at(rz=90), bevel=.25)
    for k in (1, -1):
        a.slab(main, [(-2.1, 1), (2.2, 1), (2.2, 5.6), (-.2, 6.8), (-2.1, 4.2)], .6, at(2.5 * k, 0, 0, rz=90), bevel=.12)
    with a.move(0, -1.02, 5.12, rx=36.5):
        a.box("Navy", 4.1, 2.8, .3, None, .1)
        a.box("NeonCyan", 3.6, 2.2, .14, at(z=.24), 0)
        a.box("White", 2, .3, .06, at(0, .5, .37), 0)
        a.box("White", 2.8, .3, .06, at(0, -.1, .37), 0)
    a.box("Dark", 4, .6, 1.4, at(0, -2, 2), .15)
    for x, m in ((-1.2, "NeonGreen"), (0, "NeonGold"), (1.2, "NeonRed")):
        a.cyl(m, .42, .3, at(x, -2.2, 2.7, rx=90), 10)
    a.cyl("Metal", .5, 2.4, at(0, 1, 5.6), 8)
    a.cyl(main, 1.6, .5, at(0, 1, 7.9), 12, bevel=.1)
    a.cyl("NeonCyan", 1.3, .16, at(0, 1, 8.36), 12)


@prop((0, 0, 0, 6, 5, 7))
def Terminal(a):
    kiosk(a, "Violet")
    with a.move(0, 1, 11.4, rx=90):
        a.torus("White", 1.5, .3, at(-1, 0, 0), 14, 6)
        a.torus("White", 1.5, .3, at(1, 0, 0), 14, 6)


@prop((0, 0, 0, 6, 5, 7))
def TerminalRockets(a):
    kiosk(a, "Red")
    with a.move(0, 1, 8.6, s=.34):
        a.lathe("White", [(1.75, 1.7), (2.7, 3.4), (3.3, 6.2), (3.3, 8.6), (2.8, 11.2), (2.1, 13)], 14)
        a.lathe("Red", [(2.24, 12.9), (1.95, 14.2), (1.15, 16), (0, 17.4)], 14)
        a.ball("Window", 1.5, at(0, -2.7, 8.6, s=(1, .5, 1)), 2)
        for i, s in a.ring(3, 0, 30):
            with s:
                a.slab("Red", [(2.5, 6), (4.5, 3.6), (5, 0), (4, .1), (3.2, 1.6), (2.1, 2.1)], 1)


@prop((0, 0, 0, 6, 5, 7))
def TerminalUpgrades(a):
    kiosk(a, "Blue")
    with a.move(0, 1.5, 11.8, rx=90):
        gear(a, "Yellow", "Dark", 2.9, 1.1)


@prop((0, 0, 0, 6, 5, 7))
def TerminalBase(a):
    kiosk(a, "Green")
    with a.move(0, 1, 9):
        a.box("White", 3.4, 2.4, 2.4, None, .12)
        a.slab("Red", [(-2.4, 2.2), (2.4, 2.2), (0, 4.6)], 3, bevel=.12)
        a.box("Blue", 1, .4, 1.6, at(0, -1.2, 0), .05)


@prop((0, 0, 0, 25, 25, 2.2), (0, 0, 0, 33, 14, 2.2), (0, 0, 0, 14, 33, 2.2), (0, 0, 0, 37, 9, 1.5), (0, 0, 0, 9, 37, 1.5), (0, 0, 0, 40, 9, .8), (0, 0, 0, 9, 40, .8))
def LaunchPad(a):
    """Studded platform with a flame pit, steps on four sides."""
    turn = rot(z=22.5)
    a.cyl("Dark", 18, 1.5, turn, 8, bevel=.3, angle=1)
    a.cyl("Metal", 16.8, 2.2, turn, 8, bevel=.35, angle=1)
    a.cyl("Dark-", 8.6, 2.32, None, 20, angle=1)
    a.revolve("NeonCyan", [(8.6, 1.9), (9.2, 1.9), (9.2, 2.42), (8.6, 2.42)], 24, None, 1)
    for i in range(16):
        a.wedge("Yellow" if i % 2 else "Black", 9.6, 11.2, i * 22.5, i * 22.5 + 22.5, 2, 2.34)
    for x in range(-5, 6):
        for y in range(-5, 6):
            px, py = x * 2.8, y * 2.8
            if 12.2 < math.hypot(px, py) < 15.6 and max(abs(px), abs(py)) < 15 and abs(px) + abs(py) < 20.6:
                a.cyl("Metal+", .72, .4, at(px, py, 2.1), 8)
    for i, s in a.ring(4, 0, 0):
        with s:
            a.box("Light", 3, 9, .8, at(18.4), .1)
            a.box("Light", 2.6, 9, 1.5, at(17), .1)
            a.box("Yellow", .5, 9, .1, at(19.6, 0, .78), 0)
    for i, s in a.ring(4, 16.4, 45):
        with s:
            a.box("Dark", 3.2, 3.2, 3, bevel=.3)
            a.box("Yellow", 3.4, 3.4, .7, at(z=1.6), .1)
            a.cyl("NeonOrange", .9, 1, at(z=3), 8, .7)
    for i, s in a.ring(4, 6.6, 45):
        with s:
            a.slab("Orange", [(-1.6, 2.2), (1.4, 2.2), (1, 4.2), (-.6, 5)], 1.4, bevel=.12)


@prop((0, 0, 0, 10, 10, 46))
def Gantry(a):
    """Service tower; the arms reach out along +X."""
    a.box("Dark", 12, 12, 1.6, bevel=.3)
    for x in (-4, 4):
        for y in (-4, 4):
            a.box("Red", 1.1, 1.1, 43, at(x, y, 1), .12)
    for k in range(6):
        z = 1.6 + k * 7
        for sx, sy, w, d in ((0, 4, 8, .6), (0, -4, 8, .6), (4, 0, .6, 8), (-4, 0, .6, 8)):
            a.box("White", w, d, .7, at(sx, sy, z + 6), 0)
        for y in (4, -4):
            a.tube("White", [(-4, y, z), (4, y, z + 6.4)], .3, 4, 1)
        for x in (4, -4):
            a.tube("White", [(x, 4, z), (x, -4, z + 6.4)], .3, 4, 1)
    for z in (15, 29, 43.4):
        a.box("Metal", 10.4, 10.4, .8, at(z=z), .1)
        for sx, sy, w, d in ((0, 5, 10.4, .3), (0, -5, 10.4, .3), (-5, 0, .3, 10.4)):
            a.box("Yellow", w, d, .4, at(sx, sy, z + 3), 0)
            a.box("Yellow", .4, .4, 3, at(sx + (w > d) * 4.8, sy + (d > w) * 4.8, z + .4), 0)
    for z, l in ((16, 8.5), (30, 7.5)):
        a.box("Light", l, 2.6, .8, at(4.6 + l / 2, 0, z), .1)
        for y in (1.2, -1.2):
            a.box("Yellow", l, .3, .4, at(4.6 + l / 2, y, z + 2.6), 0)
        a.box("Orange", 1.6, 3.6, 3, at(4.8 + l, 0, z - .6), .25)
    a.tube("Dark", [(4, 3, 40), (8, 3, 33), (11, 1.6, 31.6)], .42, 6)
    a.tube("Dark", [(4, -3, 26), (8, -3, 20), (12, -1.6, 17.8)], .42, 6)
    a.box("Red", 15, 1.6, 1.6, at(4.5, 0, 45), .15)
    a.cyl("Dark", .2, 4, at(11, 0, 41.2), 5)
    a.box("Yellow", 1.4, 1.4, 1.2, at(11, 0, 40), .15)
    a.cyl("Metal", .3, 6, at(-3.4, 0, 44), 6)
    a.ball("NeonRed", 1, at(-3.4, 0, 50.6), 1)


@prop((0, 0, 0, 8, 8, 10))
def Dish(a):
    a.cyl("Light", 4.6, 2, at(), 8, bevel=.3, angle=1)
    a.lathe("White", [(2.4, 2), (1.3, 6), (1.3, 9)], 8, at(), 1)
    with a.move(0, 0, 10.5, rx=42):
        a.lathe("White", [(1, 0), (5, 1.2), (8, 3.8), (7.6, 4), (4.8, 1.8), (0, .8)], 14, at(), 1)
        a.torus("Blue", 7.9, .35, at(z=3.9), 14, 5)
        a.cyl("Metal", .25, 6, at(z=.6), 6)
        a.ball("NeonRed", .8, at(z=6.8), 1)


@prop((0, 0, 0, 1.6, 1.6, 16))
def Lamp(a):
    a.cyl("Dark", 1.5, .9, at(), 8, bevel=.15, angle=1)
    a.lathe("White", [(.7, .9), (.42, 8), (.42, 14)], 8)
    a.torus("White", 1.9, .32, at(1.9, 0, 14, rx=90), 14, 6, arc=180)
    a.box("White", 2.6, 1.6, .5, at(3.9, 0, 13.4), .1)
    a.box("NeonCyan", 2.2, 1.2, .3, at(3.9, 0, 13.2), 0)


@prop((0, 0, 0, 4, 4, 4))
def Crate(a):
    a.box("Light", 4, 4, 3.8, at(z=.1), .2)
    for z in (0, 3.3):
        a.box("Blue", 4.3, 4.3, .7, at(z=z), .1)
    a.box("White", 2, 4.16, 1.6, at(z=1.2), .05)


@prop((0, 0, 0, 6, 6, 13))
def FuelTank(a):
    tank(a, "Orange", "White")


@prop((0, 0, 0, 6, 6, 13))
def FuelTankGrey(a):
    tank(a, "Metal", "Yellow")


@prop((0, 0, 0, 7, 5, 4))
def Tyres(a):
    """Two stacks of tyres and a pair of barrels."""
    for x, y, n in ((-1.8, 0, 3), (1.9, .5, 2)):
        for k in range(n):
            a.torus("Black" if k % 2 else "Dark", 1.25, .62, at(x + k * .1, y, .6 + 1.15 * k), 12, 6, 1)
    a.torus("Black", 1.25, .62, at(.3, -2.4, 1.2, rx=62), 12, 6, 1)


@prop((0, 0, 0, 5, 3, 4))
def Barrels(a):
    for x, y, m in ((-1.5, 0, "Red"), (1.5, .3, "Blue"), (0, -2.3, "Yellow")):
        with a.move(x, y):
            a.cyl(m, 1.3, 3.6, None, 10, bevel=.15, angle=1)
            for z in (.9, 2.3):
                a.cyl("White", 1.38, .35, at(z=z), 10, angle=1)
            a.cyl("Dark", 1, .2, at(z=3.5), 10, angle=1)


@prop((0, 0, 0, 9, 6, 8))
def Crates(a):
    for x, y, z, r, m in ((-2.2, 0, 0, 4, "Orange"), (2.4, .4, 8, 4, "Blue"), (-1.6, .2, -6, 3.4, "Yellow")):
        zz = 4.05 if m == "Yellow" else 0
        with a.move(x, y, zz, rz=z):
            a.box(m, r, r, r, None, .15)
            for k in (1, -1):
                a.box("White", r + .24, .6, r * .16, at(0, k * (r / 2 - .2), r * .42), 0)
                a.box("White", .6, r + .24, r * .16, at(k * (r / 2 - .2), 0, r * .42), 0)
            for i, s in a.ring(4, r / 2 * 1.414 - .3, 45):
                with s:
                    a.box("Dark", .7, .7, r + .1, rot(z=45), 0)


@prop((0, 0, 0, 24, 3, 19))
def Board(a):
    a.box("Dark", 26, 3.4, 1.4, bevel=.3)
    for sx in (1, -1):
        a.box("White", 1.8, 1.8, 18.5, at(12 * sx, 0, 1), .3)
        a.ball("NeonGold", 1.1, at(12 * sx, 0, 20.4), 1)
    a.box("Navy", 23, 1.2, 14.4, at(0, 0, 3.6), .3)
    a.box("Blue", 24.6, 1.6, 1.6, at(0, 0, 17.6), .3)
    a.box("NeonCyan", 23, 1.4, .3, at(0, 0, 3.2), 0)


@prop((-9.4, 0, 0, 3, 4, 20), (9.4, 0, 0, 3, 4, 20))
def PortalGate(a):
    a.box("Dark", 26, 8, 1.4, bevel=.4)
    a.torus("White", 10, 1.5, at(z=11.6, rx=90), 20, 6, 1)
    a.torus("NeonViolet", 8.4, .4, at(z=11.6, rx=90), 24, 6)
    for i in range(8):
        with a.move(at(z=11.6) @ rot(y=45 * i) @ at(z=11.4)):
            a.crystal("NeonPink" if i % 2 else "Violet", .8, 2.6, seg=5)


@prop()
def PinkCruiser(a):
    """Parked cruiser hovering over the port (art reference)."""
    with a.move(rx=90):
        a.lathe("White", [(3.4, -30), (6.4, -20), (8.8, -4), (8.4, 10), (5, 24), (0, 33)], 9, at(s=(1, .8, 1)), 1)
        a.lathe("Pink", [(5.6, -24), (7.2, -17), (9.4, -4), (9, 9), (7.2, 17)], 9, at(0, 1.2, 0, s=(1, .72, 1)), 1)
        a.cyl("Dark", 4.4, 5, at(z=-34), 9, 3.2, angle=1)
        a.cyl("NeonCyan", 3.2, .6, at(z=-34.4), 9)
        a.ball("Black", 4.2, at(0, 4.6, 14, s=(.9, .6, 1.8)), 1, 1)
    for sx in (1, -1):
        a.slab("DeepPink", [(sx * 7, 0), (sx * 21, -2), (sx * 23, -1), (sx * 21, .6), (sx * 7, 3)], 11, at(0, 10, 0), bevel=.2)
        a.cyl("White", 2.4, 14, at(22 * sx, 17, -.6, rx=90), 8, angle=1)
        a.cyl("NeonCyan", 1.8, .4, at(22 * sx, 17.4, -.6, rx=90), 8)
    a.slab("DeepPink", [(8, 4), (25, 5), (30, 16), (23, 16)], 1.4, at(rz=90))


@prop((0, 0, 0, 8, 3, 3))
def Bench(a):
    a.box("White", 8, 2.4, .6, at(z=1.7), .15)
    a.box("White", 8, .5, 2, at(0, 1.2, 2.2, rx=-10), .12)
    for x in (-3, 3):
        a.box("Navy", .8, 2, 1.8, at(x), .1)
    a.box("NeonCyan", 7.6, .2, .16, at(0, -1.2, 1.75), 0)


@prop((0, 0, 0, 7, 7, 2.4))
def Planter(a):
    a.cyl("White", 4, 2.2, at(), 8, 4.4, bevel=.3, angle=1)
    a.cyl("Stem", 3.8, .3, at(z=2), 8, angle=1)
    a.torus("NeonCyan", 4.15, .16, at(z=1.1), 8, 4, 1)
    with a.move(-.6, .3, 2.1, s=.55):
        stem(a, "Cream", 1.1, 7)
        cap(a, "CapPink", "Violet", 5.4, 4, 6, 9)
    with a.move(2, -1.2, 2.1, s=.3):
        stem(a, "Cream", 1.1, 6)
        cap(a, "CapOrange", "DeepPink", 5, 4, 5, 9)


@prop((0, 0, 0, 14, 14, 3))
def HoloGlobe(a):
    a.cyl("Dark", 8, 1.4, at(), 12, bevel=.3, angle=1)
    a.lathe("White", [(6.4, 1.4), (4, 2.6), (3.4, 4)], 12, at(), 1)
    a.cyl("NeonCyan", 3, .3, at(z=4), 12)
    a.ball("Glass", 7, at(z=14), 2, 1)
    a.torus("NeonCyan", 9.6, .22, at(z=14, rx=22), 30, 5)
    a.torus("NeonViolet", 11, .2, at(z=14, rx=-18, ry=20), 30, 5)
    a.ball("NeonGold", 1, at(9, 0, 14.4), 1)


@prop((0, 0, 0, 12, 1.2, 4))
def Fence(a):
    for x in (-5.6, 5.6):
        a.box("White", .9, .9, 4, at(x), .15)
        a.box("NeonCyan", .5, .5, .4, at(x, 0, 4), 0)
    for z in (1.2, 2.8):
        a.box("Blue", 10.6, .4, .5, at(0, 0, z), .08)


@prop()
def BaseFloor(a):
    """Site of a personal base, 96 x 96. The rocket stands at y = -6, players appear at y = 36 and look along -Y."""
    c = 48
    edge = [(-c + 10, -c), (c - 10, -c), (c, -c + 10), (c, c - 10), (c - 10, c), (-c + 10, c), (-c, c - 10), (-c, -c + 10)]
    k = .955
    a.plate("Blue", edge, -5, .34)
    a.plate("NeonCyan", [(x * 1.006, y * 1.006) for x, y in edge], -1.2, -.6)
    rnd = random.Random(2)
    size = 9.17
    lim = c * k
    for i in range(-5, 5):
        for j in range(-5, 5):
            x0, x1, y0, y1 = i * size, i * size + size, j * size, j * size + size
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            mat = rnd.choice(("Light", "Light+", "Light", "Light-"))
            pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
            if i in (-5, 4) and j in (-5, 4):
                fx, fy = (x0 if i < 0 else x1), (y0 if j < 0 else y1)
                pts = [p for p in pts if p != (fx, fy)]
                pts = [pts[0], pts[1], pts[2]]
            a.plate(mat, pts, -.4, .5)
    # yellow way from the player to the rocket
    a.box("Yellow", 13, 25, .62, at(0, 24.4), 0)
    for y in (16, 23, 30):
        a.plate("White", [(-4.4, y + 2.4), (0, y - 1.8), (4.4, y + 2.4), (4.4, y + 4.4), (0, y + .2), (-4.4, y + 4.4)], .3, .7)
    a.cyl("Blue", 7.4, .74, at(0, 36), 24, angle=1)
    a.cyl("White", 6.4, .8, at(0, 36), 24, angle=1)
    a.plate("Blue", [(x, y + 36) for x, y in star(5, 4.6, 2)], .3, .88)
    # danger zone around the pad
    for i in range(28):
        a.wedge("Yellow" if i % 2 else "Black", 21.6, 24, i * 360 / 28, (i + 1) * 360 / 28, 0, .66, at(0, -6))
    a.cyl("Grey", 21.8, .6, at(0, -6), 28, angle=1)
    # way out to the plaza
    a.box("Yellow", 13, 17, .6, at(0, -38.6), 0)
    for y in (-34, -41):
        a.plate("White", [(-4.4, y + 2), (0, y - 2.2), (4.4, y + 2), (4.4, y + 4), (0, y - .2), (-4.4, y + 4)], .3, .68)


@prop()
def RoadTile(a):
    """Sixteen studs of the road between the plaza and a base."""
    a.box("Blue", 18, 16, 1.4, at(z=-1), 0)
    for i in range(4):
        for j, x in enumerate((-5.4, 0, 5.4)):
            a.box(("White", "Light+", "Sky+")[(i + j) % 3], 5, 3.6, .5, at(x, -6 + 4 * i), 0)
    for x in (-8.5, 8.5):
        a.box("NeonCyan", .5, 16, .6, at(x), 0)


@prop()
def GuideArrow(a):
    a.slab("NeonGold", [(-1.4, 7), (1.4, 7), (1.4, 3.4), (3.4, 3.4), (0, 0), (-3.4, 3.4), (-1.4, 3.4)], 1.3, bevel=0)
    a.slab("White", [(-1.9, 7.5), (1.9, 7.5), (1.9, 3.9), (4.5, 3.9), (0, -.7), (-4.5, 3.9), (-1.9, 3.9)], .8, bevel=0)


@prop((0, 0, 0, 16, 16, 40))
def Lighthouse(a):
    a.rock("Rock", 17, at(z=-1), 3, 1, .16, (1.2, 1.1, .5))
    a.rock("Rock-", 11, at(11, -5, -2), 8, 1, .2, (1.1, 1, .5))
    for k in range(5):
        r0, r1 = 7 - k * .7, 6.3 - k * .7
        a.lathe("White" if k % 2 else "Red", [(r0, 6 + k * 7), (r1, 13 + k * 7)], 12, None, 1)
    a.cyl("Dark", 5.2, 1.4, at(z=41), 12, bevel=.2, angle=1)
    a.cyl("NeonGold", 2.6, 5, at(z=42.4), 8, angle=1)
    a.cyl("Glass", 3.4, 5, at(z=42.4), 12, angle=1)
    a.cone("Red", 5, 5, at(z=47.4), 12, 1)
    a.box("Brown", 3, 1, 5.4, at(0, -6.6, 6), .1)


@prop()
def SailBoat(a):
    for sign, mat in ((1, "Orange"),):
        a.hull(mat, [(0, -9, 3.4), (-3.4, -2, 3.2), (3.4, -2, 3.2), (-3, 6, 3), (3, 6, 3), (0, -6, -.4), (-1.6, 0, -.8), (1.6, 0, -.8), (-1.6, 5, -.6), (1.6, 5, -.6)])
    a.hull("White", [(0, -9.4, 3.9), (-3.7, -2, 3.7), (3.7, -2, 3.7), (-3.3, 6.2, 3.5), (3.3, 6.2, 3.5), (0, -9.4, 3.3), (-3.7, -2, 3.1), (3.7, -2, 3.1), (-3.3, 6.2, 2.9), (3.3, 6.2, 2.9)])
    a.cyl("Brown", .3, 18, at(0, -.6, 3), 6)
    a.slab("White", [(-.6, 5), (-6.6, 5.6), (-.6, 20)], .3, at(0, -.4, 0, rz=-70), bevel=0)
    a.slab("Sky", [(.6, 5.6), (6, 6), (.6, 18)], .3, at(0, -.8, 0, rz=-70), bevel=0)


# ------------------------------------------------------------------ MOON
@prop((0, 0, 0, 25, 25, 12))
def MoonDome(a):
    a.cyl("Light", 15, 2, at(), 12, bevel=.4, angle=1)
    a.lathe("White", [(14, 2), (13.4, 7), (10.6, 11), (6, 13.4), (0, 14.4)], 12, at(), 1)
    a.cyl("Blue", 14.2, 1, at(z=3.4), 12, angle=1)
    a.box("White", 7, 6, 7.4, at(0, -14, 0), .6)
    a.box("Navy", 4.6, .6, 5.6, at(0, -17, .4), .2)
    a.box("NeonGreen", 3, .7, .4, at(0, -17, 6.3), 0)
    for i in range(6):
        with a.move(rot(z=30 + 60 * i)):
            a.ball("Window", 2, at(11.4, 0, 8, s=(.6, 1, 1)), 1)
    a.cyl("Metal", .3, 6, at(3, 3, 13), 6)
    a.ball("NeonRed", .7, at(3, 3, 19.4), 1)


@prop((0, 0, 0, 10, 10, 13))
def Lander(a):
    a.lathe("Gold", [(4, 4), (5, 5), (5, 7.6), (4, 8.4)], 8, at(), 1)
    a.lathe("Light", [(3.4, 8.2), (4, 9.6), (3.6, 12.6), (2, 14)], 8, at(), 1)
    a.box("Navy", 2.2, .5, 1.6, at(0, -3.6, 10.4), .1)
    for i, s in a.ring(4, 0, 45):
        with s:
            a.tube("Metal", [(4, 0, 6.4), (7.6, 0, .5)], .3, 6)
            a.tube("Metal", [(3.4, 0, 4), (6.4, 0, 2.4)], .2, 6)
            a.cyl("Gold", 1.4, .4, at(7.8), 8)
    a.lathe("Dark", [(1.8, 1.8), (1, 4)], 10)
    a.cyl("Metal", .16, 3, at(1, 0, 13.6), 5)
    a.lathe("White", [(.3, 0), (1.5, .8)], 8, at(1, 0, 16.4, rx=35))


@prop((0, 0, 0, 7, 10, 5))
def Rover(a):
    a.box("White", 5.4, 9, 1.4, at(z=2.2), .3)
    a.box("Orange", 5.6, 2, 1.5, at(0, 3, 2.2), .2)
    a.box("Navy", 3.8, 3, 2, at(0, -1.6, 3.4), .4)
    for sx in (1, -1):
        for y in (-3.4, 0, 3.4):
            a.cyl("Dark", 1.5, 1.2, at(sx * 2.8, y, 1.5, ry=sx * 90), 10, bevel=.2)
            a.cyl("Yellow", .7, 1.3, at(sx * 2.8, y, 1.5, ry=sx * 90), 8)
    a.cyl("Metal", .16, 3.4, at(1.8, 3.4, 3.4), 6)
    a.lathe("White", [(.3, 0), (1.6, .9)], 8, at(1.8, 3.4, 6.6, rx=40))


@prop((0, 0, 0, 3, 3, 8))
def SolarPanel(a):
    a.cyl("Light", 2, .8, at(), 8, angle=1)
    a.cyl("White", .5, 8, at(), 8)
    with a.move(0, 0, 8, rx=38):
        a.box("White", 15, 7.4, .4, bevel=.1)
        for x in (-4.9, 0, 4.9):
            for y in (-1.7, 1.7):
                a.box("DeepBlue", 4.4, 3.1, .2, at(x, y, .32), 0)


@prop()
def CraterRim(a):
    rnd = random.Random(8)
    n = 18
    a.cyl("MoonDark", 12.4, .35, at(z=-.05), n, angle=1)
    a.revolve("Moon", [(12, 0), (15, 3.2), (17.4, 3.6), (22, .6), (24, 0)], n, angle=1)
    for i in range(9):
        a.rock("Moon", rnd.uniform(1, 2.6), rot(z=40 * i + rnd.uniform(0, 20)) @ at(rnd.uniform(15, 19), 0, 2.4), i, 1, .2)


@prop((0, 0, 0, 13, 13, 14))
def MoonRock(a):
    a.rock("Moon", 9, at(z=2), 31, 2, .13, (1, .9, 1.35))
    a.rock("MoonDark", 5, at(8, -3, .8), 32, 1, .2)
    a.rock("Moon", 3, at(-8, 4, .5), 33, 1, .2)


@prop()
def MoonFlag(a):
    a.cyl("Metal", .2, 12, at(), 6)
    a.box("Blue", 6, .2, 3.8, at(3.1, 0, 8), .05)
    star = [((1.3 if i % 2 == 0 else .55) * math.sin(math.pi * i / 5), (1.3 if i % 2 == 0 else .55) * math.cos(math.pi * i / 5)) for i in range(10)]
    a.slab("Yellow", star, .34, at(3.1, 0, 9.9), bevel=0)


# ------------------------------------------------------------------ MARS
def mesa(a, r, h, seed, mats=("MarsDark", "Mars", "MarsLight", "Mars")):
    rnd = random.Random(seed)
    n = 11
    ang = [rnd.uniform(.82, 1.12) for _ in range(n)]
    z = 0
    layers = [(1.25, .22), (1.02, .3), (.92, .16), (.98, .32)]
    for (k, dh), m in zip(layers, mats):
        zz = z + dh * h
        pts = []
        for i in range(n):
            t = 2 * math.pi * i / n
            q = r * k * ang[i] * rnd.uniform(.95, 1.05)
            pts.append((q * math.cos(t), q * math.sin(t), z))
            q *= .9
            pts.append((q * math.cos(t), q * math.sin(t), zz + rnd.uniform(-.03, .03) * h))
        a.hull(m, pts)
        z = zz


@prop((0, 0, 0, 50, 50, 58))
def Mesa(a):
    mesa(a, 30, 62, 3)


@prop((0, 0, 0, 22, 22, 90))
def MarsSpire(a):
    mesa(a, 14, 60, 9)
    with a.move(0, 0, 56, s=.62):
        mesa(a, 14, 52, 10)
    with a.move(16, 6, 0, s=.45):
        mesa(a, 14, 60, 12)


@prop((-17, 0, 0, 11, 11, 24), (17, 0, 0, 11, 11, 24))
def RockArch(a):
    rnd = random.Random(2)
    n = 13
    for k in range(n):
        t = math.pi * k / (n - 1)
        r = 7.6 - 2.6 * math.sin(t)
        a.rock("Mars" if k % 3 else "MarsLight", r, at(18 * math.cos(t), rnd.uniform(-1, 1), 3 + 21 * math.sin(t)), k, 1, .16, (1, .95, 1), False)
    for sx in (1, -1):
        a.rock("MarsDark", 9, at(19 * sx, 0, 1), 5, 1, .16, (1, 1.1, .7))


@prop((0, 0, 0, 7, 7, 10))
def MarsCrystal(a):
    rnd = random.Random(5)
    a.rock("MarsDark", 4.6, at(z=.4), 6, 1, .2, (1.2, 1.1, .5))
    for i in range(7):
        h = rnd.uniform(5, 10) if i else 13
        a.crystal("NeonOrange" if i % 3 == 0 else "Orange", 1 + h * .07, h, rot(z=52 * i) @ at(0 if not i else 2, 0, .5, ry=0 if not i else rnd.uniform(18, 42)))


@prop((0, 0, 0, 20, 34, 12))
def Greenhouse(a):
    a.box("White", 21, 35, 1.6, bevel=.3)
    a.lathe("Glass", [(9.6, -16), (9.6, 16)], 12, at(0, 0, 1.6, rx=90), 1)
    for y in (-16, -8, 0, 8, 16):
        a.torus("White", 9.8, .5, at(0, y, 1.6, rx=90), 14, 5, arc=180)
    for y in (-12, -4, 4, 12):
        for x in (-4.6, 4.6):
            a.box("Brown", 5, 5, 1, at(x, y, 1.6), .1)
            a.ball("Green", 1.8, at(x, y, 3.4), 1, 1)
            a.ball("DeepGreen", 1.2, at(x + 1.3, y - 1, 3), 1, 1)
    a.box("Orange", 6, 2, 7, at(0, -17.6, 1), .4)
    a.box("Navy", 4, 2.2, 5.4, at(0, -17.8, 1.4), .2)


@prop((0, 0, 0, 12, 12, 24))
def MarsDrill(a):
    for i, s in a.ring(4, 0, 45):
        with s:
            a.tube("Yellow", [(9, 0, 0), (2, 0, 20)], .6, 5, 1)
            a.tube("Dark", [(6.4, 0, 7), (0, 0, 9)], .3, 5, 1)
    a.box("Grey", 6, 6, 4, at(z=18), .5)
    a.lathe("Metal", [(0, 0), (1.8, 4), (1.1, 4.4), (2, 8), (1.2, 8.4), (2, 12), (1.2, 12.4), (1.2, 18)], 8, at(), 1)
    a.cyl("Yellow", 2, 3, at(z=22), 8, angle=1)
    a.ball("NeonRed", .8, at(z=25.6), 1)


# ------------------------------------------------------------------ CRYSTAL PLANET
def cluster(a, mats, n, r, h, seed):
    rnd = random.Random(seed)
    for i in range(n):
        k = rnd.uniform(.4, .85) if i else 1
        a.crystal(mats[i % len(mats)], r * (.5 + k * .5), h * k, rot(z=360 / max(1, n - 1) * i + rnd.uniform(-15, 15)) @ at(0 if not i else r * 1.3, 0, -h * .04, ry=0 if not i else rnd.uniform(14, 44)))


@prop((0, 0, 0, 8, 8, 16))
def CrystalCluster(a):
    a.rock("DeepViolet", 5.4, at(z=.4), 14, 1, .2, (1.2, 1.1, .45))
    cluster(a, ["NeonCyan", "Sky", "Violet"], 7, 2.3, 18, 3)


@prop((0, 0, 0, 18, 18, 60))
def CrystalGiant(a):
    a.rock("DeepViolet", 13, at(z=1), 15, 2, .15, (1.2, 1.1, .5))
    cluster(a, ["Violet", "NeonViolet", "Pink", "Violet"], 8, 7, 74, 6)


@prop((-15, 0, 0, 7, 7, 20), (15, 0, 0, 7, 7, 20))
def CrystalArch(a):
    n = 11
    for k in range(n):
        t = math.pi * k / (n - 1)
        with a.move(at(16 * math.cos(t), 0, 1 + 21 * math.sin(t)) @ rot(y=90 - math.degrees(t))):
            a.crystal("Violet" if k % 2 else "Sky", 3, 11, at(z=-5))
            a.crystal("NeonPink", .8, 6, at(0, 0, 3))


@prop((0, 0, 0, 3, 3, 14))
def SpiralPlant(a):
    pts, r = [], []
    for i in range(34):
        t = i / 33
        if t < .5:
            pts.append((math.sin(t * 3) * 1.4, 0, t * 2 * 15))
        else:
            u = (t - .5) * 2
            ang = u * math.pi * 3.2
            q = 4.6 * (1 - u * .86)
            pts.append((1.4 - 4.6 + q * math.cos(ang) + 0.2, 0, 15 + q * math.sin(ang)))
        r.append(1.1 * (1 - t * .72))
    a.tube("CapViolet", pts, r, 7)
    a.ball("NeonPink", 1.1, at(*pts[-1]), 1)
    for i in range(6):
        a.lathe("DeepViolet", [(.7, 0), (.9, 2.4), (0, 5.6)], 4, rot(z=60 * i) @ at(.8, 0, 0, ry=48), 1)


@prop((0, 0, 0, 3, 3, 12))
def GlowBulb(a):
    a.tube("DeepViolet", [(0, 0, 0), (.6, 0, 5), (0, 0, 10)], [1, .6, .5], 7)
    a.lathe("NeonPink", [(.6, 10), (2.6, 12.4), (2.4, 15), (.8, 17), (0, 17.4)], 9, at(), 1)
    for i in range(5):
        a.lathe("Violet", [(.4, 0), (1.3, 2.6), (0, 6)], 4, rot(z=72 * i) @ at(.4, 0, 9.6, ry=58), 1)
        a.lathe("DeepViolet", [(.5, 0), (.9, 2.4), (0, 5)], 4, rot(z=72 * i + 30) @ at(.6, 0, 0, ry=62), 1)


@prop((0, 0, 0, 6, 6, 26))
def VioletShroom(a):
    stem(a, "Sky", 2.4, 26, foot=1.9)
    for z, r in ((24, 15), (16, 10), (9, 6)):
        cap(a, "CapViolet", "NeonCyan", r, r * .3, z, 10)


# ------------------------------------------------------------------ ICE PLANET
@prop((0, 0, 0, 56, 38, 46))
def Glacier(a):
    rnd = random.Random(12)
    for i in range(9):
        x, y = rnd.uniform(-22, 22), rnd.uniform(-12, 12)
        h = 56 - abs(x) * 1.3 - abs(y) + rnd.uniform(-4, 4)
        r = rnd.uniform(9, 14)
        m = ("Ice", "IceDeep", "Snow")[i % 3]
        a.lathe(m, [(r * 1.15, 0), (r, h * .55), (r * .72, h * .8), (r * .2, h)], 5, at(x, y, 0, rz=rnd.uniform(0, 90), rx=rnd.uniform(-6, 6)), 1)
    a.rock("Snow", 16, at(0, -14, 0), 3, 2, .1, (2, .8, .35))


@prop((0, 0, 0, 7, 7, 14))
def IceSpikes(a):
    a.rock("Snow", 5.6, at(z=.2), 14, 1, .15, (1.2, 1.1, .4))
    cluster(a, ["Ice", "IceDeep", "Ice"], 7, 2, 18, 9)


@prop((0, 0, 0, 3.4, 3.4, 22))
def SnowPine(a):
    a.cyl("Brown", 1.3, 6, at(), 7, 1, angle=1)
    for z, r, h in ((4, 8, 8.5), (9.6, 6.4, 7.6), (14.6, 4.6, 7)):
        a.lathe("DeepGreen", [(r, z), (r * .3, z + h * .8), (0, z + h)], 8, at(), 1)
        a.lathe("Snow", [(r * .78, z + h * .28), (r * .32, z + h * .84), (0, z + h * 1.06)], 8, rot(z=12), 1)


@prop((-15, 0, 0, 8, 10, 20), (15, 0, 0, 8, 10, 20))
def IceArch(a):
    n = 9
    for k in range(n):
        t = math.pi * k / (n - 1)
        with a.move(at(16 * math.cos(t), 0, 1 + 20 * math.sin(t)) @ rot(y=90 - math.degrees(t))):
            a.lathe("Ice" if k % 2 else "IceDeep", [(5, -5), (5.6, 0), (4.8, 5)], 6, at(rz=17 * k), 1)
    for x, l in ((-7, 6), (-2, 8.5), (3, 6.5), (8, 5)):
        a.cone("Ice", 1.1, l, at(x, 0, 18 - abs(x) * .5, rx=180), 5, 1)
    a.rock("Snow", 6, at(0, 0, 25), 3, 1, .1, (1.9, 1, .4), False)


@prop((0, 0, 0, 15, 24, 11))
def FrozenPod(a):
    a.lathe("White", [(3, -14), (6.4, -11), (6.8, 8), (4.6, 12.6), (0, 14)], 10, at(0, 0, 5, rx=90, ry=8), 1)
    a.cyl("Orange", 7, 2, at(0, 5, 5, rx=90, ry=8), 10, angle=1)
    for y in (-4, 1):
        a.ball("Window", 1.7, at(5.6, y, 7.4, s=(.7, 1, 1)), 1)
    a.rock("Ice", 5.5, at(-5, 9, 1), 4, 1, .2, (1, 1.2, .9))
    a.rock("Snow", 7, at(5, -7, 0), 6, 1, .15, (1.3, 1, .35))
    a.rock("Snow", 4, at(0, 2, 11.6), 7, 1, .12, (1, 1.5, .3), False)
    a.slab("Blue", [(-3, 11), (3, 11), (3.6, 12.4), (2.4, 12.4), (0, 18), (-2.4, 12.4)], .8, at(0, 8, 0, rz=90))
    for i in range(4):
        a.crystal("Ice", 1.3, 7 + i, at(-7 - i, 2 + i * 2.4, 0, ry=-22 - 6 * i))


@prop((0, 3, 0, 18, 15, 10))
def Igloo(a):
    a.dome("Snow", 10, at(0, 3, 0), 12, 4, .95, 1)
    a.lathe("Snow", [(4.4, 0), (4.4, 7)], 10, at(0, -5, 0, rx=90), 1)
    a.torus("Ice", 4.4, .8, at(0, -12, 0, rx=90), 12, 6, 1, arc=180)
    a.lathe("Navy", [(3.6, 0), (3.6, .2)], 10, at(0, -12.05, 0, rx=90), 1)
    a.torus("Ice", 9.7, .4, at(0, 3, 3), 12, 5, 1)


@prop()
def SnowMound(a):
    a.rock("Snow", 9, at(z=.2), 41, 2, .06, (1.4, 1.1, .4))


# ------------------------------------------------------------------ GOLDEN PLANET
@prop((0, 0, 0, 11, 11, 44))
def Obelisk(a):
    a.box("DeepGold", 13, 13, 3, bevel=.4)
    a.box("White", 10.4, 10.4, 2, at(z=3), .3)
    a.lathe("Gold", [(6, 5), (4.2, 38), (0, 46)], 4, rot(z=45), 1)
    for z in (12, 20, 28):
        for i in range(4):
            with a.move(rot(z=90 * i)):
                a.box("NeonCyan", 2.2, .5, .8, at(0, -4.35 + (z - 12) * .035, z), 0)
    a.crystal("NeonCyan", 1.6, 5, at(z=48), 6)


@prop((0, 0, 0, 58, 58, 8), (0, 0, 8, 44, 44, 8), (0, 0, 16, 30, 30, 8))
def Ziggurat(a):
    for i, (w, z) in enumerate(((60, 0), (46, 8), (32, 16))):
        a.box("Gold" if i % 2 == 0 else "Yellow", w, w, 8, at(z=z), .5)
        a.box("White", w + 1.4, w + 1.4, 1.2, at(z=z + 7), .2)
        a.box("NeonCyan", w + .3, w + .3, .5, at(z=z + 3.4), 0)
    for i in range(12):
        a.box("White", 12, 2.6, 2 * (12 - i), at(0, -53 + i * 2.55, 0), .1)
    for sx in (1, -1):
        for sy in (1, -1):
            a.box("DeepGold", 3.6, 3.6, 14, at(sx * 13, sy * 13, 24), .3)
    a.box("White", 33, 33, 2.4, at(z=38), .4)
    a.lathe("Gold", [(20, 40.4), (13, 48), (0, 52)], 4, rot(z=45), 1)
    a.ball("NeonCyan", 4, at(z=31), 1, 1)


@prop((-14, 0, 0, 6, 7, 24), (14, 0, 0, 6, 7, 24))
def GoldGate(a):
    for sx in (1, -1):
        a.box("White", 7, 8, 3, at(sx * 14), .4)
        a.box("Gold", 5, 6, 22, at(sx * 14, 0, 3), .5)
        a.box("NeonCyan", 1, 6.3, 16, at(sx * 14, 0, 6), 0)
    a.slab("Gold", [(-20, 25), (20, 25), (17, 31), (7, 33), (0, 37), (-7, 33), (-17, 31)], 7, bevel=.4)
    a.cyl("NeonCyan", 2.6, 7.6, at(0, 3.8, 30, rx=90), 8, angle=1)


@prop((0, 0, 0, 12, 12, 8))
def Astrolabe(a):
    a.lathe("White", [(8, 0), (8, 2), (4, 4), (3, 8)], 8, at(), 1)
    with a.move(0, 0, 22):
        a.ball("NeonGold", 4, sub=2)
        for r, rx, ry, m in ((12, 90, 0, "Gold"), (10.4, 60, 40, "DeepGold"), (8.6, 20, 30, "Gold")):
            a.torus(m, r, .7, at(rx=rx, ry=ry), 26, 6, 1)
        a.ball("Blue", 1.4, at(8.4, 0, 5), 1)
        a.ball("Pink", 1.1, at(-6, 6, -4), 1)


@prop((0, 0, 0, 4, 4, 18))
def GoldTree(a):
    a.tube("DeepGold", [(0, 0, 0), (.8, 0, 7), (0, 0, 14)], [1.8, 1.1, .9], 7, 1)
    a.tube("DeepGold", [(.6, 0, 8), (4.4, 1, 12.6)], [.8, .5], 6, 1)
    a.tube("DeepGold", [(.6, 0, 7), (-4.4, -1, 11.6)], [.8, .5], 6, 1)
    for x, y, z, r in ((0, 0, 17, 5.4), (5, 1, 14.4, 3.6), (-5, -1, 13.4, 3.8)):
        a.ball("Yellow", r, at(x, y, z, rz=20), 1, 1)
    for x, y, z in ((3, -4, 17), (-3.4, -3.8, 14.6), (5.6, -2.4, 14)):
        a.ball("NeonCyan", .7, at(x, y, z), 1)


@prop((0, 0, 0, 5, 5, 22))
def GoldPillar(a):
    a.box("White", 6, 6, 1.6, bevel=.2)
    a.cyl("Gold", 2.3, 18, at(z=1.6), 10, angle=1)
    a.cyl("NeonCyan", 2.45, .6, at(z=9), 10, angle=1)
    a.box("White", 6, 6, 1.6, at(z=19.6), .2)
    a.crystal("NeonGold", 1.2, 4, at(z=21.6), 6)


# ------------------------------------------------------------------ FLIGHT & PICKUPS
@prop()
def Coin(a):
    with a.move(rx=90):
        a.cyl("Gold", 2, .6, at(z=-.3), 16, bevel=.12)
        a.cyl("Yellow", 1.45, .74, at(z=-.37), 16)
    a.slab("DeepGold", [(0, .95), (.3, .3), (.95, 0), (.3, -.3), (0, -.95), (-.3, -.3), (-.95, 0), (-.3, .3)], .9, bevel=0)


@prop()
def Gem(a):
    a.lathe("Violet", [(0, -1.9), (1.75, .45), (1.25, 1.35)], 6, at(), 1, caps=False)
    a.lathe("NeonViolet", [(1.25, 1.35), (.8, 1.6), (0, 1.62)], 6, at(), 1, caps=False)


@prop()
def Flask(a):
    a.lathe("Glass", [(1.5, -1.8), (1.85, -1.2), (.55, .8), (.55, 1.7), (.75, 1.9)], 12)
    a.lathe("NeonGreen", [(1.3, -1.6), (1.6, -1.15), (.95, 0)], 12)
    a.cyl("Brown", .5, .6, at(z=1.8), 8)
    for x, z in ((.3, .5), (-.2, 1), (.1, 2.9)):
        a.ball("NeonGreen", .16, at(x, 0, z), 1)


@prop()
def FuelOrb(a):
    a.ball("NeonGreen", 1.6, sub=2)
    a.torus("White", 2.5, .22, at(rx=70), 22, 6)
    a.torus("White", 2.5, .22, at(rx=70, rz=90), 22, 6)


@prop()
def Booster(a):
    """Speed gate, flown through along Y."""
    pts = []
    for i in range(6):
        t = math.radians(60 * i + 30)
        pts.append((6.6 * math.cos(t), 6.6 * math.sin(t)))
    inner = [(x * .78, z * .78) for x, z in pts]
    for i in range(6):
        j = (i + 1) % 6
        a.slab("White", [pts[i], pts[j], inner[j], inner[i]], 1.6, bevel=.1)
        a.slab("NeonBlue", [(inner[i][0] * 1.02, inner[i][1] * 1.02), (inner[j][0] * 1.02, inner[j][1] * 1.02), (inner[j][0] * .93, inner[j][1] * .93), (inner[i][0] * .93, inner[i][1] * .93)], 1.9, bevel=0)
    for y in (-.9, .9):
        a.slab("NeonBlue", [(-2.6, -1.8), (0, .6), (2.6, -1.8), (2.6, -.2), (0, 2.3), (-2.6, -.2)], .4, at(0, y, 0), bevel=0)


@prop()
def SpaceRing(a):
    a.torus("NeonGold", 7.4, .55, at(rx=90), 26, 7)
    a.torus("White", 8.3, .4, at(rx=90), 26, 6)
    for i in range(6):
        a.crystal("NeonGold", .55, 2.2, rot(y=60 * i) @ at(z=8.2), 4)


@prop()
def CloudPuff(a):
    for x, y, z, r in ((0, 0, 0, 5), (5, .5, -.8, 3.8), (-5, 0, -1, 4), (2, 2, 2.4, 3.4), (-2.4, -1.4, 2, 3.2), (9, 0, -1.8, 2.4), (-9, 0, -2, 2.4)):
        a.ball("White", r, at(x, y, z, s=(1.05, .9, .8)), 2, 1)


@prop()
def GiftCloud(a):
    for x, y, z, r in ((0, 0, 0, 2.6), (2.6, .3, -.4, 1.9), (-2.6, 0, -.5, 2), (1, -.6, 1.4, 1.7), (-1.2, .5, 1.3, 1.6)):
        a.ball("Pink", r, at(x, y, z, s=(1.05, .9, .85)), 2, 1)
    star = [((2 if i % 2 == 0 else .85) * math.sin(math.pi * i / 5), (2 if i % 2 == 0 else .85) * math.cos(math.pi * i / 5)) for i in range(10)]
    a.slab("NeonGold", star, .6, at(0, -2.6, .2), bevel=0)


@prop()
def Asteroid(a):
    a.rock("Stem", 4, at(), 51, 2, .15, (1.1, 1, .9), False)
    for x, y, z in ((2, -3, 1), (-3, -1.4, 2), (.4, -2.6, -2.6)):
        a.rock("MoonDark", 1.5, at(x, y, z), 5, 1, .1, (1, 1, 1), False)


@prop()
def Artifact(a):
    a.lathe("Gold", [(1.6, -2.4), (1.9, -1.8), (.9, -1.4)], 8, at(), 1)
    a.crystal("NeonPink", 1.15, 4.4, at(z=-1.5), 6)
    a.torus("Gold", 2.2, .2, at(z=.4, rx=20), 22, 6)
    a.torus("Gold", 2.2, .2, at(z=.4, rx=-20, ry=60), 22, 6)


@prop()
def Meteor(a):
    a.rock("Stem", 2.4, at(z=.6), 61, 1, .18, (1, 1, .9))
    for i in range(5):
        a.crystal("NeonOrange", .5, 2.1, rot(z=72 * i) @ at(1.1, 0, 1.3, ry=38), 5)
    a.crystal("NeonGold", .75, 2.8, at(z=1.8), 5)


@prop()
def Satellite(a):
    a.box("Gold", 3, 3, 4.4, at(z=-2.2), .3)
    a.lathe("White", [(.4, 0), (2.4, 1.2), (2.2, 1.4), (0, .5)], 10, at(z=2.4), 1)
    for sx in (1, -1):
        a.box("Metal", 2, .4, .4, at(sx * 2.4), 0)
        a.box("White", 7.4, .3, 3.2, at(sx * 7, 0, -1.6), .05)
        for k in range(3):
            a.box("DeepBlue", 2.1, .4, 2.7, at(sx * (4.6 + 2.4 * k), 0, -1.35), 0)


# ------------------------------------------------------------------ PLANETS (radius 10)
@prop()
def Sun(a):
    a.ball("NeonGold", 10, sub=3, angle=1)


# ------------------------------------------------------------------ PETS AND EGGS ON A BASE
@prop((0, 0, 0, 5.2, 5.2, .9))
def PetStand(a):
    """A pet stands here; the ring of light gets the colour of its rarity."""
    a.lathe("Navy", [(2.95, 0), (3.05, .12), (3.05, .34), (2.8, .5)], 24)
    a.lathe("NeonCyan", [(2.72, .4), (2.86, .5), (2.86, .66), (2.7, .72)], 24)
    a.lathe("White", [(2.62, .5), (2.62, .82), (2.5, .94)], 24)
    a.cyl("Light", 2.1, .06, at(z=.92), 24)
    a.box("Navy", 2.5, .5, .62, at(0, -2.72, .1), .1)
    a.box("White", 2.2, .5, .4, at(0, -2.8, .21), .06)


@prop()
def CoinPad(a):
    """Steps in front of a pet: whoever walks over them takes its coins."""
    a.lathe("Navy", [(2.15, 0), (2.15, .14), (2.05, .2)], 24)
    a.revolve("NeonGreen", [(1.66, .1), (1.96, .1), (1.96, .3), (1.66, .3)], 24)
    a.cyl("DeepGreen", 1.68, .22, at(), 24)
    a.cyl("DeepGold", 1.08, .32, at(), 20)
    a.cyl("Gold", .9, .38, at(), 20)
    a.plate("#FFF0B0", star(5, .62, .29), .3, .44)


@prop()
def StandLocked(a):
    """A place for a pet that the base does not have yet."""
    a.cyl("Dark", 2.9, .16, at(), 24)
    for i in range(8):
        a.wedge("Grey", 2.36, 2.62, i * 45, i * 45 + 26, 0, .24)
    a.box("#E3A62B", 1.5, .62, 1.16, at(z=.14), .16)
    a.revolve("Metal", [(.4, -.14), (.62, -.14), (.62, .14), (.4, .14)], 14, at(z=1.24, rx=90), arc=180)
    for s in (1, -1):
        a.box("Metal", .22, .28, .3, at(s * .51, 0, 1.0), 0)
    a.cyl("Dark", .17, .7, at(0, .35, .8, rx=90), 10)
    a.box("Dark", .14, .68, .36, at(0, 0, .42), 0)


@prop((0, 0, 0, 6.4, 6.4, 1.3))
def EggNest(a):
    """The nest where the eggs of the last flights wait."""
    a.lathe("Navy", [(3.7, 0), (3.8, .14), (3.8, .4), (3.5, .6)], 24)
    a.revolve("NeonGold", [(3.42, .3), (3.62, .3), (3.62, .7), (3.42, .7)], 24)
    a.cyl("White", 3.46, .74, at(), 24, bevel=.06)
    straw = ("#E9B44C", "#F4CB6A", "#D39A34", "#FFDD8C")
    a.lathe("#C98F2C", [(2.3, .6), (2.7, .9), (2.5, 1.0), (1.5, .84), (0, .8)], 16)
    rnd = random.Random(6)
    for i in range(34):
        t, r = i * 137.5, rnd.uniform(2.0, 2.62)
        a.box(straw[i % 4], rnd.uniform(1.9, 2.9), .2, .2, at(rz=t) @ at(0, r, .78 + rnd.uniform(0, .52), ry=rnd.uniform(-14, 14), rz=rnd.uniform(-24, 24)), .05)
    for s in (1, -1):  # warm lamps
        a.tube("Metal", [(s * 3.2, 1.6, .6), (s * 3.5, 1.9, 3), (s * 2.7, 1.5, 4.6), (s * 1.9, 1.0, 4.8)], .15, 7)
        a.lathe("Red", [(.62, -.5), (.24, .2), (0, .3)], 12, at(s * 1.8, .94, 4.7, ry=s * -16, rx=10))
        a.ball("NeonGold", .36, at(s * 1.86, .98, 4.2), 1)


@prop((21.6, 0, 0, .9, 44, 3.4), (0, 21.6, 0, 44, .9, 3.4), (0, -21.6, 0, 44, .9, 3.4))
def PetYard(a):
    """Meadow of the pets beside the launch pad; the open side is x = -22."""
    c, k = 22, 4
    edge = [(-c, -c), (c - k, -c), (c, -c + k), (c, c - k), (c - k, c), (-c, c)]
    a.plate("Violet", edge, -5, .2)
    a.plate("White", [(x * .985, y * .985) for x, y in edge], -1, .3)
    size = 5.2
    for i in range(-4, 4):
        for j in range(-4, 4):
            if (i, j) in ((3, -4), (3, 3)):
                corner = [(15.6, 15.6), (20.8, 15.6), (15.6, 20.8)]
                a.plate("Grass", corner if j == 3 else [(x, -y) for x, y in corner], -.4, .4)
                continue
            a.plate(("Grass", "#86DD5C")[(i + j) % 2], [(i * size, j * size), (i * size + size, j * size), (i * size + size, j * size + size), (i * size, j * size + size)], -.4, .4)
    ways = [((c - .5, -c + k + .4), (c - .5, c - k - .4)), ((-c + .7, c - .5), (c - k - .4, c - .5)), ((-c + .7, -c + .5), (c - k - .4, -c + .5)),
            ((c - k - .3, c - .5), (c - .5, c - k - .3)), ((c - k - .3, -c + .5), (c - .5, -c + k + .3))]
    for (x0, y0), (x1, y1) in ways:
        length = math.dist((x0, y0), (x1, y1))
        turn, n = math.degrees(math.atan2(y1 - y0, x1 - x0)), max(1, round(length / 4.6))
        with a.move(at((x0 + x1) / 2, (y0 + y1) / 2, rz=turn)):
            for z in (1.1, 2.3):
                a.box("White", length, .3, .42, at(z=z), .06)
            for i in range(n + 1):
                x = -length / 2 + length * i / n
                a.box("White", .72, .72, 3.1, at(x), .12)
                a.ball(("CapPink", "Yellow", "Sky")[i % 3], .46, at(x, 0, 3.3), 1)
    for x, y in ((-20.6, 20.4), (-20.6, -20.4)):  # the entrance
        a.box("Violet", 1.7, 1.7, 5.4, at(x, y), .2)
        a.ball("NeonGold", 1.05, at(x, y, 6.1), 2)


# ------------------------------------------------------------------ UI ICONS (about 4 studs, front -Y)
@prop()
def IconBasket(a):
    a.lathe("Red", [(1.3, -1.6), (2, .4)], 10, at(s=(1.15, .9, 1)), 1)
    a.cyl("DeepRed", 2.15, .5, at(z=.3, s=(1.15, .9, 1)), 10, angle=1)
    a.torus("Light", 1.7, .2, at(z=.7, rx=90), 16, 6, arc=180)


@prop()
def IconGear(a):
    with a.move(rx=90):
        gear(a, "Light", "Navy", 2.1, .9)


@prop()
def IconTrophy(a):
    a.lathe("Gold", [(.4, -.5), (1.2, .1), (1.55, 1.9)], 12)
    a.cyl("Yellow", 1.7, .3, at(z=1.8), 12)
    a.lathe("DeepGold", [(1.2, -1.9), (1, -1.5), (.35, -1.2), (.35, -.4)], 10)
    for s in (1, -1):
        a.torus("Gold", .75, .2, at(s * 1.5, 0, 1, rx=90), 14, 6)


@prop()
def IconGift(a):
    a.box("Violet", 3, 2.6, 2.2, at(z=-1.7), .15)
    a.box("DeepViolet", 3.4, 3, .8, at(z=.5), .12)
    a.box("Yellow", .7, 3.1, 3.1, at(z=-1.75), .05)
    for s in (1, -1):
        a.torus("Yellow", .6, .22, at(s * .65, 0, 1.75, rx=90, ry=s * 20), 12, 6)


@prop()
def IconStar(a):
    star = [((2.1 if i % 2 == 0 else .98) * math.sin(math.pi * i / 5), (2.1 if i % 2 == 0 else .98) * math.cos(math.pi * i / 5)) for i in range(10)]
    a.slab("Yellow", star, .9, bevel=.25)


@prop()
def IconHome(a):
    a.box("White", 2.8, 2.4, 2.1, at(z=-1.8), .12)
    a.slab("Red", [(-2.2, .1), (2.2, .1), (0, 2)], 3, bevel=.12)
    a.box("Gold", .9, .4, 1.4, at(0, -1.15, -1.8), .05)


@prop()
def IconScroll(a):
    a.box("Cream", 2.7, .5, 3.4, at(z=-1.7), .12)
    for z in (-1.7, 1.7):
        a.cyl("Brown", .42, 3.5, at(-1.75, 0, z, ry=90), 10)
    for z, w in ((.8, 1.7), (.1, 1.7), (-.6, 1.1)):
        a.box("Brown", w, .6, .22, at((w - 1.7) / 2, 0, z), 0)


@prop()
def IconBolt(a):
    a.slab("Yellow", [(.4, 2.2), (-1.4, -.2), (-.2, -.2), (-.6, -2.2), (1.4, .5), (.3, .5), (1.2, 2.2)], .8, bevel=.15)


@prop()
def IconPaw(a):
    a.ball("Pink", 1.2, at(z=-.7, s=(1.1, .6, .9)), 2)
    for x, z, r in ((-1.55, .5, .52), (-.6, 1.25, .58), (.6, 1.25, .58), (1.55, .5, .52)):
        a.ball("Pink", r, at(x, 0, z, s=(.9, .7, 1.15)), 2)


@prop()
def IconFuel(a):
    a.box("Red", 2.5, 1.5, 3, at(z=-1.7), .25)
    a.box("White", 1.5, 1.6, 1.2, at(z=-1), .05)
    a.box("DeepRed", 1.2, .5, .4, at(-.3, 0, 1.6), .08)
    a.cyl("Yellow", .4, .8, at(.95, 0, 1.2, ry=25), 8)


@prop()
def IconWrench(a):
    with a.move(ry=38):
        a.box("Light", .85, .7, 3, at(z=-1.5), .15)
        a.torus("Light", .75, .4, at(z=1.9, rx=90, ry=-60), 14, 6, arc=300)
        a.torus("Light", .55, .36, at(z=-1.9, rx=90), 14, 6)


@prop()
def IconMagnet(a):
    a.torus("Red", 1.2, .55, at(z=-.3, rx=90, ry=180), 14, 8, arc=180)
    for s in (1, -1):
        a.cyl("Red", .55, .9, at(s * 1.2, 0, -.35), 8)
        a.cyl("White", .56, .8, at(s * 1.2, 0, .5), 8)


@prop()
def IconRebirth(a):
    for k in (0, 1):
        with a.move(ry=180 * k):
            a.torus("NeonGreen", 1.5, .36, at(rx=90, ry=-20), 14, 7, arc=125)
            a.cone("NeonGreen", .85, 1.3, at(1.5, 0, .55, rx=180, ry=-14) if k == 0 else at(1.5, 0, .55, rx=180, ry=-14), 8)


@prop()
def IconLock(a):
    a.box("Gold", 2.8, 1.2, 2.2, at(z=-1.7), .25)
    a.torus("Light", .95, .28, at(z=.4, rx=90), 14, 7, arc=180)
    a.cyl("Navy", .36, 1.4, at(0, .7, -.4, rx=90), 8)
    a.box("Navy", .3, 1.4, .8, at(z=-1.2), 0)


@prop()
def IconCalendar(a):
    a.box("White", 3.2, .8, 3, at(z=-1.7), .15)
    a.box("Red", 3.3, .95, 1, at(z=.7), .12)
    for x in (-.8, .8):
        a.cyl("Grey", .2, .9, at(x, 0, 1.3), 6)
    for i in range(6):
        a.box("Blue" if i != 4 else "Yellow", .6, .9, .55, at(-.9 + .9 * (i % 3), 0, -.3 - .85 * (i // 3)), .05)


@prop()
def IconFlask(a):
    Flask(a)


@prop((0, 0, 0, 6.4, 6.4, 1.2), (0, 0, 0, 3, 3, 4))
def EnchantAltar(a):
    """Stone table with an open book: here pets get their enchantments."""
    a.lathe("#2A2352", [(3.5, 0), (3.6, .15), (3.5, .55), (3, .62)], 8, None, 1)
    a.lathe("#4A3C8C", [(2.9, .5), (3, .75), (2.7, 1.15), (2.1, 1.2)], 8, None, 1)
    a.revolve("NeonViolet", [(3.02, .56), (3.24, .56), (3.24, .7), (3.02, .7)], 8, None, 1)
    a.lathe("#5B4BA8", [(1.7, 1.1), (1.15, 1.7), (1.1, 2.7), (1.75, 3.3), (1.9, 3.6)], 8, None, 1)
    a.lathe("Gold", [(1.95, 3.5), (2.05, 3.6), (2.05, 3.8), (1.9, 3.9)], 8, None, 1)
    for i, m in a.ring(4, 2.75, 45):  # horns with floating flames
        with m:
            a.tube("#2A2352", [(0, 0, .8), (.5, 0, 2), (.45, 0, 3.2), (.05, 0, 4)], [.42, .34, .22, .05], 5, angle=1)
            a.hull(("*FF7A1F", "*8FE9FF", "*FFE52E", "*8CFFD2")[i], [(0, 0, 1), (0, 0, -.45), (.26, 0, 0), (-.26, 0, 0), (0, .26, 0), (0, -.26, 0)], at(.05, 0, 4.9))
    for i, m in a.ring(8, 1.33, 22.5):
        with m:
            a.box("NeonViolet", .1, .4, .55, at(-.16, 0, 1.95), 0, angle=1)
    with a.move(at(0, 0, 4.15, rx=24)):  # the open book
        for s in (1, -1):
            a.box("#7A2FD0", 1.9, 2.5, .16, at(s * .96, 0, 0, ry=s * 7), .05, angle=1)
            a.box("Cream", 1.75, 2.3, .3, at(s * .9, 0, .14, ry=s * 9), .06, angle=1)
            for k in range(3):
                a.box("*C77BFF", 1.1, .14, .06, at(s * .92, .65 - .6 * k, .46 + .12, ry=s * 9), 0, angle=1)
        a.box("Gold", .22, 2.5, .3, None, .06, angle=1)
    with a.move(at(0, 0, 6.6)):  # the stone of all enchantments
        a.hull("*C77BFF", [(.62 * math.cos(math.pi * i / 3), .62 * math.sin(math.pi * i / 3), 0) for i in range(6)] + [(0, 0, 1.15), (0, 0, -1.15)])
        a.torus("Gold", 1.1, .08, at(rx=24, ry=10), 16, 4, angle=1)
        a.torus("Gold", 1.35, .07, at(rx=-30, ry=-16), 16, 4, angle=1)
