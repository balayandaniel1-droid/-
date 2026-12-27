"""Space pets. Origin at the feet, front is -Y, about 2.5-3.5 studs tall."""
import math
from kit import at, rot

PETS = {}


def pet(fn):
    PETS[fn.__name__] = (fn, ())
    return fn


def eyes(a, x, y, z, r=.3, white=False, glint=True):
    for s in (1, -1):
        if white:
            a.ball("White", r * 1.35, at(s * x, y + .06, z, s=(1, .5, 1.1)), 2)
        a.ball("Black", r, at(s * x, y - (.1 if white else 0), z, s=(.8, .5, 1.15)), 2)
        if glint:
            a.ball("White", r * .32, at(s * x - .1, y - r * .5 - (.1 if white else 0), z + r * .45), 1)


@pet
def BabyAlien(a):
    a.ball("Skin", 1.25, at(z=2.2, s=(1.1, .95, .95)), 2)
    a.lathe("Violet", [(.55, .1), (.85, .5), (.6, 1.3)], 12)
    eyes(a, .52, -1.08, 2.25, .42)
    for s in (1, -1):
        a.tube("Skin", [(s * .5, 0, 3.1), (s * .75, 0, 3.7), (s * .95, 0, 4)], .1, 6)
        a.ball("NeonGreen", .24, at(s * .95, 0, 4.1), 1)
        a.ball("Skin", .3, at(s * .9, -.1, .85, s=(1, .8, 1.4)), 1)
        a.ball("DeepViolet", .32, at(s * .4, -.15, .15, s=(1, 1.4, .7)), 1)
    a.torus("Yellow", .72, .12, at(z=1.18), 14, 6)


@pet
def SpaceCat(a):
    a.ball("Orange", 1.05, at(z=2.2, s=(1.12, .95, .95)), 2)
    a.ball("White", .5, at(0, -.75, 1.95, s=(1.1, .7, .7)), 2)
    a.ball("DeepPink", .13, at(0, -1.12, 2.12), 1)
    eyes(a, .48, -.9, 2.42, .27)
    for s in (1, -1):
        a.cone("Orange", .48, 1, at(s * .68, 0, 2.8, ry=s * 16), 4, 1)
        a.cone("Pink", .3, .7, at(s * .68, -.2, 2.85, ry=s * 16), 4, 1)
        for y in (-.35, .4):
            a.lathe("White", [(.28, 0), (.3, .5), (.25, .9)], 8, at(s * .45, y, 0))
    a.ball("White", .85, at(0, .1, 1.05, s=(1, 1.1, .8)), 2)
    a.torus("Grey", .85, .14, at(z=1.55), 16, 6)
    a.torus("Glass", 1.28, .08, at(z=2.25, rx=90), 20, 6)
    a.tube("Orange", [(0, .8, 1), (0, 1.5, 1.3), (0, 1.75, 2), (0, 1.5, 2.6)], [.2, .2, .18, .12], 7)
    a.box("Blue", .6, .3, .4, at(0, -.72, .85), .06)


@pet
def MiniAstronaut(a):
    a.ball("White", 1.2, at(z=2.5), 2)
    a.ball("Navy", 1.02, at(0, -.36, 2.52, s=(1, .92, .82)), 2)
    a.ball("Sky", .24, at(-.42, -1.2, 2.85, s=(1.5, .4, .7)), 1)
    a.lathe("White", [(.75, .5), (.85, .8), (.7, 1.5)], 12)
    a.box("Grey", 1, .5, 1.1, at(0, .78, .75), .12)
    a.box("Blue", .6, .12, .35, at(0, -.84, .85), .04)
    a.ball("NeonRed", .09, at(-.15, -.93, 1.04), 1)
    a.ball("NeonGreen", .09, at(.15, -.93, 1.04), 1)
    for s in (1, -1):
        a.lathe("White", [(.32, .2), (.34, .7)], 8, at(s * .4))
        a.cyl("Red", .38, .28, at(s * .4, -.05), 8, bevel=.08)
        a.tube("White", [(s * .72, 0, 1.3), (s * 1.1, -.1, .95)], [.27, .25], 8)
        a.ball("Red", .28, at(s * 1.2, -.12, .85), 1)
        a.cyl("Red", .34, .22, at(s * 1.1, 0, 2.5, ry=s * 90), 8)


