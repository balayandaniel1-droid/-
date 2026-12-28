"""Effects of the engines and the sights along the road through space."""
import math
import random
import bpy  # noqa: must come before mathutils
from kit import at, rot

SPACE = {}


def thing(fn):
    SPACE[fn.__name__] = (fn, None)
    return fn


# ------------------------------------------------------------------ ENGINES
@thing
def Smoke(a):  # one cloud of smoke, radius 2
    a.rock("White", 2, at(), 3, 2, .07, (1, 1, 1), False)


@thing
def Flame(a):  # hangs down from the origin: radius 1, length 10; painted by client/Flight/Exhaust
    a.lathe("NeonWhite", [(0, -10), (.62, -5), (1, -1.9), (.6, 0)], 8, angle=1)


@thing
def FlameTongues(a):
    a.lathe("NeonWhite", [(0, -10), (.66, -4.6), (1, -1.6), (.62, 0)], 8, angle=1)
    for i in range(5):
        a.lathe("NeonWhite", [(0, -6.4 - i % 2 * 1.5), (.42, -2.6), (.3, -.4)], 6, rot(z=72 * i) @ at(.55, 0, -.4, ry=-7), 1)


# ------------------------------------------------------------------ SIGHTS
def panel(a, x, y, w, h, m):
    with a.move(m):
        a.box("White", w, .5, h, at(x, y, -h / 2), .1)
        n = max(2, round(w / 5))
        for i in range(n):
            for k in range(2):
                a.box("DeepBlue" if (i + k) % 2 else "Blue-", w / n - .5, .7, h / 2 - .5, at(x - w / 2 + w / n * (i + .5), y, -h / 2 + .25 + k * h / 2), 0)


@thing
def SpaceStation(a):
    # a wheel with a long body through its middle
    a.lathe("White", [(3, -19), (5, -17), (5, -8), (7, -6), (7, 6), (5, 8), (5, 17), (3, 19)], 12)
    for z, mat in ((-13, "Blue"), (13, "Blue"), (0, "Orange")):
        a.cyl(mat, 5.25 if z else 7.25, 1.6, at(z=z - .8), 12)
    a.cyl("NeonCyan", 2, 1.4, at(z=18.6), 10)
    a.lathe("Light", [(.8, 0), (5.4, 3), (5, 3.3), (0, 1.4)], 12, at(z=-19, rx=180), 1)
    a.torus("White", 25, 3, seg=24, tseg=6, angle=1)
    a.torus("NeonCyan", 21.9, .5, seg=24, tseg=4, angle=1)
    for i, m in a.ring(4, 0, 45):
        with m:
            a.box("Light", 20, 2.2, 2.2, at(14.5, 0, -1.1), .2)
    for i, m in a.ring(12, 27.7, 15):
        with m:
            a.box("NeonGold", .8, 2.4, 1.5, at(z=-.75), 0)
    for s in (1, -1):
        with a.move(z=s * 13):
            a.box("Metal", 44, .9, .9, at(z=-.45), 0)
        panel(a, s * 17, 0, 20, 8, at(z=13))
        panel(a, s * 17, 0, 20, 8, at(z=-13))
    for s in (1, -1):
        a.ball("NeonRed", .7, at(0, 0, s * 20.4), 1, 1)


@thing
def SpaceGate(a):  # the opening has radius 35: the whole course fits through it
    seg = 16
    a.revolve("White", [(37, -3), (43, -3), (45, 0), (43, 3), (37, 3)], seg, at(rx=90), 1)
    a.revolve("NeonCyan", [(35.6, -1), (37.2, -1), (37.2, 1), (35.6, 1)], seg, at(rx=90), 1)
    for i in range(8):
        with a.move(rot(y=45 * i + 22.5)):
            a.box("Navy", 11, 8, 8, at(z=36.8), .8)
            a.box("NeonCyan", 6, 8.6, 1.4, at(z=42.2), 0)
            if i % 2:
                a.crystal("NeonCyan", 2, 9, at(z=44.4), 5)


