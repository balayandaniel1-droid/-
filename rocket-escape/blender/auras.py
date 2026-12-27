"""Auras of the enchantments: they turn around a pet. Radius about 5, the ground is z = 0.
The client scales them to the pet (client/World/Enchant)."""
import math
import random
import bpy  # noqa: must come before mathutils
from kit import at

AURAS = {}
R = 4.7


def aura(fn):
    AURAS["Aura" + fn.__name__] = (fn, None)
    return fn


def hoop(a, mat, r=R, z=.25, t=.12, arc=360, start=0, n=28):
    """A flat glowing ring on the ground."""
    a.revolve(mat, [(r - t, z - .05), (r + t, z - .05), (r + t, z + .05), (r - t, z + .05)], n, None, 1, arc, start)


def dart(a, mat, long, wide, thick, m):
    a.hull(mat, [(0, 0, long), (wide / 2, 0, long * .3), (-wide / 2, 0, long * .3), (0, thick / 2, long * .3), (0, -thick / 2, long * .3), (0, 0, 0)], m)


def gem(a, mat, r, m, tall=1.5, n=5):
    a.hull(mat, [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), 0) for i in range(n)] + [(0, 0, r * tall), (0, 0, -r * tall)], m)


@aura
def Wind(a):
    """Streams of air wind upwards."""
    for i in range(3):
        for k, (r, z, w, mat) in enumerate(((R, .5, .3, "*8CFFD2"), (R - .5, 2.4, .22, "*E8FFF6"))):
            path, width = [], []
            for j in range(11):
                t = math.radians(120 * i + 55 * k + j * 11)
                path.append(((r + .25 * math.sin(j * .6)) * math.cos(t), (r + .25 * math.sin(j * .6)) * math.sin(t), z + j * .17))
                width.append(max(.02, w * math.sin(math.pi * min(1, (j + .4) / 10.6))))
            a.tube(mat, path, width, 5, angle=1)
        t = math.radians(120 * i + 20)
        a.hull("*8CFFD2", [(x, y, z) for x, y, z in ((0, .35, 0), (0, -.35, 0), (.12, 0, .1), (-.12, 0, .1), (0, 0, .75), (0, 0, -.55))], at(4 * math.cos(t), 4 * math.sin(t), 3.4 + .5 * i, rz=120 * i, ry=30))


@aura
def Frost(a):
    hoop(a, "*8FE9FF")
    rnd = random.Random(2)
    for i, m in a.ring(9, R, 0, .1):
        with m:
            k = 1 if i % 3 == 0 else .62
            a.crystal("Ice", .3 * k, 1.9 * k, at(ry=16), 5)
            a.crystal("*8FE9FF", .2 * k, 1.2 * k, at(.3, .25, 0, ry=34, rx=-14), 5)
            a.crystal("Ice", .18 * k, 1 * k, at(.1, -.35, 0, rx=26), 5)
    for i, m in a.ring(3, R - .3, 40):  # snowflakes
        with m:
            with a.move(at(z=3 + .7 * i, rz=90, rx=8)):
                for t in range(0, 180, 60):
                    a.box("*E6FBFF", .13, .13, 1.5, at(ry=t) @ at(z=-.75), 0, angle=1)
                for t in range(0, 360, 60):
                    for s in (38, -38):
                        a.box("*E6FBFF", .1, .1, .34, at(ry=t) @ at(z=.42) @ at(ry=s), 0, angle=1)


@aura
def Fire(a):
    hoop(a, "*FF6A1F", R, .2, .16)
    for i, m in a.ring(10, R, 0, .1):
        with m:
            k = (1, .7, .85, .6, .95)[i % 5]
            lean = at(rx=-16, ry=-6)
            a.lathe("*FF6A1F", [(.24 * k, 0), (.46 * k, .55 * k), (.2 * k, 1.5 * k), (0, 2.3 * k)], 5, lean, 1)
            a.lathe("*FFD23D", [(.16 * k, 0), (.28 * k, .4 * k), (0, 1.35 * k)], 5, lean @ at(.24 * k, -.12 * k, 0), 1)
    for i, m in a.ring(5, R - .5, 30):  # sparks
        with m:
            gem(a, "*FFB52E", .17, at(z=2.5 + .55 * (i * 2 % 5)), 1.5, 4)


@aura
def Storm(a):
    hoop(a, "*FFF08A", R, .25, .09)
    bolt = ((0, 1.7), (.5, .3), (.16, .3), (.42, -1), (-.42, .55), (-.05, .55), (-.3, 1.7))
    for i, m in a.ring(6, R, 0):
        with m:
            k = 1.15 if i % 2 == 0 else .8
            a.slab("*FFE52E", [(x * k, z * k) for x, z in bolt], .24, at(z=1.5 * k if i % 2 == 0 else 3.4, rz=90), bevel=0)
    for i in range(3):  # sparks between them
        path = []
        for j in range(7):
            t = math.radians(120 * i + 30 + j * 10)
            r = R - .25 + (.3 if j % 2 else -.25)
            path.append((r * math.cos(t), r * math.sin(t), .9 + (.5 if j % 2 else 0)))
        a.tube("*FFFBD0", path, [.02, .1, .1, .1, .1, .1, .02], 4, angle=1)