@pet
def MoonBunny(a):
    a.ball("White", 1.02, at(z=1.95), 2)
    a.ball("Light", .85, at(0, .15, .85, s=(1, 1.1, .85)), 2)
    eyes(a, .45, -.85, 2.05, .26)
    a.ball("Pink", .12, at(0, -1.02, 1.8), 1)
    for s in (1, -1):
        a.ball("White", .36, at(s * .42, .05, 3.5, ry=s * 9, s=(.85, .55, 2.5)), 2)
        a.ball("Pink", .24, at(s * .42, -.12, 3.5, ry=s * 9, s=(.8, .4, 2.5)), 2)
        a.ball("White", .34, at(s * .45, -.45, .25, s=(1, 1.6, .75)), 1)
        a.ball("Pink", .16, at(s * .66, -.8, 1.72, s=(1.2, .4, .8)), 1)
    a.ball("White", .4, at(0, 1.05, .9), 1)
    a.torus("NeonGold", .42, .12, at(0, -.72, 1.12, rx=80), 14, 6, arc=230)


@pet
def GalaxyFox(a):
    a.ball("DeepViolet", 1, at(z=2.1, s=(1.1, .95, .92)), 2)
    a.cone("White", .46, .95, at(0, -.6, 1.88, rx=90), 7)
    a.ball("Black", .14, at(0, -1.5, 1.9), 1)
    eyes(a, .48, -.82, 2.35, .24)
    for s in (1, -1):
        a.cone("DeepViolet", .5, 1.3, at(s * .65, 0, 2.6, ry=s * 14), 4, 1)
        a.cone("NeonPink", .28, .85, at(s * .65, -.22, 2.72, ry=s * 14), 4, 1)
        a.ball("White", .4, at(s * .62, -.55, 1.8, s=(1, .7, .8)), 1)
        for y in (-.4, .5):
            a.lathe("Black", [(.24, 0), (.22, .8)], 7, at(s * .4, y, 0))
    a.ball("DeepViolet", .8, at(0, .15, 1, s=(.9, 1.25, .75)), 2)
    a.tube("Violet", [(0, .9, 1.1), (0, 1.8, 1.4), (0, 2.3, 2.3), (0, 2.1, 3.1)], [.25, .55, .6, .3], 8)
    a.ball("NeonPink", .38, at(0, 2, 3.25, s=(.9, .9, 1.5)), 1)
    for x, y, z in ((.5, .9, 1.5), (-.4, 1, 1.35), (.3, -.35, 2.98), (-.75, .5, 2.6)):
        a.ball("NeonWhite", .09, at(x, y, z), 1)


@pet
def StarRobot(a):
    a.box("Light", 2, 1.5, 1.45, at(z=1.65), .28)
    a.box("Navy", 1.6, .2, .95, at(0, -.74, 1.9), .1)
    for s in (1, -1):
        a.box("NeonCyan", .34, .14, .48, at(s * .4, -.84, 2.12), .05)
        a.cyl("Blue", .4, .3, at(s * 1, 0, 2.35, ry=s * 90), 10, bevel=.06)
        a.tube("Metal", [(s * .7, 0, 1.2), (s * 1.25, -.1, .8)], .13, 6)
        a.ball("Blue", .25, at(s * 1.3, -.12, .72), 1)
    a.box("Blue", 1.2, 1, .8, at(z=.75), .18)
    a.lathe("Grey", [(.3, .2), (.5, .75)], 10)
    a.cone("NeonCyan", .3, .55, at(z=.35, rx=180), 8)
    a.cyl("Metal", .08, .6, at(z=3), 6)
    star = [((.62 if i % 2 == 0 else .27) * math.sin(math.pi * i / 5), (.62 if i % 2 == 0 else .27) * math.cos(math.pi * i / 5)) for i in range(10)]
    a.slab("NeonGold", star, .26, at(0, 0, 3.95), bevel=0)


