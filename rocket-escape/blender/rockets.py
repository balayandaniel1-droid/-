"""The 15 rockets. Each one has its own silhouette, not a recolour."""
import math
from kit import at, rot, star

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
    a.lathe("White", [(1.75, 1.7), (2.7, 3.4), (3.3, 6.2), (3.3, 8.6), (2.8, 11.2), (2.1, 13)], 18)
    a.lathe("Red", [(2.24, 12.9), (1.95, 14.2), (1.15, 16), (.3, 17.2), (0, 17.4)], 18)
    a.cyl("Light", 2.3, .4, at(z=12.6), 18, bevel=.1)
    a.lathe("Red", [(2.2, .9), (2.5, 1.6), (2.02, 2.4)], 18)
    nozzle(a, 1.7, 1.2, z=.3)
    window(a, 1.45, 2.92, 8.6, "Dark", "Window+")
    with a.move(0, -3.3, 9.15, rx=90):
        a.cyl("White", .32, .34, at(-.55, 0), 8)
    window(a, .55, 3.02, 5.4, "Dark", "Window+")
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("Red", [(2.5, 6), (4.5, 3.6), (5, 0), (4, .1), (3.2, 1.6), (2.1, 2.1)], .8, bevel=.16)
    a.cyl("Red-", .16, 1.3, at(z=17.2), 6)
    a.ball("Yellow", .42, at(z=18.7), 2)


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


@rocket("GalaxyRider", (3.3, .5, .3, 1.2), (-3.3, .5, .3, 1.2))
def rider(a):
    # a pink star cruiser standing on its tail
    a.lathe("White", [(1.5, 2.4), (2.3, 4.2), (2.5, 8.4), (2.1, 13), (1.3, 17.6), (.8, 19.6)], 14, at(s=(1, .82, 1)))
    a.lathe("DeepPink", [(.84, 19.5), (.4, 21.6), (0, 23)], 14, at(s=(1, .82, 1)))
    a.lathe("Pink", [(1.7, 2.2), (2.6, 4), (2.8, 8), (2.7, 10.6), (2.3, 12.4)], 14, at(0, .32, 0, s=(1, .82, 1)))
    a.ball("Black", 1.55, at(0, -1.05, 13, rx=-7, s=(.95, .8, 2)), 2)
    a.ball("Window", 1.42, at(0, -1.24, 13.1, rx=-7, s=(.84, .76, 1.8)), 2)
    for k in (1, -1):
        a.slab("Pink", [(2 * k, 12), (4.6 * k, 9.6), (9.6 * k, 3.4), (10.6 * k, .2), (8.4 * k, 1.8), (5.4 * k, 3), (2 * k, 3)], .55, at(0, .5, 0))
        a.slab("White", [(2 * k, 12.9), (4.8 * k, 10.2), (10 * k, 3.7), (11.1 * k, 0), (10.3 * k, .3), (9.3 * k, 3.4), (4.4 * k, 9.2), (2 * k, 11.4)], .8, at(0, .5, 0))
        a.slab("NeonCyan", [(4.9 * k, 7), (8.4 * k, 3.4), (8.2 * k, 2.9), (4.9 * k, 6.2)], .7, at(0, .5, 0), bevel=0)
        with a.move(3.3 * k, .5):
            a.lathe("White", [(1.3, 1.4), (1.7, 2.4), (1.7, 7.2), (1.2, 9.4), (.4, 10.9), (0, 11.1)], 14)
            a.cyl("DeepPink", 1.8, .9, at(z=3), 14, bevel=.12)
            a.cyl("NeonCyan", 1.76, .35, at(z=6.6), 14)
            nozzle(a, 1.3, 1.5, z=.1, rim="NeonCyan")
        with a.move(10.3 * k, .5, 0, rz=90):
            a.slab("DeepPink", [(-1.6, 4), (0, 5.4), (1.9, 1.2), (1.5, -.6), (-1, .8)], .4)
    with a.move(rz=90):
        a.slab("DeepPink", [(1.6, 10.4), (4.6, 5.4), (5, 1.4), (3.6, 2.6), (1.6, 3.4)], .55)
        a.slab("White", [(4.3, 5.9), (4.8, 5.2), (5.3, 1.2), (4.8, 1.6)], .7)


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


