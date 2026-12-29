"""Houses and street things of Gale City: chalk walls, copper roofs, windmills. The front is -Y."""
import math
import random
from kit import at

TOWN = {}
COPPER, COPPER_D, VERDI, VERDI_D = "#C8744A", "#9C5236", "#4FA392", "#37796E"
GLASS, GLASS_L, INK, STONE = "#2C4A5E", "#7FB9C8", "#262D3A", "#C9C2B4"


def thing(*solid):
    """solid: boxes (x, y, z, size x, size y, size z) that stop players and cars."""
    def add(fn):
        TOWN[fn.__name__] = (fn, list(solid) or None)
        return fn
    return add


def windows(a, w, d, z0, floors, step, n, m, high=5.2, wide=3.4, lit=0, seed=1, sill="#F3EDE0", glass=GLASS):
    """Rows of windows on four walls; n along X, m along Y."""
    rnd = random.Random(seed)
    for f in range(floors):
        z = z0 + f * step
        for side, count, length, off, turn in ((0, n, w, d / 2, 0), (1, n, w, d / 2, 180), (2, m, d, w / 2, 90), (3, m, d, w / 2, -90)):
            for i in range(count):
                x = (i + .5) / count * length - length / 2
                with a.move(at(0, 0, 0, rz=turn) @ at(x, -off, z)):
                    a.box("*FFD98A" if rnd.random() < lit else glass, wide, .5, high, bevel=0)
                    a.box(sill, wide + 1, 1.0, .5, at(0, 0, -.5), bevel=0)