@pet
def CosmicDragon(a):
    a.ball("DeepBlue", .95, at(0, -.2, 2.35, s=(1, 1.05, .9)), 2)
    a.ball("DeepBlue", .58, at(0, -1, 2.15, s=(1, 1, .75)), 2)
    a.ball("DeepBlue", .95, at(0, .25, 1.05, s=(.9, 1.2, .9)), 2)
    a.ball("Sky", .72, at(0, -.12, .98, s=(.85, 1.15, .95)), 2)
    eyes(a, .52, -.88, 2.62, .24)
    for s in (1, -1):
        a.cone("NeonCyan", .2, .9, at(s * .45, .2, 2.95, ry=s * 18, rx=-22), 5, 1)
        a.slab("Sky", [(s * .5, 1.5), (s * 1.6, 2.9), (s * 2.9, 2.5), (s * 2.3, 1.9), (s * 2.35, 1.3), (s * 1.6, 1.4), (s * 1.4, .8)], .14, at(0, .5, 0), bevel=0)
        a.tube("DeepBlue", [(s * .5, .5, 1.5), (s * 1.6, .5, 2.9), (s * 2.9, .5, 2.5)], [.16, .14, .05], 6)
        for y in (-.35, .7):
            a.ball("DeepBlue", .34, at(s * .55, y, .28, s=(1, 1.2, .9)), 1)
    a.tube("DeepBlue", [(0, 1.1, .9), (0, 1.9, .7), (0, 2.6, 1), (0, 3, 1.6)], [.5, .34, .2, .06], 7)
    for y, z in ((.35, 2.05), (.95, 1.85), (1.5, 1.35), (2.1, .98)):
        a.cone("NeonCyan", .2, .55, at(0, y, z, rx=-24), 4, 1)


@pet
def NebulaMonster(a):
    a.lathe("DeepViolet", [(1.5, .2), (1.35, .8), (1.4, 1.8), (1.2, 2.8), (.7, 3.5), (0, 3.8)], 12)
    for i, s in a.ring(8, 1.25):
        with s:
            a.ball("DeepViolet", .42, at(.1, 0, .28, s=(1, 1, 1.1 if i % 2 else .8)), 1)
    a.ball("White", .72, at(0, -.98, 2.35, s=(1, .6, 1)), 2)
    a.ball("NeonPink", .42, at(0, -1.36, 2.35, s=(1, .4, 1)), 2)
    a.ball("Black", .2, at(0, -1.52, 2.35, s=(.7, .4, 1.4)), 1)
    a.ball("Black", .55, at(0, -1.14, 1.25, s=(1.3, .5, .6)), 2)
    for x in (-.4, 0, .4):
        a.cone("White", .13, .3, at(x, -1.4, 1.5, rx=180), 4, 1)
    for s in (1, -1):
        a.tube("Violet", [(s * 1.2, 0, 1.6), (s * 1.9, -.1, 1.9), (s * 2.1, -.2, 2.7)], [.32, .26, .16], 7)
        a.tube("NeonViolet", [(s * .6, .1, 3.3), (s * 1, .1, 4), (s * .8, .1, 4.5)], [.2, .14, .03], 6)
    a.torus("NeonPink", 2.1, .07, at(z=1.7, rx=14, ry=8), 26, 5)
    for x, y, z in ((.8, -.95, 2), (-.95, -.75, 1.4), (.9, .8, 2.3), (-.6, 1.1, 1.7)):
        a.ball("NeonCyan", .12, at(x, y, z), 1)


@pet
def CometPup(a):
    a.ball("Sky", 1, at(z=2, s=(1.08, .95, .95)), 2)
    a.ball("White", .48, at(0, -.8, 1.75, s=(1.1, .9, .8)), 2)
    a.ball("Navy", .17, at(0, -1.22, 1.92, s=(1.3, .8, 1)), 1)
    eyes(a, .46, -.86, 2.25, .25)
    for s in (1, -1):
        a.ball("Blue", .42, at(s * 1, .05, 2.05, ry=s * 14, s=(.5, .9, 1.7)), 2)
        for y in (-.35, .45):
            a.lathe("White", [(.27, 0), (.27, .7)], 8, at(s * .42, y, 0))
    a.ball("Sky", .8, at(0, .15, .98, s=(.95, 1.2, .8)), 2)
    a.torus("Red", .66, .11, at(0, -.25, 1.3, rx=14), 14, 6)
    a.ball("Gold", .18, at(0, -.93, 1.05), 1)
    a.lathe("NeonCyan", [(.3, 0), (.42, .4), (0, 1.9)], 6, at(0, .95, 1.2, rx=-50), angle=1)


