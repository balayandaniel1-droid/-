"""The strongest creature of every far world: each has a body of its own. Their guardians look the same."""
import math
from kit import at
from pets import arm, armour, beast, blade, both, claws, cluster, dragon, flame, gem, glare, golem, horn, jaw, limb, pet, plumes, rune, skull, solid, wing


def tentacle(a, mat, tip, path, r):
    n = len(path)
    limb(a, mat, path, [r * (1 - .86 * i / (n - 1)) for i in range(n)], 7)
    for i in range(1, n - 1):
        a.ball(tip, r * .34 * (1 - .7 * i / n), at(path[i][0] * 1.02, path[i][1] - r * .7 * (1 - i / n), path[i][2]), 1)


def gear(a, mat, r, thick, teeth, m, hole=.45):
    with a.move(m):
        a.revolve(mat, [(r * hole, -thick / 2), (r * .84, -thick / 2), (r * .84, thick / 2), (r * hole, thick / 2)], teeth * 2, None, 1)
        for i, s in a.ring(teeth, r * .9):
            with s:
                a.box(mat, r * .3, r * .3, thick, at(0, 0, -thick / 2), .04, angle=1)


@pet(8.8)
def SlimeOverlord(a):
    skin, deep, glow = "#7FC234", "#3F7A26", "*D25CFF"
    a.lathe(deep, [(3.2, 0), (3.5, .5), (2.9, 1.1), (2.2, 1.7)], 12, angle=1)
    for i, s in a.ring(7, 2.8, 12):
        with s:
            a.ball(skin, .75 + .2 * (i % 3), at(z=.35, s=(1.2, 1, .7)), 1, angle=1)
    a.lathe(skin, [(2.5, .9), (2.35, 2.6), (2.05, 4.2), (1.7, 5.4), (.9, 6.4), (0, 6.6)], 11, angle=1)
    gem(a, glow, .75, at(0, -2.2, 3, rx=90), .5, 7)
    a.torus("#1E3B1C", .98, .2, at(0, -2.12, 3, rx=90), 9, 4, angle=1)
    a.hull("Black", [(s * x, -1.95 + y, z) for s in (1, -1) for x, y, z in ((1.05, .3, 4.5), (.95, .25, 4.95), (.2, -.12, 4.3), (.2, -.06, 4.7), (.6, .35, 4.05), (.2, .5, 4.4))])
    for x in (-.7, -.25, .25, .7):
        a.cone("White", .13, .4, at(x, -1.98 + abs(x) * .22, 4.78, rx=180), 4, 1)
    glare(a, glow, .62, -1.72, 5.35, .7, .34, 22, 24)
    for i, s in a.ring(6, .95, 0, 6.15):  # crown of bones
        with s:
            horn(a, "#E4F2D4", [(0, 0, 0), (.35, 0, .6), (.25, 0, 1.3)], .24)
    a.torus("Gold", 1.02, .16, at(z=6.2), 12, 4, angle=1)
    for s in both(a):
        limb(a, skin, [(1.8, 0, 4.4), (3.2, -.3, 4), (3.7, -1.3, 2.6), (3.5, -1.9, 1.6)], [.8, .75, .8, 1])
        for k in range(3):
            limb(a, deep, [(3.1 + .4 * k, -2, 1.5), (3 + .5 * k, -2.8, 1.1), (3.05 + .45 * k, -2.9, .35)], [.34, .26, .1], 6)
        a.ball(glow, .28, at(2.6, -1.2, 5.3 + .2 * s), 1)
        a.ball(skin, .5, at(2.9, -.5, 5.9 - .5 * s), 1, angle=1)


