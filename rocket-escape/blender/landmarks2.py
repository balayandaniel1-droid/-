"""One building or wonder for each of the worlds 21 .. 30, about 40 studs tall."""
import math
from kit import at
from landmarks import wonder
from pets import blade, cluster, flame, gem, horn, limb
from titans import gear


@wonder((0, 0, 0, 20, 20, 40))
def Sakura(a):  # a pagoda behind a red gate
    a.box("#6E5560", 24, 24, 2, None, .4, angle=1)
    z = 2
    for k in range(5):
        w = 15 - 2.1 * k
        a.box("#FBEFF2", w * .8, w * .8, 4.6, at(z=z), .1, angle=1)
        for i, m in a.ring(4, w * .4, 0):
            with m:
                a.box("*FFE08A", .2, w * .26, 2.4, at(.05, 0, z + 1), 0)
        for i, m in a.ring(4, w * .565, 45):
            with m:
                limb(a, "#A62A22", [(0, 0, z), (0, 0, z + 4.7)], [.42, .42], 6)
        a.lathe("#8E2F55", [(w * .98, z + 4.4), (w * .93, z + 4.9), (w * .5, z + 7)], 4, at(rz=45), 1)
        for i, m in a.ring(4, w * .96, 45):
            with m:
                horn(a, "Gold", [(-.6, 0, z + 4.7), (.8, 0, z + 5.1), (1.4, 0, z + 6.4)], .34)
        z += 6.4
    limb(a, "Gold", [(0, 0, z), (0, 0, z + 7)], [.5, .16], 7)
    for k in range(4):
        a.torus("Gold", 1.2 - .2 * k, .2, at(z=z + 1.4 + 1.1 * k), 10, 4, angle=1)
    for x in (-8, 8):
        a.cyl("#C42E3E", .95, 15, at(x, -17, 0), 9, r2=.75, angle=1)
        a.cyl("#3A1426", 1.2, 1.6, at(x, -17, 0), 9, angle=1)
    a.box("#C42E3E", 19, 1.1, 1.3, at(0, -17, 11), .1, angle=1)
    a.hull("#C42E3E", [(s * x, -17 + y, h) for s in (1, -1) for y in (-1, 1) for x, h in ((0, 14.4), (12, 15.6), (12.6, 17), (0, 15.9))])
    a.hull("#3A1426", [(s * x, -17 + y, h) for s in (1, -1) for y in (-1.3, 1.3) for x, h in ((0, 15.8), (12.8, 16.9), (13.4, 17.8), (0, 16.7))])


@wonder((0, 0, 0, 14, 34, 16))
def Pirate(a):  # a galleon that ran onto the rocks
    wood, dark = "#7A4A22", "#3A2212"
    with a.move(at(z=4, ry=9, rx=-6)):
        rows = [(-20, 2.4, 9), (-14, 5.6, 7), (-5, 7, 5.6), (6, 6.8, 6), (14, 6, 9), (18, 5.2, 11)]
        for (y0, w0, h0), (y1, w1, h1) in zip(rows, rows[1:]):
            a.hull(wood, [(s * w, y, h) for s in (1, -1) for y, w, h in ((y0, w0, h0), (y1, w1, h1), (y0, w0 * .85, 3), (y1, w1 * .85, 3), (y0, .5, -1 + abs(y0) * .06), (y1, .5, -1 + abs(y1) * .06))])
        for s in (1, -1):
            for h, c in ((5, dark), (2.6, "Gold")):
                a.tube(c, [(s * (w * (.96 if h > 4 else .84) + .25), y, h + (y / 14) ** 2 * 1.2) for y, w, _ in rows], .36, 5, 1)
            for k in range(4):
                a.box("Black", .5, 1.7, 1.5, at(s * 6.9, -7 + 5 * k, 3.1), .1, angle=1)
                a.cyl("#5C5248", .5, 2, at(s * 6.6, -7 + 5 * k, 3.9, ry=90 * s), 8, angle=1)
        a.box(wood, 10.6, 7, 4.6, at(0, 15, 9.5), .3, angle=1)
        for x in (-3.4, 0, 3.4):
            a.box("*FFC93E", 1.9, .3, 2, at(x, 18.6, 10.6), .1)
        limb(a, dark, [(0, -19, 8.6), (0, -30, 14)], [.7, .3], 7)
        for y, h, wide in ((-9, 30, 8.6), (3, 36, 10), (13, 26, 7)):
            limb(a, dark, [(0, y, 4), (0, y, h)], [.8, .4], 7)
            for part, (lo, hi) in enumerate(((.34, .62), (.66, .9))):
                w, z0, z1 = wide * (1 - .24 * part), h * lo, h * hi
                limb(a, dark, [(-w, y, z1), (w, y, z1)], [.32, .32], 6)
                a.hull("#F4D89A" if part else "#F2EAD8", [(s * w * .92, y, z1 - .1) for s in (1, -1)] + [(s * w, y - 2.4, (z0 + z1) / 2) for s in (1, -1)] + [(s * w * .96, y - .5, z0) for s in (1, -1)])
        with a.move(at(0, -.2, 27.4)):  # a skull on the sail
            a.ball("Black", 1.9, at(0, 1.2, 0, s=(1, .4, .95)), 1, angle=1)
        a.hull("#1F5E6E", [(0, 3, 36), (0, 3, 33.4), (.3, 9, 34.2), (-.3, 8.4, 35.6)])
        horn(a, "Gold", [(0, -19, 7), (0, -21.6, 9), (0, -21, 12)], 1.1, 7)
    for i, m in a.ring(9, 12, 10):
        with m:
            a.rock("#5C5248", 3 + i % 3, at(0, 0, .4), i, 2, .24)
    for x, y in ((14, -12), (-13, 14)):  # chests of coins
        with a.move(at(x, y, 1.4, rz=30 * x)):
            a.box(wood, 4.4, 3, 2.4, None, .2, angle=1)
            a.ball("Gold", 1.8, at(z=2.3, s=(1, .7, .5)), 1, angle=1)
            gem(a, "*5CFFE0", .6, at(.5, -.4, 3.3), 1.2, 5)