@pet
def AsteroidTurtle(a):
    a.rock("Stem", 1.35, at(0, .1, .95), 5, 2, .1, (1.1, 1.2, .85))
    for x, y, z, r in ((.5, -.3, 2, .36), (-.55, .3, 1.95, .42), (.2, .9, 1.75, .3)):
        a.crystal("NeonOrange", r, 1, at(x, y, z - .15, rx=-y * 25, ry=x * 30), 5)
    a.ball("DeepGreen", .68, at(0, -1.7, 1.2), 2)
    eyes(a, .34, -2.22, 1.36, .19)
    for sx in (1, -1):
        for y in (-.8, 1):
            a.ball("DeepGreen", .42, at(sx * 1.1, y, .35, s=(1.2, .9, .75)), 1)
    a.cone("DeepGreen", .25, .7, at(0, 1.5, .55, rx=-95), 6)


@pet
def SolarPhoenix(a):
    a.ball("Orange", .85, at(0, -.2, 2.5), 2)
    a.ball("Red", .85, at(0, .2, 1.35, s=(.95, 1.2, .95)), 2)
    a.ball("Yellow", .62, at(0, -.28, 1.25, s=(.95, 1, 1.05)), 2)
    a.cone("DeepGold", .27, .7, at(0, -.92, 2.42, rx=102), 5, 1)
    eyes(a, .42, -.82, 2.72, .2)
    for i in (-1, 0, 1):
        a.lathe("NeonOrange", [(.12, 0), (.24, .4), (0, 1.2)], 5, at(i * .24, .05, 3.15, ry=i * 24, rx=-12), angle=1)
        a.lathe("NeonOrange", [(.12, 0), (.36, 1), (0, 2.5)], 5, at(i * .35, 1, 1.3, rx=-105, rz=i * 22), angle=1)
    for s in (1, -1):
        a.slab("Red", [(s * .6, 1.9), (s * 1.6, 3.1), (s * 2.6, 3), (s * 2.5, 2.2), (s * 2, 1.9), (s * 1.9, 1.3), (s * 1.2, 1.2), (s * .7, .9)], .22, at(0, .2, 0), bevel=0)
        a.slab("NeonOrange", [(s * 1.7, 2.9), (s * 2.7, 3.2), (s * 2.7, 2.3), (s * 2.1, 2.2)], .28, at(0, .2, 0), bevel=0)
        a.cyl("DeepGold", .1, .6, at(s * .3, 0, 0), 6)
        a.box("DeepGold", .4, .55, .12, at(s * .3, -.12, 0), .03)


@pet
def CrystalAxolotl(a):
    a.ball("Pink", 1.08, at(0, -.2, 1.7, s=(1.2, .95, .82)), 2)
    a.ball("Pink", .7, at(0, .6, .85, s=(.9, 1.5, .8)), 2)
    eyes(a, .72, -1.02, 1.85, .2)
    a.tube("DeepPink", [(-.3, -1.2, 1.5), (0, -1.24, 1.38), (.3, -1.2, 1.5)], .05, 5)
    for s in (1, -1):
        for k, ang in enumerate((30, 62, 95)):
            a.crystal("NeonViolet", .17, 1.1 - .12 * k, at(s * 1.05, .1, 1.95 - .25 * k, ry=s * ang), 5)
        for y in (0, 1.1):
            a.ball("Pink", .28, at(s * .62, y, .25, s=(1.2, 1, .7)), 1)
        a.ball("DeepPink", .16, at(s * .95, -.95, 1.48, s=(1, .4, .7)), 1)
    a.slab("GlassViolet", [(1.2, .5), (2.6, 1.6), (3, .9), (2.5, .3), (1.2, .3)], .14, at(rz=90), bevel=0)
    a.tube("Pink", [(0, 1.2, .8), (0, 2, .75), (0, 2.7, .9)], [.42, .25, .06], 7)