@pet(8.8)
def GummyGiant(a):
    skin, belly, candy, glow = "#E0559B", "#FF93C6", "#8FE8DD", "*FFF07A"
    solid(a, skin, 2.1, 0, .1, 3, (1.1, .9, 1.05))
    solid(a, belly, 1.6, 0, -.75, 2.9, (.95, .7, 1.1))
    solid(a, skin, 1.55, 0, -.1, 5.9, (1.08, .95, .95))
    solid(a, belly, .75, 0, -1.4, 5.5, (1.1, .8, .8))
    a.ball("#5B3040", .28, at(0, -2, 5.75, s=(1.3, .7, .9)), 1)
    glare(a, glow, .6, -1.4, 6.2, .55, .34, 18, 18)
    for _ in both(a):
        solid(a, skin, .62, 1.25, .1, 7.1, (1, .6, 1))
        solid(a, belly, .38, 1.25, -.25, 7.1, (1, .5, 1))
        solid(a, skin, 1, 1.15, -.35, .95, (1, 1.15, 1))
        solid(a, belly, .62, 1.15, -1.35, .85, (1, .4, 1))
        limb(a, skin, [(1.9, 0, 4.3), (3, -.4, 3.6), (3.1, -1.4, 2.9)], [.95, .85, .95])
        claws(a, "White", 3.1, -2.2, 2.7, 3, .4, .14, .5)
        for k in range(3):  # sugar shoulders
            a.crystal(candy, .3, 1.1 - .2 * k, at(1.9 + .35 * k, .2, 4.8 - .25 * k, ry=18 + 22 * k), 5)
    with a.move(at(3.15, -1.7, 2.9, rx=-6, ry=6)):  # a lollipop as a mace
        limb(a, "White", [(0, 0, -2.2), (0, 0, 4)], [.17, .17], 6)
        a.cyl(candy, 1.5, .6, at(0, .3, 5.2, rx=90), 14, bevel=.15, angle=1)
        for k in range(3):
            a.torus(("#E85D6C", "White", glow)[k], 1.25 - .42 * k, .1, at(0, -.32, 5.2, rx=90), 16, 4, angle=1)
    a.torus("#E85D6C", 1.35, .26, at(0, -.1, 4.75, s=(1.1, .95, 1)), 12, 5, angle=1)
    gem(a, glow, .42, at(0, -1.45, 4.55, rx=90), .6, 6)


@pet(8.8)
def Kraken(a):
    skin, dark, sucker, glow = "#E85D6C", "#8F2F4A", "#FFE0B8", "*4DFFE1"
    a.lathe(skin, [(1.3, 3.1), (1.75, 3.9), (2.2, 5.2), (2.1, 6.6), (1.4, 7.9), (.5, 8.7), (0, 8.9)], 10, at(0, .3, 0, rx=9), 1)
    for k in range(5):
        a.ball(dark, .42 - .05 * k, at(0, 1.6 + .35 * math.sin(k), 7.9 - .85 * k), 1, angle=1)
    a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.75, -1.1, 5.2), (.3, -2.2, 4.9), (1.5, -1.2, 5.75), (.3, -1.95, 5.5), (1.3, -.5, 5.4))])
    glare(a, glow, .85, -1.78, 4.75, .95, .5, 20, 24)
    a.cone("Gold", .5, 1, at(0, -1.7, 3.9, rx=125), 5, 1)
    for i in range(8):
        t = math.radians(-157 + 45 * i)
        c, s = math.sin(t), -math.cos(t)
        up = (2.6, .6, 3.4, 1.2)[i % 4]
        tentacle(a, skin, sucker, [(c * 1, s * 1, 3.5), (c * 2, s * 1.9, 2.5), (c * 3, s * 2.8, .7), (c * 3.9, s * 3.5, .45), (c * 4.6, s * 4.1, .5 + up * .45), (c * 4.4, s * 3.7, .7 + up)], .72)
    for _ in both(a):
        gem(a, glow, .26, at(1.5, -.9, 6.9, rx=40), 1.4, 5)
        blade(a, "Gold", 1.3, .6, .3, at(1.75, .4, 6.4, ry=52))
        blade(a, "Gold", 1, .5, .25, at(1.95, .4, 5.4, ry=72))


@pet(9)
def MagmaDemon(a):
    golem(a, "#3B2B2C", "#1D1416", "*FF6A1F", 5, .8, 1.05, .13, 1.1)
    with a.move(at(0, -1, 5.6)):
        jaw(a, "#1D1416", 1.2, 1, .9, at(0, .1, -.35), "White", 3, 20)
        for _ in both(a):
            horn(a, "#DCCFC8", [(.5, .1, .5), (1.25, .2, .9), (1.6, -.2, 1.6), (1.35, -.75, 2.2)], .36, 5, "*FFD23E")
            horn(a, "#DCCFC8", [(.7, .1, .1), (1.3, .1, 0), (1.5, -.5, -.2)], .2)
        for k in range(4):
            flame(a, at(0, .15 + .3 * k, .8 - .12 * k, rx=-24), .32 - .04 * k, 1.5 - .2 * k)
    for _ in both(a):
        wing(a, "#1D1416", ["#C22E16", "#8E2012"], [(4.6, 1.2, 8.6), (5.4, 1.8, 6.2), (4.6, 2.2, 4)], (2.6, .8, 7.1), (.7, .7, 4.8), (1, 1.4, 3), .24, .42, "#DCCFC8")
        for k in range(3):
            flame(a, at(1.9 + .5 * k, .3, 5.9 - .2 * k, ry=14 * k), .3, 1.3 - .2 * k)
        rune(a, "*FFD23E", [(1.05, -.95, 1.9), (1.1, -1, 1.3), (.8, -1, .8)], .08)


