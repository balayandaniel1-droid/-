"""The strongest creatures of the worlds 21 .. 30, each with a body of its own."""
import math
from kit import at, star
from pets import arm, beast, blade, both, claws, cluster, flame, gem, glare, horn, limb, pet, rune, solid
from titans import gear, tentacle


@pet(9)
def BlossomOni(a):  # a demon of the cherry gardens with an iron club
    skin, dark, wood, glow = "#C42E3E", "#3A1426", "#A62A22", "*FF9AC8"
    for _ in both(a):
        a.hull(dark, [(.3, -1.1, 0), (1.35, -1.1, 0), (.3, .5, 0), (1.35, .5, 0), (.45, -.6, .6), (1.2, -.6, .6), (.5, .4, .6), (1.2, .4, .6)])
        limb(a, skin, [(.85, -.1, .5), (.95, -.25, 1.5), (.7, 0, 2.5)], [.55, .7, .8])
        a.hull("#FFD3E2", [(.1, -.95, 2.9), (1.3, -.7, 2.9), (.1, -1.05, 1.7), (1.45, -.8, 1.6), (1.3, .6, 2.9), (1.4, .6, 1.8)])
    solid(a, skin, 1.55, 0, 0, 3.7, (1.15, .85, .95))
    solid(a, skin, 1.75, 0, 0, 4.9, (1.25, .85, .85))
    solid(a, "#E0563C", .85, 0, -.95, 5.05, (1.55, .6, .8))
    a.torus("White", 1.45, .3, at(0, 0, 2.95, s=(1.05, .85, 1)), 12, 5, angle=1)  # a rope with paper stripes
    for x in (-.8, 0, .8):
        a.hull("White", [(x - .22, -1.42, 2.8), (x + .22, -1.42, 2.8), (x + .1, -1.5, 1.7), (x - .3, -1.5, 1.8)])
    with a.move(at(0, -.45, 6.1)):
        solid(a, skin, .95, 0, 0, .75, (1.05, .95, 1))
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.8, -.75, 1), (.15, -1.05, .75), (.85, -.7, 1.3), (.15, -1, 1.15))])
        glare(a, "*FFE08A", .4, -.88, .78, .56, .3, 24, 18)
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.6, -.82, .15), (.5, -.92, .4), (.55, -.75, -.05))])
        for _ in both(a):
            horn(a, "#FFD9A0", [(.35, -.9, .1), (.45, -1.15, .3), (.42, -1.15, .8)], .13)
            horn(a, "#FFD9A0", [(.45, -.3, 1.4), (.95, -.45, 2.1), (.85, -.7, 3), (.6, -.8, 3.4)], .3, 6, glow)
        for i, m in a.ring(9, .75, 20, .95):
            with m:
                blade(a, "#FFD3E2" if i % 2 else "#E87DA6", 1.5, .7, .3, at(ry=62))
    for s in both(a):
        solid(a, skin, .95, 2.15, 0, 5.2, (1.1, 1, 1))
        limb(a, skin, [(2.4, 0, 5), (3, -.1, 3.9), (2.9, -1, 3.1)], [.72, .66, .58])
        a.torus("Gold", .66, .17, at(3, -.5, 3.5, rx=50), 9, 4, angle=1)
        solid(a, dark, .6, 2.9, -1.25, 2.95)
        for k in range(4):
            a.crystal("#E87DA6", .2, .6, at(2 + .35 * k, -.2, 6 - .16 * k, ry=20 * k), 5)
    with a.move(at(2.95, -1.4, 2.9, ry=8)):  # the club
        limb(a, wood, [(0, 0, -1.2), (0, 0, 1)], [.18, .22], 6)
        a.lathe(dark, [(.34, 1), (.62, 2), (.8, 5), (.55, 5.5), (0, 5.7)], 8, angle=1)
        for k in range(4):
            for i, m in a.ring(6, .6 + .05 * k, 30 * k, 1.9 + .85 * k):
                with m:
                    a.cone("#FFD9A0", .16, .42, at(ry=90), 4, 1)
    for i, m in a.ring(9, 3.3, 11, 1.4):
        with m:
            a.ball(glow if i % 3 == 0 else "#FFD3E2", .22, at(0, 0, 1.1 * (i % 4), s=(1.4, 1, .4), rx=40 * i), 1)