@thing
def SpaceCrystal(a):
    def gem(mat, r, h, m):
        a.lathe(mat, [(0, -h), (r, -h * .35), (r * .92, h * .3), (0, h)], 6, m, 1)
    gem("Violet", 2.2, 7, at(rx=8))
    gem("NeonPink", 1.3, 4.6, at(2.6, .4, -.8, rx=20, ry=24))
    gem("DeepViolet+", 1.5, 5, at(-2.4, 0, .6, rx=-14, ry=-22))
    gem("NeonCyan", .8, 3.2, at(.4, -2.1, -1.6, rx=36))


@thing
def IceShard(a):
    def gem(mat, r, h, m):
        a.lathe(mat, [(0, -h), (r, -h * .3), (r * .85, h * .36), (0, h)], 5, m, 1)
    gem("Ice", 2.4, 6.4, at(rx=10, ry=8))
    gem("Snow", 1.5, 4.4, at(2.4, .6, .8, rx=-24, ry=30))
    gem("#8ED8FF", 1.6, 4.8, at(-2.2, -.4, -1, rx=16, ry=-34))


@thing
def LavaRock(a):  # the obstacle: glowing cracks say "do not touch"
    a.rock("#4A3348", 4, at(), 51, 2, .15, (1.1, 1, .9), False)
    rnd = random.Random(4)
    for i in range(9):
        z, w = 1 - 2 * (i + .5) / 9, i * 2.4
        r = math.sqrt(1 - z * z)
        a.rock(("NeonOrange", "NeonGold", "NeonOrange")[i % 3], rnd.uniform(1.2, 1.7), at(3.9 * r * math.cos(w), 3.5 * r * math.sin(w), 3.2 * z), i, 1, .2, (1, 1, 1), False)


@thing
def Ufo(a):
    a.lathe("Violet", [(3, -1.6), (8, 0), (8, .5), (4.4, 1.7)], 14)
    a.lathe("Light", [(4.4, 1.6), (3.9, 2.1), (3.2, 2.3)], 14)
    a.dome("Sky", 3.5, at(z=2.1), 12, 3)
    a.cyl("NeonGreen", 2.6, .7, at(z=-2.2), 12, 3)
    for i, m in a.ring(8, 6.6):
        with m:
            a.ball(("NeonGold", "NeonPink")[i % 2], .75, at(z=-.55), 1, 1)
    a.ball("NeonPink", .5, at(z=6.2), 1, 1)


@thing
def BlackHole(a):  # radius of the disc 27
    a.ball("*05060F", 9.4, sub=3, angle=1)
    a.torus("NeonGold", 10.4, .5, at(rx=90), 32, 5, 1)
    for r0, r1, mat in ((11.6, 14, "NeonGold"), (14.6, 17.6, "NeonOrange"), (18.2, 21.2, "NeonPink"), (21.8, 23.8, "NeonViolet"), (24.8, 26.8, "NeonBlue")):
        a.revolve(mat, [(r0, -.3), (r1, -.15), (r1, .15), (r0, .3)], 32, at(rx=14, ry=8), 1)


@thing
def Balloon(a):
    stripes = ("Red", "White", "Orange", "White", "Pink", "White")
    a.facets(lambda k, i: stripes[i % 6], [(1.6, 8), (4.4, 11), (6.8, 15), (7.6, 19), (6.4, 23), (3.4, 25.4), (0, 26.2)], 12)
    a.cyl("DeepRed", 1.8, .8, at(z=7.4), 12)
    for sx in (1, -1):
        for sy in (1, -1):
            a.tube("Brown", [(sx * 1.1, sy * 1.1, 2.6), (sx * 1.4, sy * 1.4, 7.8)], .1, 4)
    a.box("Brown", 3, 3, 2.6, bevel=.3)
    a.box("Gold", 3.3, 3.3, .5, at(z=2.3), .1)