@aura
def Shadow(a):
    hoop(a, "*A24DFF", R, .25, .1)
    for i, m in a.ring(9, R, 0, .05):
        with m:
            k = 1 if i % 3 == 0 else .65
            a.hull("#1C1236", [(0, .5 * k, 0), (0, -.5 * k, 0), (.28 * k, 0, 0), (-.28 * k, 0, 0), (-.5 * k, .2, 1.3 * k), (-1.15 * k, .55 * k, 2.6 * k)], at(rz=0))
            a.hull("*A24DFF", [(.3 * k, .14 * k, .1), (.3 * k, -.14 * k, .1), (-.1 * k, 0, 1.2 * k), (.1 * k, .1 * k, .7 * k), (.36 * k, 0, .3)])
    for i, m in a.ring(3, R - .4, 20):  # wisps: burning eyes in the dark
        with m:
            with a.move(at(z=3.1 + .55 * i, rz=90)):
                a.ball("#1C1236", .52, None, 1, angle=1)
                a.hull("#1C1236", [(.4, 0, .1), (-.4, 0, .1), (0, .3, .2), (.2, .2, 1.05)])
                for s in (1, -1):
                    a.hull("*D29BFF", [(s * x, -.5, z) for x, z in ((.08, -.02), (.34, .16), (.3, -.1))] + [(s * .2, -.36, .02)])


@aura
def Light(a):
    hoop(a, "*FFE98F", R, .25, .1)
    hoop(a, "Gold", R - .45, .2, .07)
    for i, m in a.ring(12, R, 0, .15):
        with m:
            dart(a, "*FFF6CF" if i % 2 == 0 else "Gold", 2.5 if i % 2 == 0 else 1.4, .5, .22, at(ry=14, rz=90 * 0) @ at(rz=90))
    for i, m in a.ring(4, R - .3, 22):
        with m:
            with a.move(at(z=3.5 + .35 * (i % 2), rz=90)):  # four-pointed stars
                for s, k in ((0, 1), (90, .62)):
                    a.hull("*FFF6CF", [(0, 0, .85 * k), (0, 0, -.85 * k), (.2, 0, 0), (-.2, 0, 0), (0, .12, 0), (0, -.12, 0)], at(ry=s))


@aura
def Rainbow(a):
    colors = ("*FF4D5E", "*FF9A2B", "*FFE23D", "*4DE06A", "*3DB8FF", "*B061FF")
    for i, mat in enumerate(colors):
        hoop(a, mat, R - .55 + .19 * i, .2, .08)
    for i in range(12):
        t = math.radians(30 * i)
        gem(a, colors[i % 6], .3, at(R * math.cos(t), R * math.sin(t), 1.3 + 1.1 * math.sin(3 * t)), 1.6, 6)
    for i in range(3):  # three arches of the rainbow lean on the ring
        for k in range(3):
            path = []
            for j in range(7):
                t, u = math.radians(120 * i + 60 + j * 9), math.sin(math.pi * j / 6)
                path.append(((R - .1) * math.cos(t), (R - .1) * math.sin(t), .3 + (3 - .34 * k) * u))
            a.tube(colors[(2 * k + i) % 6], path, .1, 4, angle=1)


@aura
def Cosmos(a):
    hoop(a, "*FF6BE8", R + .1, .25, .07)
    hoop(a, "*7DF3FF", R - .35, .25, .05)
    rnd = random.Random(5)
    for i in range(26):  # dust of a galaxy
        t, r = math.radians(i * 137.5), R + rnd.uniform(-.75, .4)
        gem(a, ("*FFFFFF", "*FF6BE8", "*7DF3FF")[i % 3], rnd.uniform(.08, .16), at(r * math.cos(t), r * math.sin(t), rnd.uniform(.4, 4.6)), 1.2, 4)
    for i, (mat, r, z) in enumerate((("#5B7BFF", .62, 2.4), ("#FF8A3D", .5, 3.6), ("#B45BFF", .56, 1.5))):
        t = math.radians(120 * i)
        with a.move(at(R * math.cos(t), R * math.sin(t), z, rx=20, ry=16)):
            a.ball(mat, r, None, 2, angle=1)
            if i != 1:
                a.revolve("*FFD98A" if i == 0 else "*FF6BE8", [(r * 1.35, -.03), (r * 1.85, 0), (r * 1.35, .03)], 14, None, 1)
            else:
                a.ball(mat + "+", r * .5, at(.12, -.2, .26), 1, angle=1)
    for i in range(3):  # comets
        t = math.radians(120 * i + 60)
        dart(a, "*FFFFFF", 1.8, .34, .3, at((R - .2) * math.cos(t), (R - .2) * math.sin(t), 2.1 + .8 * i, rz=120 * i + 60) @ at(rx=82))