@pet(9)
def CaptainBones(a):
    bone, coat, trim, glow = "#F2EAD8", "#1F5E6E", "Gold", "*5CFFE0"
    for s in both(a):
        limb(a, bone, [(.6, 0, 1.2), (.6, -.1, 2.2), (.45, 0, 3)], [.22, .2, .26], 6)
    a.hull("#3A2212", [(.25, -.9, 0), (1.05, -.9, 0), (.3, .4, 0), (1, .4, 0), (.3, -.3, 1.5), (.95, -.3, 1.5), (.3, .35, 1.5), (.95, .35, 1.5)])
    limb(a, "#7A4A22", [(-.6, 0, 0), (-.6, 0, 1.4)], [.2, .34], 7)  # a wooden leg
    for i in range(9):  # tails of the coat
        t = math.radians(200 - 25 * i - 10 * (i > 4))
        a.hull((coat, "#0E2E3A")[i % 2], [(1.1 * math.cos(t + d), .85 * math.sin(t + d) + .1, 3.3) for d in (-.26, .26)] + [(1.9 * math.cos(t + d), 1.5 * math.sin(t + d) + .25, 1.1 - .2 * (i % 2)) for d in (-.24, .24)] + [(1.2 * math.cos(t), .9 * math.sin(t) + .1, 2)])
    limb(a, bone, [(0, .2, 2.9), (0, .25, 5.4)], [.3, .3], 6)
    for k in range(4):
        a.torus(bone, 1.02 - .07 * k, .13, at(0, -.05, 4.9 - .5 * k, s=(1, .8, 1)), 10, 4, angle=1)
    gem(a, glow, .42, at(0, -.35, 4.2), 1.3, 6)
    for _ in both(a):
        a.hull(coat, [(.55, -1.05, 5.1), (1.7, -.7, 5.2), (1.7, .8, 5.2), (.3, .9, 5.3), (.75, -.95, 3.2), (1.35, -.4, 3.2), (1.3, .7, 3.2), (.3, .85, 3.2)])
        a.hull(trim, [(.5, -1.1, 5.2), (.85, -1.12, 5.15), (.7, -1.02, 3.2), (.95, -1, 3.2), (.6, -.9, 4)])
        a.cyl(trim, .75, .22, at(1.95, 0, 5.35), 9, angle=1)
        for i, m in a.ring(9, .68, 0, 5.3):
            with m:
                limb(a, trim, [(1.95 * 0, 0, 0), (0, 0, -.45)], [.07, .05], 4)
    a.torus("#7A4A22", 1.22, .2, at(0, .05, 3.15, s=(1, .82, 1)), 11, 4, angle=1)
    a.box(trim, .7, .2, .6, at(0, -1.08, 2.9), .08, angle=1)
    with a.move(at(0, -.3, 5.55, s=1.25)):
        a.hull(bone, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.8, .1), (.8, .1, .3), (.85, -.2, .9), (.6, .7, .8), (.5, -.6, 1.4), (.35, .4, 1.5), (.45, .5, .2))])
        a.hull(bone, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.42, -.85, -.14), (.38, -.2, -.12), (.3, -.85, -.5), (.35, -.2, -.45))])
        for x in (-.27, -.09, .09, .27):
            a.box("Black", .05, .1, .3, at(x, -.86, -.24), 0)
        solid(a, "Black", .27, .36, -.7, .6, (1, .5, 1.05), 1)
        a.ball(glow, .16, at(.36, -.84, .6), 1)
        solid(a, "Black", .32, -.36, -.68, .6, (1, .55, 1.05), 1)  # eye patch
        a.torus("Black", .84, .06, at(0, -.02, .82, rx=8, ry=14), 12, 4)
        a.cone("Black", .1, .2, at(0, -.84, .2, rx=20), 3, 1)
        a.hull("#7A1A20", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.86, -.6, 1.05), (.86, .6, 1.05), (.8, -.6, 1.32), (.8, .6, 1.32))])
        # the hat with three corners
        for m in (at(rz=0), at(rz=122), at(rz=-122)):
            a.hull("#0E2E3A", [(-1.25, -.75, 1.35), (1.25, -.75, 1.35), (0, .2, 1.35), (-1.05, -1.05, 2), (1.05, -1.05, 2), (0, -.95, 2.25), (0, 0, 1.9)], m)
            a.tube(trim, [(-1.1, -1.08, 2), (0, -1, 2.28), (1.1, -1.08, 2)], .07, 5, 1, m)
        a.dome("#0E2E3A", .85, at(z=1.5), 10, 3, 1, 1)
        for k in range(3):
            blade(a, ("#E0322E", "#FF7A3C", "#FFE05A")[k], 1.9 - .2 * k, .5, .16, at(.55, .4 + .1 * k, 1.8, ry=36 + 16 * k, rx=-16))
    limb(a, coat, [(1.9, 0, 5.1), (2.7, -.1, 4.1), (2.7, -1, 3.7)], [.5, .44, .5])
    limb(a, coat, [(-1.9, 0, 5.1), (-2.7, -.1, 4.2), (-2.8, -1, 4.4)], [.5, .44, .5])
    a.torus(trim, .5, .14, at(2.7, -.95, 3.72, rx=70), 8, 4, angle=1)
    for k in range(4):
        horn(a, bone, [(2.5 + .14 * k, -1.2, 3.7), (2.5 + .14 * k, -1.65, 3.75), (2.55 + .12 * k, -1.7, 3.3)], .11)
    with a.move(at(2.72, -1.6, 3.6, ry=14, rx=14)):  # sabre
        a.slab("#D6E2EE", [(-.3, .3), (.3, .3), (.5, 2.6), (1.1, 4.7), (.3, 3.8), (-.25, 2)], .14, None, .03, 1)
        a.torus(trim, .42, .1, at(0, 0, 0, rx=90), 9, 4, angle=1)
        a.box(trim, 1, .4, .2, at(z=.2), .06, angle=1)
    a.cyl(trim, .5, .3, at(-2.8, -1.1, 4.4, rx=80), 9, angle=1)  # hook
    a.tube("#D6E2EE", [(-2.8, -1.4, 4.45), (-2.8, -2.1, 4.6), (-2.8, -2.6, 5.2), (-2.8, -2.2, 5.8), (-2.8, -1.7, 5.5)], [.16, .16, .16, .13, .03], 6, 1)
    with a.move(at(-1.95, -.1, 5.6)):  # a ghost parrot on the shoulder
        solid(a, glow, .42, 0, 0, .5, (.85, 1, 1.35), 1)
        solid(a, glow, .32, 0, -.12, 1.15, sub=1)
        horn(a, trim, [(0, -.35, 1.2), (0, -.65, 1.1), (0, -.6, .85)], .14)
        blade(a, "#3FA0A8", 1.4, .36, .12, at(0, .3, .5, rx=-150))