@rocket("CosmicBeast", (0, 0, .4, 1.6))
def beast(a):
    # a hungry monster with bat wings and rocket fire for a tail
    a.lathe("Green", [(1.7, 1.5), (3, 2.8), (4, 6), (4.2, 9.6), (3.8, 13), (2.7, 16), (1.3, 17.8), (0, 18.4)], 16)
    a.lathe("Skin+", [(1.3, 2.2), (2.6, 3.6), (3.35, 6), (3, 8.4)], 14, at(0, -.95, 0, s=(.86, 1, 1)))
    for z, w in ((3.9, 2.4), (5.3, 3), (6.7, 3)):
        a.box("Green", w, .3, .3, at(0, -4.1 + abs(z - 6.4) * .18, z), .08)
    # the mouth
    a.ball("Black", 3, at(0, -1.7, 10.2, s=(1.08, .93, .56)), 3)
    a.ball("DeepPink", 1.5, at(0, -3.3, 9.2, rx=16, s=(1.1, .72, .4)), 2)
    for i in range(7):
        t = math.radians((i - 3) * 19)
        a.cone("White", .5, 1.25 - .06 * abs(i - 3), at(3.15 * math.sin(t), -1.75 - 2.72 * math.cos(t), 11.5 - .07 * (i - 3) ** 2, rx=180), 5, 1)
    for i in range(6):
        t = math.radians((i - 2.5) * 19)
        a.cone("White", .46, 1.05, at(3.1 * math.sin(t), -1.75 - 2.66 * math.cos(t), 8.75 + .07 * (i - 2.5) ** 2), 5, 1)
    for k in (1, -1):
        a.ball("White", 1.35, at(1.45 * k, -2.55, 14), 2)
        a.ball("Black", .66, at(1.22 * k, -3.62, 14, s=(.9, .6, 1.2)), 2)
        a.ball("White", .2, at(1.42 * k, -4.0, 14.4), 1)
        a.box("DeepGreen", 2.7, .9, .75, at(1.5 * k, -3.05, 15, ry=-20 * k, rx=-10), .2)
        a.tube("Cream", [(1.9 * k, .2, 15.6), (3.5 * k, .3, 17.1), (4.1 * k, .2, 19.2), (3.5 * k, -.2, 21.2)], [.85, .7, .45, .06], 8)
        a.slab("Violet", [(3.6 * k, 12.4), (6.6 * k, 15.6), (11 * k, 12.4), (9.8 * k, 9.6), (8.6 * k, 10.4), (7.4 * k, 6.8), (5.9 * k, 8.2), (3.6 * k, 5.6)], .4, at(0, .8, 0))
        a.tube("DeepViolet", [(3.4 * k, .8, 11.6), (6.6 * k, .7, 15.6), (11.2 * k, .8, 12.3)], [.5, .42, .12], 7)
        a.tube("DeepViolet", [(6.6 * k, .7, 15.4), (7.4 * k, .7, 6.9)], [.3, .08], 6)
        a.tube("DeepViolet", [(6.6 * k, .7, 15.4), (9.8 * k, .7, 9.7)], [.3, .08], 6)
    for z, y, h in ((15.4, 2.9, 2), (12.8, 3.7, 2.7), (9.8, 4.1, 3), (6.8, 4.05, 2.6), (4.2, 3.4, 2)):
        a.cone("Orange", .95, h, at(0, y - .3, z, rx=-68, s=(.55, 1, 1)), 4, 1)
    for i, s in a.ring(3, 0, 30):
        with s:
            a.tube("Green", [(2.7, 0, 4.2), (4.6, 0, 3), (5, 0, 1)], [1.15, .95, .85], 9)
            a.ball("DeepGreen", 1.3, at(5.4, 0, .6, s=(1.3, 1.15, .55)), 2)
            for t in (-32, 0, 32):
                a.cone("Cream", .36, 1.1, rot(z=0) @ at(5.4 + 1.25 * math.cos(math.radians(t)), 1.25 * math.sin(math.radians(t)), .45, rz=t, ry=98), 5, 1)
    nozzle(a, 1.7, 1.6, z=.2)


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


@rocket("DarkMatter", (0, 0, .5, 1.9))
def dark(a):
    # a black hole caught between two halves of an obsidian ship
    a.lathe("Black", [(1.9, 1.6), (3.1, 3.2), (3.4, 5.2), (2.3, 7)], 6, rot(z=30), angle=1)
    a.lathe("Black", [(1.9, 13.4), (2.9, 15), (2.4, 18.4), (1.1, 23.2), (0, 27)], 6, rot(z=30), angle=1)
    a.lathe("NeonViolet", [(1.7, 6.9), (1.9, 7.3), (1, 7.7)], 6, rot(z=30), angle=1)
    a.lathe("NeonViolet", [(1, 12.7), (1.9, 13.1), (1.7, 13.5)], 6, rot(z=30), angle=1)
    a.ball("Black", 2.15, at(z=10.2), 3)
    a.torus("NeonWhite", 2.2, .16, at(z=10.2, rx=17, ry=10), 28, 6)
    a.revolve("NeonPink", [(2.6, -.1), (3.9, -.13), (3.9, .13), (2.6, .1)], 32, at(z=10.2, rx=17, ry=10), 1)
    a.revolve("NeonViolet", [(4.15, -.13), (6.1, -.06), (6.1, .06), (4.15, .13)], 32, at(z=10.2, rx=17, ry=10), 1)
    a.revolve("Violet", [(6.35, -.05), (7.1, -.03), (7.1, .03), (6.35, .05)], 32, at(z=10.2, rx=17, ry=10), 1)
    for i, s in a.ring(3, 0, 90):
        with s:
            a.slab("DeepViolet", [(2.4, 4.6), (4.6, 6.4), (5.5, 10.2), (4.6, 14), (2.2, 16.2), (2, 14.6), (3.7, 12.9), (4.4, 10.2), (3.7, 7.6), (2, 6)], .95, bevel=.2)
            a.slab("NeonViolet", [(4.62, 6.3), (5.66, 10.2), (4.62, 14.1), (4.4, 14.1), (5.4, 10.2), (4.4, 6.3)], .3, bevel=0)
    for i, s in a.ring(3, 0, 30):
        with s:
            a.slab("Black", [(2.9, 6), (5.6, 4.8), (8, -.6), (6.4, 1), (4.6, 2), (2.6, 2.2)], .7, bevel=.18)
            a.slab("NeonViolet", [(5.6, 4.9), (5.95, 4.7), (8.35, -.8), (7.95, -.6)], .36, bevel=0)
            a.slab("NeonViolet", [(2.92, 15), (3.1, 15), (2.55, 18.5), (1.2, 23.3), (1.02, 23.3), (2.38, 18.5)], .26, bevel=0)
            a.crystal("DeepViolet", .6, 3, at(4.5, 0, 17.4, ry=10), 5)
            a.crystal("NeonPink", .34, 1.7, at(4.4, 0, 21.4, ry=14), 5)
    nozzle(a, 1.9, 1.6, z=.3, mat="DeepViolet", rim="NeonViolet")