def gable(a, mat, w, d, z, high, over=1.2, trim=None):
    """Roof with its ridge along X."""
    for s in (1, -1):
        a.hull(mat, [(x, s * y, q) for x in (w / 2 + over, -w / 2 - over) for y, q in ((d / 2 + over, z - .6), (d / 2 + over, z + .5), (0, z + high), (0, z + high + 1.2))])
        for x in range(-int(w // 12), int(w // 12) + 1):
            a.hull(trim or mat + "-", [(x * 5.6 + e, s * y, q) for e in (.2, -.2) for y, q in ((d / 2 + over, z + .5), (d / 2 + over, z + .95), (0, z + high + 1.2), (0, z + high + 1.65))])


def door(a, x, y, mat=COPPER_D, w=4.5, h=8):
    a.box("#F3EDE0", w + 1.2, .8, h + .7, at(x, y, 0), bevel=0)
    a.box(mat, w, 1.1, h, at(x, y, 0), bevel=0)
    a.box(GLASS_L, w * .6, 1.3, 2, at(x, y, h - 2.8), bevel=0)


def awning(a, x, y, z, w, one, two, deep=4.5):
    n = max(4, int(w // 2.4))
    for i in range(n):
        q, r = x - w / 2 + w / n * i, x - w / 2 + w / n * (i + 1)
        a.hull(one if i % 2 else two, [(p, v, k) for p in (q, r) for v, k in ((y, z), (y, z + .4), (y - deep, z - 1.7), (y - deep, z - 1.3), (y - deep, z - 2.5))])


def vane(a, x, y, z, s=1.0):
    """The sign of the city: a weather vane in the shape of a gust."""
    with a.move(at(x, y, z, s=s)):
        a.cyl(INK, .16, 5, seg=6)
        a.slab("#F2C14E", [(-2.6, 3.4), (1.2, 3.1), (1.0, 2.3), (3.2, 3.6), (1.0, 4.9), (1.2, 4.1), (-2.2, 4.3)], .3, bevel=.05)


def house(name, w, d, floors, wall, roof, seed, shop=None):
    high = floors * 9 + (3 if shop else 0)

    def fn(a):
        a.box(STONE, w + 1, d + 1, 1.4, bevel=0)
        a.box(wall, w, d, high + .5, bevel=0)
        for z in range(1, floors):
            a.box(wall + "-", w + .5, d + .5, .5, at(0, 0, z * 9 + (3 if shop else 0) - .8), bevel=0)
        n, m = int(w // 9), int(d // 9)
        first = 1 if shop else 0
        windows(a, w, d, 3 + first * 12, floors - first, 9, n, m, lit=.14, seed=seed)
        gable(a, roof, w, d, high, d * .27)
        for s in (1, -1):  # walls under the roof
            a.hull(wall, [(s * x, y, z) for x in (w / 2, w / 2 - 1) for y, z in ((d / 2, high), (-d / 2, high), (0, high + d * .27))])
            a.cyl(GLASS, 1.7, .5, at(s * (w / 2 - .1), 0, high + d * .08, ry=90), seg=12)
        rnd = random.Random(seed)
        a.box("#A65B45", 3.4, 3.4, d * .3 + 3, at(w * rnd.choice((-.3, .3)), d * .2, high), bevel=0)
        if shop:
            a.box(INK, w - 3, .6, 8, at(0, -d / 2, 1.2), bevel=0)
            for i in range(n):
                a.box(GLASS_L, (w - 4) / n - 1.2, .9, 6.4, at((i + .5) / n * (w - 4) - (w - 4) / 2, -d / 2, 2), bevel=0)
            awning(a, 0, -d / 2, 11.4, w - 2, shop, "#F7F0E2")
            door(a, 0, -d / 2 - .2, shop)
        else:
            door(a, 0, -d / 2)
            a.box(COPPER_D, 7, 3.4, .6, at(0, -d / 2 - 1.4, 9), bevel=0)
            for i in range(n):  # balconies
                if i % 2 == seed % 2 and floors > 2:
                    x = (i + .5) / n * w - w / 2
                    a.box("#F3EDE0", 6, 2.6, .5, at(x, -d / 2 - 1.2, 11.4), bevel=0)
                    a.box(INK, 6, .25, .3, at(x, -d / 2 - 2.4, 14), bevel=0)
                    for q in range(5):
                        a.box(INK, .22, .22, 2.4, at(x - 2.8 + q * 1.4, -d / 2 - 2.4, 11.8), bevel=0)
        vane(a, -w * .25, 0, high + d * .27 + .8)
    TOWN[name] = (fn, [(0, 0, 0, w + 1, d + 1, high + d * .2)])


house("HouseChalk", 44, 40, 3, "#EDE3D0", VERDI, 1)
house("HouseRose", 40, 40, 4, "#E0A593", COPPER, 2)
house("HouseMint", 48, 40, 2, "#BCD8C8", COPPER, 3)
house("ShopSaffron", 48, 40, 3, "#F1D08C", VERDI, 4, "#D9534A")
house("ShopSea", 44, 40, 2, "#A9CBD8", COPPER, 5, "#2B7F86")
house("ShopPlum", 40, 40, 4, "#C9B3D6", VERDI, 6, "#5B3FA0")


def tower(name, w, floors, wall, glass, crown, seed):
    high = floors * 8

    def fn(a):
        a.box(STONE, w + 4, w + 4, 2, bevel=0)
        a.box(INK, w - 2, w - 2, 12, bevel=0)
        for i in range(4):
            with a.move(at(0, 0, 0, rz=90 * i)):
                for x in (-1, -.34, .34, 1):
                    a.box(wall, 2.4, 2.4, 13, at(x * (w / 2 - 1.2), -w / 2 + 1.2, 0), bevel=0)
        # three bodies, each turned a little against the wind
        for k in range(3):
            z0, z1 = 12 + k * high / 3, 12 + (k + 1) * high / 3
            s = w * (1 - k * .13)
            a.box(glass, s, s, z1 - z0, at(0, 0, z0), bevel=0)
            n = max(1, round((z1 - z0) / 8))
            for f in range(n):
                a.box(wall, s + 1.2, s + 1.2, 2.2, at(0, 0, z0 + f * (z1 - z0) / n), bevel=0)
            for sx in (1, -1):
                for sy in (1, -1):
                    a.box(wall, 2.6, 2.6, z1 - z0 + 1.5, at(sx * s / 2, sy * s / 2, z0), bevel=0)
            for i in range(4):
                with a.move(at(0, 0, 0, rz=90 * i)):
                    a.box(wall, 1.2, 1.2, z1 - z0, at(0, -s / 2, z0), bevel=0)
        top, s = 12 + high, w * .74
        if crown == "sail":
            a.hull(COPPER, [(x, y, z) for x in (1, -1) for y, z in ((-s / 2, top), (s / 2, top), (s / 2, top + 34), (s * .2, top + 26))])
            a.hull(VERDI, [(x, y, z) for x in (3.4, 1) for y, z in ((-s / 2, top), (s * .3, top), (s * .3, top + 22), (0, top + 15))])
        elif crown == "rotor":
            a.cyl(INK, 1.2, 9, at(0, 0, top), seg=10)
            for z in (4, 12, 20):
                for i, scope in a.ring(3, 6.5, z * 6):
                    with scope:
                        a.box("#F7F3E8", 1, 4, 7, at(0, 0, top + z), bevel=0)
                        a.box(INK, 6.4, .5, .5, at(-3.2, 0, top + z + 3.2), bevel=0)
            a.cyl(INK, .7, 28, at(0, 0, top), seg=8)
        else:
            a.lathe(VERDI, [(s * .62, top), (s * .5, top + 6), (s * .2, top + 14), (.4, top + 26)], 8, angle=1)
        for sx in (1, -1):
            a.ball("*FF6A5A", .6, at(sx * s / 2, -s / 2, top + 1.8), sub=1)
        a.box("*FFE2A6", 8, .6, 1.4, at(0, -w / 2 + .3, 9.4), bevel=0)
    TOWN[name] = (fn, [(0, 0, 0, w + 4, w + 4, 12 + high)])


tower("TowerSail", 46, 15, "#E9E4D8", "#3D7488", "sail", 1)
tower("TowerRotor", 42, 12, "#D9A98C", "#31566B", "rotor", 2)
tower("TowerSpire", 48, 10, "#BFD3CC", "#3B6478", "spire", 3)


@thing((0, 0, 0, 24, 24, 90))
def ClockTower(a):
    """Heart of the city: the wind clock, a huge weather vane on a chalk tower."""
    for i, s in enumerate((26, 23)):
        a.box(STONE, s, s, 1.4, at(0, 0, i * 1.4), bevel=0)
    a.hull("#EDE3D0", [(sx * w, sy * w, z) for sx in (1, -1) for sy in (1, -1) for w, z in ((10, 2), (8, 62))])
    for i in range(4):
        with a.move(at(0, 0, 0, rz=90 * i)):
            a.box(VERDI, 4, 1.4, 34, at(0, -9.2, 14, rx=-1.9), bevel=0)
            door(a, 0, -10, COPPER_D, 5, 9)
    a.box(COPPER, 20, 20, 2, at(0, 0, 61), bevel=0)
    a.box("#EDE3D0", 17, 17, 16, at(0, 0, 63), bevel=0)
    a.box(COPPER, 20, 20, 1.6, at(0, 0, 79), bevel=0)
    for i in range(4):
        with a.move(at(0, 0, 71, rz=90 * i) @ at(0, -8.6, 0, rx=90)):
            a.cyl(COPPER_D, 7.2, 1, seg=24)
            a.cyl("*FFEFC4", 6.2, 1.3, seg=24)
            for k in range(12):
                a.box(INK, .5, 1.3, 1.5, at(0, 0, 0, rz=30 * k) @ at(0, 5, 0), bevel=0)
            a.box(INK, .7, 4.6, 1.7, at(0, 2, 0, rz=-50) @ at(0, .9, 0), bevel=0)
            a.box(INK, .55, 5.6, 1.7, at(0, 0, 0, rz=60) @ at(0, 2.6, 0), bevel=0)
    a.lathe(VERDI, [(13.5, 80.5), (9, 88), (3.4, 98), (.6, 112)], 8, angle=1)
    vane(a, 0, 0, 108, 3.4)


@thing((0, 4, 0, 74, 46, 26))
def Depot(a):
    """Home of the player: garage of the cab company Kite Cabs."""
    a.box(STONE, 78, 54, .5, bevel=0)
    a.box("#EDE3D0", 74, 46, 22, at(0, 4, 0), bevel=0)
    a.box("#2B7F86", 74.6, 46.6, 3, at(0, 4, 0), bevel=0)
    for i in range(3):  # saw-tooth roof with glass
        x = -24.5 + 24.5 * i
        a.hull(COPPER, [(x + q, y, z) for y in (-20, 28) for q, z in ((-12.4, 22), (12.4, 22), (12.4, 31), (10.4, 31))])
        a.hull(GLASS_L, [(x + q, y, z) for y in (-18, 26) for q, z in ((12.3, 23), (12.7, 23), (12.7, 30), (12.3, 30))])
    for i in range(3):
        x = -24.5 + 24.5 * i
        a.box(INK, 19, 1, 15, at(x, -19.2, 0), bevel=0)
        if i != 1:
            for k in range(5):
                a.box("#F2C14E" if k % 2 else "#E8A93A", 17.6, 1.4, 2.7, at(x, -19.3, .4 + k * 2.85), bevel=0)
        else:
            a.box("*FFE2A6", 16, 1.2, .5, at(x, -19.3, 13.5), bevel=0)
    a.box("#5B3FA0", 40, 1.6, 7, at(0, -20, 31), bevel=.3)  # letters are put there by the map
    a.slab("*FFC53D", [(-30 + x, z) for x, z in ((-7, 38), (0, 26), (7, 38), (0, 48))], 1.6, at(0, -19, 0), bevel=.2)
    for s in (1, -1):
        a.box(INK, 1, 1, 11, at(s * 15, -18.5, 22), bevel=0)


@thing((0, 0, 0, 84, 44, 26))
def Warehouse(a):
    a.box("#B7563F", 84, 44, 24, bevel=0)
    for i in range(8):
        for s in (1, -1):
            a.box("#9C4634", 1.6, 1.4, 24, at(-40.6 + i * 11.6, s * 22, 0), bevel=0)
    a.box(STONE, 85, 45, 2, bevel=0)
    gable(a, "#7D8794", 84, 44, 24, 9, trim="#66707D")
    for s in (1, -1):
        a.hull("#B7563F", [(s * x, y, z) for x in (42, 41) for y, z in ((22, 24), (-22, 24), (0, 33))])
    for x in (-24, 0, 24):
        a.box(INK, 15, .8, 15, at(x, -22, 1), bevel=0)
        for k in range(5):
            a.box("#4FA392", 14, 1.2, 2.5, at(x, -22, 1.4 + k * 2.8), bevel=0)
        a.box("*FFE2A6", 3, 1.6, .8, at(x, -22.4, 17.6), bevel=0)
    windows(a, 84, 44, 17, 1, 9, 0, 4, high=4, wide=6)


@thing((0, 0, 0, 22, 22, 110))
def Lighthouse(a):
    a.cyl(STONE, 15, 3, seg=12, angle=1)
    prof = [(10, 3), (9, 22), (8.1, 42), (7.3, 62), (6.6, 80)]
    for i, (p, q) in enumerate(zip(prof, prof[1:])):
        a.lathe("#F4EEE2" if i % 2 else "#D9534A", [p, q], 16)
    a.cyl(INK, 9.4, 1.4, at(0, 0, 80), seg=16)
    for i, scope in a.ring(12, 9):
        with scope:
            a.box(INK, .35, .35, 3.4, at(0, 0, 81.4), bevel=0)
    a.torus(INK, 9, .25, at(0, 0, 85), seg=16, tseg=6)
    a.cyl("*FFE9A8", 4.4, 9, at(0, 0, 81.4), seg=12)
    for i, scope in a.ring(6, 5.2):
        with scope:
            a.box(INK, .6, .6, 9, at(0, 0, 81.4), bevel=0)
    a.lathe(VERDI, [(7.4, 90.4), (4.6, 95), (.5, 101)], 12, angle=1)
    vane(a, 0, 0, 100, 1.8)
    for z in (20, 44, 66):
        a.box(GLASS, 2.6, 3, 5, at(0, -8.6 + z * .035, z), bevel=0)
    door(a, 0, -9.7, COPPER_D, 5, 9)


@thing((0, 0, 0, 7, 7, 90))
def Turbine(a):
    a.cyl(STONE, 6, 2, seg=10, angle=1)
    a.lathe("#F7F3E8", [(2.8, 2), (1.5, 84)], 12)
    a.box("#F7F3E8", 4.6, 11, 4.6, at(0, 0, 83), bevel=1)
    a.box(COPPER, 4.8, 2, 4.8, at(0, 4, 82.9), bevel=.6)


@thing()
def TurbineBlades(a):
    """Middle of the hub at the origin, turns around Y."""
    a.lathe(COPPER, [(1.9, 0), (1.7, 1.6), (.3, 3.2)], 12, at(0, 0, 0, rx=90))
    for i in range(3):
        with a.move(at(0, 0, 0, ry=120 * i)):
            a.hull("#F7F3E8", [(x, y, z) for y in (-.5, .1) for x, z in ((-.7, .6), (.7, .6), (2.4, 9), (-.9, 9))])
            a.hull("#F7F3E8", [(x, y, z) for y in (-.5, .1) for x, z in ((2.4, 9), (-.9, 9), (.3, 36), (-.5, 36))])
            a.hull("#D9534A", [(x, y, z) for y in (-.56, .16) for x, z in ((.72, 30), (-.62, 30), (.3, 36.2), (-.5, 36.2))])


@thing((0, 0, 0, 26, 20, 84))
def Crane(a):
    """Harbour crane in the shape of a heron."""
    for x in (-10, 10):
        for y in (-8, 8):
            a.tube("#F2B632", [(x, y, 0), (x * .7, y * .7, 40)], 1.1, seg=6)
            a.box(INK, 4, 4, 2, at(x, y, 0), bevel=0)
    a.box("#F2B632", 20, 16, 3, at(0, 0, 39), bevel=.3)
    a.box("#F7F3E8", 12, 14, 10, at(0, 2, 42), bevel=.8)
    a.box(GLASS, 8, 14.6, 4, at(0, 1.4, 46), bevel=.3)
    a.tube("#F2B632", [(0, 4, 50), (0, -2, 66), (0, -14, 78)], 1.6, seg=8)
    a.tube("#F2B632", [(0, -14, 78), (0, -44, 70)], [1.8, .7], seg=8)
    a.tube(INK, [(0, 6, 51), (0, -13, 80), (0, -42, 71)], .22, seg=5)
    a.tube(INK, [(0, -40, 70), (0, -40, 34)], .2, seg=5)
    a.box("#D9534A", 3, 3, 3, at(0, -40, 31), bevel=.4)
    a.box("#F2B632", 9, 8, 6, at(0, 10, 50), bevel=.5)


@thing((0, 0, 0, 24, 10, 9))
def Container(a):
    a.box("#4FA392", 24, 10, 9.6, bevel=.15)
    for i in range(11):
        for s in (1, -1):
            a.box("#408878", .8, .5, 8, at(-10 + i * 2, s * 5, .8), bevel=0)
    for s in (1, -1):
        for y in (-4.6, 4.6):
            a.box("#2F6B5F", 1.2, 1.2, 9.8, at(s * 11.6, y, 0), bevel=0)
    a.box("#F7F3E8", .4, 4, 3, at(12, 0, 4), bevel=0)


@thing((0, 0, 0, 24, 10, 9))
def ContainerCopper(a):
    a.box(COPPER, 24, 10, 9.6, bevel=.15)
    for i in range(11):
        for s in (1, -1):
            a.box(COPPER_D, .8, .5, 8, at(-10 + i * 2, s * 5, .8), bevel=0)
    a.box("#F7F3E8", .4, 4, 3, at(12, 0, 4), bevel=0)


@thing((0, 0, 0, 14, 9, 12))
def Stall(a):
    a.box("#A9764E", 14, 7, 4.2, bevel=.2)
    for i, c in enumerate(("#E4572E", "#F2C14E", "#6FAE4E", "#C95D8A")):
        for k in range(3):
            a.ball(c, .85, at(-5 + i * 3.3, -2 + k * 1.7, 4.6), sub=1)
    for x in (-6.6, 6.6):
        for y in (-3.6, 3.6):
            a.box("#8A5E3C", .5, .5, 11, at(x, y, 0), bevel=0)
    for s in (1, -1):
        for i in range(6):
            a.hull("#2B7F86" if i % 2 else "#F7F0E2", [(-7.6 + 2.53 * (i + q), s * y, z) for q in (0, 1) for y, z in ((0, 13), (0, 13.4), (5.4, 10.4), (5.4, 10.8), (5.4, 9.6))])


@thing()
def Tree(a):
    """Bent by the wind."""
    a.tube("#7A5238", [(0, 0, 0), (.3, 0, 5), (1.4, 0, 9)], [1.1, .8, .6], seg=7)
    for x, y, z, r, c, s in ((1.4, 0, 12, 5.2, "#5E9E57", 1), (5.2, .6, 13.4, 3.9, "#6FB062", 2), (-1.4, -1.6, 10.2, 3.3, "#4E8A4E", 3), (3.2, 2.4, 10.4, 3.4, "#4E8A4E", 4)):
        a.rock(c, r, at(x, y, z), seed=s, rough=.1, squash=(1.15, 1, .8), flat_bottom=False)


@thing()
def Pine(a):
    a.cyl("#7A5238", .9, 5, seg=7)
    for i, (r, z) in enumerate(((5, 3.5), (4, 8), (2.9, 12.2))):
        a.lathe("#3F7F66" if i % 2 else "#357059", [(r, z), (.3, z + 7)], 8, at(i * .3, 0, 0), angle=1)


@thing()
def Lamp(a):
    """Street lamp with a small wind wheel. The arm points along -Y."""
    a.cyl(INK, .8, 1.6, seg=8)
    a.cyl(INK, .32, 19, seg=8)
    a.tube(INK, [(0, 0, 18.6), (0, -2, 20), (0, -6, 20.2)], .26, seg=6)
    a.box(INK, 1.6, 3.4, .5, at(0, -7, 19.9), bevel=.1)
    a.box("*FFE2A6", 1.2, 2.8, .3, at(0, -7, 19.65), bevel=.05)
    for i in range(3):
        a.box("#F2C14E", .3, 1, 2.6, at(0, 0, 19.4, rz=120 * i) @ at(1.2, 0, 0), bevel=0)


@thing()
def Bench(a):
    for x in (-2.6, 2.6):
        a.box(INK, .4, 2.2, 1.7, at(x, 0, 0), bevel=0)
    for i in range(3):
        a.box("#A9764E", 7, .6, .3, at(0, -.8 + i * .8, 1.7), bevel=.05)
    a.box("#A9764E", 7, .3, 1.3, at(0, 1.3, 2.6, rx=-12), bevel=.05)


@thing()
def Hydrant(a):
    a.cyl(COPPER, .7, 2.4, seg=10)
    a.dome(COPPER_D, .8, at(0, 0, 2.4), seg=10)
    a.cyl(COPPER_D, .35, 2.2, at(-1.1, 0, 1.6, ry=90), seg=8)


@thing()
def StopSign(a):
    """Where passengers wait: a kite on a pole."""
    a.cyl(INK, .25, 11, seg=8)
    a.cyl(INK, .9, .5, seg=10)
    a.slab("#F2C14E", [(-2.2, 13.2), (0, 10), (2.2, 13.2), (0, 16)], .5, bevel=.08)
    a.slab("#5B3FA0", [(-1.2, 13.1), (0, 11.4), (1.2, 13.1), (0, 14.6)], .7, bevel=.05)


@thing()
def Boat(a):
    a.hull("#D9534A", [(s * x, y, z) for s in (1, -1) for x, y, z in ((3, 11, 0), (5, 11, 5), (3.4, -6, 0), (5.2, -6, 5.4), (0, -16, 6.6), (0, -12, .6))])
    a.hull("#F7F3E8", [(s * x, y, z) for s in (1, -1) for x, y, z in ((5.1, 11, 5), (5.1, 11, 6), (5.3, -6, 5.4), (5.3, -6, 6.4), (0, -16.2, 6.6), (0, -16.2, 7.6))])
    a.box("#F7F3E8", 7, 8, 6, at(0, 4, 6), bevel=.4)
    a.box(GLASS, 7.3, 6, 2.4, at(0, 3.6, 8.6), bevel=.1)
    a.cyl(COPPER, .4, 14, at(0, 0, 6), seg=8)
    a.hull("#F2C14E", [(x, y, z) for x in (.1, -.1) for y, z in ((.6, 19), (5, 17.5), (.6, 16.4))])


@thing()
def Ramp(a):
    """Jump: 18 wide, 30 long, 8 high, climbs from -Y to +Y."""
    a.hull("#F2B632", [(x, y, z) for x in (9, -9) for y, z in ((-15, 0), (-15, .2), (15, 0), (15, 8))])
    for i in range(3):
        for s in (1, -1):
            y = -8 + i * 8
            z = (y + 15) / 30 * 8
            a.hull(INK, [(s * x, y + q, z + q * 8 / 30 + .12 + e) for x, q in ((0, 0), (0, 2.4), (7, -4), (7, -1.6)) for e in (0, .12)])
    for s in (1, -1):
        a.box("*FF9A3C", .8, .8, 1.4, at(s * 8.4, 14.6, 8), bevel=.1)


@thing()
def Cone(a):
    a.box("#E4572E", 2.2, 2.2, .25, bevel=0)
    a.lathe("#E4572E", [(.85, .2), (.2, 3)], 10)
    a.lathe("#F7F3E8", [(.68, 1.2), (.5, 1.9)], 10)


@thing()
def Parcel(a):
    a.box("#C99A62", 2.6, 2.2, 1.9, bevel=.12)
    a.box("#2B7F86", .5, 2.3, 2.0, bevel=.05)
    a.box("#2B7F86", 2.7, .45, 2.0, bevel=.05)


@thing()
def CameraPost(a):
    """Speed camera with one big eye."""
    a.cyl(INK, .4, 15, seg=8)
    a.box("#5B3FA0", 2.4, 3.4, 2.4, at(0, -1, 15), bevel=.3)
    a.cyl("*FFB627", .8, .5, at(0, -2.6, 16.2, rx=90), seg=12)