@pet(9)
def SporeKing(a):
    stem, dark, cap, glow = "#F8F0F4", "#6C5C74", "#C42E3E", "*7CF0FF"
    a.lathe(stem, [(2.2, 0), (2.3, .5), (1.7, 1.5), (1.5, 3), (1.6, 4.3), (1.2, 5.3)], 11, angle=1)
    for i, m in a.ring(8, 1.7, 0):
        with m:
            horn(a, dark, [(0, 0, 1), (.9, 0, .5), (1.7, .2 * (-1) ** i, .1)], .42, 6)
    a.torus("#FFD9B8", 1.75, .34, at(z=4.35), 12, 5, angle=1)  # the collar
    for i, m in a.ring(12, 1.75, 15, 4.35):
        with m:
            blade(a, "#FFD9B8", 1.1, .7, .2, at(ry=128))
    a.lathe(cap, [(3.7, 5.35), (4, 5.8), (3.5, 6.9), (2.3, 7.9), (0, 8.4)], 13, angle=1)
    a.lathe("#FFD9B8", [(1.1, 5.4), (3.7, 5.36), (2.4, 5.7), (0, 5.9)], 13, angle=1)
    for i in range(13):
        t, r = i * 2.4, (3.45, 2.9, 1.7)[i % 3]
        z = (6.35, 7.1, 7.95)[i % 3]
        a.cyl("White" if i % 4 else glow, .42 + .14 * (i % 3), .3, at(r * math.cos(t), r * math.sin(t), z - .1) @ at(rz=math.degrees(t), ry=(62, 45, 24)[i % 3]), 8, angle=1)
    glare(a, glow, .62, -1.42, 3.9, .72, .42, 20, 20)
    a.hull("Black", [(s * x, -1.52, z) for s in (1, -1) for x, z in ((.8, 3.1), (.55, 2.75), (.2, 3))] + [(0, -1.2, 3)])
    for i in range(7):  # the beard
        k = i - 3
        horn(a, dark, [(k * .28, -1.45, 2.75), (k * .36, -1.85, 1.9), (k * .3, -1.75, 1 + .16 * abs(k))], .24, 5, glow if i % 2 else None)
    for i, m in a.ring(6, .95, 0, 8.05):
        with m:
            a.cone("Gold", .26, 1.1, at(ry=12), 4, 1)
    a.torus("Gold", .98, .16, at(z=8.1), 12, 4, angle=1)
    for s in both(a):
        limb(a, stem, [(1.5, 0, 3.9), (2.8, -.2, 3.4), (3.2, -1.2, 2.6)], [.6, .5, .55])
        for k in range(3):
            horn(a, dark, [(3 + .22 * k, -1.4, 2.5), (3 + .3 * k, -2.1, 2.3), (3.05 + .26 * k, -2.2, 1.7)], .2)
        for k in range(3):
            with a.move(at(2 + .5 * k, .1, 4 - .15 * k, s=.55 + .15 * (k % 2))):
                limb(a, stem, [(0, 0, 0), (.1, 0, 1)], [.18, .14], 6)
                a.dome("#7A78E0", .62, at(.1, 0, .95), 8, 3, .8, 1)
    with a.move(at(3.3, -1.55, 2.3)):  # a staff with a glowing mushroom
        limb(a, dark, [(0, 0, -2.2), (.1, 0, 0), (-.1, 0, 3.6)], [.17, .15, .13], 6)
        a.dome(glow, 1.05, at(-.1, 0, 3.4), 9, 3, 1, 1)
        a.torus("White", .85, .09, at(-.1, 0, 3.42), 10, 4)
    for i, m in a.ring(7, 3.6, 20, 1.5):
        with m:
            a.ball(glow, .17, at(0, 0, 1.3 * (i % 4)), 1)


