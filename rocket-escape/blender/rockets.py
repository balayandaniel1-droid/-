"""The 15 rockets. Each one has its own silhouette, not a recolour."""
import math
from kit import at, rot

ROCKETS = {}


def rocket(name, *nozzles):
    """nozzles: (x, y, z, radius) — where the engine flame starts."""
    def wrap(fn):
        ROCKETS[name] = (fn, nozzles)
        return fn
    return wrap


def window(a, r, dist, z, frame="Grey", glass="Window", tilt=0):
    with a.move(0, -dist, z, rx=90 + tilt):
        a.cyl(frame, r * 1.32, .5, seg=12, bevel=.12)
        a.cyl(glass, r, .62, seg=12, bevel=.08)


def nozzle(a, r, h, x=0, y=0, z=0, mat="Dark", rim="Grey"):
    a.lathe(mat, [(r, 0), (r * .62, h * .7), (r * .5, h)], 12, at(x, y, z))
    a.cyl(rim, r * 1.08, h * .16, at(x, y, z), seg=12)


@rocket("StarterRocket", (0, 0, .6, 1.7))
def starter(a):
    a.lathe("White", [(1.7, 1.6), (2.6, 3.2), (3.15, 6), (3.1, 8.6), (2.55, 11.2), (1.95, 12.8)], 14)
    a.lathe("Red", [(2.02, 12.7), (1.2, 14.6), (0, 16.4)], 14)
    a.lathe("Red", [(2.1, .9), (2.35, 1.5), (1.85, 2.1)], 14)
    nozzle(a, 1.7, 1.2, z=.3)
    window(a, 1.35, 2.75, 8.2, "Grey")
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("Red", [(2.4, 5.4), (4.2, 3.2), (4.5, 0), (3.6, .2), (3, 1.6), (2.1, 2)], .7)


@rocket("MiniExplorer", (0, 0, 1.6, 1.5))
def mini(a):
    a.lathe("Yellow", [(2, 2.6), (3.3, 3.6), (3.5, 6.4), (3.1, 8.2)], 12)
    a.cyl("White", 3.62, .9, at(z=5.2), seg=12, bevel=.15)
    a.dome("Glass", 2.9, at(z=8.4), 14, 4, 1.05)
    a.cyl("Dark", 3.2, .45, at(z=8.1), seg=12, bevel=.1)
    a.ball("Orange", 1.05, at(z=9.4), 1)
    a.cyl("Metal", .1, 1.9, at(z=11.3), seg=6)
    a.ball("NeonRed", .34, at(z=13.3), 1)
    nozzle(a, 1.5, 1.4, z=1.3)
    for i, s in a.ring(2, 3.9):
        with s:
            a.lathe("White", [(.5, 3), (1.05, 3.6), (1.05, 6.2), (.7, 7), (0, 7.6)], 10)
            a.cyl("Orange", 1.12, .5, at(z=4.4), seg=10)
            nozzle(a, .7, .8, z=2.3)
    for i, s in a.ring(4, 0, 45):
        with s:
            a.tube("Metal", [(2.4, 0, 3.4), (4.3, 0, 1.2), (4.9, 0, .35)], .24, 6)
            a.cyl("Dark", .85, .35, at(4.9), seg=8, bevel=.08)
    window(a, .8, 3.1, 6.9, "White")


@rocket("BlueComet", (0, 0, .4, 1.25))
def comet(a):
    a.lathe("Blue", [(1.35, 1), (1.9, 4), (1.95, 8), (1.6, 12), (1.1, 15.5)], 14)
    a.lathe("White", [(1.13, 15.4), (.6, 18.4), (.16, 21), (0, 23)], 14)
    for z in (6.2, 7.4):
        a.cyl("White", 2.02, .5, at(z=z), seg=14, bevel=.1)
    a.cyl("NeonCyan", 1.5, .4, at(z=13), seg=14)
    nozzle(a, 1.3, 1.4)
    for i, s in a.ring(4, 0, 45):
        with s:
            a.slab("DeepBlue", [(1.7, 8), (2.4, 6.4), (5.2, -.8), (4.4, -1), (3, 1.2), (1.4, 1.8)], .45)
            a.slab("NeonCyan", [(4.4, 1.6), (5.35, -.9), (5.55, -.9), (4.7, 1.7)], .28, bevel=0)
    window(a, .8, 1.65, 10.4, "White")
    for i, s in a.ring(2, 0, 0):
        with s:
            a.slab("White", [(1.5, 13.5), (3.1, 11), (3.1, 10.4), (1.7, 11)], .35)