@wonder((0, 0, 0, 13, 13, 30))
def Spore(a):  # a town in a mushroom
    a.lathe("#F8F0F4", [(8, 0), (6.4, 3), (5.2, 12), (5.4, 22), (4, 30)], 12, angle=1)
    a.lathe("#C42E3E", [(17, 27.6), (18, 29), (15.6, 34), (9.6, 38.6), (0, 41)], 15, angle=1)
    a.lathe("#FFD9B8", [(4, 27.8), (17, 27.5), (10, 28.6), (0, 29)], 15, angle=1)
    for i in range(17):
        t, k = i * 2.4, i % 3
        r, z = ((15.8, 32), (11.6, 36.4), (5.6, 39.4))[k]
        a.cyl("White" if i % 4 else "*7CF0FF", 1.7 - .3 * k, .9, at(r * math.cos(t), r * math.sin(t), z) @ at(rz=math.degrees(t), ry=(60, 40, 20)[k]), 9, angle=1)
    for i in range(9):  # windows along a winding stair
        t = i * .8
        with a.move(at(rz=math.degrees(t)) @ at(5.5, 0, 3.4 + 2.4 * i)):
            a.box("*FFB84D", .7, 1.5, 1.9, None, .16, angle=1)
            a.box("#6C5C74", 3, 2.8, .5, at(1.2, 0, -.9), .1, angle=1)
    a.box("#6A1424", 1, 3.2, 5, at(0, -6.6, 0, rz=90), .4, angle=1)
    for x, y, h, c in ((12, -6, 15, "#7A78E0"), (-12, -3, 19, "#3E3F9E"), (7, 12, 12, "#F0604A"), (-9, 11, 10, "#7A78E0")):
        limb(a, "#F8F0F4", [(x * .85, y * .85, 0), (x, y, h * .5), (x * 1.05, y * 1.05, h)], [1.9, 1.5, 1.2], 8)
        a.dome(c, h * .42, at(x * 1.05, y * 1.05, h - .4), 11, 3, .72, 1)
        a.torus("*7CF0FF", h * .33, .26, at(x * 1.05, y * 1.05, h - .5), 14, 4)