@pet(8.6)
def FeatherSerpent(a):
    skin, belly, glow = "#1F6B37", "#FFE27C", "*7DFFB0"
    feathers = ["#E9A02E", "#C22E16", "#45A24A", "#36C1C9"]
    path = [(1.8 * math.cos(t) * (1.5 - .05 * i), 1.5 * math.sin(t) * (1.35 - .05 * i) + .5, .75 + .13 * i) for i, t in enumerate(math.radians(-60 + 34 * k) for k in range(16))]
    path += [(-.2, 1.2, 3.4), (0, .8, 4.6), (0, .1, 5.6), (0, -.7, 6.4)]
    limb(a, skin, path, [.12 + .055 * min(i, 14) for i in range(16)] + [.95, .9, .8, .72], 8)
    limb(a, belly, [(x * .98, y - .3, z - .06) for x, y, z in path[-4:]], [.82, .78, .7, .62], 6)
    with a.move(at(0, -.9, 6.6, rx=6, s=1.45)):
        skull(a, skin, 1.35, 1.9, 1.05, None, .55, .1, .2)
        jaw(a, belly, 1.15, 1.6, 1, None, "White", 3, 22)
        glare(a, glow, .44, -.92, .3, .5, .28, 22, 28)
        for _ in both(a):
            plumes(a, feathers, at(.35, .15, .3, rx=-20), 7, 2.6, .55, (-8, 112), .8)
            a.cone("White", .1, .5, at(.22, -1.72, -.3, rx=180), 4, 1)
        blade(a, "Gold", 1.2, .6, .3, at(0, -.5, .5, rx=-30))
    for _ in both(a):
        plumes(a, feathers, at(.5, 1, 4.4, rx=-14, ry=30), 8, 4.2, .75, (0, 84), .7)
    for i in range(3, 15, 2):
        x, y, z = path[i]
        blade(a, feathers[i % 4], .9, .4, .2, at(x, y, z + .3, rx=-30))
    plumes(a, feathers, at(*path[0], ry=60), 5, 1.5, .36, (-40, 40), 1)


@pet(9)
def TitanMech(a):
    steel, dark, trim, glow = "#8499B0", "#1B2430", "#D8621B", "*35E0FF"
    for _ in both(a):
        a.box(dark, 1.5, 2.3, .6, at(1.35, -.2, 0), .12, angle=1)
        limb(a, steel, [(1.35, 0, .5), (1.5, -.2, 1.7), (1, .1, 3)], [.62, .7, .6], 6)
        a.box(trim, 1.1, .6, 1.1, at(1.45, -.65, 1.2, rx=-8), .12, angle=1)
        a.cyl(dark, .55, .5, at(1.2, 0, 3, ry=90), 8, angle=1)
        a.box(steel, 1.9, 2, 1.7, at(2.75, .1, 5.2, ry=8), .25, angle=1)
        a.box(trim, 2, .5, .5, at(2.8, -.85, 6.2, ry=8), .1, angle=1)
        limb(a, dark, [(2.9, 0, 5), (3.35, -.1, 3.9)], [.5, .5], 6)
        for x, z in ((3.05, 3.5), (3.75, 3.5), (3.4, 2.95)):  # rotary cannon
            a.cyl(dark, .27, 2.5, at(x, -.4, z, rx=90), 7, angle=1)
            a.cyl(glow, .2, .1, at(x, -2.88, z, rx=90), 7, angle=1)
        a.box(steel, 1.6, 1.9, 1.5, at(3.4, .35, 2.55), .2, angle=1)
        for k in range(2):  # rockets on the shoulders
            for j in range(2):
                a.cyl(dark, .28, 1.2, at(2.35 + .7 * k, .2, 7.15 + .62 * j, rx=90), 7, angle=1)
                a.cone("*FF7A2E", .22, .5, at(2.35 + .7 * k, -.95, 7.15 + .62 * j, rx=90), 7, 1)
        a.box(trim, 1.7, 1.3, 1.4, at(2.7, .8, 6.85), .1, angle=1)
    a.box(dark, 1.9, 1.4, 1, at(0, .1, 3), .15, angle=1)
    a.hull(steel, [(s * x, y, z) for s in (1, -1) for x, y, z in ((1, -.9, 3.7), (1, .9, 3.7), (1.9, -1.1, 5.2), (1.9, 1, 5.4), (1.3, -.8, 6.4), (1.3, .8, 6.4), (.4, -1.6, 4.9))])
    gem(a, glow, .62, at(0, -1.5, 5, rx=90), .45, 8)
    a.torus(trim, .82, .16, at(0, -1.45, 5, rx=90), 10, 4, angle=1)
    a.hull(steel, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.55, -.7, 6.4), (.6, .4, 6.4), (.7, -.8, 7), (.65, .3, 7.4), (.35, -.6, 7.5))])
    a.box(glow, 1.1, .2, .26, at(0, -.78, 6.85), 0)
    blade(a, trim, 1.7, .5, .8, at(0, -.4, 7.3, rx=-16))
    for x in (-.8, .8):
        a.lathe(dark, [(.5, 0), (.32, .8), (.4, 1.4)], 8, at(x, 1.3, 4.1), 1)
        flame(a, at(x, 1.3, 4.1, rx=180), .36, 1.8, "*FF7A2E", glow)