@rocket("ThunderX", (2.4, 2.4, .3, 1), (-2.4, 2.4, .3, 1), (2.4, -2.4, .3, 1), (-2.4, -2.4, .3, 1))
def thunder(a):
    a.lathe("Black", [(2, 1.5), (2.4, 2.4), (2.4, 12), (1.9, 14)], 8, angle=1)
    a.lathe("Yellow", [(1.95, 13.9), (1.5, 15.8), (.7, 17.6), (0, 18.6)], 8, angle=1)
    for z in (4, 9.6):
        a.cyl("Yellow", 2.55, .7, at(z=z), seg=8, angle=1)
    for i, s in a.ring(4, 3.4, 45):
        with s:
            a.lathe("Yellow", [(.8, 1.4), (1.15, 2), (1.15, 7.4), (.75, 9)], 8, angle=1)
            a.lathe("Black", [(.77, 8.9), (0, 10.8)], 8, angle=1)
            nozzle(a, 1, 1.3)
            a.slab("Black", [(.9, 6), (3.6, 3), (3.9, .4), (2.7, 1.2), (.9, 1.8)], .5)
            a.slab("NeonGold", [(3.55, 3.1), (3.75, 3), (4.05, .4), (3.85, .3)], .3, bevel=0)
    bolt = [(.2, 2.7), (-.9, .1), (-.1, .1), (-.5, -2.3), (1, .7), (.2, .7), (.9, 2.7)]
    a.slab("NeonGold", bolt, .3, at(0, -2.4, 7.4), bevel=0)
    a.slab("NeonGold", bolt, .3, at(0, 2.4, 7.4, rz=180), bevel=0)
    window(a, .75, 1.75, 12.6, "Yellow")


@rocket("SpaceRunner", (0, .2, .2, 1.1), (1.7, .6, .2, .75), (-1.7, .6, .2, .75))
def runner(a):
    # a shuttle: belly at +Y, cockpit at -Y
    a.lathe("White", [(1.9, 1.4), (2.3, 2.4), (2.3, 11.5), (1.95, 14), (1.25, 16.2), (.5, 17.5), (0, 17.9)], 14, at(s=(1, 1.05, 1)))
    a.lathe("Black", [(1.6, 1.6), (2.1, 3), (2.1, 11.6), (1.75, 14.2), (1, 16.3), (0, 17.6)], 14, at(0, .55, 0, s=(1.02, 1, 1)))
    wing = [(1.6, 9.6), (3, 6.4), (6.6, 2.6), (6.6, 1), (1.6, 1)]
    for sx in (1, -1):
        a.slab("White", [(x * sx, z) for x, z in wing], .55, at(0, .9, 0))
        a.slab("Orange", [(5.4 * sx, 3.9), (6.7 * sx, 2.6), (6.7 * sx, .9), (5.4 * sx, .9)], .66, at(0, .9, 0))
        a.lathe("White", [(.8, 1), (1, 2.2), (.9, 4), (0, 5.2)], 10, at(1.5 * sx, -.9, 0))
    with a.move(rz=-90):
        a.slab("Orange", [(1.8, 6.4), (4.8, 2.4), (5.1, .4), (3.7, .4), (1.8, 2)], .5)
    for x in (-.72, 0, .72):
        a.box("Window", .6, .3, .95, at(x, -2.2 + abs(x) * .3, 12.7, rx=-9, rz=x * 26), .06)
    a.box("Orange", .5, .3, 7, at(1.15, -2.06, 4, rz=28), .05)
    a.box("Orange", .5, .3, 7, at(-1.15, -2.06, 4, rz=-28), .05)
    nozzle(a, 1.15, 1.7, 0, .2)
    nozzle(a, .8, 1.4, 1.7, .6)
    nozzle(a, .8, 1.4, -1.7, .6)


