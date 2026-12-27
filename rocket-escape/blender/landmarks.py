"""One building or wonder for every far world: <World>Wonder, about 40 studs tall."""
import math
import random
from kit import at, star
from pets import cluster, flame, gem, horn, limb
from props import PROPS
from titans import gear


def wonder(*solid):
    def wrap(fn):
        PROPS[fn.__name__ + "Wonder"] = (fn, solid)
        return fn
    return wrap


@wonder((0, 0, 0, 22, 22, 34))
def Toxic(a):
    a.lathe("#584860", [(11, 0), (8.2, 10), (7, 20), (8, 32), (8.8, 34)], 14, angle=1)
    a.cyl("*B6FF2E", 7.6, .8, at(z=33.8), 14, angle=1)
    for z in (6, 16, 26):
        a.torus("#7FC234", (9.4, 7.6, 7.4)[z // 10], .7, at(z=z), 14, 5, angle=1)
    for i in range(7):
        a.ball("*B6FF2E", 1.2 + .8 * (i % 3), at(4 * math.sin(i * 2.1), 4 * math.cos(i * 2.1), 34 + i * 1.7), 1, angle=1)
    for i, m in a.ring(4, 11, 45):
        with m:
            limb(a, "#45584A", [(-2, 0, 14), (3, 0, 14), (5, 0, 8), (5, 0, 0)], [1.3] * 4, 7)
            a.cyl("#3F7A26", 3, 1, at(5, 0, 0), 9, angle=1)
            a.cyl("*B6FF2E", 2.4, .3, at(5, 0, 1), 9, angle=1)


@wonder((0, 0, 0, 6, 6, 30))
def Candy(a):
    for x, z, r, c in ((0, 30, 9, "#E0559B"), (-13, 18, 6, "#45BFC4"), (13, 21, 6.6, "#FFF07A")):
        limb(a, "White", [(x * .7, 0, 0), (x, 0, z)], [1, .9], 8)
        a.cyl(c, r, 2.4, at(x, 1.2, z + r * .5, rx=90), 20, bevel=.6, angle=1)
        for k in range(3):
            a.torus("White" if k % 2 else "#FF93C6", r * (.82 - .27 * k), .42, at(x, -1.3, z + r * .5, rx=90), 18, 4, angle=1)
    for i, m in a.ring(9, 9, 10):
        with m:
            a.ball(("#E85D6C", "#8FE8DD", "#FFF07A")[i % 3], 1.8 + .5 * (i % 2), at(z=1), 1, angle=1)


@wonder((0, 4, 0, 34, 20, 10))
def Coral(a):
    for u in (0, 1):  # a giant clam with a pearl
        for i in range(9):
            t = math.radians(-64 + 16 * i)
            tip = (17 * math.sin(t), -2 - 15 * math.cos(t) * .55 if not u else 2 - 6 * math.cos(t), 3.2 if not u else 9 + 17 * math.cos(t))
            limb(a, ("#E85D6C", "#FF9A7D")[i % 2], [(0, 9, 3), ((tip[0]) * .55, (9 + tip[1]) / 2 + 1, (3 + tip[2]) / 2 + (1 if u else -1)), tip], [1.2, 2.6, 1.7], 6)
    a.ball("#F2FBF6", 4.6, at(0, -1, 7.4), 2)
    a.torus("*4DFFE1", 6, .3, at(0, -1, 7.4, rx=20), 26, 4, angle=1)
    for x, s in ((-19, 1), (20, 2), (-14, 3)):
        for k in range(5):
            limb(a, ("#36C1C9", "*FF8AC2")[k == 2], [(x, 6 * s - 8, 0), (x + 1.6 * (k - 2), 6 * s - 8, 6), (x + 2.6 * (k - 2), 6 * s - 8 + k % 2, 11 + 2 * (k % 3))], [1, .8, .5], 6)


@wonder((0, 0, 0, 40, 40, 14), (0, 0, 14, 22, 22, 16))
def Volcano(a):
    rnd = random.Random(4)
    a.facets(["#3B2B2C", "#2A1E20", "#55403A"], [(30, 0), (23, 9), (15, 19), (8.4, 29), (6.8, 30)], 15, None, 3, .1)
    a.cyl("*FF6A1F", 6.6, .8, at(z=29.6), 12, angle=1)
    for i in range(5):  # rivers of lava
        t = rnd.uniform(0, 6.28)
        path = [((r + .9) * math.cos(t + d), (r + .9) * math.sin(t + d), z) for r, z, d in ((7, 29.6, 0), (11.4, 24, .1), (15.4, 18.4, -.05), (21, 11, .1), (28.6, 1.4, .02))]
        a.tube("*FF6A1F" if i % 2 else "*FFD23E", path, [.8, .9, 1.1, 1.3, 1.6], 5, 1)
    for i in range(7):
        flame(a, at(3.4 * math.cos(i * 2.2), 3.4 * math.sin(i * 2.2), 29.6), 1.7, 8 + 3 * (i % 3), "*FF6A1F", "*FFD23E")


@wonder((0, 0, 0, 34, 34, 8), (0, 0, 8, 24, 24, 8), (0, 0, 16, 15, 15, 14))
def Jungle(a):
    for k, (w, z) in enumerate(((36, 0), (28, 6), (20, 12), (14, 18))):
        a.box(("#9DA88A", "#86917A")[k % 2], w, w, 6.1, at(z=z), .5, angle=1)
        a.box("#45A24A", w + .8, w + .8, .8, at(z=z + 5.5), .2, angle=1)
    a.box("#52604A", 8, 3, 25, at(0, -9, 0, rx=-22), .3, angle=1)
    a.box("#5A2F12", 11, 11, 7, at(z=24), .4, angle=1)
    a.box("*7DFFB0", 4.6, .6, 5, at(0, -5.6, 24), 0)
    a.lathe("#E9A02E", [(9, 31), (5, 35), (0, 41)], 4, at(rz=45), 1)
    for i, m in a.ring(4, 15, 45):
        with m:
            limb(a, "#1F6B37", [(0, 0, 6), (2, 1, 2), (4, 0, 0)], [.8, .7, .4], 5)
            gem(a, "*FFC93E", 1.3, at(-1, 0, 9), 1.5, 5)


@wonder((0, 0, 0, 14, 14, 42))
def Mecha(a):
    a.lathe("#45566B", [(8, 0), (6, 4), (4.4, 30), (6, 34), (6, 38)], 10, angle=1)
    for k in range(4):
        gear(a, ("#D8621B", "#8499B0")[k % 2], 11 - 1.6 * k, 1.8, 14 - k, at(0, 0, 8 + 8 * k, rx=6 - 4 * k), .3)
        a.torus("*35E0FF", 5.6 - .3 * k, .3, at(z=11.6 + 8 * k), 14, 4, angle=1)
    a.lathe("#D8621B", [(6.4, 38), (3, 42), (.4, 52)], 10, angle=1)
    a.ball("*35E0FF", 1.7, at(z=52.4), 2)
    gear(a, "#1B2430", 9, 1.8, 13, at(15, 2, 7, ry=90, rx=14), .4)


@wonder((0, 0, 0, 12, 12, 40))
def Storm(a):
    a.lathe("#4B5273", [(9, 0), (6, 3), (2.6, 34)], 8, angle=1)
    for k in range(6):
        a.torus("#FFD23E", 5.6 - .5 * k, .8, at(z=8 + 4.4 * k), 14, 5, angle=1)
    a.ball("*FFE93E", 5, at(z=38), 2)
    for i in range(7):
        t, u = i * 2.1, (i % 4 - 1) * .5
        d = (math.cos(t) * math.cos(u), math.sin(t) * math.cos(u), math.sin(u))
        a.tube("*7CC8FF", [(d[0] * r + w, d[1] * r - w, 38 + d[2] * r + w) for r, w in ((4, 0), (8, 1.4), (10, -1.2), (15, .6))], [.6, .5, .4, .1], 4, 1)


@wonder((0, 6, 0, 34, 26, 26))
def Shadow(a):
    bone = "#DAD3E6"  # the skull of a giant; its mouth is a gate
    a.hull(bone, [(s * x, y, z) for s in (1, -1) for x, y, z in ((12, -8, 17), (17, 8, 18), (16, 10, 30), (12, -6, 32), (7, 4, 40), (10, 20, 34), (11, 20, 16), (6, -10, 24))])
    for s in (1, -1):
        a.hull(bone, [(s * x, y, z) for x, y, z in ((9, -8, 18), (15, 0, 18), (11, -8, 6), (14, 2, 4), (8, -10, 8), (8, 6, 17))])
        a.ball("#120E1E", 4.4, at(s * 6.4, -7.6, 26, s=(1, .5, 1)), 2, angle=1)
        a.ball("*FF3E6C", 1.9, at(s * 6.4, -9.2, 26), 1, angle=1)
        horn(a, "#54407F", [(s * 12, 4, 33), (s * 21, 4, 38), (s * 24, 0, 48), (s * 19, -4, 56)], 3.4, 6, "*FF3E6C")
        for k in range(3):
            a.cone(bone, 1.2, 6, at(s * (2 + 2.8 * k), -8.6, 17.6, rx=180), 5, 1)
    a.cone("#120E1E", 1.8, 4, at(0, -9.2, 19.4), 3, 1)
    a.box("#8A1B3A", 16, 26, .5, at(0, 6, 0), .1)


@wonder((0, 0, 0, 30, 30, 3))
def Cloud(a):
    a.lathe("White", [(16, 0), (16, 1.4), (14, 1.4), (14, 2.8), (12, 2.8)], 16, angle=1)
    a.cyl("White", 14, 2.8, None, 16, angle=1)
    for i, m in a.ring(8, 11, 22.5):
        with m:
            a.cyl("#FFF6D6", 1.2, 20, at(z=2.8), 9, angle=1)
            a.box("Gold", 3, 3, 1, at(z=2.8), .1, angle=1)
            a.box("Gold", 3, 3, 1.2, at(z=22), .1, angle=1)
    a.revolve("White", [(9.4, 23.2), (13.4, 23.2), (13.4, 25.6), (9.4, 25.6)], 16, None, 1)
    a.dome("#94BCE4", 12, at(z=25.4), 12, 4, .7, 1)
    a.torus("Gold", 12.2, .5, at(z=25.8), 20, 4, angle=1)
    a.lathe("Gold", [(1.6, 33.6), (.7, 36), (0, 41)], 8, angle=1)
    gem(a, "*FFE48A", 3, at(z=11), 1.8, 8)
    a.torus("*8FE6FF", 5, .26, at(z=11, rx=22), 24, 4, angle=1)


@wonder((0, 0, 0, 16, 16, 40))
def Ruby(a):
    a.lathe("#584048", [(12, 0), (9, 2), (7, 4), (4, 6)], 10, angle=1)
    for i, m in a.ring(5, 6, 18):  # claws hold a giant ruby
        with m:
            horn(a, "#A87A34", [(0, 0, 3), (7, 0, 9), (8.6, 0, 18), (6.4, 0, 27)], 1.9, 6)
    a.lathe("#E33352", [(0, 6), (8, 18), (9.4, 24), (6, 31), (3.4, 32)], 8, angle=1)
    a.lathe("#FF9AA6", [(3.3, 31.7), (6, 30.8), (3.4, 32.6)], 8, angle=1)
    a.torus("*FF4D6A", 12.6, .36, at(z=21, rx=12), 30, 4, angle=1)
    for i, m in a.ring(6, 13, 0):
        with m:
            cluster(a, ("#E33352", "*FF4D6A")[i % 2], at(), 4, 1.4, 7 + 2 * (i % 3), i, "#9E1430")


@wonder((0, 0, 0, 20, 20, 44))
def Neon(a):
    z = 0
    for k, (w, h, t) in enumerate(((19, 11, 0), (15, 10, 18), (11.5, 9, -14), (8, 8, 24), (4.6, 7, 0))):
        with a.move(at(z=z, rz=t)):
            a.box(("#1E2470", "#0D1030")[k % 2], w, w, h, None, .5, angle=1)
            for x in (1, -1):
                for y in (1, -1):
                    a.box(("*2EF2FF", "*FF3CE6")[k % 2], .7, .7, h + .1, at(x * w / 2, y * w / 2, 0), 0)
            for i, m in a.ring(4, w / 2 + .05, 0):
                with m:
                    for j in range(3):
                        a.box(("*FF3CE6", "*2EF2FF")[(i + j + k) % 2], .2, w * (.62 - .16 * j), .7, at(0, 0, h * (.25 + .24 * j)), 0)
        z += h
    limb(a, "#8E9BFF", [(0, 0, z), (0, 0, z + 9)], [.5, .2], 6)
    a.ball("*FF3CE6", 1.3, at(z=z + 9), 2)


@wonder((0, 0, 0, 34, 34, 9))
def Dragon(a):
    a.facets(["#7A4229", "#4E2A1E", "#98301A"], [(20, 0), (17, 6), (15, 8), (6, 8.4)], 14, None, 2, .1)  # a nest between the ribs of an old dragon
    for i, m in a.ring(9, 15, 10):
        with m:
            horn(a, "#F2E6D4", [(0, 0, 4), (6, 0, 13), (4, 0, 24), (-3, 0, 31 + 3 * (i % 2))], 2, 6)
    for x, y, s, c in ((0, 0, 1.5, "#D9602C"), (-7, 3, 1.05, "#58B08A"), (6.6, 4, 1.1, "#E8BE66"), (1, -7.6, .95, "#8E3AC0")):
        with a.move(at(x, y, 8, s=s)):
            a.lathe(c, [(2, 0), (4, 2.6), (4.2, 4.6), (3, 8.4), (1.2, 10.4), (0, 10.8)], 11, angle=1)
            for k in range(3):
                a.torus("*FFB02E", (4.3, 3.9, 2.7)[k], .2, at(z=(4, 6.4, 8.9)[k]), 14, 4, angle=1)


@wonder((0, 0, 0, 14, 14, 44))
def Time(a):
    a.box("#86602A", 17, 17, 4, None, .5, angle=1)
    a.box("#C99A48", 12, 12, 34, at(z=4), .6, angle=1)
    a.lathe("#1E7C80", [(11, 38), (6, 44), (0, 54)], 4, at(rz=45), 1)
    for i, m in a.ring(4, 6.1, 0):
        with m:
            a.cyl("#F8F1DE", 4.8, .5, at(0, 0, 30, ry=90), 20, angle=1)
            a.torus("Gold", 5, .5, at(.3, 0, 30, ry=90), 20, 4, angle=1)
            for k in range(12):
                t = k * math.pi / 6
                a.box("#3C2A14", .2, .5, .9, at(.6, 3.9 * math.sin(t), 29.6 + 3.9 * math.cos(t)), 0)
            limb(a, "*4DFFE6", [(.8, 0, 30), (.8, 2, 32.6)], [.32, .16], 4)
            limb(a, "*4DFFE6", [(.8, 0, 30), (.8, -1.6, 28.8)], [.36, .2], 4)
            gear(a, "#3C2A14", 3.4, .7, 10, at(.4, 0, 14, ry=90), .3)
            gear(a, "#1E7C80", 2.3, .7, 8, at(.5, 4, 19, ry=90), .3)


@wonder((0, 0, 0, 24, 24, 16))
def Void(a):
    a.lathe("#1D1738", [(14, 0), (10, 4), (5, 14), (3, 16)], 7, angle=1)
    a.ball("#262238", 9.4, at(z=29), 2, angle=1)
    a.ball("White", 7.6, at(0, -3.2, 29), 2, angle=1)
    a.cyl("*A24DFF", 5, .8, at(0, -10, 29, rx=90), 16, r2=4.4, angle=1)
    a.hull("#0A0814", [(x, -11.4, 29 + z) for x, z in ((0, 4), (0, -4), (1.4, 0), (-1.4, 0))] + [(0, -9, 29)])
    for k in range(3):
        a.torus(("*F4F0FF", "#8E3AC0", "*A24DFF")[k], 14 + 2.4 * k, .5, at(z=29, rx=20 + 34 * k, ry=24 * k), 36, 4, angle=1)
    for i, m in a.ring(6, 15, 0):
        with m:
            horn(a, "#40317A", [(0, 0, 0), (4, 0, 6), (2, 0, 14), (-3, 0, 18)], 1.9, 5, "*F4F0FF")