@pet(9.4)
def NutcrackerTitan(a):
    red, blue, wood, glow = "#E0322E", "#2468D8", "#FFD9A0", "*FFE93E"
    for _ in both(a):
        a.box("#1A1A24", 1.15, 1.9, .55, at(.75, -.25, 0), .18, angle=1)
        a.cyl("#1A1A24", .52, 1.2, at(.75, 0, .5), 10, angle=1)
        a.cyl("White", .5, 1.5, at(.75, 0, 1.6), 10, angle=1)
        a.cyl("Gold", .56, .2, at(.75, 0, 1.62), 10, angle=1)
    a.cyl(red, 1.45, 2.6, at(z=3), 14, bevel=.15, angle=1)
    a.torus("Gold", 1.48, .2, at(z=3.2), 14, 4, angle=1)
    a.box("Gold", .7, .2, .6, at(0, -1.45, 2.95), .08, angle=1)
    for x in (-1, 1):
        limb(a, "White", [(x * .95, -1.12, 5.5), (-x * .85, -1.18, 3.4)], [.17, .17], 5)
    for z in (3.8, 4.4, 5):
        a.cyl("Gold", .19, .2, at(0, -1.4, z, rx=90), 8, angle=1)
    a.cyl(wood, 1.12, 1.5, at(z=5.6), 14, bevel=.12, angle=1)
    a.box(wood, 1.35, .7, .55, at(0, -1.05, 5.62), .1, angle=1)  # the jaw
    a.box("Black", 1.3, .4, .34, at(0, -.98, 6.05), 0)
    for k in range(5):
        a.box("White", .2, .16, .3, at(-.5 + .25 * k, -1.16, 6.06), .02)
    a.hull("White", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, -1.28, 6.42), (.1, -1.4, 6.5), (.95, -1.1, 6.65), (.1, -1.3, 6.65))])
    a.box("White", 1.2, .5, 1, at(0, -.98, 4.75), .16, angle=1)
    glare(a, glow, .44, -1.02, 6.75, .5, .34, 12, 14)
    solid(a, "#FF7A3C", .22, 0, -1.2, 6.65, sub=1)
    a.cyl(blue, 1.2, 1.9, at(z=7.1), 14, r2=1.35, bevel=.1, angle=1)  # the hat
    a.cyl("Gold", 1.24, .3, at(z=7.1), 14, angle=1)
    a.cyl("Gold", 1.38, .24, at(z=8.85), 14, angle=1)
    a.hull("#1A1A24", [(s * x, y, z) for s in (1, -1) for x, y, z in ((1, -.85, 7.1), (.7, -1.7, 6.95), (1, -.85, 7.25))])
    a.slab("Gold", [(math.sin(i * math.pi / 5) * (.55 if i % 2 == 0 else .24), .55 * math.cos(i * math.pi / 5) * (1 if i % 2 == 0 else .44)) for i in range(10)], .2, at(0, -1.36, 8.05), .02, 1)
    blade(a, "White", 1.7, .7, .5, at(0, 0, 9))
    for s in both(a):
        a.cyl("Gold", .82, .24, at(1.85, 0, 5.4), 11, angle=1)
        for i, m in a.ring(11, .74, 0, 5.4):
            with m:
                limb(a, "Gold", [(1.85 * 0, 0, 0), (0, 0, -.4)], [.07, .05], 4)
        a.cyl(red, .5, 1.6, at(1.95, 0, 3.8), 10, angle=1)
        a.ball("Gold", .46, at(1.98, 0, 3.7), 1, angle=1)
        limb(a, red, [(2, 0, 3.6), (2.3, -1.2, 3.5)], [.44, .42], 9)
        solid(a, "White", .5, 2.35, -1.5, 3.5)
    with a.move(at(2.4, -1.7, 3.4, ry=6)):  # a giant candle as a spear
        a.cyl("White", .3, 4.6, at(z=-1.6), 9, angle=1)
        for k in range(5):
            a.torus(red, .3, .09, at(z=-1.2 + .95 * k, rx=24), 9, 4, angle=1)
        flame(a, at(z=3), .42, 1.7, "*FF7A2E", glow)
    gear(a, "Gold", 1.15, .3, 10, at(0, 1.75, 4.5, rx=90), .3)
    limb(a, "Gold", [(0, 1.4, 4.5), (0, 2.6, 4.5)], [.2, .2], 7)
    for s in (1, -1):  # the key on its back
        a.torus("Gold", .75, .22, at(s * .85, 2.7, 4.5, rx=90), 12, 5, angle=1)