@rocket("FalconPro", *[(1.35 * math.cos(math.pi / 3 * i), 1.35 * math.sin(math.pi / 3 * i), .3, .6) for i in range(6)], (0, 0, .3, .6))
def falcon(a):
    a.cyl("White", 2.2, 12.2, at(z=1.7), 16, bevel=.12)
    a.cyl("Black", 2.24, 2.2, at(z=13.8), 16, bevel=.08)
    a.cyl("White", 2.2, 4, at(z=16), 16, bevel=.08)
    a.lathe("White", [(2.2, 19.9), (2.75, 21), (2.75, 23.4), (2.1, 25.8), (1, 27.4), (0, 27.9)], 16)
    a.cyl("Blue", 2.8, .6, at(z=21.6), 16)
    a.cyl("Grey", 2.26, .4, at(z=5), 16)
    a.cyl("Black", 2.3, 1.3, at(z=1.1), 16, bevel=.15)
    for i, s in a.ring(6, 1.35):
        with s:
            nozzle(a, .6, 1.1)
    nozzle(a, .6, 1.1)
    for i, s in a.ring(4, 2.25, 45):
        with s:
            a.slab("Dark", [(-.1, 7.8), (.55, 6.8), (.8, 1.4), (.3, .9), (-.1, 1)], .9)
            a.tube("Metal", [(.4, 0, 5.4), (3.2, 0, .3)], .2, 6)
            a.cyl("Dark", .7, .3, at(3.3), 8, bevel=.06)
        with a.move(rot(z=45 + 90 * i) @ at(2.3, 0, 14.6)):
            for k in range(3):
                a.box("Metal", 1.7, .16, .22, at(.95, -.55 + .55 * k, 0), 0)
                a.box("Metal", .16, 1.3, .22, at(.35 + .62 * k, 0, 0), 0)
    a.slab("Blue", [(-.55, 0), (0, 2.4), (.55, 0), (0, .5)], .2, at(0, -2.24, 8.6), bevel=0)
    window(a, .7, 2.45, 23, "Grey")


@rocket("Nebula", (0, 0, .4, 1.5))
def nebula(a):
    a.lathe("GlassViolet", [(1.7, 3), (3, 5.2), (3.3, 8.5), (2.7, 12), (1.6, 14.6)], 16)
    a.lathe("NeonViolet", [(.5, 3.4), (1.35, 6), (1.5, 8.6), (1.1, 11.6), (.4, 14)], 8, angle=1)
    a.lathe("DeepViolet", [(1.7, 14.4), (1, 16.8), (0, 19.4)], 16)
    a.lathe("DeepViolet", [(1.2, 1), (2, 2), (1.9, 3.2)], 16)
    nozzle(a, 1.5, 1.2, rim="NeonPink")
    for k in range(2):
        pts = []
        for i in range(37):
            t = i / 36
            ang = t * math.pi * 3 + k * math.pi
            r = 3.75 * math.sin(math.pi * (.2 + .68 * t)) + .35
            pts.append((r * math.cos(ang), r * math.sin(ang), 2.4 + 12.4 * t))
        a.tube("NeonPink" if k else "Violet", pts, [.12 + .3 * math.sin(math.pi * i / 36) for i in range(37)], 7)
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("Violet", [(1.7, 4.6), (3.6, 5.4), (5, 3.2), (4.9, .2), (4.1, 2.2), (3, 2.7), (1.7, 2.2)], .5)
            a.crystal("NeonViolet", .42, 2, at(4.95, 0, 2.7))


