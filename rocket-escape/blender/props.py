"""World scenery, flight objects, planets, capsules and UI icons.

solid: collision boxes for the server map: (x, y, z of the bottom centre, sx, sy, sz).
"""
import math
import random
import bpy  # noqa: must come before mathutils
from mathutils import noise, Vector
import bmesh
from kit import at, rot

PROPS = {}


def prop(*solid):
    def wrap(fn):
        PROPS[fn.__name__] = (fn, solid)
        return fn
    return wrap


def cap(a, mat, under, r, h, z, seg=11, m=None, spots=None, seed=0):
    """Faceted mushroom cap like on the art reference."""
    m = m or at(z=z)
    a.lathe(mat, [(r * .97, 0), (r, h * .16), (r * .9, h * .48), (r * .62, h * .8), (r * .26, h * .97), (0, h)], seg, m, 1)
    a.lathe(under, [(r * .2, -h * .1), (r * .95, -.02)], seg, m, 1)
    if spots:
        rnd = random.Random(seed)
        for i in range(7):
            t, u = rnd.uniform(0, 360), rnd.uniform(.3, .72)
            zz = h * math.sqrt(max(0, 1 - u * u)) * .93
            a.lathe(spots, [(r * rnd.uniform(.06, .11), 0), (r * .05, r * .025)], 6, m @ rot(z=t) @ at(r * u, 0, zz, ry=math.degrees(math.atan2(u * h, r * .85))), 1)


def stem(a, mat, r, h, bend=0, seg=8, foot=1.7):
    a.lathe(mat, [(r * foot, 0), (r * 1.15, h * .12), (r * .8, h * .5), (r * .95, h * .85), (r * 1.3, h)], seg, at(), 1)


# ------------------------------------------------------------------ EARTH
@prop((0, 0, 0, 9, 9, 34))
def MushroomGiant(a):
    stem(a, "Stem", 4.2, 34)
    a.rock("MoonDark", 6, at(3, -2, 1), 3, 1, .2, (1.3, 1, .7))
    a.rock("Stem", 4.5, at(-5, 1, 1), 8, 1, .2, (1, 1.2, .6))
    cap(a, "CapOrange", "DeepPink", 24, 13, 31, 12, spots="CapLight", seed=2)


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
    for i in range(9):
        t, l = rnd.uniform(0, 360), rnd.uniform(1.6, 3)
        a.lathe("Violet" if i % 3 else "NeonViolet", [(.2, 0), (.16, l * .5), (0, l)], 3, rot(z=t) @ at(rnd.uniform(.1, .9), 0, 0, ry=rnd.uniform(8, 34)), 1)


@prop((0, 0, 0, 10, 10, 6))
def RockBig(a):
    a.rock("MoonDark", 6.4, at(z=1.4), 11, 2, .16, (1.15, 1, .85))
    a.rock("Grey", 3.4, at(6, -3, .6), 12, 1, .2)


@prop()
def RockSmall(a):
    a.rock("MoonDark", 1.7, at(z=.3), 21, 1, .2)
    a.rock("Grey", 1, at(1.9, -.8, .2), 22, 1, .2)


@prop()
def FloatingIsland(a):
    a.lathe("Stem", [(0, -26), (5, -19), (11, -9), (17, -2), (18, 0)], 9, at(), 1)
    a.lathe("Violet", [(18.4, -1), (18.6, .8), (16, 1.8)], 9, at(), 1)
    for x, y, s in ((-4, 2, .55), (7, -3, .4), (2, 9, .3)):
        with a.move(x, y, 1.6, s=s):
            stem(a, "DeepViolet", 3, 24)
            cap(a, "CapOrange", "DeepPink", 18, 10, 22, 10)