@pet(9)
def StormTitan(a):
    cloud, dark, skin, glow = "#939CC0", "#4B5273", "#2D3F92", "*FFE93E"
    for i in range(14):  # he rises out of a thundercloud
        t = 2.4 * i
        a.ball((cloud, dark, "#6E77A0")[i % 3], 1.05 + .3 * (i % 3), at(2.1 * math.cos(t) * (.4 + .05 * i), 1.8 * math.sin(t) * (.4 + .05 * i), 1 + .12 * (i % 5)), 1, angle=1)
    a.lathe(skin, [(.7, 1.6), (1, 2.6), (1.5, 4), (1.75, 5), (.9, 5.7)], 8, at(s=(1.15, .85, 1)), 1)
    solid(a, "#5A79D6", 1, 0, -.8, 4.6, (1.35, .6, .8))
    with a.move(at(0, -.2, 5.7)):
        solid(a, skin, .85, 0, 0, .7, (.95, 1, 1.1))
        glare(a, glow, .34, -.78, .85, .46, .26, 24, 16)
        for k in range(5):
            horn(a, cloud, [((k - 2) * .24, -.7, .4), ((k - 2) * .34, -1, -.3), ((k - 2) * .2, -.9, -1.1 - .3 * (2 - abs(k - 2)))], .2)
        for i, s in a.ring(7, .62, 90, 1.35):
            with s:
                a.cone("Gold", .2, .9, at(ry=16), 4, 1)
        a.torus("Gold", .72, .13, at(z=1.35), 10, 4, angle=1)
    for s in both(a):
        solid(a, "#5A79D6", .85, 1.95, 0, 5.1, (1.1, 1, .95))
        for k in range(3):
            a.ball(cloud, .55 - .08 * k, at(1.7 + .5 * k, .2, 5.9 - .15 * k), 1, angle=1)
        limb(a, skin, [(2.1, 0, 4.9), (3, -.2, 4.1), (3.2, -1.2, 4.6 if s > 0 else 3.4)], [.62, .58, .5])
        a.torus("Gold", .56, .14, at(3.15, -.75, 4.4 if s > 0 else 3.75, rx=70), 8, 4, angle=1)
    bolt = [(0, 0), (.5, 1.5), (.05, 1.5), (.75, 3.6), (-.35, 1.9), (.1, 1.9), (-.5, .2)]
    a.slab(glow, [(x * 1.2, z * 1.3) for x, z in bolt], .3, at(3.2, -1.5, 3.6, ry=6), .05, 1)
    a.slab(glow, [(x * 1.2, -z * 1.3) for x, z in bolt], .3, at(3.2, -1.5, 5.2, ry=6), .05, 1)
    for i, s in a.ring(4, 2.7, 30, 1.2):
        with s:
            a.slab(glow, [(x * .7, -z * .5) for x, z in bolt], .16, at(rz=90), .03, 1)
    a.torus(glow, 2.6, .09, at(0, .4, 5.2, rx=74), 22, 4, angle=1)