@rocket("Titan", (0, 0, .2, 2), (5, 0, .2, 1.4), (-5, 0, .2, 1.4), (0, 5, .2, 1.4), (0, -5, .2, 1.4))
def titan(a):
    a.cyl("Light", 3.5, 15, at(z=2.2), 16, bevel=.3)
    a.lathe("Red", [(3.5, 17), (3.1, 19.4), (2, 21.8), (.8, 23), (0, 23.2)], 16)
    for z in (4, 8.2, 12.4):
        a.cyl("Dark", 3.68, .8, at(z=z), 16, bevel=.12)
    for i in range(4):
        with a.move(rot(z=45 + 90 * i)):
            a.box("Grey", .7, 1.8, 11, at(3.4, 0, 4.4), .15)
    for i, s in a.ring(4, 5):
        with s:
            a.cyl("Red", 1.7, 11, at(z=1.6), 12, bevel=.2)
            a.lathe("White", [(1.7, 12.5), (1.2, 14.4), (0, 15.8)], 12)
            a.cyl("Dark", 1.85, .7, at(z=3.4), 12)
            a.cyl("Dark", 1.85, .7, at(z=9.6), 12)
            a.box("Yellow", .3, 1.2, 1.2, at(1.62, 0, 6), .06)
            nozzle(a, 1.45, 1.7)
            a.box("Metal", 1.4, .7, .7, at(-1.6, 0, 3.4), .1)
            a.box("Metal", 1.4, .7, .7, at(-1.6, 0, 9.6), .1)
            a.slab("Dark", [(1.6, 5), (3.6, 2.4), (3.8, 0), (1.6, .8)], .6)
    nozzle(a, 2.1, 2.3)
    window(a, 1.1, 3.0, 18.4, "Dark", tilt=-12)


@rocket("GalaxyRider", (0, 0, 1.2, 1.6), (4.6, 0, 4.9, .5), (-4.6, 0, 4.9, .5))
def rider(a):
    # pink cruiser held inside a hyper-ring
    a.lathe("White", [(1.2, 2.2), (2.2, 3.8), (2.5, 7), (2.2, 11), (1.4, 15), (.6, 18), (0, 19.4)], 14)
    a.lathe("Pink", [(1.4, 2.4), (2.36, 3.9), (2.64, 6.6), (2.5, 8.6)], 14)
    a.lathe("DeepPink", [(1.02, 16.6), (.55, 18.4), (0, 20.2)], 14)
    a.torus("White", 5.2, .75, at(z=6.4, s=(1, 1, 1.9)), 26, 8)
    a.torus("NeonCyan", 5.2, .8, at(z=6.4, s=(1, 1, .5)), 26, 8)
    for i, s in a.ring(4, 0, 0):
        with s:
            a.slab("Pink", [(2.2, 8.2), (4.7, 7.5), (4.7, 5.4), (2.2, 4.6)], .55)
    for sx in (1, -1):
        a.slab("DeepPink", [(5.7 * sx, 8), (8.2 * sx, 4.2), (8.4 * sx, 1.6), (7.2 * sx, 3.2), (5.7 * sx, 4.8)], .5)
        nozzle(a, .55, .9, 4.6 * sx, 0, 4.4)
    a.ball("Black", 1.5, at(0, -1.45, 11.2, rx=-8, s=(.95, .75, 1.9)), 2)
    a.ball("Window", 1.38, at(0, -1.62, 11.4, rx=-8, s=(.85, .72, 1.7)), 2)
    nozzle(a, 1.6, 1.5, z=1)


@rocket("SolarFlare", (0, 0, 0, 1.4), (3.6, 1.2, 1.2, .8), (-3.6, 1.2, 1.2, .8), (0, -3.4, 1.2, .8))
def flare(a):
    a.lathe("Black", [(1.6, 1.2), (2.2, 2.6), (2.1, 9)], 10, angle=1)
    a.ball("NeonOrange", 2.05, at(z=11.2), 2)
    for i in range(3):
        a.torus("Black", 2.3, .28, at(z=11.2, rx=90, rz=60 * i), 18, 6)
    a.lathe("Orange", [(1.9, 13.3), (1.5, 17), (.9, 20.6), (0, 24.5)], 10, angle=1)
    a.cyl("NeonOrange", 1.72, .4, at(z=16), 10)
    a.cyl("NeonOrange", 1.35, .4, at(z=18.6), 10)
    a.lathe("Black", [(2.15, 8.8), (2.4, 9.4), (1.6, 9.8)], 10, angle=1)
    flame = [(1.8, 9.4), (2.9, 9.2), (3.4, 11.6), (4.6, 8), (5, 9.6), (6.2, 4.6), (6.4, 6), (7, 1), (6, .2), (4.6, 1.6), (1.8, 2.6)]
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("DeepRed", flame, .6)
            a.slab("NeonOrange", [(1.8, 7), (3.2, 7.6), (4.4, 4.6), (5.4, 1.9), (3.8, 2.6), (1.8, 3.4)], .72, bevel=0)
    for i, s in a.ring(3, 3.7, 90):
        with s:
            a.lathe("Orange", [(.7, 2), (1, 3), (.9, 7), (0, 10.4)], 8, angle=1)
            a.cyl("Black", 1.06, .6, at(z=4), 8, angle=1)
            nozzle(a, .85, 1.1, z=1, rim="NeonOrange")
    nozzle(a, 1.5, 1.6, rim="NeonOrange")