# ------------------------------------------------------------------ THE STAGE OF THE STORY SCENES
@thing
def Stage(a):
    """A piece of rock in space with a round plate on it: radius 21, its top at z = 0. The neon is painted by client/World/Cinema."""
    a.facets(["#2C3150", "#3C4268", "#23273F"], [(21, -1.2), (18.6, -5), (12, -11), (5.6, -18), (0, -23)], 13, None, 5, .14)
    a.cyl("#4A5180", 21.4, 1.5, at(z=-1.7), 26, bevel=.3, angle=1)
    a.cyl("#363C62", 17.6, .3, at(z=-.3), 26, angle=1)
    a.revolve("NeonWhite", [(18, -.25), (18.7, -.25), (18.7, .06), (18, .06)], 40, None, 1)
    a.revolve("NeonWhite", [(8, -.1), (8.4, -.1), (8.4, .05), (8, .05)], 28, None, 1)
    for i, m in a.ring(8, 0, 22.5):
        with m:
            a.box("NeonWhite", 6.4, .3, .1, at(13.2, 0, -.05), 0)
            side = math.sin(math.radians(22.5 + 45 * i))
            if side > -.6:  # nothing stands before the camera
                a.crystal("#5A639A", 1.1, 3.4 + i % 3 * 1.4 if side > 0 else 2.2, at(20.6, 0, -1.4, ry=16), 5)
    for i in range(9):  # loose stones around it
        t = i * 2.4
        a.rock("#3C4268", 1 + i % 3 * .6, at((25 + i % 4 * 2) * math.cos(t), (25 + i % 4 * 2) * math.sin(t), -6 - i % 5 * 2.2), i, 1, .24, (1, 1, .9), False)


@thing
def Spark(a):  # the light that a guardian keeps, about 4 studs tall
    for i in range(4):
        with a.move(at(rz=45 * i)):
            a.hull("NeonWhite", [(0, 0, 2.2 if i % 2 == 0 else 1.4), (0, 0, -2.2 if i % 2 == 0 else -1.4), (.4, 0, 0), (-.4, 0, 0), (0, .4, 0), (0, -.4, 0)])
    a.hull("NeonWhite", [(1.7, 0, 0), (-1.7, 0, 0), (0, .4, .4), (0, .4, -.4), (0, -.4, .4), (0, -.4, -.4)])
    a.hull("NeonWhite", [(0, 1.7, 0), (0, -1.7, 0), (.4, 0, .4), (.4, 0, -.4), (-.4, 0, .4), (-.4, 0, -.4)])


@thing
def Bolt(a):
    """The little robot that tells the story, 4 studs tall; it hovers, so its feet are a flame ring."""
    a.lathe("#3FA9FF", [(.5, .4), (1.05, .9), (1.2, 1.7), (.8, 2.2)], 10, angle=1)
    a.cyl("NeonCyan", .52, .22, at(z=.2), 9, angle=1)
    a.torus("White", 1.2, .16, at(z=1.45), 12, 4, angle=1)
    a.cyl("Gold", .36, .2, at(0, -1.02, 1.5, rx=90), 8, angle=1)
    a.box("White", 2.7, 2, 1.7, at(z=2.35), .45, angle=1)
    a.box("#0B1030", 2.1, .3, 1.15, at(0, -.96, 2.62), .16, angle=1)
    for x in (-.5, .5):
        a.ball("NeonCyan", .3, at(x, -1.12, 3.26, s=(1, .4, 1.25)), 1)
        a.cyl("#3FA9FF", .42, .3, at(x * 2.6 + (.15 if x > 0 else -.15), 0, 3.2, ry=90 if x > 0 else -90), 9, angle=1)
        a.tube("#8C93A8", [(x * 2.3, 0, 1.8), (x * 3.4, -.3, 1.5), (x * 3.6, -.9, 1.7)], .15, 6, 1)
        a.ball("White", .3, at(x * 3.6, -1, 1.75), 1, angle=1)
    a.tube("NeonCyan", [(-.4, -1.14, 2.92), (0, -1.16, 2.8), (.4, -1.14, 2.92)], .06, 5, 1)
    a.tube("#8C93A8", [(.4, 0, 4), (.5, 0, 4.6)], .08, 5, 1)
    a.ball("NeonGold", .24, at(.5, 0, 4.7), 1)