@pet(9.2)
def SkullKing(a):
    bone, dark, robe, glow = "#DAD3E6", "#120E1E", "#8A1B3A", "*FF3E6C"
    for i in range(10):
        t = 2 * math.pi * i / 10
        a.hull((robe, "#5E1228")[i % 2], [(r * math.cos(t + d), r * .8 * math.sin(t + d) + .2, z) for r, d, z in ((1, -.34, 3), (1, .34, 3), (2, -.3, 1.2), (2, .3, 1.2), (2.4 + .3 * (i % 3), 0, .1 + .25 * (i % 2)))])
    limb(a, bone, [(0, .2, 2.8), (0, .3, 5.4)], [.32, .32], 6)
    for k in range(4):
        a.torus(bone, 1.35 - .13 * k, .16, at(0, 0, 4.9 - .55 * k, s=(1, .75, 1)), 10, 4, angle=1)
    gem(a, glow, .5, at(0, -.2, 4.1), 1.3, 6)
    with a.move(at(0, -.35, 6.7, s=1.35)):
        a.hull(bone, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.8, .1), (.85, .1, .3), (.9, -.2, .9), (.6, .7, .8), (.5, -.6, 1.4), (.35, .4, 1.5), (.45, .5, .2))])
        a.hull(bone, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.42, -.85, -.12), (.38, -.2, -.1), (.3, -.85, -.5), (.35, -.2, -.45))])
        for x in (-.27, -.09, .09, .27):
            a.box(dark, .05, .1, .3, at(x, -.86, -.22), 0)
        for _ in both(a):
            solid(a, dark, .27, .36, -.72, .6, (1, .5, 1.05), 1)
            a.ball(glow, .15, at(.36, -.84, .6), 1)
            horn(a, "#54407F", [(.6, 0, 1.1), (1.3, .1, 1.5), (1.5, -.1, 2.3), (1.15, -.3, 3)], .26, 5, glow)
        a.cone(dark, .1, .2, at(0, -.84, .2, rx=20), 3, 1)
        for i, s in a.ring(7, .72, 90, 1.2):
            with s:
                a.cone("Gold", .18, .8 + .2 * (i % 2), at(ry=12), 4, 1)
        a.torus("Gold", .78, .13, at(z=1.2), 12, 4, angle=1)
    for s in both(a):
        a.hull("#2C2146", [(1, -.7, 5.4), (1, .8, 5.4), (2.6, -.6, 5.2), (2.6, .6, 5.2), (1.5, -.4, 6.4), (1.5, .5, 6.4), (2.5, 0, 6)])
        for k in range(2):
            horn(a, bone, [(1.7 + .6 * k, 0, 5.9), (2 + .7 * k, 0, 6.8), (1.9 + .8 * k, -.2, 7.4)], .22)
        limb(a, bone, [(2.1, 0, 5.2), (2.8, 0, 4.1), (3, -1.1, 3.7)], [.24, .22, .2], 6)
        for k in range(3):
            horn(a, bone, [(2.8 + .2 * k, -1.1, 3.7), (2.8 + .2 * k, -1.6, 3.6), (2.85 + .18 * k, -1.6, 3.15)], .11)
    with a.move(at(3, -1.4, 3.6, ry=5)):  # sword of night
        blade(a, "#54407F", 5.6, 1.1, .36, at(0, 0, .5))
        blade(a, glow, 4.6, .36, .46, at(0, 0, .6))
        a.box("Gold", 1.8, .5, .34, at(0, 0, .3), .08, angle=1)
        limb(a, dark, [(0, 0, -.9), (0, 0, .4)], [.17, .17], 6)
    for _ in both(a):
        wing(a, "#2C2146", ["#54407F", "#3A2B5E"], [(4.4, 1.4, 8.4), (4.8, 1.9, 6), (3.6, 2.2, 3.8)], (2.2, 1, 7.2), (.4, .7, 5.2), (.8, 1.4, 3.2), .18, .5)


@pet(9.4)
def Seraph(a):
    armour(a, "White", "#A6B5CA", "Gold", "*FFE48A", "#94BCE4")
    with a.move(at(0, -.1, 5.25)):
        a.hull("White", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.45, -.55, 0), (.5, .4, 0), (.62, -.5, .7), (.6, .45, .8), (.25, -.75, .45), (.25, 0, 1.35))])
        a.hull("#5C86B8", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.4, -.68, .25), (.42, -.62, .62), (.1, -.85, .15), (.1, -.82, .6), (.2, -.4, .4))])
        glare(a, "*8FE6FF", .2, -.86, .42, .3, .16, 14, 10)
        blade(a, "Gold", 1.5, .4, .7, at(0, -.1, 1, rx=-14))
        for _ in both(a):
            plumes(a, ["White", "#FFF6D6"], at(.55, .1, .6), 3, 1.2, .3, (24, 74), .8)
    a.torus("*FFE48A", 1.1, .11, at(0, .3, 7.7, rx=16), 20, 4, angle=1)
    a.torus("Gold", 1.45, .06, at(0, .3, 7.7, rx=16), 20, 4, angle=1)
    feathers = ["White", "#CFE6FA", "#FFF6D6"]
    for s in both(a):
        plumes(a, feathers, at(.6, .7, 5, rx=-12), 8, 5.6, .85, (18, 74), .72)
        plumes(a, feathers, at(.6, .8, 4.2, rx=-12), 7, 4.6, .75, (76, 118), .75)
        plumes(a, feathers, at(.5, .8, 3.4, rx=-12), 6, 3.4, .62, (118, 156), .8)
        arm(a, "White", "#A6B5CA", "Gold", (2.6, -.4, 3.7), (2.7, -1.5, 3.2 if s > 0 else 3.5))
    with a.move(at(2.7, -1.6, 3, ry=5)):  # spear of light
        limb(a, "Gold", [(0, 0, -2.8), (0, 0, 4)], [.12, .12], 6)
        blade(a, "*FFE48A", 2.2, .8, .3, at(0, 0, 3.8))
        a.torus("Gold", .5, .1, at(0, 0, 3.8, rx=90), 10, 4, angle=1)
    with a.move(at(-2.8, -1.75, 3.2)):
        a.cyl("White", 1.4, .3, at(rx=90), 8, bevel=.1, angle=1)
        a.torus("Gold", 1.35, .15, at(0, -.15, 0, rx=90), 8, 4, angle=1)
        gem(a, "*8FE6FF", .45, at(0, -.35, 0, rx=90), .5, 8)