@pet(9.4)
def LanternWraith(a):
    robe, dark, pale, glow = "#1E5A54", "#0E2A2A", "#C4F5DE", "*7CFFC8"
    for i in range(12):
        t = 2 * math.pi * i / 12
        d, far = .3, 2.1 + .35 * (i % 3)
        a.hull((robe, dark, "#4FA890")[i % 3], [(r * math.cos(t + u), r * .85 * math.sin(t + u) + .15, z) for r, u, z in ((1, -d, 4.2), (1, d, 4.2), (1.7, -d, 2.4), (1.7, d, 2.4), (far, -.16, 1.1), (far, .16, 1.1), (far * .82, 0, .1 + .3 * (i % 2)))])
    a.lathe(robe, [(1.2, 3.6), (1.45, 4.8), (1.7, 5.6), (.9, 6.2)], 10, at(s=(1.2, .9, 1)), 1)
    with a.move(at(0, -.35, 6.2)):
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.9, -.5, -.1), (1.05, .5, 0), (1, -.75, 1), (.95, .7, 1.1), (.4, -.6, 1.9), (.35, .6, 2), (0, .9, 2.5))])
        a.hull("Black", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -.78, .15), (.72, -.9, .9), (.3, -.85, 1.45), (.2, -.8, -.05), (.4, -.3, .6))])
        glare(a, glow, .32, -.95, .82, .46, .28, 18, 10)
        for k in range(5):
            horn(a, pale, [((k - 2) * .2, -.85, .2), ((k - 2) * .27, -1.1, -.5), ((k - 2) * .2, -1, -1.2 + .15 * abs(k - 2))], .13, 5)
        for _ in both(a):
            horn(a, pale, [(.75, .2, 1.5), (1.4, .3, 2.1), (1.3, .1, 2.9), (.9, -.1, 3.3)], .24, 5, glow)
    for s in both(a):
        a.hull(robe, [(1, -.6, 5.7), (1.1, .8, 5.7), (2.3, -.5, 5.5), (2.3, .7, 5.5), (1.6, 0, 6.3)])
        limb(a, robe, [(1.9, 0, 5.4), (2.8, -.3, 4.6), (3, -1.3, 4.7)], [.6, .7, .95])
        for k in range(4):
            horn(a, pale, [(2.65 + .2 * k, -1.7, 4.7), (2.6 + .24 * k, -2.3, 4.6), (2.65 + .2 * k, -2.35, 4)], .12)
        for k in range(3):  # spirits around it
            with a.move(at(2.6 + .5 * k, 1 - .5 * k, 1.4 + 1.1 * k)):
                solid(a, glow, .3, 0, 0, 0, sub=1)
                horn(a, glow, [(0, .1, 0), (.2, .6, .2), (0, 1.1, .5)], .22)
    with a.move(at(3, -2.4, 4.4)):  # the lantern hangs from its hand
        for k in range(4):
            a.torus("Gold", .17, .06, at(z=-.2 - .28 * k, rx=90, rz=90 * (k % 2)), 7, 4, angle=1)
        a.lathe("Gold", [(1, -1.7), (.5, -1.3), (.1, -1.1)], 6, angle=1)
        a.cyl(glow, .62, 1.5, at(z=-3.2), 6, angle=1)
        for i, m in a.ring(6, .84):
            with m:
                limb(a, "Gold", [(0, 0, -3.3), (0, 0, -1.65)], [.09, .09], 5)
        a.cyl("Gold", 1, .3, at(z=-3.5), 6, angle=1)
        horn(a, "Gold", [(0, 0, -3.4), (0, 0, -4), (0, 0, -4.3)], .3, 6)
    a.torus(glow, 2.6, .08, at(0, .1, 4.9, rx=16, ry=-12), 26, 4, angle=1)


@pet(9)
def GorgonQueen(a):
    scale, belly, skin, glow = "#4F7FD0", "#F4CC5C", "#94BCF4", "*FFE27A"
    path = [(2.6, 2.6, .5), (.6, 3.2, .55), (-2, 2.4, .65), (-2.7, .4, .75), (-1.4, -1.3, .85), (1, -1.3, .95), (2, .3, 1.3), (1, 1.2, 2.2), (0, .7, 3.3), (0, .1, 4.4)]
    limb(a, scale, path, [.12, .5, .8, .95, 1.05, 1.1, 1.12, 1.05, .9, .75], 9)
    for i in range(1, 8):
        a.ball(belly, .34, at(path[i][0] * 1.12, path[i][1] * 1.12 - .5, path[i][2] + .25), 1, angle=1)
    a.lathe("Gold", [(.95, 4), (.75, 4.5), (1.1, 5.5), (.65, 6.1)], 9, at(s=(1.15, .85, 1)), 1)
    gem(a, glow, .36, at(0, -.85, 5.2, rx=90), .6, 6)
    a.torus("Gold", 1.02, .17, at(0, .2, 3.95), 10, 4, angle=1)
    limb(a, skin, [(0, 0, 6), (0, -.1, 6.6)], [.34, .32], 7)
    with a.move(at(0, -.2, 6.6)):
        solid(a, skin, .72, 0, 0, .6, (.9, .92, 1.1))
        glare(a, glow, .28, -.62, .66, .38, .22, 20, 16)
        a.hull("#8E1A3A", [(-.2, -.7, .2), (.2, -.7, .2), (0, -.74, .1), (0, -.72, .28)])
        for i in range(12):  # hair of snakes
            t = math.radians(-20 + 220 * i / 11)
            c, s_ = math.cos(t), math.sin(t)
            far = 1.5 + .35 * (i % 2)
            y = .35 + .5 * (i % 3)
            pts = [(c * .5, y * .4, .7 + s_ * .5), (c * far * .8, y, .8 + s_ * 1.3), (c * far * 1.25, y - .3, 1 + s_ * 1.4 + .3), (c * far * 1.35, y - 1, 1.2 + s_ * 1.7)]
            limb(a, scale if i % 2 else "#2A4A8E", pts, [.24, .2, .17, .2], 6)
            a.ball(glow, .1, at(pts[3][0], pts[3][1] - .16, pts[3][2] + .1), 1)
        a.hull("Gold", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.68, -.3, .95), (.3, -.72, .95), (.66, -.3, 1.2), (.1, -.72, 1.5))])
    for s in both(a):
        a.lathe("Gold", [(.72, 0), (.55, .4), (0, .62)], 8, at(1.15, 0, 5.6, ry=34), 1)
        limb(a, skin, [(1.2, 0, 5.6), (2, -.1, 4.7), (2.3, -1, 4.9)], [.3, .27, .24])
        a.torus("Gold", .33, .1, at(2.15, -.55, 4.82, rx=70), 8, 4, angle=1)
        for k in range(3):
            horn(a, skin, [(2.2 + .12 * k, -1.1, 4.9), (2.2 + .14 * k, -1.5, 5), (2.24 + .12 * k, -1.6, 4.75)], .08)
    with a.move(at(2.35, -1.3, 4.6)):  # spear
        limb(a, "Gold", [(0, 0, -4.3), (0, 0, 2.6)], [.1, .1], 6)
        blade(a, glow, 1.7, .7, .24, at(z=2.6))
    with a.move(at(-2.45, -1.55, 4.8, rx=8)):  # round shield
        a.cyl("Gold", 1.5, .26, at(rx=90), 16, bevel=.08, angle=1)
        a.cyl("#2A4A8E", 1.15, .34, at(0, -.02, 0, rx=90), 14, angle=1)
        gem(a, glow, .42, at(0, -.4, 0, rx=90), .5, 6)