@rocket("CosmicBeast", (0, 0, .4, 1.5))
def beast(a):
    # a hungry space dragon: jaws up
    a.lathe("DeepGreen", [(1.4, 1.4), (2.6, 3), (3.3, 6.5), (3.3, 9.5), (2.8, 12.2)], 12)
    a.lathe("Skin", [(1, 2), (2, 3.4), (2.6, 6.6), (2.6, 9.4), (2, 11.6)], 12, at(0, -1.05, 0, s=(.86, 1, 1)))
    # upper and lower jaw
    a.lathe("DeepGreen", [(2.9, 12), (3.3, 13.4), (2.7, 16.2), (1.4, 18.6), (0, 19.2)], 12, at(0, 1.0, .1, rx=-14, s=(1, .62, 1)))
    a.lathe("DeepGreen", [(2.8, 12), (2.9, 13), (2.3, 15), (1, 16.8), (0, 17.1)], 12, at(0, -1.7, -.6, rx=17, s=(1, .45, 1)))
    a.ball("NeonPink", 1.9, at(0, -.4, 13), 1)
    for i in range(7):
        ang = math.radians(-20 + 220 / 6 * i)
        a.cone("White", .36, 1.5, at(2.1 * math.cos(ang), .1 + .9 * math.sin(ang) * .6, 14.7 - abs(math.cos(ang)) * .8, rx=20), 5, 1)
    for i in range(5):
        ang = math.radians(200 + 35 * i)
        a.cone("White", .34, 1.3, at(2 * math.cos(ang), -.9 + 1.2 * math.sin(ang) * .6, 14 - abs(math.cos(ang)), rx=-10), 5, 1)
    for sx in (1, -1):
        a.ball("NeonGold", .85, at(2.45 * sx, .2, 15.2 - .2), 2)
        a.ball("Black", .42, at(3.05 * sx, -.15, 15.1, s=(.6, .8, 1.4)), 1)
        a.tube("Cream", [(1.7 * sx, 2, 15.5), (3 * sx, 3, 17), (3.2 * sx, 2.9, 19.4), (2.6 * sx, 2.4, 21)], [.62, .5, .3, .05], 7)
        a.slab("Skin", [(3 * sx, 9.8), (5.6 * sx, 11.8), (8 * sx, 9), (7.2 * sx, 7), (6.4 * sx, 7.8), (5.6 * sx, 5.2), (4.7 * sx, 6.6), (3 * sx, 4.6)], .4)
        a.tube("DeepGreen", [(3 * sx, -.25, 9.6), (5.6 * sx, -.25, 11.7), (8 * sx, -.25, 9)], [.4, .32, .1], 6)
    for k in range(6):
        a.cone("Orange", .75 - .06 * k, 1.9, at(0, 2.7 - abs(k - 2) * .16, 3.4 + 1.6 * k, rx=-62), 4, 1)
    with a.move(rz=90):
        a.slab("Orange", [(1.6, 4), (4.2, 3.2), (5.2, .2), (3.6, 1), (1.6, 1.8)], .5)
    for sx in (1, -1):
        a.slab("Orange", [(1.7 * sx, 4.4), (4 * sx, 3), (4.8 * sx, 0), (3.2 * sx, 1), (1.7 * sx, 2)], .5)
    nozzle(a, 1.5, 1.4, z=.2)