@pet(8.4)
def RubySphinx(a):
    body, dark, gold, glow = "#9E1430", "#4A0A1C", "#E8BE66", "*FF4D6A"
    beast(a, body, gold, dark, "White", 1.4, 3, 3, .95, .52)
    limb(a, body, [(0, -1.4, 3.6), (0, -2, 4.6), (0, -2.2, 5.4)], [1.15, .95, .8], 8)
    with a.move(at(0, -2.3, 5.9, s=1.3)):
        a.hull(gold, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.75, -.3), (.62, -.7, .5), (.3, -.95, .1), (.25, -.85, -.65), (.55, .3, .7), (.5, .4, -.3))])
        glare(a, glow, .27, -.92, .22, .4, .2, 16, 16)
        a.box(dark, .4, .1, .08, at(0, -.93, -.32), 0)
        for i in range(5):  # headdress
            for s in (1, -1):
                a.hull((body, gold)[i % 2], [(s * x, y, z) for x, y, z in ((.5, .2, .8 - .32 * i), (1.15 + .06 * i, .1, .62 - .32 * i), (.5, .2, .5 - .32 * i), (1.2 + .06 * i, .1, .32 - .32 * i), (.5, -.45, .62 - .32 * i), (.95, -.3, .4 - .32 * i))])
        a.hull(body, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.72, -.55, .5), (.7, .5, .55), (.5, -.4, 1.05), (.45, .4, 1.1))])
        a.box("Gold", 1.5, .3, .22, at(0, -.62, .55), .05, angle=1)
        for k in (-1, 0, 1):
            a.crystal(glow, .2, 1.5 - .4 * abs(k), at(k * .42, -.25, .9, ry=16 * k), 5)
    for _ in both(a):
        plumes(a, [body, gold, "#E33352"], at(.7, -.3, 3.9, rx=-24), 9, 5, .8, (22, 96), .7)
        for k in range(3):
            cluster(a, glow, at(.75, -.9 + 1.1 * k, 3.9 - .2 * k, ry=24), 3, .2, .95, k, "#FF9AA6")
    limb(a, body, [(0, 1.8, 2.8), (0, 2.8, 2.4), (.5, 3.5, 3.2), (.4, 3.6, 4.4)], [.4, .28, .22, .16], 6)
    cluster(a, glow, at(.4, 3.6, 4.3), 4, .26, 1.2, 3, "#FF9AA6")
    gem(a, glow, .5, at(0, -2.35, 3.6, rx=90), .6, 6)
    a.torus("Gold", .7, .13, at(0, -2.3, 3.6, rx=90), 8, 4, angle=1)


@pet(8.6)
def NeonSamurai(a):
    main, dark, trim, glow = "#1E2470", "#0D1030", "#F03CE0", "*2EF2FF"
    armour(a, main, dark, trim, glow, None, 1.05)
    for k in range(4):  # plates of the skirt
        t = math.radians(-67 + 45 * k)
        a.hull((main, dark)[k % 2], [(r * math.sin(t + d), -r * .8 * math.cos(t + d), z) for r, d, z in ((.95, -.36, 2.7), (.95, .36, 2.7), (1.6, -.33, 1.3), (1.6, .33, 1.3), (1.35, 0, 1.3))])
        a.hull(glow, [(r * math.sin(t + d), -r * .8 * math.cos(t + d), z) for r, d, z in ((1.62, -.33, 1.42), (1.62, .33, 1.42), (1.65, -.33, 1.26), (1.65, .33, 1.26), (1.4, 0, 1.34))])
    with a.move(at(0, -.1, 5.2)):
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.45, -.6, 0), (.5, .4, 0), (.6, -.55, .75), (.55, .45, .8), (.2, -.8, .3))])
        glare(a, glow, .25, -.82, .55, .42, .2, 20, 14)
        a.box(trim, .7, .16, .1, at(0, -.8, .12), 0)
        a.lathe(main, [(1.1, .72), (.85, 1.05), (.45, 1.45), (0, 1.55)], 10, angle=1)
        a.torus(glow, 1.08, .06, at(z=.76), 14, 4, angle=1)
        for _ in both(a):
            horn(a, glow, [(.2, -.8, 1), (.75, -.9, 1.5), (.9, -.8, 2.5)], .17, 4)
    for s in both(a):
        for k in range(3):
            a.hull((main, dark)[k % 2], [(1.3, -.8, 5.5 - .42 * k), (1.3, .7, 5.5 - .42 * k), (2.75 + .12 * k, -.65, 5 - .5 * k), (2.75 + .12 * k, .55, 5 - .5 * k), (1.4, 0, 5.75 - .42 * k)])
            rune(a, trim, [(2.77 + .12 * k, -.65, 5 - .5 * k), (2.77 + .12 * k, .55, 5 - .5 * k)], .06)
        arm(a, main, dark, trim, (2.65, -.4, 3.5), (2.3, -1.6, 3.2))
        with a.move(at(2.3, -1.75, 3, rx=24, ry=26 if s > 0 else 34)):  # two swords
            limb(a, dark, [(0, 0, -.8), (0, 0, .6)], [.15, .15], 6)
            a.cyl(trim, .42, .14, at(z=.6), 8, angle=1)
            a.hull(glow, [(x, y, z) for x, y, z in ((-.2, 0, .7), (.16, .05, .7), (.16, -.05, .7), (-.12, 0, 4.2), (.2, .04, 4), (.2, -.04, 4), (.3, 0, 5))])
    a.torus(trim, 2.3, .09, at(0, 1, 5, rx=90), 26, 4, angle=1)
    a.torus(glow, 2.7, .06, at(0, 1.05, 5, rx=90), 26, 4, angle=1)
    a.hull(trim, [(-.6, .6, 5), (.6, .6, 5), (-.25, .8, 5.1), (2.9, 2.6, 4.2), (2.4, 2.9, 3.2)])