@rocket("Infinity", (0, 0, .3, 1.7), (5.5, 0, 1, .8), (-5.5, 0, 1, .8))
def infinity(a):
    # two golden rings make the sign of infinity around the hull
    a.lathe("White", [(1.7, 1.8), (2.4, 3.6), (2.55, 8.6), (2.2, 13.6), (1.45, 18)], 18)
    a.lathe("Gold", [(1.52, 17.9), (.9, 21), (.25, 23.8), (0, 24.6)], 18)
    a.cyl("Gold", 2.56, .7, at(z=3.4), 18, bevel=.12)
    a.cyl("Gold", 2.3, .6, at(z=13.4), 18, bevel=.12)
    a.cyl("NeonGold", 2.3, .25, at(z=14.4), 18)
    for k in (1, -1):
        with a.move(5.5 * k, 0, 8.6, rx=90):
            a.torus("Gold", 3.9, .72, None, 32, 8)
            a.torus("NeonGold", 3.18, .16, None, 32, 5)
            a.cyl("Glass", 3.1, .16, at(z=-.08), 24)
            a.slab("NeonWhite", star(4, .8, .24), .34, at(rx=90, y=.17), bevel=0)
        with a.move(5.5 * k):
            a.lathe("White", [(.8, 1.8), (1.15, 2.6), (1.1, 4.2), (.6, 5.2)], 12)
            a.cyl("Gold", 1.2, .4, at(z=2.6), 12)
            nozzle(a, .85, 1.2, z=.8, mat="DeepGold", rim="NeonGold")
        a.slab("White", [(8.3 * k, 6.4), (10.6 * k, 4), (11.4 * k, -.4), (9.4 * k, 1.8), (6.6 * k, 4.2)], .6)
        a.slab("Gold", [(10.5 * k, 4.1), (10.9 * k, 3.8), (11.8 * k, -.7), (11.3 * k, -.3)], .8, bevel=0)
        a.torus("Gold", .5, .1, at(5.5 * k, 0, 13.3, rx=90), 12, 5)
    with a.move(rz=90):
        for k in (1, -1):
            a.slab("Gold", [(2.2 * k, 6), (4.4 * k, 3.4), (4.9 * k, 0), (3.5 * k, .8), (2.2 * k, 2.4)], .6)
    window(a, 1.05, 2.12, 11, "Gold", "Window+")
    nozzle(a, 1.8, 1.7, z=.2, mat="DeepGold", rim="NeonGold")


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
    for (x, y, z, r, m) in ((6.6, -1.6, 9.9, 1.5, "Blue"), (-6.4, 2.6, 13.1, 1.25, "Orange"), (-2.6, -7.8, 13.4, 1, "Pink"), (4.4, 7, 9, .9, "Green")):
        a.ball(m, r, at(x, y, z), 2)
    a.torus("Cream", 2.1, .24, at(-6.4, 2.6, 13.1, rx=24), 20, 5, squash=.4)
    for i, s in a.ring(4, 4.6):
        with s:
            a.lathe("White", [(1, 2.4), (1.3, 3.4), (1.2, 7), (.6, 9.4), (0, 10.8)], 12)
            a.cyl("Gold", 1.38, .5, at(z=4.6), 12)
            nozzle(a, 1.05, 1.4, z=1.2, mat="DeepGold", rim="NeonCyan")
            a.slab("White", [(1.1, 7), (4, 5), (5.8, 0), (4, 1.6), (1.1, 2.6)], .6)
            a.slab("Gold", [(3.9, 5.2), (4.3, 5), (6.2, -.2), (5.7, 0)], .74, bevel=0)
    nozzle(a, 2.2, 2.2, mat="DeepGold", rim="NeonGold")
    a.slab("Gold", star(5, 1.7, .72), .5, at(0, -3.35, 15.4, rx=-7), bevel=.1)
    a.slab("NeonWhite", star(5, .85, .36), .6, at(0, -3.4, 15.4, rx=-7), bevel=0)