@rocket("QuantumX", (0, 0, .6, 1.6))
def quantum(a):
    # floating hexagonal segments around a light core
    a.lathe("NeonCyan", [(.55, 1), (.75, 4), (.75, 17), (.2, 19)], 6, angle=1)
    segs = [(2.0, 2.7, 2.4, 2.6, "White"), (2.75, 2.9, 5.4, 3.4, "Navy"), (2.85, 2.5, 9.2, 2.8, "White"), (2.35, 1.9, 12.4, 2.4, "Navy")]
    for i, (r1, r2, z, h, m) in enumerate(segs):
        with a.move(rz=15 * i):
            a.lathe(m, [(r1 - .3, z), (r1, z + .3), (r2, z + h - .3), (r2 - .3, z + h)], 6, angle=1)
            a.cyl("NeonCyan", max(r1, r2) + .05, .22, at(z=z + h * .5), 6, angle=1)
    a.lathe("White", [(1.7, 15.2), (1.85, 15.6), (.9, 18.6), (0, 20.6)], 6, angle=1)
    for i, s in a.ring(3, 0, 30):
        with s:
            with a.move(4.7, 0, 4.4):
                a.box("White", .7, 1.6, 5.6, bevel=.3)
                a.box("NeonBlue", .8, .4, 4.2, at(.05, 0, .7), 0)
                a.crystal("Navy", .75, 2.6, at(z=5.8), 4)
                a.crystal("Navy", .75, 2.6, at(z=-.2, rx=180), 4)
            a.box("NeonCyan", 2, .16, .16, at(3.4, 0, 6), 0)
            a.box("NeonCyan", 2, .16, .16, at(3.4, 0, 8.6), 0)
    for i in range(6):
        with a.move(rot(z=60 * i + 10) @ at(3.7, 0, 12.8 + (i % 3) * 1.1, 45, 45, 20)):
            a.box("NeonCyan" if i % 2 else "White", .5, .5, .5, bevel=.05)
    nozzle(a, 1.7, 1.6, z=.4, mat="Navy", rim="NeonCyan")


@rocket("DarkMatter", (0, 0, 1.4, 1.4))
def dark(a):
    a.ball("NeonViolet", 2.3, at(z=9.6), 2)
    a.torus("NeonPink", 4.2, .16, at(z=9.6, rx=24, ry=12), 30, 6)
    a.torus("NeonViolet", 5, .13, at(z=9.6, rx=-28, ry=18), 30, 6)
    # shards orbiting the core form the hull
    for i, s in a.ring(6, 0):
        with s:
            a.slab("Black", [(2.1, 14.8), (.5, 21 - (i % 2) * 2.2), (1.7, 13.8), (3.3, 9.8), (2.6, 5.4), (1.4, 2.4), (2.6, 3.4), (4, 7.6), (4.1, 11.2)], .9, bevel=.18)
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("Black", [(3.4, 7.8), (6.4, 5.4), (7.4, -.4), (5.8, 2.6), (4.6, 3.4), (3, 4)], .6, bevel=.15)
            a.slab("NeonViolet", [(6.5, 5.3), (6.8, 5), (7.7, -.6), (7.4, -.5)], .34, bevel=0)
            a.crystal("Black", .55, 2.6, at(5.2, 0, 12.4, ry=14), 5)
    a.crystal("Black", 1.5, 5.6, at(z=6.6, rx=180), 6)
    a.lathe("DeepViolet", [(1.4, 1), (.9, 2.4), (.7, 3.4)], 6, angle=1)
    a.crystal("NeonViolet", .55, 4.2, at(z=17.8), 6)