@prop()
def SkyArch(a):
    """One white rib of the spaceport's open dome: a quarter of a big hoop."""
    R = 330
    for off, w, m in ((0, 9, "White"), (0, 9.5, "NeonCyan")):
        pts = []
        for i in range(19):
            t = math.radians(-2 + 94 * i / 18)
            pts.append((R * math.cos(t), R * .62 * math.sin(t)))
        k = .5 if m == "White" else .1
        outer = [(x * (1 + 7 / R), z * (1 + 9 / R)) for x, z in pts]
        inner = [(x * (1 - 7 / R), z * (1 - 9 / R)) for x, z in reversed(pts)]
        if m == "White":
            a.slab(m, outer + inner, 11, bevel=0, angle=1)
        else:
            i2 = [(x * (1 - 8.5 / R), z * (1 - 11 / R)) for x, z in reversed(pts)]
            a.slab(m, [(x * (1 - 7 / R), z * (1 - 9 / R)) for x, z in pts] + i2, 5, bevel=0, angle=1)
    for i in range(1, 9):
        t = math.radians(94 * i / 9)
        a.box("Navy", 4, 14, 16, at(R * math.cos(t), 0, R * .62 * math.sin(t) - 6, ry=-math.degrees(t)), 1)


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


def shop_base(a, main, accent, neon):
    a.box("Light", 30, 24, 2, bevel=.4)
    a.lathe(main, [(11, 2), (12, 4), (12, 12), (10.5, 14)], 8, rot(z=22.5), 1)
    a.lathe(accent, [(14.5, 13.4), (15, 15), (11, 17.5), (6, 18.4)], 8, rot(z=22.5), 1)
    a.cyl(neon, 14.7, .6, at(z=13.2) @ rot(z=22.5), 8, angle=1)
    a.box("Navy", 11, 2, 8.4, at(0, -10.6, 2), .3)
    a.box("Window", 9, 2.4, 5, at(0, -10.6, 5), .2)
    a.box(accent, 13, 5, 3.4, at(0, -13, 2), .4)
    a.box("White", 13.8, 5.8, .7, at(0, -13, 5.4), .2)
    for sx in (1, -1):
        a.cyl("White", .8, 11.4, at(11 * sx, -9.5, 2), 8)
        a.ball(neon, 1.2, at(11 * sx, -9.5, 14), 1)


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


@prop((0, 0, 0, 5, 4, 5.5))
def Terminal(a):
    a.box("Dark", 5, 4, .8, bevel=.2)
    a.slab("White", [(-1.6, .8), (1.8, .8), (1.8, 4.6), (-.4, 5.2), (-1.6, 3.4)], 3.6, at(rz=90), bevel=.2)
    a.box("Navy", 3.2, 2.1, .24, at(0, -.72, 4.05, rx=30), .08)
    a.box("NeonCyan", 2.7, 1.6, .1, at(0, -.78, 4.27, rx=30), 0)
    a.box("Blue", 3.8, .5, 1, at(0, -1.7, 1.2), .1)
    for x, m in ((-1.1, "NeonGreen"), (0, "NeonGold"), (1.1, "NeonRed")):
        a.cyl(m, .3, .2, at(x, -1.9, 1.7, rx=90), 8)
    for sx in (1, -1):
        a.tube("Metal", [(sx * 1.7, 1.2, 4), (sx * 1.7, 1.3, 7)], .14, 6)
    a.box("Glass", 4.4, .16, 2.4, at(0, 1.3, 6.6), 0)


@prop()
def LaunchPad(a):
    a.cyl("Dark", 17, 1.2, at(), 16, bevel=.3, angle=1)
    a.cyl("Light", 15, 1.6, at(), 16, bevel=.3, angle=1)
    a.cyl("Navy", 9, 1.8, at(), 16, angle=1)
    a.torus("NeonCyan", 9.3, .35, at(z=1.7), 24, 5)
    for i, s in a.ring(8, 12.2):
        with s:
            a.box("Yellow" if i % 2 else "Dark", 3.6, 2.2, .14, at(0, 0, 1.6), 0)
    for i, s in a.ring(4, 15.8, 45):
        with s:
            a.box("Grey", 3.4, 3.4, 2.6, bevel=.3)
            a.ball("NeonOrange", .8, at(z=3), 1)