@pet(9.2)
def MadJester(a):
    red, violet, cream, glow = "#D02238", "#6A2AA8", "#FFF6F0", "*FFD23E"
    for k in range(6):  # a spring instead of legs
        a.torus("Gold", 1.1 - .05 * k, .17, at(z=.9 + .42 * k, rx=9 * (-1) ** k), 14, 5, angle=1)
    a.cyl(violet, 1.9, .5, at(z=.0), 12, bevel=.1, angle=1)
    a.cyl(red, 1.6, .3, at(z=.45), 12, bevel=.08, angle=1)
    a.lathe(red, [(1, 3.2), (1.5, 4), (1.35, 5.2), (.7, 5.9)], 12, at(s=(1.1, .9, 1)), 1)
    a.hull(violet, [(-.02, -1.4, 3.4), (-1.55, 0, 4), (-1.45, 0, 5.2), (-.02, -1.25, 5.2), (-.75, .1, 5.85), (-.05, -.6, 5.9), (-1.1, 0, 3.3), (-.02, -1.35, 4.2)])
    for z in (3.7, 4.4, 5.1):
        a.ball(glow, .2, at(0, -1.42, z), 1)
    for i, m in a.ring(10, .85, 0, 5.75):  # collar
        with m:
            a.hull((red, violet)[i % 2], [(0, .32, .1), (0, -.32, .1), (1.15, 0, -.35), (.2, 0, .3)])
            a.ball(glow, .17, at(1.2, 0, -.42), 1)
    with a.move(at(0, -.1, 6)):
        solid(a, cream, 1, 0, 0, .8, (.95, .92, 1.05))
        glare(a, glow, .4, -.86, 1, .5, .36, 26, 16)
        a.hull(red, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.72, -.72, .75), (.4, -.93, .28), (0, -1, .15), (.35, -.95, .5), (0, -.98, .42))])
        for x in (-.36, -.12, .12, .36):
            a.cone("White", .1, .24, at(x, -1, .46, rx=180), 4, 1)
        solid(a, red, .22, 0, -1, .75, sub=1)
        for side, colour in ((1, red), (-1, violet)):  # cap with three horns
            a.tube(colour, [(side * .3, 0, 1.5), (side * 1.2, .1, 2.5), (side * 2.1, 0, 2.2), (side * 2.4, -.1, 1.3)], [.75, .55, .34, .1], 8, 1)
            a.ball(glow, .3, at(side * 2.42, -.1, 1.15), 1)
        a.tube(glow, [(0, .1, 1.7), (0, .5, 2.7), (0, .2, 3.5)], [.6, .4, .1], 8, 1)
        a.ball(red, .3, at(0, .15, 3.6), 1)
        a.torus("Gold", 1, .16, at(z=1.35), 14, 4, angle=1)
    for s in both(a):
        c = red if s < 0 else violet
        limb(a, c, [(1.3, 0, 5.2), (2.4, 0, 4.7), (3, -1, 5.3)], [.42, .38, .5])
        a.torus("White", .5, .2, at(3, -1, 5.3, rx=60), 9, 5, angle=1)
        for k in range(4):
            horn(a, cream, [(2.8 + .16 * k, -1.2, 5.4), (2.7 + .24 * k, -1.6, 5.8), (2.72 + .22 * k, -1.75, 6.1)], .13)
    for i in range(7):  # it juggles planets
        t = math.pi * i / 6
        a.ball((glow, "#FF5CD0", "#4FA0FF", red, "#74C46A")[i % 5], .42 + .1 * (i % 2), at(3.3 * math.cos(t), -1.8, 6.4 + 2.5 * math.sin(t)), 1, angle=1)