@rocket("Infinity", (2.9, 0, .4, 1.1), (-2.9, 0, .4, 1.1))
def infinity(a):
    # twin hulls tied by a vertical infinity loop
    for sx in (1, -1):
        with a.move(2.9 * sx):
            a.lathe("White", [(1, 1.4), (1.5, 2.6), (1.6, 6), (1.3, 10), (.7, 13), (0, 15)], 12)
            a.cyl("Gold", 1.68, .6, at(z=4), 12, bevel=.1)
            a.lathe("Gold", [(.78, 12.7), (.4, 14.3), (0, 15.8)], 12)
            nozzle(a, 1.15, 1.4, mat="DeepGold", rim="NeonGold")
        a.slab("Gold", [(4.2 * sx, 6.4), (6.6 * sx, 3.4), (7 * sx, -.2), (5.6 * sx, 1.2), (4.2 * sx, 2)], .5)
    pts, rad = [], []
    for i in range(65):
        t = 2 * math.pi * i / 64
        d = 1 + math.sin(t) ** 2
        # lemniscate standing upright, the crossing passes front-to-back
        pts.append((4.3 * math.sin(t) * math.cos(t) / d * 1.5, -1.0 * math.sin(t) * (1 if True else 0), 13.2 + 8.6 * math.cos(t) / d))
        rad.append(.62)
    a.tube("NeonGold", pts, rad, 8)
    a.ball("White", 1.75, at(z=9.4), 2)
    a.ball("Window", 1.3, at(0, -.75, 9.7), 2)
    a.torus("Gold", 1.85, .3, at(z=9.4), 20, 6)
    for z in (4.3, 7.6):
        a.box("Gold", 3.4, .8, .7, at(0, 0, z), .15)
    a.crystal("NeonWhite", .6, 2.6, at(z=21.6), 6)


@rocket("UniverseOne", (0, 0, .2, 2), (4.6, 0, 1.4, 1), (-4.6, 0, 1.4, 1), (0, 4.6, 1.4, 1), (0, -4.6, 1.4, 1))
def universe(a):
    a.lathe("Navy", [(2.2, 2), (3.3, 4), (3.6, 9), (3.2, 15), (2.4, 19)], 16)
    for i in range(8):
        with a.move(rot(z=45 * i)):
            a.slab("Gold", [(2.3, 2.2), (3.5, 4), (3.8, 9), (3.4, 15), (2.6, 19.2), (2.2, 19), (3, 15), (3.4, 9), (3, 4)], .3, bevel=0)
    a.lathe("Gold", [(2.7, 18.9), (2.9, 19.6), (2.3, 20.2)], 16)
    a.crystal("Glass", 2.2, 9.6, at(z=20), 8, tip=.62, base=.95)
    a.crystal("NeonGold", 1, 6.6, at(z=20.2), 6, tip=.6)
    a.cyl("NeonCyan", 3.72, .35, at(z=8.4), 16)
    a.cyl("NeonCyan", 3.56, .35, at(z=12.4), 16)
    a.torus("Gold", 7, .34, at(z=11.4, rx=16, ry=8), 36, 6)
    a.torus("NeonCyan", 8.4, .16, at(z=11.4, rx=-14, ry=-10), 36, 6)
    for (x, y, z, r, m) in ((6.7, 1.5, 10.8, 1.15, "Blue"), (-6.4, 2.6, 13.1, .9, "Orange"), (-2.6, -7.8, 13.4, .75, "Pink"), (4.4, 7, 9, .65, "NeonGreen")):
        a.ball(m, r, at(x, y, z), 2)
    a.torus("Cream", 1.55, .16, at(-6.4, 2.6, 13.1, rx=24), 20, 5, squash=.4)
    for i, s in a.ring(4, 4.6):
        with s:
            a.lathe("White", [(1, 2.4), (1.3, 3.4), (1.2, 7), (.6, 9.4), (0, 10.8)], 12)
            a.cyl("Gold", 1.38, .5, at(z=4.6), 12)
            nozzle(a, 1.05, 1.4, z=1.2, mat="DeepGold", rim="NeonCyan")
            a.slab("White", [(1.1, 7), (4, 5), (5.8, 0), (4, 1.6), (1.1, 2.6)], .6)
            a.slab("Gold", [(3.9, 5.2), (4.3, 5), (6.2, -.2), (5.7, 0)], .74, bevel=0)
    nozzle(a, 2.2, 2.2, mat="DeepGold", rim="NeonGold")
    a.cyl("Gold", 1.9, .4, at(0, -3.15, 15.2, rx=84), 5, angle=1)