@wonder((0, 0, 0, 26, 14, 26))
def Toy(a):  # a castle of blocks with a jack-in-the-box
    colours = ("#E0322E", "#2468D8", "#FFE05A", "#74C46A", "#FF7A3C")

    def brick(x, y, z, w, d, h, c):
        a.box(c, w, d, h, at(x, y, z), .2, angle=1)
        for i in range(max(1, int(w // 3))):
            for j in range(max(1, int(d // 3))):
                a.cyl(c, .85, .7, at(x - w / 2 + (i + .5) * w / max(1, int(w // 3)), y - d / 2 + (j + .5) * d / max(1, int(d // 3)), z + h - .05), 8, angle=1)
    for s in (1, -1):
        for k in range(5):
            brick(s * 12, 0, 5 * k, 8 - .5 * (k % 2), 8 - .5 * (k % 2), 5, colours[(k + (s > 0) * 2) % 5])
        a.lathe(colours[(s > 0)], [(6, 25), (0, 36)], 10, at(s * 12, 0, 0), 1)
        limb(a, "White", [(s * 12, 0, 35), (s * 12, 0, 40)], [.24, .2], 5)
        a.hull(colours[2], [(s * 12, 0, 40), (s * 12, 0, 37), (s * 12 + 4, .2, 38.5)])
    for k in range(3):
        brick(0, 0, 5 * k + (6 if k else 0) - (5 if k else 0), 16, 6, 5 if k else 6, colours[(k + 1) % 5])
    a.box("Black", 6, .5, 8, at(0, -3.2, 0), .1)
    with a.move(at(0, -1, 16.5)):
        for k in range(7):
            a.torus("#C6C6D0", 2, .34, at(z=.8 + 1.4 * k, rx=9 * (-1) ** k), 12, 4, angle=1)
        a.ball("#FFD9A0", 3.4, at(z=13), 2, angle=1)
        a.ball("#E0322E", .9, at(0, -3.4, 13), 1)
        for x in (-1.3, 1.3):
            a.ball("Black", .6, at(x, -3, 14.2), 1)
            a.tube(colours[x > 0], [(x * 1.2, 0, 15.6), (x * 3, 0, 18), (x * 4.4, 0, 16.4)], [1.7, 1.1, .2], 8, 1)
            a.ball("*FFE93E", .8, at(x * 4.5, 0, 16), 1)
        a.tube("#E0322E", [(-1.7, -2.9, 12.2), (0, -3.4, 11.5), (1.7, -2.9, 12.2)], .3, 6, 1)
    with a.move(at(19, -9, 0, rz=20)):
        a.ball("#2468D8", 4, at(z=4), 2)
        a.torus("#FFE05A", 4, .7, at(z=4), 20, 6)
    gear(a, "Gold", 4.6, 1.2, 10, at(-19, -7, 4.4, rx=80), .4)


@wonder((0, 0, 0, 11, 11, 36))
def Phantom(a):  # the last lighthouse
    for i, m in a.ring(8, 8, 0):
        with m:
            a.rock("#45565C", 4 + i % 3, at(z=.6), i, 2, .24)
    for k in range(6):
        a.cyl(("#E6F4F0", "#1E5A54")[k % 2], 6.4 - .55 * k, 5.2, at(z=3 + 5 * k), 12, r2=5.85 - .55 * k, angle=1)
    a.cyl("#141C20", 5, 1, at(z=33), 12, angle=1)
    for i, m in a.ring(12, 4.7, 0, 34):
        with m:
            limb(a, "#8EA2A4", [(0, 0, 0), (0, 0, 2)], [.16, .16], 4)
    a.torus("#8EA2A4", 4.7, .18, at(z=36), 16, 4)
    a.cyl("*7CFFC8", 2.5, 5, at(z=34), 9, angle=1)
    a.lathe("#1E5A54", [(3.9, 39), (3.2, 40.6), (0, 44)], 10, angle=1)
    for s in (1, -1):  # its light
        a.hull("*7CFFC8", [(s * 2.6, y, 36.5 + z) for y, z in ((.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7))] + [(s * 21, y, 36.5 + z) for y, z in ((2, 2), (-2, 2), (2, -2), (-2, -2))])
    for i in range(5):  # ghosts around it
        t = i * 1.3
        with a.move(at(rz=math.degrees(t)) @ at(9.6, 0, 9 + 5 * i, rz=70)):
            a.lathe("*B8C8FF", [(.5, -4.4), (1.3, -2), (1.7, 0), (1.5, 1.4), (0, 2.4)], 8, angle=1)
            for x in (-.6, .6):
                a.ball("Black", .34, at(x, -1.5, .6, s=(1, .6, 1.3)), 1)
    a.box("#3A2212", .8, 2.6, 4.6, at(0, -6.5, 2.4, rz=90), .4, angle=1)


@wonder((0, 0, 0, 22, 22, 12))
def Olympus(a):  # the hand of a giant holds the fire of the sky
    a.box("#BEB6AA", 24, 24, 3, None, .4, angle=1)
    a.box("#E6E0D6", 19, 19, 3, at(z=3), .4, angle=1)
    a.lathe("#E6E0D6", [(6.4, 6), (4.8, 9), (4.2, 18), (3.6, 23)], 11, angle=1)
    a.torus("Gold", 4.3, .8, at(z=20), 14, 5, angle=1)
    a.torus("Gold", 5.4, .7, at(z=9), 14, 5, angle=1)
    a.hull("#E6E0D6", [(s * x, y, z) for s in (1, -1) for x, y, z in ((3, 1.8, 22), (3, -1.6, 22), (5, 1.7, 28), (5, -1.4, 28), (4.6, 1.2, 31), (4.6, -1, 31))])
    for k in range(4):  # fingers
        x = -3.7 + 2.45 * k
        limb(a, "#E6E0D6", [(x, .4, 30.4), (x * 1.16, -.4, 34 + (k in (1, 2))), (x * 1.1, -2.6, 36 + (k in (1, 2))), (x * .9, -4.4, 35.2)], [1.25, 1.15, 1.05, .8], 7)
    limb(a, "#E6E0D6", [(4.4, -.6, 26), (7, -2, 29), (6.4, -4, 32)], [1.4, 1.3, .9], 7)
    flame(a, at(0, -3, 30.4), 3, 13, "*FFE27A", "*8FD4FF")
    for i, m in a.ring(4, 14.6, 45):
        with m:
            h = (17, 11, 17, 8)[i]
            for k in range(3):
                a.cyl("White", 2.3 - .3 * (k == 1), h if k == 1 else 1.3, at(z=(0, 1.2, h + 1)[k]), 11, angle=1)
            if h > 12:
                flame(a, at(z=h + 2.2), 1.3, 4.4, "*FFE27A", "White")
    for i in range(3):
        bolt = [(0, 0), (1.6, 4.4), (.2, 4.4), (2.4, 10), (-1, 5.6), (.3, 5.6), (-1.6, .6)]
        a.slab("*8FD4FF", bolt, .6, at(rz=120 * i) @ at(8.6, 0, 27, ry=12), .08, 1)


@wonder((0, 0, 0, 30, 30, 14))
def Circus(a):
    n = 16
    for i in range(n):  # a striped tent
        c = ("#D02238", "#FFF6F0")[i % 2]
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        p = lambda r, z, t: (r * math.cos(t), r * math.sin(t), z)
        a.hull(c, [p(16, 0, t0), p(16, 0, t1), p(16.4, 13, t0), p(16.4, 13, t1), p(13, 0, t0), p(13, 0, t1), p(13, 13, t0), p(13, 13, t1)])
        a.hull(c, [p(17.6, 12.4, t0), p(17.6, 12.4, t1), p(9, 21, t0), p(9, 21, t1), p(8, 13, t0), p(8, 13, t1)])
        a.hull(c, [p(9, 20.8, t0), p(9, 20.8, t1), p(2, 33, t0), p(2, 33, t1), p(1, 21, t0)])
        a.ball(("*FFD23E", "*FF5CD0")[i % 2], .8, at(*p(17.7, 12, t0)), 1)
    a.box("Black", 7, 3, 9, at(0, -15.2, 0), .2)
    a.hull("Gold", [(x, -16.9, z) for x, z in ((-5, 9), (5, 9), (-6, 12), (6, 12), (0, 14.4))] + [(0, -15, 11)])
    limb(a, "Gold", [(0, 0, 32), (0, 0, 40)], [.8, .4], 7)
    a.hull("#6A2AA8", [(0, 0, 40), (0, 0, 36.4), (7, .3, 38.4)])
    a.ball("*FFD23E", 1.1, at(z=40.6), 1)
    with a.move(at(-23, 5, 0)):  # a big wheel
        for y in (-1.6, 1.6):
            a.torus("#A45CE8", 11, .5, at(0, y, 14.4, rx=90), 24, 5, angle=1)
            for k in range(4):
                limb(a, "White", [(11 * math.cos(k * math.pi / 4), y, 14.4 + 11 * math.sin(k * math.pi / 4)), (-11 * math.cos(k * math.pi / 4), y, 14.4 - 11 * math.sin(k * math.pi / 4))], [.24, .24], 4)
            for s in (1, -1):
                limb(a, "#6E5C78", [(s * 6, y * 1.6, 0), (0, y * 1.2, 14.4)], [.7, .6], 6)
        for k in range(8):
            t = math.pi / 4 * k
            a.box(("#D02238", "#FFD23E", "#4FA0FF", "#74C46A")[k % 4], 2.6, 3.4, 2.2, at(11 * math.cos(t), 0, 11.6 + 11 * math.sin(t)), .4, angle=1)
        a.cyl("*FFD23E", 1.5, 4.4, at(0, 2.2, 14.4, rx=90), 10, angle=1)


@wonder((0, 0, 0, 22, 22, 10))
def Aurora(a):  # an organ of ice under ribbons of light
    a.facets(["#9CB4C4", "#1C5080", "#EEF8FC"], [(15, 0), (12, 4), (9.6, 7), (0, 7.4)], 11, None, 4, .12)
    for i, m in a.ring(11, 7.6, 8):
        with m:
            h = 13 + 9 * abs(math.sin(i * 1.7))
            a.crystal(("#B0F4E4", "#3FA0B8", "*5CFFB0")[i % 3], 1.7, h, at(0, 0, 6, ry=8), 6)
    a.crystal("#EEF8FC", 3.4, 33, at(z=6), 6)
    a.crystal("*E07CFF", 1.7, 9, at(z=36.4), 6)
    for k, (c, r, z) in enumerate((("*5CFFB0", 15, 27), ("*E07CFF", 18, 32), ("*5CFFB0", 12.4, 37))):
        for i in range(15):  # ribbons
            t0, t1 = math.radians(15 * i + 90 * k), math.radians(15 * i + 15.6 + 90 * k)
            u = lambda t: 2.2 * math.sin(3 * t + k)
            a.hull(c, [(rr * math.cos(t), rr * math.sin(t), z + u(t) + h) for t in (t0, t1) for rr, h in ((r - .12, 0), (r + .12, 0), (r + .5, 5.4), (r + .3, 5.4))])


@wonder((0, 0, 0, 14, 14, 14))
def Quasar(a):  # a tamed star in a cage of rings
    a.lathe("#3C4258", [(15, 0), (13, 2), (6, 5), (4, 12), (5.4, 14)], 10, angle=1)
    for i, m in a.ring(5, 12.6, 18):
        with m:
            horn(a, "#24305E", [(0, 0, 0), (4.4, 0, 9), (5.4, 0, 21), (2, 0, 33)], 1.8, 6, "*5CB8FF")
    a.ball("*FFF4C0", 6.2, at(z=26), 2, angle=1)
    for k, (r, c) in enumerate(((9.2, "#848CA6"), (10.8, "Gold"), (12.4, "#3C7CF0"))):
        with a.move(at(z=26, rx=20 + 52 * k, ry=30 * k)):
            a.revolve(c, [(r - .5, -1), (r + .4, -1), (r + .4, 1), (r - .5, 1)], 30, None, 1)
            for i, m in a.ring(6, r + .3):
                with m:
                    a.box("*5CB8FF", .5, 1.8, 1, at(z=-.5), .06)
    for s in (1, -1):
        a.lathe("*FF9A2E", [(2.4, 0), (1.3, 7), (0, 17)], 9, at(z=26 + s * 5.4, rx=0 if s > 0 else 180), 1)


@wonder((0, 0, 0, 30, 30, 8))
def Origin(a):  # the cradle of the first star
    for k in range(4):
        a.cyl(("#CEC9E0", "#A894F4")[k % 2], 17 - 3 * k, 2, at(z=2 * k), 18, bevel=.2, angle=1)
        a.torus("Gold", 17 - 3 * k, .28, at(z=2 * k + 1.9), 24, 4, angle=1)
    for i, m in a.ring(8, 14, 22.5):
        with m:
            a.box("White", 2.6, 2.6, 17, at(z=2), .4, angle=1)
            gem(a, ("*FFF0A0", "*B89CFF")[i % 2], 1.7, at(z=22.4), 1.6, 6)
            a.box("Gold", 3.2, 3.2, 1, at(z=18.4), .2, angle=1)
    with a.move(at(z=29)):
        a.ball("*FFF0A0", 4.4, at(), 2, angle=1)
        for i in range(12):
            t = math.pi / 6 * i
            blade(a, "Gold" if i % 2 else "*FFF0A0", 8.6 + 3.6 * (i % 2 == 0), 2.3, 1.2, at(ry=math.degrees(t)) @ at(z=3))
        for k in range(3):
            a.torus(("Gold", "#6A54C0", "*B89CFF")[k], 13.4 + 1.7 * k, .4, at(rx=64 + 24 * k, ry=30 * k), 40, 4, angle=1)
    for i, m in a.ring(6, 6.4, 0, 8):
        with m:
            horn(a, "Gold", [(0, 0, 0), (2.6, 0, 5), (1.4, 0, 11), (-1.6, 0, 14)], .9, 6)