@pet(9.4)
def AuroraElk(a):
    fur, mane, dark, glow = "#1C5080", "#B0F4E4", "#0C2440", "*5CFFB0"
    beast(a, fur, "#3FA0B8", dark, "#EEF8FC", 1.15, 2.5, 3.3, .9, .36)
    limb(a, fur, [(0, -1.5, 3.8), (0, -2.2, 5), (0, -2.5, 5.9)], [.95, .72, .55], 9)
    for i in range(7):
        k = i / 6
        for s in (1, -1):
            blade(a, mane if i % 2 else "White", 1.7 - .5 * k, .6, .24, at(s * .45, -1.7 - .7 * k, 3.7 + 1.9 * k, rx=24, ry=s * (148 - 10 * i)))
    with a.move(at(0, -2.55, 6.1)):
        a.hull(fur, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, .3, .1), (.55, -.2, .5), (.35, .2, .8), (.3, -1.5, -.05), (.28, -1.5, -.45), (.42, -.2, -.45), (.2, -1.2, .25))])
        a.hull("#EEF8FC", [(s * .24, y, z) for s in (1, -1) for y, z in ((-1.58, 0), (-1.58, -.4), (-1.1, -.55), (-1.05, .28))])
        glare(a, glow, .42, -.55, .3, .4, .22, 18, 62)
        gem(a, "*E07CFF", .22, at(0, -.45, .72, rx=60), 1.4, 5)
        for _ in both(a):
            blade(a, fur, .9, .4, .16, at(.5, .1, .5, ry=70))
            main = [(.3, .1, .7), (.9, .4, 1.6), (1.9, .4, 2.3), (2.6, .1, 3.3), (2.5, -.2, 4.4)]
            limb(a, "#EEF8FC", main, [.24, .22, .19, .15, .05], 6)
            for p, q in (((.9, .4, 1.6), (.7, -.3, 2.8)), ((1.9, .4, 2.3), (1.4, 0, 3.7)), ((1.5, .4, 2), (2.6, -.4, 2.1)), ((2.6, .1, 3.3), (3.4, -.3, 3.7))):
                limb(a, glow, [p, tuple((u + v) / 2 for u, v in zip(p, q)), q], [.15, .13, .03], 5)
    cluster(a, "*E07CFF", at(0, .1, 4.2, rx=-12), 6, .3, 1.7, 3, glow)
    cluster(a, glow, at(0, 1.2, 4, rx=-28), 5, .24, 1.3, 5, "White")
    for i in range(5):  # a tail of light
        horn(a, (glow, "*E07CFF")[i % 2], [((i - 2) * .12, 1.7, 3.3), ((i - 2) * .4, 2.7, 3.5), ((i - 2) * .7, 3.3, 2.7 + .3 * i)], .24, 5)
    for _ in both(a):
        a.torus(glow, .52, .08, at(1.06, -1.35, 1.3), 10, 4, angle=1)
        a.torus(glow, .5, .08, at(1, 1.6, 1.3), 10, 4, angle=1)


@pet(9.6)
def StarEater(a):  # a worm that bites into its own star
    skin, dark, plate, glow = "#1A3A8E", "#0A1436", "#3C7CF0", "*FF9A2E"
    pts, rs = [], []
    for i in range(17):
        t = math.radians(-70 + 19.5 * i)
        r = 3.4 + .012 * i * i
        pts.append((r * math.cos(t), .9 * math.sin(t * .5) + .05 * i, 4.6 + r * math.sin(t)))
        rs.append(.25 + 1.05 * min(1, i / 9))
    limb(a, skin, pts, rs, 9)
    for i in range(2, 16):
        x, y, z = pts[i]
        t = math.atan2(z - 4.6, x)
        out = (math.cos(t), math.sin(t))
        with a.move(at(x + out[0] * rs[i] * .72, y, z + out[1] * rs[i] * .72) @ at(ry=90 - math.degrees(t))):
            a.hull(plate if i % 2 else dark, [(sx * .75 * rs[i], sy * .95 * rs[i], 0) for sx in (1, -1) for sy in (1, -1)] + [(0, 0, 1.1 * rs[i])])
        a.ball(glow, .2 * rs[i] + .06, at(x - out[0] * rs[i] * .3, y - rs[i] * .92, z - out[1] * rs[i] * .3), 1)
    x, y, z = pts[-1]
    with a.move(at(x, y - .3, z, ry=0, rx=-14, s=1.2)):  # the round mouth
        a.lathe(skin, [(1.2, 1), (1.55, .1), (1.6, -.7), (1.25, -1)], 12, at(rx=-90), 1)
        a.cyl("Black", 1.24, .3, at(0, -.75, 0, rx=90), 12, angle=1)
        for ring, r, long in ((11, 1.3, .8), (8, .9, .55)):
            for i, m in a.ring(ring, 0):
                with a.move(at(0, -1.02 + .2 * (ring == 8), 0, rx=90)), m:
                    a.cone("White", .16, long, at(r, 0, 0, ry=-58), 4, 1)
        a.ball(glow, .5, at(0, -.7, 0), 1)
        for i in range(4):
            t = math.radians(45 + 90 * i)
            horn(a, plate, [(1.3 * math.cos(t), -.1, 1.3 * math.sin(t)), (2 * math.cos(t), -.7, 2 * math.sin(t)), (1.9 * math.cos(t), -1.6, 1.9 * math.sin(t))], .3, 5, "*5CB8FF")
            a.ball("*5CB8FF", .2, at(1.35 * math.cos(t + .78), -.55, 1.35 * math.sin(t + .78)), 1)
    a.ball("*FFF4C0", 1.35, at(0, 0, 4.6), 2, angle=1)
    a.torus(glow, 1.9, .12, at(0, 0, 4.6, rx=66), 26, 4, angle=1)
    a.torus("*5CB8FF", 2.3, .08, at(0, 0, 4.6, rx=60, ry=24), 26, 4, angle=1)
    for i in range(8):
        t = math.pi / 4 * i
        a.hull(glow, [(1.2 * math.cos(t + d), y_, 4.6 + 1.2 * math.sin(t + d)) for d in (-.17, .17) for y_ in (-.12, .12)] + [(1.95 * math.cos(t), 0, 4.6 + 1.95 * math.sin(t))])