@pet(10)
def DragonEmperor(a):
    dragon(a, "#98301A", "#FFB46A", "#4A160E", "*5CFFB4", ["#D9602C", "#C04A20"], "Gold",
           [([(.45, .1, .5), (1, .8, 1.1), (1, 1.7, 2), (.55, 2, 3)], .32), ([(.62, 0, .3), (1.35, .4, .4), (1.7, 1, 1.2)], .22), ([(.55, -.4, .1), (1, -.3, -.3), (1.25, -.8, -.5)], .13)], 1.6,
           wings=dict(root=(.6, -.2, 3.7), wrist=(2.7, .5, 7.2), low=(.9, 1.3, 3), tips=[(4.6, 1, 9.6), (5.4, 1.5, 6.8), (4.4, 2, 4.2)], r=.24, claw="Gold"))
    with a.move(at(0, -2.3, 7.1)):
        for i, s in a.ring(6, .55, 0, .2):
            with s:
                a.cone("Gold", .2, 1, at(ry=14), 4, 1)
        a.torus("Gold", .62, .13, at(z=.2), 10, 4, angle=1)
        gem(a, "*5CFFB4", .26, at(0, -.62, .45, rx=90), .8, 6)
    for s in (1, -1):  # two smaller heads
        neck = [(s * .9, -.9, 3.2), (s * 1.9, -1.7, 3.7), (s * 2.3, -2.1, 4.6), (s * 2.3, -2.6, 5.2)]
        limb(a, "#98301A", neck, [.85, .62, .5, .46], 7)
        with a.move(at(s * 2.3, -2.6, 5.25, rx=8, rz=s * 14, s=.92)):
            skull(a, "#98301A", 1.45, 2, 1.15, None, .55, .1, .25)
            jaw(a, "#4A160E", 1.3, 1.75, 1.1, None, "White", 3, 20)
            glare(a, "*FFB02E", .47, -.98, .33, .54, .3, 24, 30)
            for _ in both(a):
                horn(a, "Gold", [(.45, .1, .5), (.8, .8, 1), (.75, 1.5, 1.7)], .24)
    for k in range(5):
        gem(a, "*5CFFB4" if k % 2 else "*FFB02E", .24, at(0, -2 + .1 * k, 1.9 + .42 * k, rx=90), .7, 6)