@prop((0, 0, 0, 7, 7, 34))
def Gantry(a):
    for x in (-3, 3):
        for y in (-3, 3):
            a.box("Red", .8, .8, 32, at(x, y, 0), .1)
    for k in range(5):
        z = 1 + k * 6.4
        for sx, sy, w, d in ((0, 3, 6, .5), (0, -3, 6, .5), (3, 0, .5, 6), (-3, 0, .5, 6)):
            a.box("White", w, d, .5, at(sx, sy, z), 0)
        for y in (3, -3):
            a.tube("White", [(-3, y, z), (3, y, z + 6.4)], .24, 4, 1)
    a.box("Red", 7.6, 7.6, 1, at(z=32), .2)
    a.box("Grey", 12, 2, 1.2, at(-6.5, 0, 14), .2)
    a.box("Yellow", 1.4, 2.8, 2, at(-12.4, 0, 13.6), .2)
    a.box("Grey", 10, 2, 1.2, at(-6, 0, 24), .2)
    a.tube("Dark", [(-1, -3.6, 30), (-6, -3.6, 21), (-11, -2, 15)], .35, 6)
    a.cyl("Metal", .3, 7, at(z=33), 6)
    a.ball("NeonRed", .9, at(z=40.4), 1)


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


@prop((0, 0, 0, 5, 5, 12))
def FuelTank(a):
    a.lathe("White", [(1, 1.4), (2.4, 2.2), (2.6, 4), (2.6, 8.4), (2.2, 10.6), (0, 11.8)], 12)
    a.cyl("Orange", 2.7, 1, at(z=4.4), 12)
    a.cyl("Orange", 2.7, .5, at(z=7.6), 12)
    for i, s in a.ring(3, 2, 30):
        with s:
            a.box("Dark", .6, .6, 3, bevel=.05)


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
    a.lathe("MoonDark", [(12, .25), (9, .3), (0, .32)], n, at(), 1, caps=False)
    prof = [(12, .2), (15, 3.2), (17.4, 3.6), (22, .6), (24, -.6)]
    a.lathe("Moon", prof, n, at(), 1, caps=False)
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
        bm = bmesh.new()
        lo, hi = [], []
        for i in range(n):
            t = 2 * math.pi * i / n
            q = r * k * ang[i] * rnd.uniform(.95, 1.05)
            lo.append(bm.verts.new((q * math.cos(t), q * math.sin(t), z)))
            q *= .9
            hi.append(bm.verts.new((q * math.cos(t), q * math.sin(t), zz + rnd.uniform(-.03, .03) * h)))
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        c = bm.verts.new((0, 0, zz + .02 * h))
        for i in range(n):
            bm.faces.new((hi[i], hi[(i + 1) % n], c))
        a._add(bm, m, None, 1)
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
def planet(a, mats, seed, scale=.16, levels=(.05,), amp=.5, sub=4):
    """Low-poly sphere split into colour bands by noise height."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=10)
    off = Vector((seed * 13.1, seed * 7.7, seed * 3.3))
    h = {}
    for v in bm.verts:
        n = noise.fractal(v.co * scale + off, .7, 2.1, 4)
        h[v] = n
    bands = [bmesh.new() for _ in mats]
    for f in bm.faces:
        n = sum(h[v] for v in f.verts) / 3
        k = sum(n > l for l in levels)
        k = min(k, len(mats) - 1)
        vs = []
        for v in f.verts:
            c = v.co.normalized() * (10 + (amp * max(0, h[v] - levels[0] + .1) if k else 0))
            vs.append(bands[k].verts.new(c))
        bands[k].faces.new(vs)
    bm.free()
    for b, m in zip(bands, mats):
        bmesh.ops.remove_doubles(b, verts=b.verts[:], dist=1e-4)
        if b.faces:
            a._add(b, m, None, 1)


@prop()
def PlanetEarth(a):
    planet(a, ("Blue", "Green", "DeepGreen"), 1, levels=(.08, .42), amp=.9)
    for x, y, z, rz in ((3, -9.8, 4, 0), (-6, -8.4, -3, 30), (7, -7, -5, -40), (-4, -7.4, 7.4, 20), (0, 10.4, 2, 0), (9, 5, 3, 60)):
        d = Vector((x, y, z)).normalized()
        a.ball("White", 1.7, at(*(d * 10.7), rz=math.degrees(math.atan2(y, x)), s=(.4, 1.5, .55)), 1, 1)


@prop()
def PlanetMoon(a):
    planet(a, ("MoonDark", "Moon", "Light"), 4, .2, (-.12, .4), .5)


@prop()
def PlanetMars(a):
    planet(a, ("MarsDark", "Mars", "MarsLight"), 6, .17, (-.1, .32), .7)
    for z in (9.6, -9.6):
        a.ball("Cream", 2.6, at(0, 0, z, s=(1, 1, .3)), 1, 1)


@prop()
def PlanetCrystal(a):
    planet(a, ("DeepViolet", "Violet", "CapPink"), 8, .2, (0, .36), .8)
    rnd = random.Random(3)
    for i in range(16):
        a.crystal("NeonCyan" if i % 2 else "NeonPink", .7, rnd.uniform(2, 3.8), rot(x=rnd.uniform(0, 360), z=rnd.uniform(0, 360)) @ at(z=9.4), 5)


@prop()
def PlanetIce(a):
    planet(a, ("IceDeep", "Ice", "Snow"), 9, .19, (-.08, .2), .8)
    a.torus("Ice", 14.6, 1.3, at(rx=16, ry=10, s=(1, 1, .12)), 34, 6, 1)


@prop()
def PlanetGolden(a):
    planet(a, ("DeepGold", "Gold", "White"), 12, .21, (-.05, .42), .8)
    a.torus("NeonGold", 14, .35, at(rx=20), 40, 6)
    a.torus("White", 16, .7, at(rx=20, s=(1, 1, .2)), 40, 6, 1)


@prop()
def Sun(a):
    a.ball("NeonGold", 10, sub=3, angle=1)


# ------------------------------------------------------------------ CAPSULES
def capsule(a, top, bottom, glow, deco):
    a.lathe(bottom, [(1.6, .3), (2.6, 1.3), (3, 2.8), (3, 3.6)], 14)
    a.lathe(top, [(3, 3.9), (2.8, 5.4), (2, 7), (.9, 8), (0, 8.3)], 14)
    a.cyl(glow, 3.12, .5, at(z=3.5), 14)
    a.cyl("Dark", 2, .5, at(), 12, bevel=.1)
    for i, s in a.ring(5, 0):
        with s:
            deco(a)


@prop((0, 0, 0, 6, 6, 8))
def CapsuleOrbit(a):
    capsule(a, "Sky", "White", "NeonCyan", lambda q: q.ball("Blue", .62, at(2.65, 0, 5.4, s=(.45, 1, 1)), 1))


@prop((0, 0, 0, 6, 6, 8))
def CapsuleCrystal(a):
    capsule(a, "Violet", "DeepViolet", "NeonPink", lambda q: q.crystal("NeonPink", .5, 1.9, at(2.5, 0, 5, ry=34), 5))


@prop((0, 0, 0, 6, 6, 8))
def CapsuleGolden(a):
    capsule(a, "Gold", "Navy", "NeonGold", lambda q: q.box("White", .4, 1, 1.4, at(2.75, 0, 4.7, ry=-16), .1))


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
    a.slab("Blue", [(-2.2, .1), (2.2, .1), (0, 2)], 3, bevel=.12)
    a.box("Orange", .9, .4, 1.4, at(0, -1.15, -1.8), .05)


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