@pet(10)
def Genesis(a):  # the being that lit the first star
    robe, gold, pale, glow = "#6A54C0", "Gold", "#ECE4FF", "*FFF0A0"
    for i in range(10):
        t = 2 * math.pi * i / 10
        a.hull((robe, "#A894F4")[i % 2], [(r * math.cos(t + d), r * .85 * math.sin(t + d), z) for r, d, z in ((.8, -.34, 4), (.8, .34, 4), (1.5, -.32, 2), (1.5, .32, 2), (2 + .3 * (i % 2), 0, .4 * (i % 2)))])
        a.ball(glow, .14, at(2.05 * math.cos(t), 1.75 * math.sin(t), .35), 1)
    a.lathe(pale, [(.75, 3.7), (.95, 4.4), (1.35, 5.3), (.7, 5.9)], 10, at(s=(1.15, .85, 1)), 1)
    a.torus(gold, .86, .15, at(z=3.9), 12, 4, angle=1)
    a.ball(glow, .62, at(0, -.85, 5), 1, angle=1)  # a star instead of a heart
    for i in range(8):
        t = math.pi / 4 * i
        blade(a, gold if i % 2 else glow, .95 + .25 * (i % 2), .24, .12, at(0, -.95, 5) @ at(ry=math.degrees(t)) @ at(z=.5))
    with a.move(at(0, -.1, 6.1)):
        solid(a, pale, .72, 0, 0, .6, (.9, .9, 1.12))
        a.hull(gold, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -.42, .95), (.1, -.72, 1), (.6, -.45, .62), (.1, -.76, .3), (.66, -.2, 1.2), (.1, -.6, 1.4))])
        glare(a, glow, .26, -.72, .74, .34, .16, 14, 14, "#3A2A6E")
        for i in range(9):  # a crown of rays
            t = math.radians(-20 + 27.5 * i)
            blade(a, gold if i % 2 else glow, 1.5 + .7 * (i % 2), .34, .16, at(0, .3, .8) @ at(ry=90 - math.degrees(t)) @ at(z=.95))
        a.torus(gold, 1.15, .1, at(0, .3, .8, rx=90), 22, 4, angle=1)
    for s in both(a):
        a.lathe(gold, [(.75, 0), (.5, .45), (0, .75)], 8, at(1.35, 0, 5.4, ry=40), 1)
        for lift, reach, out in ((.0, 0, 0), (1.3, .5, .4)):  # four arms
            limb(a, pale, [(1.3, .1 + out, 5.3), (2.3 + reach, 0 + out, 4.8 + lift), (2.8 + reach, -.8 + out, 5.3 + lift)], [.3, .26, .22])
            a.torus(gold, .3, .09, at(2.6 + reach, -.5 + out, 5.15 + lift, rx=60), 8, 4, angle=1)
            a.ball((glow, "*B89CFF")[lift > 1], .42 - .08 * (lift > 1), at(2.95 + reach, -1.15 + out, 5.95 + lift), 1, angle=1)
            a.torus(gold, .66, .05, at(2.95 + reach, -1.15 + out, 5.95 + lift, rx=30, ry=20), 14, 4)
        for k in range(6):  # wings of light
            blade(a, (glow, "#A894F4", pale)[k % 3], 4.6 - .38 * k, .85, .16, at(.7, .8 + .1 * k, 5.4 - .25 * k, ry=34 + 19 * k))
    a.torus(gold, 3.5, .12, at(0, .7, 5.2, rx=84), 34, 4, angle=1)
    a.torus(glow, 3.9, .07, at(0, .7, 5.2, rx=78, ry=12), 34, 4, angle=1)
    for i, m in a.ring(6, 2.7, 0, 1.3):
        with m:
            gem(a, ("*B89CFF", glow)[i % 2], .24, at(0, 0, .5 * (i % 3)), 1.7, 5)