@pet(9.2)
def ChronoTitan(a):
    brass, dark, teal, glow = "#C99A48", "#3C2A14", "#1E7C80", "*4DFFE6"
    armour(a, brass, dark, teal, glow, None, 1.05)
    a.cyl("#F8F1DE", 1.15, .3, at(0, -1, 4.05, rx=90), 16, bevel=.06, angle=1)  # the face of a clock on its chest
    a.torus(brass, 1.2, .18, at(0, -1.25, 4.05, rx=90), 16, 4, angle=1)
    for i in range(12):
        a.box(dark, .08, .06, .22, at(0, -1.33, 4.05) @ at(ry=30 * i) @ at(z=.78), 0)
    for turn, long in ((-50, .72), (60, .5)):
        a.box(glow, .11, .08, long, at(0, -1.38, 4.05, ry=turn), 0)
    with a.move(at(0, -.1, 5.25)):
        a.hull(brass, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.45, -.6, 0), (.5, .4, 0), (.65, -.55, .8), (.6, .45, .85), (.25, -.8, .4), (.3, -.1, 1.4))])
        glare(a, glow, .27, -.8, .6, .4, .24, 18, 14)
        gear(a, dark, .9, .24, 9, at(0, .1, 1.1))
        limb(a, brass, [(0, 0, 1.2), (0, 0, 2.3)], [.14, .1], 6)
        gem(a, glow, .26, at(z=2.4), 1.5, 6)
    gear(a, brass, 2.9, .34, 16, at(0, 1.3, 5.2, rx=90), .72)
    gear(a, teal, 1.7, .3, 11, at(2.5, 1.65, 7.4, rx=90), .5)
    gear(a, dark, 1.3, .3, 9, at(-2.7, 1.65, 7, rx=90), .4)
    a.torus(glow, 2, .08, at(0, 1.3, 5.2, rx=90), 24, 4, angle=1)
    for s in both(a):
        gear(a, dark, .95, .3, 9, at(2.6, 0, 5.2, ry=90), .3)
        arm(a, brass, dark, teal, (2.75, -.3, 3.6), (2.8, -1.5, 3.1), r=.42)
    with a.move(at(2.8, -1.65, 2.9, ry=4)):  # hourglass staff
        limb(a, dark, [(0, 0, -2.6), (0, 0, 3.4)], [.14, .14], 6)
        for z in (3.4, 5.8):
            a.cyl(brass, .85, .22, at(z=z), 10, bevel=.06, angle=1)
        a.lathe(glow, [(.6, 3.6), (.5, 4.2), (.12, 4.7)], 8, angle=1)
        a.lathe("#BDF2E6", [(.12, 4.7), (.5, 5.2), (.6, 5.8)], 8, angle=1)
        for i, m in a.ring(3, .72):
            with m:
                limb(a, brass, [(0, 0, 3.5), (0, 0, 5.9)], [.07, .07], 5)


@pet(10)
def VoidGod(a):
    dark, deep, violet, glow = "#1D1738", "#0A0814", "#8E3AC0", "*F4F0FF"
    a.ball(dark, 2.2, at(z=5.6), 2, angle=1)  # an eye that woke up between the stars
    a.ball("White", 1.75, at(0, -.75, 5.6), 2, angle=1)
    a.cyl("*A24DFF", 1.15, .3, at(0, -2.3, 5.6, rx=90), 14, r2=1, angle=1)
    a.hull(deep, [(x, -2.72 + abs(z) * .08, 5.6 + z) for x, z in ((0, .95), (0, -.95), (.3, .3), (-.3, .3), (.3, -.3), (-.3, -.3))] + [(0, -2.4, 5.6)])
    for u in (1, -1):  # lids
        a.hull(dark, [(s * x, y, 5.6 + u * z) for s in (1, -1) for x, y, z in ((1.9, -1, .3), (1.3, -2, 1.15), (0, -2.35, 1.25), (1.5, -.6, 1.7), (0, -1.1, 2.2), (0, -2.5, .95), (1.2, -2.1, .85))])
        for k in range(5):
            horn(a, violet, [((k - 2) * .62, -1.7, 5.6 + u * 1.75), ((k - 2) * .85, -2, 5.6 + u * 2.4), ((k - 2) * .9, -1.6, 5.6 + u * (3.3 - .22 * abs(k - 2)))], .24, 5, glow if u > 0 else None)
    for i in range(7):
        t = math.radians(-154 + 51.4 * i)
        c, s = math.sin(t), -math.cos(t)
        tentacle(a, dark, "*A24DFF", [(c * 1.1, s * 1.1, 4), (c * 1.9, s * 1.8, 2.9), (c * 1.7, s * 1.6, 1.7), (c * 2.7, s * 2.4, .7), (c * 3.6, s * 3.1, .4 + .5 * (i % 2)), (c * 3.3, s * 2.6, 1.3 + .8 * (i % 2))], .62)
    for _ in both(a):
        wing(a, dark, [violet, "#4C1A72"], [(4.8, 1.3, 9.8), (5.7, 1.8, 7), (5, 2.2, 4.6)], (2.8, .9, 7.9), (1.4, .6, 6.2), (1.5, 1.5, 4), .24, .5, glow)
    a.torus(glow, 3.1, .1, at(0, .1, 5.6, rx=22, ry=16), 30, 4, angle=1)
    a.torus("Gold", 3.5, .13, at(0, .1, 5.6, rx=-28, ry=-12), 30, 4, angle=1)
    for i, m in a.ring(5, 3.5, 20, 5.6):
        with m:
            gem(a, "*A24DFF", .26, None, 1.7, 5)
