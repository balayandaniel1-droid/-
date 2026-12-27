"""Pets: big creatures of our own, six for every world, from Common to Mythic.
Origin at the feet, front is -Y. A creature is drawn at any size: pet(height) scales it.
Everything that glows (eyes, runes, cores) is Neon: an enchantment paints it in its own colour."""
import math
import numpy as np
from kit import Asset, at, star

PETS = {}
RAW = {}  # the drawings before they are scaled: themes.py makes creatures of other worlds from them
WIDE, DEEP = 10.6, 10.5  # room on a stand


def fit(name, height, fn):
    """height in studs; a creature that would be too wide or too long gets smaller."""
    def draw(a):
        probe = Asset(name)
        fn(probe)
        lo, hi = probe.bounds()
        k = min(height / hi[2], WIDE / (hi[0] - lo[0]), DEEP / (hi[1] - lo[1]))
        with a.move(at(y=-k * (lo[1] + hi[1]) / 2, z=-k * min(lo[2], 0), s=k)):
            fn(a)
    PETS[name] = (draw, ())


def pet(height):
    def add(fn):
        RAW[fn.__name__] = (fn, height)
        fit(fn.__name__, height, fn)
        return fn
    return add


# ---------------------------------------------------------------- parts of a body
def both(a):
    """Everything twice: on the right side and mirrored on the left one."""
    for s in (1, -1):
        with a.move(at(s=(s, 1, 1))):
            yield s


def mix(p, q, k):
    return tuple(u + (v - u) * k for u, v in zip(p, q))


def solid(a, mat, r, x, y, z, s=(1, 1, 1), sub=2, **turn):
    """A ball with visible facets: muscles and chests."""
    a.ball(mat, r, at(x, y, z, s=s, **turn), sub, angle=1)


def limb(a, mat, path, r, seg=7):
    a.tube(mat, path, r, seg, angle=1)


def glare(a, glow, x, y, z, w=.5, h=.24, tilt=20, yaw=22, dark="Black"):
    """Two angry eyes: burning slits in dark sockets."""
    slit = [(-.5, -.25), (-.48, .1), (.08, .5), (.5, .42), (.36, -.3), (-.1, -.5)]
    for _ in both(a):
        m = at(x, y, z, rz=yaw) @ at(ry=-tilt)
        a.hull(dark, [(u * w * 1.4, d, v * h * 1.6) for u, v in slit for d in (-.03, .25)], m)
        a.hull(glow, [(u * w, d, v * h) for u, v in slit for d in (-.1, .2)], m)


def horn(a, mat, path, r=.22, seg=5, tip=None):
    """A bent horn; tip: colour of its last piece."""
    n = len(path)
    rs = [max(r * (1 - i / (n - 1)), .015) for i in range(n)]
    limb(a, mat, path if not tip else path[:-1], rs if not tip else rs[:-1], seg)
    if tip:
        limb(a, tip, path[-2:], rs[-2:], seg)


def claws(a, mat, x, y, z, n=3, gap=.22, r=.11, long=.42, spread=12):
    for i in range(n):
        k = i - (n - 1) / 2
        a.cone(mat, r, long, at(x + k * gap, y, z, rx=112, rz=k * spread), 4, 1)


def blade(a, mat, long, wide, thick, m=None):
    """A flat pointed blade standing on its lower end."""
    a.hull(mat, [(0, 0, long), (wide / 2, 0, long * .3), (-wide / 2, 0, long * .3), (0, thick / 2, long * .3), (0, -thick / 2, long * .3), (wide * .22, 0, 0), (-wide * .22, 0, 0), (0, thick * .3, 0), (0, -thick * .3, 0)], m)


def gem(a, mat, r, m=None, tall=1.5, n=6):
    """A cut stone with a tip above and below."""
    ring = [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), 0) for i in range(n)]
    a.hull(mat, ring + [(0, 0, r * tall), (0, 0, -r * tall)], m)


def rune(a, glow, path, r=.06):
    a.tube(glow, path, r, 4, angle=1)


def cluster(a, mat, m, n=5, r=.3, long=1.6, seed=0, second=None):
    """Crystals that grow out of one spot."""
    rnd = __import__("random").Random(seed)
    with a.move(m):
        a.crystal(mat, r, long, None, 5)
        for i in range(n):
            k = rnd.uniform(.45, .8)
            a.crystal(second if second and i % 2 else mat, r * k, long * k, at(rz=360 / n * i + rnd.uniform(-20, 20)) @ at(r * .5, 0, 0, ry=rnd.uniform(24, 46)), 5)


def flame(a, m, r=.4, long=1.6, outer="NeonOrange", inner="NeonGold"):
    a.lathe(outer, [(r * .5, 0), (r, long * .3), (0, long)], 5, m, angle=1)
    if inner:
        a.lathe(inner, [(r * .4, 0), (r * .62, long * .2), (0, long * .62)], 5, m @ at(0, -r * .5, 0), angle=1)


def skull(a, mat, w, l, h, m=None, muzzle=.5, drop=.12, brow=.2):
    """Upper part of a beast's head; it begins at the neck and looks along -Y."""
    a.hull(mat, [(s * x, y, z) for s in (1, -1) for x, y, z in (
        (w * .42, .1 * l, h * .1), (w * .3, .12 * l, h * .5), (w * .3, .05 * l, -h * .35), (w * .5, -.3 * l, h * .12), (w * .4, -.38 * l, h * (.45 + brow)),
        (w * .46, -.35 * l, -h * .3), (w * muzzle * .5, -.95 * l, h * (.1 - drop)), (w * muzzle * .42, -l, -h * (.22 + drop)), (w * muzzle * .5, -.9 * l, -h * .42),
        (w * .16, -.5 * l, h * (.42 + brow * .4)))], m)


def jaw(a, mat, w, l, h, m=None, fang="White", teeth=3, open_=14):
    """Lower jaw with teeth on it, opened by some degrees."""
    m = (m or at()) @ at(0, 0, -h * .34, rx=open_)
    a.hull(mat, [(s * x, y, z) for s in (1, -1) for x, y, z in ((w * .4, 0, 0), (w * .3, 0, -h * .2), (w * .42, -.35 * l, 0), (w * .22, -.94 * l, 0), (w * .16, -.9 * l, -h * .2))], m)
    for s in (1, -1):
        for i in range(teeth):
            k = .5 + .42 * i / max(teeth - 1, 1)
            a.cone(fang, w * .05, h * (.2 + .1 * i / teeth), m @ at(s * w * (.36 - .2 * (k - .5) / .42), -k * l, -.02), 4, 1)


def beast(a, main, belly, dark, claw="White", r=1.15, long=2.1, tall=2.5, hip=.88, leg=.4, front=0.0):
    """Body and legs of a beast on four legs; the chest is at y = -long / 2."""
    y0, y1 = -long / 2, long / 2
    limb(a, main, [(0, y0 - .3, tall + .05), (0, y0 + .5, tall + .1), (0, y1 - .3, tall), (0, y1 + .5, tall - .1)], [r * .8, r * 1.02, r * hip * .84, r * hip * .55], 8)
    solid(a, main, r, 0, y0, tall, (1, 1, 1.12))
    solid(a, belly, r * .82, 0, y0 - r * .3, tall - .18, (.86, .9, 1.05))
    for _ in both(a):
        solid(a, main, r * .66, r * .68, y0, tall - .1, (.8, 1, 1.35), 1, rx=-10)
        limb(a, main, [(r * .82, y0, tall - .3), (r * .92, y0 + .22, tall * .52), (r * .92, y0 - .1, tall * .3)], [leg * 1.4, leg * 1.05, leg * .85])
        limb(a, dark, [(r * .92, y0 - .06, tall * .34), (r * .92, y0 - .15, .3)], [leg * .95, leg * 1.05])
        solid(a, dark, leg * 1.15, r * .92, y0 - .32 - front, .26, (1.05, 1.35, .7), 1)
        claws(a, claw, r * .92, y0 - .72 - front, .24, 3, leg * .62, leg * .27, leg * 1.1)
        solid(a, main, r * .74, r * .62, y1, tall - .3, (.72, 1.05, 1.25), 1, rx=14)
        limb(a, main, [(r * .78, y1 - .1, tall - .7), (r * .86, y1 - .32, tall * .46), (r * .86, y1 + .42, tall * .3)], [leg * 1.5, leg * 1.1, leg * .8])
        limb(a, dark, [(r * .86, y1 + .4, tall * .33), (r * .86, y1 + .1, .3)], [leg * .85, leg * .95])
        solid(a, dark, leg * 1.1, r * .86, y1 - .1, .25, (1.05, 1.4, .7), 1)
        claws(a, claw, r * .86, y1 - .5, .22, 3, leg * .62, leg * .25, leg)


def wing(a, bone, skins, tips, wrist, root=(.5, .4, 3), low=(.55, .9, 2.1), r=.16, sag=.42, claw=None):
    """Leather wing on the right side (use inside both()): tips are the ends of the fingers from the front one back."""
    t = np.array((0, .05, 0))
    p = [np.array(q, float) for q in (root, wrist, low, *tips)]
    root, wrist, low, tips = p[0], p[1], p[2], p[3:]
    limb(a, bone, [root, mix(root, wrist, .5) + np.array((0, 0, .12)), wrist], [r * 1.3, r * 1.1, r], 6)
    ends = [*tips, low]
    for i, q in enumerate(tips):
        limb(a, bone, [wrist, mix(wrist, q, .55) + np.array((0, -.05, .1)), q], [r * .85, r * .55, .03], 5)
    skin = lambda k, *pts: a.hull(skins[k % len(skins)], [u + d for u in pts for d in (t, -t)])
    for i, (q, w) in enumerate(zip(ends, ends[1:])):
        valley = np.array(mix(mix(q, w, .5), wrist, sag * .55))
        skin(i, wrist, q, valley)
        skin(i, wrist, valley, w)
    skin(len(tips), root, wrist, low)
    if claw:
        horn(a, claw, [wrist, wrist + np.array((.1, -.25, .35)), wrist + np.array((.05, -.55, .5))], r * .8)


def plumes(a, mats, m, n=6, long=2.6, wide=.5, turn=(-10, 80), grow=.85, thick=.14):
    """A fan of feathers: the first one points along `turn[0]` degrees from straight up, outwards."""
    with a.move(m):
        for i in range(n):
            k = i / max(n - 1, 1)
            size = long * (1 - (1 - grow) * k)
            blade(a, mats[i % len(mats)], size, wide, thick, at(0, .07 * i, 0, ry=turn[0] + (turn[1] - turn[0]) * k))


def golem(a, main, dark, glow, seed=0, head=.85, arm=1.0, rough=.13, fist=1.0):
    """A giant of rocks held together by light."""
    a.rock(dark, 1.05, at(0, .1, 2.15), seed, 2, rough, (1.25, .9, .75), False)
    a.rock(main, 1.95, at(0, 0, 4), seed + 1, 2, rough, (1.18, .82, .92), False)
    a.rock(dark, 1.3, at(0, .55, 4.8), seed + 2, 2, rough, (1.35, .8, .7), False)
    a.hull(main + "+", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.25, -1.62, 4.6), (1.3, -1.35, 5), (1.45, -1.3, 4.2), (.85, -1.6, 3.7), (.3, -1.3, 4.9), (1.2, -1, 4.4))])
    gem(a, glow, .52, at(0, -1.62, 3.75, rx=90), .5, 6)
    a.torus(dark, .66, .16, at(0, -1.5, 3.75, rx=90), 6, 4, angle=1)
    for x, z, u, w in ((-.7, 3.35, -1.15, 2.95), (.7, 3.4, 1.2, 3.1), (0, 3.05, .1, 2.6)):
        rune(a, glow, [(x * .8, -1.6, z), (u, -1.42, w), (u * 1.15, -1.18, w - .35)], .08)
    with a.move(at(0, -.95, 5.55, s=head / .85)):
        a.rock(main, .9, at(0, 0, .1), seed + 3, 2, rough * .7, (1, .95, .95), False)
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.15, -1, .3), (.85, -.62, .62), (.8, -.3, .85), (.2, -.8, .72), (.75, -.5, .42))])
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.85, -.35), (.62, -.3, -.3), (.42, -.8, -.72), (.4, -.2, -.75))])
        glare(a, glow, .4, -.88, .12, .5, .26, 16, 20)
    for s in both(a):
        k = 11 if s > 0 else 23
        a.rock(dark, .85, at(1, -.3, .5), seed + k, 2, rough, (1, 1.25, .62))
        a.ball(glow, .42, at(.95, 0, 1.15), 1)
        a.rock(main, .78, at(.98, 0, 1.45), seed + k + 1, 2, rough, (.95, .95, .8), False)
        a.rock(main, 1.18 * arm, at(2.35, .05, 5), seed + k + 2, 2, rough, (1, .95, .9), False)
        a.ball(glow, .5, at(2.65, 0, 3.95), 1)
        a.rock(main, 1.05 * arm, at(2.85, -.25, 2.95), seed + k + 3, 2, rough, (.86, .86, 1.15), False)
        rune(a, glow, [(2.7, -1.12, 3.5), (3, -1.2, 3.05), (2.7, -1.2, 2.6)], .08)
        a.rock(dark, .95 * fist, at(2.9, -.5, 1.45), seed + k + 4, 2, rough * .7, (.95, 1.05, .85), False)
        for i in range(3):
            a.box(dark, .5 * fist, .62 * fist, .7 * fist, at(2.42 + .5 * i, -1.2 * fist, .95, rx=-12), .12, angle=1)


def armour(a, main, dark, trim, glow, cape=None, wide=1.0):
    """A knight without a head and weapons; the shoulders are at z = 5."""
    for _ in both(a):
        a.hull(dark, [(x, y, z) for x, y, z in ((.3, -.9, 0), (1, -.95, 0), (.25, .45, 0), (1.05, .45, 0), (.35, -.5, .5), (.95, -.5, .5), (.35, .35, .55), (.95, .35, .55))])
        limb(a, main, [(.66, -.05, .35), (.68, -.08, 1.3), (.55, 0, 2.2)], [.44, .5, .55], 6)
        a.hull(trim, [(.35, -.6, 1.35), (1, -.6, 1.35), (.66, -.78, 1.75), (.4, -.4, 1.95), (.95, -.4, 1.95), (.66, -.5, 1.05)])
        a.hull(main, [(.25, -.75, 2.55), (1.05, -.6, 2.6), (1.15, .3, 2.6), (.35, -.72, 1.75), (1.1, -.5, 1.65), (1.15, .2, 1.7)])
    limb(a, dark, [(0, 0, 2.2), (0, 0, 3)], [.85, .72], 8)
    a.torus(trim, .86, .15, at(z=2.55, s=(1, .82, 1)), 10, 4, angle=1)
    a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -.62, 2.85), (.6, .5, 2.85), (1.4 * wide, -.75, 4.3), (1.45 * wide, .55, 4.4), (.95, -.62, 5), (.9, .45, 5.05), (.35, -1.15, 4.15), (.3, -.95, 3.2))])
    a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.4, 4.9), (.5, .35, 4.9), (.38, -.3, 5.3), (.38, .25, 5.3))])
    gem(a, glow, .34, at(0, -1.12, 4.05, rx=90), .6, 6)
    rune(a, trim, [(-1.15 * wide, -.84, 4.62), (-.4, -1.08, 4.5), (0, -1.2, 3.55), (.4, -1.08, 4.5), (1.15 * wide, -.84, 4.62)], .09)
    for _ in both(a):
        a.hull(trim, [(x * wide, y, z) for x, y, z in ((1.05, -.8, 4.55), (1.05, .7, 4.6), (2.35, -.6, 4.5), (2.35, .5, 4.5), (1.3, -.6, 5.45), (1.3, .5, 5.5), (2.2, -.35, 5.25), (2.2, .3, 5.3))])
        a.hull(main, [(x * wide, y, z) for x, y, z in ((1.05, -.95, 4.75), (1.05, .85, 4.8), (2.25, -.72, 4.8), (2.25, .62, 4.8), (1.2, -.5, 5.75), (1.2, .4, 5.8), (2.05, -.3, 5.5), (2.05, .25, 5.55))])
    if cape:
        a.hull(cape, [(s * x, y, z) for s in (1, -1) for x, y, z in ((1, .5, 5), (1, .68, 5), (1.7, 1.25, .5), (1.7, 1.4, .5), (.6, 1.6, .35))])


def arm(a, main, dark, trim, elbow, hand, shoulder=(1.9, 0, 4.7), r=.36):
    """An armoured arm of a knight (inside both() or for one side with a mirrored x)."""
    limb(a, dark, [shoulder, elbow], [r * .95, r * .85], 6)
    a.ball(trim, r * 1.05, at(*elbow), 1, angle=1)
    limb(a, main, [elbow, mix(elbow, hand, .9)], [r * 1.25, r], 6)
    a.box(dark, r * 1.9, r * 1.9, r * 1.9, at(hand[0], hand[1], hand[2] - r * .95), .1, angle=1)


# ================================================================ Earth: stone, wood and storm
@pet(5.4)
def StoneGolem(a):
    golem(a, "#99A0B8", "#717A96", "*7DFF5C", 3)
    for x, y, z, r, s in ((-2.4, 0, 5.75, .95, (1.15, 1, .42)), (2.5, .1, 5.8, .8, (1.1, 1.1, .4)), (0, -.85, 6.35, .72, (1.1, 1.05, .4)), (.4, .8, 5.5, 1.1, (1.3, .7, .4))):
        a.ball("Green", r, at(x, y, z, s=s), 1, angle=1)
    limb(a, "Brown", [(2.5, .1, 6), (2.55, .1, 6.7), (2.45, .1, 7.1)], [.12, .09, .05], 5)
    for ry, z, k in ((55, 6.75, 1), (-60, 6.9, .85), (8, 7.05, .9)):
        blade(a, "Green+", .85 * k, .42, .12, at(2.5, .1, z, ry=ry))


@pet(5.6)
def Thornback(a):
    main, dark = "#4C8F3E", "#6B4630"
    beast(a, main, "#B9D86A", dark, "Cream", 1.25, 2.3, 2.1, .95, .46)
    for y, z, k in ((-1.5, 3.25, .8), (-.75, 3.5, 1.15), (.15, 3.4, 1.25), (1, 3.05, 1), (1.7, 2.6, .7)):
        a.hull(dark, [(s * .5 * k, y + d * k, z - .35) for s in (1, -1) for d in (-.4, .5)] + [(0, y + .55 * k, z + 1.45 * k)])
        for _ in both(a):
            a.hull(dark, [(.45 * k + dx * k, y + d * k, z - .55 - dx * .4) for dx in (0, .55) for d in (-.32, .4)] + [(1.45 * k, y + .55 * k, z + .85 * k)])
            a.cone("*C6FF4A", .13 * k, .42 * k, at(1.28 * k, y + .46 * k, z + .62 * k, ry=42, rx=-14), 4, 1)
        a.cone("*C6FF4A", .15 * k, .5 * k, at(0, y + .44 * k, z + 1.12 * k, rx=-14), 4, 1)
    with a.move(at(0, -2.1, 2.55, rx=6)):
        skull(a, main, 1.7, 1.7, 1.15)
        jaw(a, "#3B6F33", 1.5, 1.5, 1.1, None, "Cream", 3)
        glare(a, "*C6FF4A", .55, -.76, .36, .5, .26, 24, 34)
        for _ in both(a):
            horn(a, dark, [(.55, -.1, .55), (1.1, -.15, .9), (1.3, -.6, 1.35)], .26)
        a.cone(dark, .2, .7, at(0, -1.35, .3, rx=24), 5, 1)
    limb(a, main, [(0, 1.5, 2), (0, 2.5, 1.5), (0, 3.3, 1.7), (0, 3.9, 2.4)], [.8, .55, .4, .3], 7)
    solid(a, dark, .62, 0, 4.05, 2.7, sub=1)
    for rz in range(0, 360, 72):
        a.cone(dark, .2, .95, at(0, 4.05, 2.7, rz=rz) @ at(.35, 0, 0, ry=80), 4, 1)
    a.cone("*C6FF4A", .2, 1, at(0, 4.15, 3.1, rx=-20), 4, 1)


@pet(6.6)
def Treant(a):
    bark, deep, glow = "#8A5A3C", "#5F3B2C", "*B8FF5A"
    limb(a, bark, [(0, .1, 1.6), (0, .05, 2.8), (0, -.05, 4), (0, 0, 5)], [1.05, .95, 1.35, .9], 8)
    for i, (x, y) in enumerate(((.9, -.9), (1.3, .5), (-1, -.8), (-1.3, .5), (.1, 1.4), (0, -1.3))):
        limb(a, (bark, deep)[i % 2], [(x * .5, y * .4, 2.2), (x * .95, y * .9, 1), (x * 1.5, y * 1.4, .15)], [.55, .42, .22], 6)
    for x, y0, z0, z1 in ((.55, -1.12, 4.7, 2.7), (-.6, -1.1, 4.5, 2.6), (0, -1.25, 3.2, 2)):
        limb(a, deep, [(x, y0 * .92, z0), (x * 1.1, y0 * 1.02, (z0 + z1) / 2), (x * .8, y0 * .8, z1)], [.1, .17, .08], 4)
    gem(a, glow, .42, at(0, -1.3, 3.75, rx=90), .5, 5)
    with a.move(at(0, -.35, 4.95)):
        a.hull(bark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.75, .5, 0), (.85, -.45, .2), (.7, -.6, 1), (.65, .5, 1.3), (.35, -.95, .45), (.35, -.8, 1), (.45, -.7, -.2))])
        a.hull(deep, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.15, -1.08, .78), (.9, -.7, 1.12), (.85, -.4, 1.35), (.2, -.8, 1.15))])
        glare(a, glow, .4, -.92, .62, .46, .28, 14, 20, deep)
        a.hull(deep, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.45, -.88, .15), (.35, -.95, -.05), (.12, -.75, -1.15), (.5, -.4, .1))])
        for i in range(3):
            blade(a, "Green", .8, .4, .16, at((i - 1) * .32, -1, .02 - abs(i - 1) * .02, rx=190, ry=(i - 1) * -18))
    for s in both(a):
        limb(a, bark, [(.8, 0, 4.7), (2, -.1, 4.9), (2.7, -.3, 3.7), (3, -.9, 2.5)], [.6, .55, .42, .5], 7)
        for k in range(3):
            horn(a, deep, [(2.75 + .28 * k, -1, 2.45), (2.7 + .4 * k, -1.35, 1.9), (2.75 + .36 * k, -1.35, 1.3)], .19)
        a.ball("Green", 1.05, at(1.9, .1, 5.45, s=(1.15, 1, .62)), 1, angle=1)
        horn(a, bark, [(1.7, .1, 5.6), (2.3, .1, 6.5), (2.2, 0, 7.3)], .22)
    for x, y, z, r, mat in ((0, .1, 6.9, 1.35, "Green"), (-1.1, .3, 6.55, 1.05, "Green-"), (1.1, .3, 6.6, 1.1, "Green-"), (.3, -.5, 7.5, .85, "Green+"), (-.5, .5, 7.7, .8, "Green+")):
        a.ball(mat, r, at(x, y, z, s=(1.1, 1, .8)), 1, angle=1)
    for x, y, z in ((.9, -.75, 7), (-1.2, -.6, 6.9), (0, -1, 6.9), (2.3, -.7, 5.7), (-2.3, -.7, 5.7)):
        gem(a, glow, .17, at(x, y, z), 1.3, 5)


@pet(6.6)
def Stormhorn(a):
    main, dark, glow = "#33438C", "#1E2650", "*6BE6FF"
    beast(a, main, "#4C62B8", dark, "Light", 1.4, 2.3, 2.9, .78, .46)
    solid(a, dark, 1.35, 0, -1, 3.75, (1.12, 1.15, .85))
    for i, (y, z, k) in enumerate(((-1.7, 4.5, 1), (-1, 4.85, 1.2), (-.2, 4.6, 1), (.6, 3.95, .8), (1.3, 3.6, .6))):
        blade(a, dark, 1.3 * k, .8 * k, .3, at(0, y, z - .3, rx=-38, rz=90 * 0))
    with a.move(at(0, -2.1, 3.35, rx=16)):
        skull(a, main, 1.75, 1.75, 1.35, None, .62, .2)
        jaw(a, dark, 1.4, 1.5, 1.2, None, "White", 0, 6)
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, -.35, .85), (.75, .25, .8), (.3, -.95, .62), (.25, -.6, 1), (.3, .2, 1.1))])
        glare(a, glow, .6, -1.02, .3, .56, .32, 22, 40)
        a.torus("Gold", .3, .07, at(0, -1.85, -.45, rx=78), 10, 4, angle=1)
        for _ in both(a):
            limb(a, "Light", [(.6, -.1, .75), (1.4, -.1, .85), (2.05, -.35, 1.25)], [.36, .32, .26], 6)
            limb(a, glow, [(2, -.33, 1.2), (2.35, -.55, 1.95), (2.05, -.75, 2.4), (2.4, -.95, 3.1)], [.27, .21, .15, .02], 5)
            a.cone(main, .22, .75, at(.75, .1, .35, ry=105), 4, 1)
    for _ in both(a):
        for pts in (((1.52, -1.5, 3.5), (1.66, -1, 3.05), (1.6, -1.35, 2.75), (1.6, -1, 2.3)), ((1.02, 1, 3), (1.2, 1.3, 2.6), (1.16, 1, 2.35), (1.16, 1.25, 1.9))):
            rune(a, glow, pts, .1)
    limb(a, main, [(0, 1.6, 3), (0, 2.4, 2.6), (0, 2.9, 1.8)], [.32, .16, .12], 6)
    a.slab(glow, [(0, .9), (.5, .25), (.15, .25), (.42, -.7), (-.35, .05), (0, .05), (-.4, .9)], .2, at(0, 3, 1.4, rz=90, ry=180), bevel=0)


@pet(8)
def SkyGriffin(a):
    main, gold, glow = "#F2F6FF", "#FFB92E", "*5CD8FF"
    beast(a, "#C98A3D", "#E9B565", "#8A5A2A", "Black", 1.15, 2.2, 2.7, .85, .4)
    solid(a, main, 1.32, 0, -1.15, 3.05, (1, 1, 1.2))
    for i, (z, r) in enumerate(((2.6, 1.05), (3.2, 1.15), (3.8, 1.0), (4.35, .82))):
        for k in range(7):
            t = math.radians(-90 + (k - 3) * 30)
            blade(a, (main, "#D5E2FA")[(i + k) % 2], .95, .5, .2, at(r * math.cos(t) * .82, -1.25 + r * math.sin(t) * .82, z + .15, rz=(k - 3) * 30) @ at(rx=196))
    limb(a, main, [(0, -1.2, 3.6), (0, -1.55, 4.4), (0, -1.75, 5)], [.9, .72, .62], 8)
    with a.move(at(0, -1.7, 5.1)):
        solid(a, main, .85, 0, -.1, .15, (.95, 1.1, .9))
        a.hull(gold, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.34, -.75, .42), (.4, -.75, -.15), (.1, -1.55, .28), (.08, -1.85, -.35), (.06, -1.6, -.1), (.2, -.8, .55))])
        a.hull("#E08A1E", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.3, -.7, -.2), (.1, -1.35, -.38), (.25, -.6, -.45))])
        glare(a, glow, .55, -.72, .32, .44, .24, 24, 42)
        for _ in both(a):
            blade(a, main, 1.25, .5, .2, at(.5, .15, .6, ry=22, rx=-28))
            blade(a, gold, .85, .36, .22, at(.52, .02, .6, ry=22, rx=-20))
    for _ in both(a):
        with a.move(at(.75, -.1, 3.6, rx=-14)):
            limb(a, main, [(0, 0, 0), (1.1, .1, 1.2), (1.9, .15, 2.4)], [.42, .4, .22], 6)
            plumes(a, ["#4B8BFF", "#397BFF"], at(1.75, .25, 2.2), 6, 3, .62, (12, 112), .75)
            plumes(a, [main, "#D5E2FA"], at(1.1, .1, 1.35), 6, 2.5, .66, (22, 128), .8, .24)
            plumes(a, [gold], at(.75, -.02, .95), 5, 1.4, .5, (30, 130), .85, .3)
        gem(a, glow, .2, at(1.02, -1.75, 3.35, rz=30), 1.4, 4)
    gem(a, glow, .3, at(0, -2.45, 3.3, rx=90), .5, 6)
    limb(a, "#C98A3D", [(0, 1.6, 2.7), (0, 2.5, 2.5), (0, 3.1, 3.1), (0, 3.2, 3.9)], [.34, .2, .16, .13], 6)
    for ry in (-32, 0, 32):
        blade(a, "#4B8BFF" if ry else gold, 1.2, .5, .22, at(0, 3.2, 3.8, rx=-6, ry=ry))


def dragon(a, main, belly, dark, glow, skins, spike, horns, r=1.5, neck=None, wings=None, tail=None, legs=.56, face=1.35, claw="White"):
    beast(a, main, belly, dark, claw, r, 2.3, 2.6, .88, legs)
    neck = neck or [(0, -1.3, 3), (0, -2, 3.9), (0, -2.1, 5), (0, -2.35, 5.9)]
    limb(a, main, neck, [r * .85, r * .6, r * .48, r * .46], 8)
    limb(a, belly, [(x, y - .24, z - .12) for x, y, z in neck], [r * .72, r * .46, r * .36, r * .3], 6)
    path = tail or [(0, 1.4, 2.5), (0, 2.5, 1.9), (0, 3.4, 1.5), (.3, 4.1, 1.7), (.4, 4.5, 2.4)]
    limb(a, main, path, [r * .72, r * .5, r * .34, r * .2, .07], 7)
    line = [mix(p, q, k) for p, q in zip(neck[::-1], neck[::-1][1:]) for k in (0, .5)] + [(0, -.7, 3.75), (0, 0, 3.7), (0, .7, 3.5), (0, 1.4, 3.2)] + [mix(p, q, k) for p, q in zip(path, path[1:]) for k in (.25, .75)]
    for i, (x, y, z) in enumerate(line):
        k = 1 - .45 * abs(i - 9) / 10
        up = .42 if i < 7 else (.1 if i < 11 else .3)
        back = -62 if i < 5 else -40
        blade(a, spike, 1.15 * k, .5 * k, .34 * k, at(x, y + (.38 if i < 6 else 0), z + up * .3, rx=back, rz=0))
    x, y, z = neck[-1]
    with a.move(at(x, y, z + .05, rx=8, s=face)):
        skull(a, main, 1.45, 2, 1.15, None, .55, .1, .25)
        jaw(a, dark, 1.3, 1.75, 1.1, None, "White", 3, 18)
        glare(a, glow, .47, -.98, .33, .54, .3, 24, 30)
        for _ in both(a):
            for path_, size in horns:
                horn(a, spike, path_, size, 5)
            for k in range(3):
                a.cone(spike, .16, .6 - .1 * k, at(.68, -.1 - .3 * k, -.05 - .16 * k, ry=112, rx=-20), 4, 1)
            a.ball("Black", .08, at(.2, -1.95, .02), 1)
            a.cone("White", .09, .35, at(.3, -1.72, -.38, rx=180), 4, 1)
    for k in range(3):
        rune(a, glow, [(-.42 + .06 * k, -2.18 + .02 * k, 2.35 + .42 * k), (0, -2.42 + .05 * k, 2.15 + .42 * k), (.42 - .06 * k, -2.18 + .02 * k, 2.35 + .42 * k)], .09)
    for _ in both(a):
        wing(a, dark, skins, **(wings or {}))


@pet(9.6)
def EmeraldDragon(a):
    dragon(a, "#1FA05A", "#D9E27A", "#136B45", "*A6FF4D", ["#F2C230", "#E2A81F"], "Gold",
           [([(.45, .1, .5), (.75, .9, 1), (.8, 1.7, 1.75), (.6, 2, 2.6)], .26), ([(.62, 0, .3), (1.15, .5, .5), (1.35, 1.1, 1)], .17)],
           wings=dict(root=(.6, -.2, 3.6), wrist=(2.4, .5, 6.7), low=(.8, 1.2, 3), tips=[(4.2, 1, 8.9), (4.9, 1.5, 6.2), (3.9, 1.9, 4)], r=.2, claw="Gold"))
    for x, y, z in ((.95, -1.9, 3.1), (-.95, -1.9, 3.1), (1.25, -1.3, 3.5), (-1.25, -1.3, 3.5)):
        gem(a, "*A6FF4D", .16, at(x, y, z), 1.4, 4)


# ================================================================ Moon: silver, night and stars
@pet(5.4)
def MoonBeetle(a):
    main, dark, glow = "#5D6FC4", "#232B5C", "*9BE8FF"
    solid(a, dark, 1.7, 0, .7, 2.05, (1.05, 1.25, .62))
    for _ in both(a):
        a.hull(main, [(.06, -.7, 2.7), (.06, .8, 3.45), (.06, 2.5, 2.55), (1.2, -.6, 2.4), (1.75, .6, 2.5), (1.35, 2.1, 2.1), (1.05, .5, 3.2), (.06, 2.7, 1.9), (1.9, .7, 1.95)])
        for y, z in ((.05, 3.18), (1.35, 3.08)):
            a.ball(glow, .24, at(.85, y, z - .12, s=(1, 1.2, .5)), 1, angle=1)
        for y, out, fwd in ((-1.1, 2.9, -1), (.3, 3.2, .1), (1.6, 2.9, 1.2)):
            limb(a, dark, [(1, y * .8, 1.7), (out * .72, y + fwd * .3, 2.3), (out, y + fwd * .7, 1.1), (out + .12, y + fwd * .95, 0)], [.3, .27, .2, .06], 5)
    a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.5, 3.05), (1.45, -.7, 2.3), (1.3, -1.7, 2.1), (.45, -1.7, 2.85), (1.1, -1.2, 1.5), (.4, -1.9, 1.7))])
    with a.move(at(0, -1.75, 2.1)):
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, .2, .4), (.8, .1, -.35), (.6, -.75, .3), (.55, -.8, -.4), (.25, -.5, .6))])
        glare(a, glow, .38, -.76, .06, .42, .28, 22, 20)
        limb(a, "Light", [(0, -.4, .45), (0, -1.1, 1.1), (0, -1.45, 2), (0, -1.25, 2.9)], [.4, .32, .24, .16], 6)
        for _ in both(a):
            horn(a, "Light", [(0, -1.35, 2.65), (.55, -1.45, 3.1), (.8, -1.65, 3.75)], .2, tip=glow)
            horn(a, "Light", [(.4, -.7, -.3), (.95, -1.4, -.2), (.8, -2.15, .1), (.25, -2.4, .3)], .24)


@pet(6.4)
def LunarKnight(a):
    main, dark, trim, glow = "#DCE4F6", "#2A3470", "#8FA4E8", "*7FE0FF"
    armour(a, main, dark, trim, glow, "#3546A8")
    with a.move(at(0, -.05, 5.3)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.55, .45, 0), (.62, -.2, 0), (.2, -.75, -.1), (.6, .4, .9), (.55, -.3, 1), (.18, -.72, .85), (.25, 0, 1.35))])
        a.hull("Black", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.08, -.86, .3), (.6, -.42, .42), (.08, -.86, .6), (.58, -.42, .68), (.3, -.3, .5))])
        for _ in both(a):
            a.hull(glow, [(.12, -.88, .4), (.5, -.6, .5), (.12, -.86, .5), (.48, -.58, .62), (.3, -.5, .5)])
        a.revolve(trim, [(1.12, -.09), (1.3, 0), (1.12, .09), (.8, 0)], 9, at(0, -.35, 1.75, rx=90, rz=0), 1, 180, 180)
    for s in both(a):
        if s > 0:
            arm(a, main, dark, trim, (2.35, -.35, 3.6), (2.3, -1.5, 3.2))
        else:
            arm(a, main, dark, trim, (2.35, -.2, 3.5), (2, -1.3, 2.9))
    with a.move(at(2.3, -1.55, 2.9, rx=8)):  # sword
        a.cyl("Navy", .13, 1.1, at(z=-.6), 6, angle=1)
        a.box(trim, 1.3, .32, .26, at(z=.5), .06, angle=1)
        gem(a, glow, .2, at(z=-.75), 1, 5)
        blade(a, "White", 4.1, .85, .24, at(z=.7))
        rune(a, glow, [(0, -.14, 1.1), (0, -.13, 3.3)], .07)
    with a.move(at(-2.05, -1.55, 3, rx=90)):  # shield: a full moon with a crescent
        a.cyl(dark, 1.45, .2, at(z=0), 12, angle=1)
        a.cyl(trim, 1.3, .18, at(z=.14), 12, angle=1)
        a.revolve(glow, [(1.12, .3), (1.12, .44), (.62, .44), (.62, .3)], 8, None, 1, 220, 70)


@pet(6.2)
def MoonFang(a):
    main, dark, glow = "#B9C4E6", "#3A4580", "*7FD8FF"
    beast(a, main, "White", dark, "White", 1.15, 2.4, 2.8, .82, .4)
    for i, (y, z, k) in enumerate(((-2, 4.4, 1.05), (-1.5, 4.6, 1.2), (-.9, 4.3, 1.1), (-.2, 3.95, .95), (.5, 3.7, .8), (1.1, 3.5, .7))):
        for x in ((0, .5, -.5, .95, -.95) if i < 4 else (0, .4, -.4)):
            blade(a, (dark, "#5A6AB8")[(i + int(abs(x) > .2)) % 2], 1.45 * k * (1 - .22 * abs(x)), .75, .34, at(x * 1.05, y + .1, z - .55 - abs(x) * .75, rx=-58, ry=x * 42))
    limb(a, main, [(0, -1.4, 3.1), (0, -2, 3.7)], [.95, .75], 8)
    with a.move(at(0, -2, 3.95, rx=4)):
        skull(a, main, 1.6, 1.95, 1.2, None, .46, .14, .15)
        jaw(a, dark, 1.3, 1.75, 1.05, None, "White", 3, 16)
        a.ball("Black", .17, at(0, -1.98, -.02, s=(1.3, .8, .9)), 1, angle=1)
        glare(a, glow, .46, -.92, .32, .52, .27, 26, 30)
        for _ in both(a):
            a.hull(main, [(.3, -.1, .5), (.78, -.05, .4), (.62, .3, .45), (.82, .1, 1.75), (.5, -.3, .55)])
            a.hull(glow, [(.42, -.24, .62), (.68, -.18, .55), (.76, 0, 1.35), (.6, -.05, .7)])
            blade(a, "White", .9, .6, .26, at(.72, -.35, -.05, ry=118, rx=-20))
            a.cone("White", .1, .55, at(.34, -1.65, -.38, rx=180), 4, 1)
        a.revolve(glow, [(.42, -.05), (.42, .05), (.26, .05), (.26, -.05)], 7, at(0, -.72, .82, rx=62, rz=0), 1, 210, 165)
    for i, (y, z, k) in enumerate(((2.2, 3, 1), (2.7, 3.35, 1.1), (3.15, 3.9, 1.05), (3.3, 4.6, .9))):
        solid(a, main if i % 2 == 0 else "White", .55 * k, 0, y - .3, z - .1, (1, 1.2, 1), 1)
        for x in (-.28, .28):
            blade(a, dark, 1.35 * k, .55, .3, at(x, y - .15, z, rx=-52 + i * 12, ry=x * 60))
    blade(a, glow, 1.3, .55, .35, at(0, 3.1, 4.8, rx=-6))
    for _ in both(a):
        rune(a, glow, [(1.05, -1.9, 3.1), (1.2, -1.4, 2.75), (1.2, -1, 3)], .08)


@pet(7.4)
def EclipseReaper(a):
    main, dark, glow = "#3B2F78", "#1B1740", "*B58CFF"
    for i in range(9):  # torn ends of the robe
        t = 2 * math.pi * i / 9
        a.hull((main, dark)[i % 2], [(r * math.cos(t + d), r * .85 * math.sin(t + d) + .15, z) for r, d, z in ((1.1, -.36, 2.6), (1.1, .36, 2.6), (1.5, -.34, 1.5), (1.5, .34, 1.5), (1.25, 0, 2), (1.65 + .15 * (i % 3), .1, .15 + .3 * (i % 2)))])
    a.lathe(main, [(1.35, 2), (1.1, 3.1), (1.25, 4.4), (.8, 5.1)], 9, at(0, .1, 0, s=(1.1, .85, 1)), 1)
    a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.5, -.35, 4.6), (1.5, .6, 4.6), (.9, -.8, 4.9), (.8, .75, 5.2), (.6, -.5, 5.35), (1.75, .1, 4.25))])
    a.torus("#C9B3FF", .95, .1, at(0, -.02, 3, s=(1.1, .88, 1)), 9, 4, angle=1)
    gem(a, glow, .3, at(0, -.92, 4.35, rx=90), .5, 6)
    with a.move(at(0, -.25, 5.2, rx=6)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.75, -.5, .1), (.85, .4, 0), (.8, -.65, .9), (.75, .6, .9), (.4, -.85, 1.55), (.35, .5, 1.6), (.06, 1, 1.9), (.5, -.75, -.15))])
        a.hull("Black", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, -.82, .1), (.62, -.78, .75), (.3, -.95, 1.2), (.3, -.75, -.1), (.4, -.4, .5))])
        glare(a, glow, .27, -.98, .56, .4, .26, 22, 10)
    for s in both(a):
        limb(a, main, [(1.35, 0, 4.7), (2, -.4, 3.9), (1.95, -1.3, 3.6)], [.5, .55, .62], 6)
        limb(a, dark, [(1.95, -1.25, 3.6), (1.95, -1.4, 3.58)], [.5, .45], 6)
        for k in range(3):
            horn(a, "#D9D0F5", [(1.75 + .2 * k, -1.35, 3.6), (1.75 + .2 * k, -1.75, 3.65 if s > 0 else 3.4), (1.8 + .18 * k, -1.8, 3.3 if s > 0 else 2.9)], .12)
    with a.move(at(1.95, -1.72, 3.4, ry=9)):  # scythe
        limb(a, "#6A5A9E", [(0, 0, -3.1), (.05, 0, 0), (0, 0, 4.9)], [.12, .13, .13], 6)
        gem(a, glow, .28, at(0, 0, 4.9), 1.5, 5)
        pts = [(-.1, 5), (-1.3, 5.45), (-2.6, 5.25), (-3.7, 4.4), (-4.4, 3.2)]
        low = [(-.1, 4.2), (-1.15, 4.55), (-2.2, 4.4), (-3.2, 3.85), (-4.4, 3.2)]
        for i in range(4):
            q = [pts[i], pts[i + 1], low[i], low[i + 1]]
            a.hull("#CFC6F2", [(x, d, z) for x, z in q for d in (-.07, .07)])
            a.hull(glow, [(x, d, z) for x, z in (low[i], low[i + 1], mix(low[i], pts[i], .28), mix(low[i + 1], pts[i + 1], .28)) for d in (-.11, .11)])
    a.torus(glow, 1.55, .09, at(0, .85, 6, rx=90), 14, 4, angle=1)
    a.cyl("Black", 1.45, .08, at(0, .95, 6, rx=90), 14, angle=1)


@pet(8.2)
def MoonColossus(a):
    main, dark, glow = "#C5CBE2", "#7B84A8", "*8FE6FF"
    golem(a, main, dark, glow, 40, .82, 1.12, .1, 1.15)
    for x, y, z, r, rx, ry in ((-2.75, -.95, 5.3, .34, 62, -20), (2.3, -1, 5.6, .26, 55, 12), (-3.2, -1.15, 3.3, .24, 82, -18), (1.3, -1.35, 3, .26, 85, 10)):  # craters
        a.torus(dark, r, .1, at(x, y, z, rx=rx, ry=ry), 7, 4, angle=1)
        a.cyl(dark + "-", r, .06, at(x, y, z, rx=rx, ry=ry), 7, angle=1)
    for s in both(a):
        cluster(a, "#E9EDFA", at(2.4, .2, 5.7, ry=16), 4, .36, 1.7, 5, glow)
        a.torus("Gold", .98, .16, at(2.85, -.32, 2.3, s=(1, 1, 1)), 8, 4, angle=1)
    with a.move(at(0, -.7, 6.55)):  # crown
        for i, m in a.ring(7, .72):
            with m:
                blade(a, "Gold", .95 if i % 2 == 0 else .65, .42, .16, at(rz=90))
        a.torus("Gold", .72, .1, None, 7, 4, angle=1)
    with a.move(at(0, .2, 3.6, rx=-14, ry=10)):  # its own ring
        a.revolve("#A7B4E8", [(3.95, -.05), (4.55, 0), (3.95, .05)], 20, None, 1)
        a.revolve(glow, [(4.62, -.05), (4.8, 0), (4.62, .05)], 20, None, 1)
        for t in (20, 150, 265):
            a.rock(main, .42, at(rz=t) @ at(4.4, 0, 0), t, 1, .15, (1, 1, .9), False)


@pet(9.2)
def StarLeviathan(a):
    main, belly, dark, glow = "#2F4BB8", "#A9D3FF", "#1B2A6E", "*7DF3FF"
    path = [(0, -1.7, 6.8), (0, -.6, 6.5), (0, .4, 5.6), (0, .8, 4.3), (0, .3, 3), (.1, -.7, 1.9), (1.2, -1.5, 1.25), (2.5, -.7, 1.1), (2.6, .9, 1.05), (1.2, 2, 1), (-.8, 2, .95), (-2.4, 1, .85), (-2.9, -.6, .8), (-2.8, -1.7, 1.4), (-2.9, -2.1, 2.5)]
    rs = [1.05, 1.15, 1.2, 1.2, 1.18, 1.15, 1.1, 1.05, 1, .92, .82, .7, .55, .38, .2]
    limb(a, main, path, rs, 9)
    for i in range(1, 5):
        (x, y, z), (u, v, w) = path[i], path[i + 1]
        for k in (0, .5):
            q = mix(path[i], path[i + 1], k)
            solid(a, belly, rs[i] * .86, q[0] - .05, q[1] - .38, q[2] - .12, (.82, .85, .5), 1)
    for i in range(1, 13):
        q = path[i]
        up = i > 5
        blade(a, glow if i % 2 else "#5C7BEA", 1.5 * rs[i], .8 * rs[i], .22, at(q[0], q[1] + (0 if up else rs[i] * .55), q[2] + rs[i] * (.8 if up else .55), rx=0 if up else (-42 if i < 4 else -60), rz=(i - 6) * 45))
        for t in (-1, 1):
            a.ball(glow, .13, at(q[0] + t * rs[i] * .8, q[1] - .3 * rs[i], q[2] + .5 * rs[i]), 1, angle=1)
    with a.move(at(0, -1.6, 6.8, rx=10, s=1.25)):
        skull(a, main, 1.8, 2, 1.3, None, .72, .1, .1)
        jaw(a, belly, 1.7, 1.9, 1.2, None, "White", 4, 20)
        glare(a, glow, .62, -.95, .28, .54, .3, 22, 34)
        for _ in both(a):
            horn(a, "#DDE8FF", [(.5, -.1, .55), (1, .5, 1.05), (1.15, 1.2, 1.9), (1, 1.5, 2.6)], .26)
            for k in range(3):
                blade(a, "#5C7BEA", 1.6 - .3 * k, .6, .16, at(.75, .1, .1 - .25 * k, ry=74 + 22 * k, rx=-38))
            limb(a, glow, [(.35, -1.8, -.1), (1.1, -2.1, -.2), (1.7, -1.7, -.9), (1.8, -1.5, -1.7)], [.09, .08, .06, .02], 4)
    for _ in both(a):  # fins like wings
        wing(a, dark, ["#5C7BEA", "#4A68DA"], tips=[(4.2, .7, 7.6), (4.6, 1, 5.6), (3.6, 1.3, 4)], wrist=(2.1, .4, 6), root=(.7, .3, 5), low=(.9, 1, 3.6), r=.17)
    with a.move(at(-2.9, -2.1, 2.4)):
        for ry in (-50, 0, 50):
            blade(a, glow if ry == 0 else "#5C7BEA", 1.7, .8, .24, at(ry=ry))
    a.cyl(dark, .02, .02, at(0, 0, 0), 3)


# ================================================================ Mars: rust, lava and fire
@pet(5.4)
def MagmaScorpion(a):
    main, dark, glow = "#7A2E2A", "#33191F", "*FF8A2B"
    for i, (y, r) in enumerate(((-1.1, 1), (-.2, 1.12), (.7, 1.02), (1.5, .8))):
        solid(a, main if i % 2 == 0 else "#91392F", r, 0, y, 1.35, (1.15, .72, .62), 1)
        if i:
            a.torus(glow, r * .86, .1, at(0, y - .43, 1.4, rx=90, s=(1.12, .62, 1)), 8, 4, angle=1)
    glare(a, glow, .36, -1.82, 1.62, .46, .26, 20, 16)
    for _ in both(a):
        for y, fwd in ((-.8, -.7), (-.05, -.1), (.7, .5), (1.35, 1.1)):
            limb(a, dark, [(.9, y, 1.3), (1.9, y + fwd * .5, 2.05), (2.5, y + fwd, 1.1), (2.75, y + fwd * 1.3, 0)], [.25, .22, .17, .05], 5)
        limb(a, main, [(.8, -1.4, 1.35), (2.1, -1.8, 1.9), (2.3, -2.4, 2.7)], [.38, .36, .42], 6)
        with a.move(at(2.25, -2.6, 2.9, rz=-6, rx=-22, s=1.2)):
            solid(a, main, .78, 0, -.1, 0, (.85, 1.1, .8), 1)
            horn(a, dark, [(.35, -.6, .1), (.62, -1.35, .15), (.35, -2.05, .2), (-.12, -2.35, .2)], .36)
            horn(a, dark, [(-.4, -.6, .1), (-.72, -1.15, .1), (-.55, -1.75, .15)], .28)
            rune(a, glow, [(0, -.5, .62), (.1, 0, .66), (0, .4, .55)], .09)
        horn(a, "Cream", [(.2, -1.75, 1.2), (.3, -2.15, 1.05), (.1, -2.35, .95)], .13)
    tail = [(0, 1.9, 1.5), (0, 2.8, 2.1), (0, 3.1, 3.3), (0, 2.6, 4.5), (0, 1.5, 5.1)]
    for i, (p, q) in enumerate(zip(tail, tail[1:])):
        limb(a, main if i % 2 else "#91392F", [mix(p, q, .06), mix(p, q, .94)], [.62 - .06 * i, .54 - .06 * i], 7)
        solid(a, glow, .44 - .04 * i, *q, sub=1)
    solid(a, dark, .72, 0, 1.1, 5.2, (.9, 1.15, .95), 1)
    horn(a, glow, [(0, .55, 5.3), (0, -.3, 5.1), (0, -.75, 4.4)], .34)


@pet(6.6)
def WarMech(a):
    main, dark, trim, glow = "#E0503C", "#39415F", "#C6CEDF", "*5CF0FF"
    for s in both(a):
        a.box(dark, 1.35, 2, .5, at(1.25, -.25, 0), .14, angle=1)
        a.box(trim, .5, .5, .4, at(1.25, -1.15, .1), .1, angle=1)
        limb(a, dark, [(1.25, 0, .45), (1.35, .35, 1.5)], [.36, .34], 6)
        a.cyl(trim, .5, .8, at(.95, .35, 1.55, ry=90), 8, angle=1, bevel=.08)
        a.box(main, 1, 1.05, 1.3, at(1.3, -.12, .55, rx=-8), .14, angle=1)
        limb(a, dark, [(1.3, .35, 1.6), (.9, -.1, 2.6)], [.42, .45], 6)
        a.box(main, .95, .95, .95, at(1.12, -.05, 1.8, rx=22), .12, angle=1)
    a.box(dark, 1.9, 1.3, .7, at(0, 0, 2.4), .14, angle=1)
    a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.9, -.85, 3), (.9, .8, 3), (1.75, -.95, 4.1), (1.75, .9, 4.1), (1.6, -.7, 5), (1.6, .8, 5.1), (.8, -1.35, 4.2), (.7, -1.2, 3.3), (.8, -1, 4.95))])
    a.hull(trim, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, -1.42, 4.6), (.75, -1.42, 3.9), (.4, -1.35, 3.4), (.7, -1.1, 4.75), (.4, -1.1, 3.35))])
    gem(a, glow, .42, at(0, -1.45, 4.1, rx=90), .4, 6)
    with a.move(at(0, -.45, 5.05)):
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, .5, 0), (.7, -.55, 0), (.65, .4, .75), (.55, -.5, .85), (.35, -.95, .15), (.35, -.85, .7))])
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.68, .5, .62), (.68, -.6, .62), (.3, -.98, .72), (.45, .35, 1.1), (.3, -.5, 1.1))])
        a.hull(glow, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -.62, .32), (.05, -1.02, .24), (.62, -.6, .56), (.05, -1, .42), (.3, -.5, .4))])
        blade(a, "Gold", 1.1, .4, .3, at(0, -.5, 1, rx=-22))
    for s in both(a):
        a.hull(main, [(1.7, -1, 4.6), (1.7, 1, 4.6), (3, -.85, 4.5), (3, .85, 4.5), (1.8, -.85, 5.6), (1.8, .85, 5.6), (2.8, -.6, 5.4), (2.8, .6, 5.4)])
        a.box("Gold", .9, 1.95, .14, at(2.35, 0, 4.5), .04, angle=1)
        limb(a, dark, [(2.4, 0, 4.6), (2.65, .05, 3.5)], [.36, .36], 6)
        a.cyl(trim, .46, .9, at(2.2, .05, 3.5, ry=90), 8, angle=1, bevel=.08)
        if s > 0:  # cannon
            limb(a, main, [(2.65, .3, 3.3), (2.65, -1.2, 3)], [.62, .55], 8)
            for t in (0, 120, 240):
                limb(a, trim, [(2.65 + .24 * math.cos(math.radians(t)), -1.1, 3 + .24 * math.sin(math.radians(t))), (2.65 + .24 * math.cos(math.radians(t)), -2.6, 2.75 + .24 * math.sin(math.radians(t)))], [.17, .17], 6)
            limb(a, glow, [(2.65, -1.15, 2.98), (2.65, -1.5, 2.94)], [.5, .5], 8)
        else:  # claw
            limb(a, main, [(2.65, .1, 3.4), (2.7, -.6, 2.2)], [.5, .62], 7)
            for k, (dx, dy) in enumerate(((-.42, -.25), (.42, -.25), (0, .4))):
                horn(a, trim, [(2.7 + dx * .7, -.75 + dy * .5, 2.1), (2.7 + dx * 1.7, -1.05 + dy, 1.5), (2.7 + dx * .7, -1.1 + dy * .4, .9)], .24)
            a.ball(glow, .3, at(2.7, -.85, 1.95), 1, angle=1)
        with a.move(at(1.35, .75, 5.2)):  # rockets on the back
            a.box(dark, 1.15, 1, .9, at(0, 0, .1, rx=8), .12, angle=1)
            for x in (-.27, .27):
                for z in (.32, .72):
                    a.cone("Gold", .19, .42, at(x, -.42, z, rx=98), 6, 1)


@pet(6.8)
def LavaGolem(a):
    golem(a, "#54323A", "#35212B", "*FF7A1F", 71, .9, 1.05, .16, 1.1)
    for x, y, z, k, rx, ry in ((-2.4, .1, 5.7, 1, 0, -14), (2.4, .1, 5.7, 1.1, 0, 14), (-1.1, .5, 5.7, 1.1, -14, -8), (1.1, .5, 5.7, 1.05, -14, 8), (0, .4, 5.9, 1.3, -18, 0)):
        a.lathe("#35212B", [(.75 * k, 0), (.42 * k, .75 * k)], 6, at(x, y, z - .2, rx=rx, ry=ry), 1)
        flame(a, at(x, y, z + .42 * k, rx=rx, ry=ry), .36 * k, 1.35 * k, "*FF7A1F", "*FFD34E")
    for _ in both(a):
        horn(a, "#35212B", [(.6, -.9, 6), (1.05, -1.1, 6.5), (.95, -1.4, 7.1)], .26, tip="*FF7A1F")
        for pts in (((1.9, -1, 5.6), (2.4, -1.12, 5.1), (2.2, -1.05, 4.6)), ((2.5, -1.35, 1.7), (2.95, -1.45, 1.5), (3.35, -1.2, 1.75)), ((1.2, -1.5, 5), (.85, -1.6, 4.6), (1.1, -1.55, 4.2))):
            rune(a, "*FFB52E", pts, .1)
    a.hull("*FFB52E", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.32, -1.78, 5.2), (.28, -1.75, 5.06), (.1, -1.85, 5.12), (.2, -1.6, 5.15))])


@pet(7.2)
def Cerberus(a):
    main, dark, glow = "#5A2430", "#2A141E", "*FF5A2B"
    beast(a, main, "#7C3436", dark, "Cream", 1.42, 2.4, 3, .72, .46)
    solid(a, dark, 1.2, 0, -1.2, 3.6, (1.35, .9, .8))
    for x, y, z, rz, k in ((0, -2.5, 4.55, 0, 1.08), (1.6, -2, 3.95, 34, .92), (-1.6, -2, 3.95, -34, .92)):
        limb(a, main, [(x * .35, -1.2, 3.4), (x * .75, -1.7, z - .15), (x, y + .15, z)], [.9, .78 * k, .66 * k], 7)
        limb(a, "Gold", [mix((x * .75, -1.7, z - .15), (x, y + .15, z), .2), mix((x * .75, -1.7, z - .15), (x, y + .15, z), .55)], [.86 * k, .84 * k], 8)
        with a.move(at(x, y, z + .15, rz=rz, rx=3, s=k)):
            skull(a, main, 1.5, 1.8, 1.15, None, .52, .1, .18)
            jaw(a, dark, 1.3, 1.65, 1.05, None, "White", 3, 20)
            a.hull(glow, [(s * u, v, w) for s in (1, -1) for u, v, w in ((.3, -.45, -.38), (.22, -1.3, -.42), (.2, -.5, -.5))])
            a.ball("Black", .16, at(0, -1.84, -.02, s=(1.3, .8, .9)), 1, angle=1)
            glare(a, glow, .45, -.88, .32, .5, .28, 26, 28)
            for _ in both(a):
                a.hull(dark, [(.25, 0, .5), (.7, .05, .4), (.55, .35, .4), (.72, .3, 1.45)])
                a.cone("White", .1, .5, at(.36, -1.5, -.36, rx=180), 4, 1)
    for i, (y, z, k) in enumerate(((-.9, 4.35, 1), (-.2, 4.2, .95), (.5, 3.9, .85), (1.1, 3.65, .7))):
        flame(a, at(0, y, z - .1, rx=-26), .34 * k, 1.35 * k, glow, "*FFC53D")
    limb(a, main, [(0, 1.6, 3), (0, 2.5, 2.7), (0, 3.1, 3.3), (0, 3.1, 4.1)], [.4, .28, .22, .18], 6)
    flame(a, at(0, 3.1, 4), .42, 1.5, glow, "*FFC53D")
    for _ in both(a):
        rune(a, glow, [(1.42, -1.7, 3.2), (1.62, -1.2, 2.8), (1.5, -1.45, 2.4), (1.6, -1.1, 2)], .1)
        rune(a, glow, [(1.05, 1, 3.1), (1.22, 1.35, 2.7), (1.18, 1.05, 2.4)], .1)


@pet(8.4)
def Ifrit(a):
    main, dark, glow = "#C4362B", "#4A1822", "*FF9A2B"
    for i in range(3):  # a whirl of fire instead of legs
        limb(a, (glow, "*FF6A1F", "*FFD34E")[i], [((1.15 - .2 * k) * math.cos(i * 2.1 + k * 1.1), .1 + (.95 - .17 * k) * math.sin(i * 2.1 + k * 1.1), 3 - .72 * k) for k in range(5)], [.75, .7, .55, .36, .05], 6)
    a.lathe("*FF6A1F", [(.05, 0), (.75, 1.4), (1.1, 2.9), (.9, 3.3)], 8, at(0, .1, 0), 1)
    limb(a, main, [(0, .1, 2.9), (0, 0, 3.7), (0, -.05, 4.6)], [.95, 1.05, 1.35], 8)
    a.torus("Gold", 1.02, .17, at(0, .08, 3.05), 9, 4, angle=1)
    a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, -.7, 4), (1.75, -.65, 5), (1.8, .6, 5), (1.2, -.5, 5.7), (1.1, .6, 5.75), (.25, -1.1, 4.7), (.25, -1, 5.3))])
    for _ in both(a):
        a.hull(main + "+", [(.08, -1.12, 4.55), (.95, -1.02, 4.45), (1.45, -.85, 5), (.12, -1.12, 5.25), (1.1, -.82, 5.4), (.6, -.6, 4.9)])
        rune(a, glow, [(.2, -1.02, 4.25), (.55, -.98, 4.1), (.3, -1, 3.8), (.5, -.95, 3.5)], .08)
    gem(a, "*FFD34E", .32, at(0, -1.2, 5, rx=90), .5, 6)
    with a.move(at(0, -.35, 5.9)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, .5, 0), (.65, -.3, .25), (.3, -.8, -.15), (.6, .4, .95), (.55, -.45, 1.05), (.25, -.82, .6), (.18, -.75, -.4))])
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.1, -.95, .68), (.65, -.58, .95), (.6, -.4, 1.1), (.12, -.7, .98))])
        glare(a, "*FFE27A", .32, -.8, .48, .42, .24, 20, 24)
        a.hull(glow, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.3, -.82, .02), (.12, -.88, -.1), (.26, -.72, -.18), (.2, -.6, 0))])
        for _ in both(a):
            horn(a, dark, [(.5, -.2, .9), (1.25, -.2, 1.1), (1.6, -.5, 1.8), (1.35, -.8, 2.5)], .32, tip=glow)
        for i, (x, y, k) in enumerate(((0, .1, 1.25), (.32, .3, 1), (-.32, .3, 1), (0, .55, 1.05))):
            flame(a, at(x, y, .85, rx=-16, ry=x * 40), .36 * k, 1.5 * k, "*FF6A1F", "*FFD34E")
    for s in both(a):
        limb(a, main, [(1.6, 0, 5.2), (2.55, -.1, 4.5), (2.75, -.9, 3.7 if s < 0 else 4.9)], [.62, .55, .46], 7)
        limb(a, "Gold", [mix((2.55, -.1, 4.5), (2.75, -.9, 3.7 if s < 0 else 4.9), k) for k in (.45, .95)], [.62, .58], 7)
        hand = (2.78, -1.1, 3.4 if s < 0 else 5.2)
        solid(a, main, .48, *hand, sub=1)
        for k in range(3):
            horn(a, dark, [(hand[0] - .25 + .25 * k, hand[1] - .25, hand[2]), (hand[0] - .32 + .32 * k, hand[1] - .7, hand[2] + (.3 if s > 0 else -.1)), (hand[0] - .25 + .25 * k, hand[1] - .75, hand[2] + (.7 if s > 0 else -.5))], .15)
        if s > 0:
            solid(a, "*FFD34E", .52, hand[0], hand[1] - .15, hand[2] + 1, sub=1)
            flame(a, at(hand[0], hand[1] - .15, hand[2] + .9), .72, 1.9, "*FF6A1F", None)
        flame(a, at(1.75, .15, 5.45, ry=24), .5, 1.7, glow, "*FFD34E")


@pet(9.4)
def SolarPhoenix(a):
    main, gold, glow = "#E8452C", "#FFB92E", "*FFC23D"
    solid(a, main, 1.35, 0, .1, 4, (1, 1.05, 1.3))
    limb(a, main, [(0, -.1, 4.6), (0, -.55, 5.6), (0, -.6, 6.5)], [1.05, .72, .6], 8)
    for i, (z, r) in enumerate(((3.3, 1.05), (4, 1.2), (4.7, 1.05), (5.4, .85))):
        for k in range(5):
            t = math.radians(-90 + (k - 2) * 32)
            blade(a, (gold, "#FF7A2B")[(i + k) % 2], 1, .58, .2, at(r * math.cos(t) * .9, -.15 + r * math.sin(t) * .95, z + .25, rz=(k - 2) * 32) @ at(rx=192))
    with a.move(at(0, -.65, 6.7)):
        solid(a, main, .82, 0, 0, 0, (.92, 1.1, .92))
        a.hull(gold, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.32, -.7, .2), (.34, -.7, -.3), (.07, -1.7, .02), (.05, -1.95, -.5), (.2, -.75, .36))])
        glare(a, glow, .5, -.68, .22, .44, .25, 26, 40)
        for i, (rx, k) in enumerate(((10, 1.1), (-14, 1.5), (-40, 1.6), (-66, 1.3))):
            blade(a, glow if i % 2 else "*FF7A1F", 1.7 * k, .42, .22, at(0, .05 + .14 * i, .55, rx=rx - 14))
        for _ in both(a):
            blade(a, "*FF7A1F", 1.5, .36, .2, at(.35, .2, .5, rx=-42, ry=24))
    for _ in both(a):
        with a.move(at(.85, .1, 4.9, rx=-8)):
            limb(a, main, [(0, 0, -.2), (1.3, .05, 1), (2.2, .1, 2.6)], [.5, .44, .25], 6)
            plumes(a, [glow, "*FF7A1F"], at(2.05, .22, 2.3), 6, 3.2, .7, (8, 108), .72)
            plumes(a, [main, "#FF7A2B"], at(1.3, .08, 1.3), 7, 2.7, .74, (18, 136), .8, .24)
            plumes(a, [gold], at(.8, -.05, .7), 6, 1.6, .56, (26, 140), .85, .3)
        limb(a, gold, [(.55, .1, 2.8), (.6, -.05, 1.5), (.6, .1, .35)], [.55, .28, .2], 6)
        for rz in (-26, 0, 26, 180):
            horn(a, gold, [(.6, .05, .35), (.6 + .75 * math.sin(math.radians(rz)), .05 - .75 * math.cos(math.radians(rz)), .3), (.6 + math.sin(math.radians(rz)), .05 - math.cos(math.radians(rz)), 0)], .15)
        for rz, rx, k in ((22, 126, 1), (48, 118, .85)):
            blade(a, "*FF7A1F", 3.3 * k, .65, .2, at(.25, 1, 3.4, rz=rz) @ at(rx=-rx))
            gem(a, glow, .26, at(.25, 1, 3.4, rz=rz) @ at(rx=-rx) @ at(z=3 * k), 1.5, 5)
    blade(a, glow, 3.9, .75, .24, at(0, 1.1, 3.4, rx=-134))


# ================================================================ Crystal: violet stone and sharp edges
@pet(5.8)
def CrystalMantis(a):
    main, dark, glow = "#B04FE0", "#4B2AA8", "*7DF6FF"
    limb(a, main, [(0, 2.4, 1.5), (0, 1.2, 1.9), (0, .1, 2.2)], [.35, .95, .6], 7)
    limb(a, dark, [(0, .2, 2.2), (0, -.4, 3.1), (0, -.8, 4.3)], [.5, .42, .5], 6)
    for i in range(4):
        blade(a, "GlassViolet" if i % 2 else glow, 1.5 - .2 * i, .55, .4, at(0, .4 + .55 * i, 2.5 - .12 * i, rx=-38))
    for _ in both(a):
        for y, out, k in ((-.1, -.8, 1), (.6, .5, 1), (1.4, 1.7, .95)):
            limb(a, dark, [(.4, y, 2), (1.6 * k, (y + out) * .7, 3.1), (2.5 * k, out, 1.4), (2.9 * k, out * 1.3, 0)], [.24, .22, .16, .05], 5)
        a.hull("GlassViolet", [(.25, .3, 2.9), (.3, .35, 2.75), (1.4, 2.4, 3), (1.35, 2.5, 2.85), (.4, 3, 2.3), (.4, 2.8, 2.2), (1.2, 1.2, 3.1)])
        limb(a, main, [(.4, -.75, 3.9), (1.3, -1.2, 4.9), (1.5, -2.1, 4)], [.32, .3, .36], 6)
        a.hull(glow, [(1.5 + d, y, z) for d in (-.09, .09) for y, z in ((-2, 4.4), (-2.6, 3.6), (-2.75, 2.3), (-2.3, 1.2), (-2.05, 2.6), (-1.85, 3.7))])
        a.hull(main, [(1.5 + d, y, z) for d in (-.2, .2) for y, z in ((-1.95, 4.5), (-2.2, 4), (-2.05, 2.6), (-1.7, 3.6))])
        for k in range(3):
            a.cone(dark, .11, .42, at(1.5, -2.35 - .14 * k, 3.7 - .55 * k, rx=70), 4, 1)
    with a.move(at(0, -.95, 4.6)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.95, .15, .75), (.9, -.2, .45), (.2, -.75, -.35), (.3, .2, .1), (.35, -.4, .85), (.15, -.5, -.5))])
        for _ in both(a):
            a.ball("Black", .4, at(.72, -.18, .55, rz=30, s=(.7, 1, 1.15)), 1, angle=1)
            a.hull(glow, [(.6, -.62, .3), (1.02, -.38, .62), (.75, -.6, .85), (.95, -.45, .35), (.8, -.25, .6)])
            horn(a, dark, [(.3, -.3, .8), (.55, -.6, 1.6), (.95, -.4, 2.2)], .1)
            horn(a, dark, [(.15, -.65, -.35), (.3, -.95, -.6), (.05, -1.1, -.75)], .12)
        gem(a, glow, .2, at(0, -.5, .72, rx=60), 1.2, 5)


@pet(6.6)
def PrismSpirit(a):
    main, dark, glow = "#8D5BFF", "#4B2AA8", "*FF8CF2"
    with a.move(at(0, 0, 4)):
        gem(a, main, 1.25, None, 1.75, 6)
        for t in range(6):
            with a.move(at(rz=60 * t)):
                a.hull("#B493FF", [(1.12, -.34, .16), (1.12, .34, .16), (1.12, -.34, -.16), (1.12, .34, -.16), (.62, -.2, 1.22), (.62, .2, 1.22), (1, 0, .1)])
        a.hull("Black", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.85, -.78, .42), (.12, -1.12, .28), (.75, -.72, .95), (.2, -.85, .95), (.5, -.5, .6), (.3, -1.05, -.35))])
        glare(a, glow, .42, -1.14, .52, .52, .32, 20, 24)
        a.hull(glow, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.32, -1.12, .02), (.2, -1.18, -.18), (.08, -1.2, -.05), (.2, -.9, -.1))])
    for i, m in a.ring(5, .7, 18, 5.55):  # crown
        with m:
            a.crystal(glow if i % 2 else "#B493FF", .28, 1.4, at(ry=22), 5)
    for s in both(a):  # hands of crystals
        with a.move(at(2.35, -.7, 3.5 if s > 0 else 4.3, ry=-18 if s > 0 else 24)):
            gem(a, main, .62, None, 1.35, 5)
            for k in range(3):
                gem(a, "#B493FF", .19, at(-.38 + .38 * k, -.42, -1.05 - (.14 if k == 1 else 0), rx=-14), 2.4, 4)
            a.torus(glow, .74, .09, at(z=.12), 8, 4, angle=1)
    with a.move(at(0, 0, 3.9, rx=16, ry=-10)):
        a.torus(glow, 2.05, .09, None, 18, 4, angle=1)
        for i, m in a.ring(6, 2.05, 20):
            with m:
                gem(a, "#D9C6FF" if i % 2 else main, .24, None, 1.7, 5)
    for i, (r, z) in enumerate(((.62, 1.55), (.42, .85), (.24, .3))):
        gem(a, ("#B493FF", main, glow)[i], r, at(0, .05, z), .95, 6)


@pet(6.2)
def CrystalRhino(a):
    main, dark, glow = "#6A4FB8", "#372A78", "*FF7BEA"
    beast(a, main, "#8D74D6", dark, "#D9C6FF", 1.5, 2.4, 2.6, .92, .54)
    for y, z, k, seed in ((-1.4, 3.75, 1, 3), (-.3, 3.85, 1.15, 5), (.9, 3.45, .95, 8)):
        cluster(a, "#B77BFF", at(0, y, z, rx=-12), 5, .36 * k, 1.9 * k, seed, glow)
    for _ in both(a):
        for y, z, k in ((-1.2, 3.1, 1), (.1, 3.1, .9), (1.2, 2.9, .85)):
            a.hull(dark, [(x * k + .55, y + d, z + h) for x, d, h in ((.3, -.6, .5), (.3, .6, .5), (1.05, -.55, -.1), (1.05, .55, -.1), (1.1, -.35, -.75), (1.1, .35, -.75), (.7, 0, .45))])
            gem(a, glow, .2, at(1.55 * k + .1, y, z + .1, ry=60), 1.2, 5)
    with a.move(at(0, -2.35, 2.75, rx=10)):
        skull(a, main, 1.85, 2.1, 1.4, None, .66, .12, .1)
        jaw(a, dark, 1.5, 1.8, 1.2, None, "White", 0, 5)
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.7, -.2, .75), (.55, -.9, .72), (.42, -1.75, .3), (.3, -1.95, .1), (.5, -.3, 1), (.35, -1.6, .5))])
        glare(a, glow, .66, -.88, .32, .5, .28, 22, 40)
        horn(a, "#D9C6FF", [(0, -1.6, .3), (0, -2.1, 1.1), (0, -2.1, 2.1), (0, -1.8, 3)], .5, 6, glow)
        horn(a, "#D9C6FF", [(0, -.95, .7), (0, -1.15, 1.3), (0, -1, 1.9)], .3, 5, glow)
        for _ in both(a):
            blade(a, main, .8, .45, .3, at(.65, 0, .6, ry=32, rx=-12))
    limb(a, main, [(0, 1.7, 2.8), (0, 2.5, 2.4), (0, 2.8, 1.6)], [.3, .18, .12], 5)
    gem(a, glow, .3, at(0, 2.85, 1.3), 1.5, 5)


@pet(7.4)
def AmethystKnight(a):
    main, dark, trim, glow = "#8A4FE0", "#2E1F66", "#E3C6FF", "*FF86F0"
    armour(a, main, dark, trim, glow, "#4B2AA8", 1.08)
    for _ in both(a):
        cluster(a, "#C08BFF", at(1.95, .1, 5.45, ry=30), 4, .34, 1.7, 7, glow)
        blade(a, "#C08BFF", 1.1, .5, .35, at(.68, -.65, 1.6, rx=24))
    with a.move(at(0, -.05, 5.3)):
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, .4, 0), (.6, -.2, 0), (.2, -.7, -.15), (.55, .35, .9), (.5, -.3, 1), (.2, 0, 1.25))])
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.66, -.1, .1), (.7, 0, 1), (.08, -.92, .75), (.35, -.75, 1.1), (.5, -.5, .72), (.2, -.2, 1.35))])
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -.25, .3), (.3, -.75, .3), (.12, -.85, -.35), (.5, -.35, -.2), (.3, -.4, .1))])
        glare(a, glow, .31, -.68, .5, .44, .22, 18, 32)
        for i, (x, k) in enumerate(((0, 1.5), (.36, 1.15), (-.36, 1.15), (.62, .8), (-.62, .8))):
            a.crystal(glow if i == 0 else "#C08BFF", .24, k * 1.15, at(x, .05, 1.05 - abs(x) * .35, ry=x * 46), 5)
    for s in both(a):
        if s > 0:
            arm(a, main, dark, trim, (2.5, -.35, 3.6), (2.5, -1.5, 3.1), (2, 0, 4.7), .38)
        else:
            arm(a, main, dark, trim, (2.55, -.2, 3.5), (2.35, -1.2, 2.9), (2, 0, 4.7), .38)
            gem(a, glow, .5, at(2.35, -1.45, 3.6), 1.6, 6)
            a.torus(trim, .75, .07, at(2.35, -1.45, 3.6, rx=20), 10, 4, angle=1)
    with a.move(at(2.5, -1.75, 2.7, ry=12, rx=6)):  # a huge sword of crystal
        a.cyl(dark, .15, 1.9, at(z=-.9), 6, angle=1)
        gem(a, glow, .28, at(z=-1.05), 1.1, 5)
        a.hull(trim, [(x, d, z) for x, z in ((-1.25, 1.35), (-.35, .85), (.35, .85), (1.25, 1.35), (.4, 1.3), (-.4, 1.3)) for d in (-.2, .2)])
        a.hull("#C08BFF", [(x, d, z) for x, z in ((-.5, 1.3), (.5, 1.3), (-.72, 3.6), (.72, 3.9), (0, 5.4)) for d in (-.05, .05)] + [(0, d, z) for z in (1.4, 3.8) for d in (-.26, .26)])
        a.hull(glow, [(x, d, z) for x, z in ((-.13, 1.5), (.13, 1.5), (-.16, 3.6), (.16, 3.6), (0, 4.5)) for d in (-.3, .3)])


@pet(8.2)
def CrystalHydra(a):
    main, belly, dark, glow = "#3E57D6", "#A9C6FF", "#25327F", "*FF7BEA"
    beast(a, main, belly, dark, "#D9C6FF", 1.6, 2.3, 2.4, .9, .56)
    necks = (((0, -1.3, 3), (0, -1.2, 4.6), (0, -.9, 6), (0, -1.6, 7.1)), ((.7, -1.3, 2.9), (1.9, -1.3, 3.9), (2.3, -1.1, 5), (2.3, -1.9, 5.8)), ((-.7, -1.3, 2.9), (-1.9, -1.3, 3.9), (-2.3, -1.1, 5), (-2.3, -1.9, 5.8)))
    for i, path in enumerate(necks):
        limb(a, main, path, [.95, .62, .5, .48], 8)
        limb(a, belly, [(x, y - .22, z - .1) for x, y, z in path], [.8, .46, .36, .3], 6)
        for j in range(5):
            q = mix(path[j // 2], path[j // 2 + 1], .3 + .5 * (j % 2))
            a.crystal(glow if j % 2 else "#B77BFF", .2, 1, at(q[0], q[1] + .42, q[2] + .1, rx=-58), 5)
        x, y, z = path[-1]
        with a.move(at(x, y, z + .05, rz=(0, 20, -20)[i], rx=6, s=1.15 if i == 0 else .98)):
            skull(a, main, 1.4, 1.85, 1.1, None, .56, .1, .22)
            jaw(a, dark, 1.25, 1.65, 1, None, "White", 3, 22)
            glare(a, glow, .45, -.9, .32, .52, .29, 24, 30)
            for _ in both(a):
                a.crystal("#D9C6FF", .2, 1.35, at(.42, -.05, .45, rx=-46, ry=14), 5)
                a.crystal("#B77BFF", .15, .85, at(.6, -.05, .15, rx=-50, ry=48), 5)
                a.cone("White", .09, .45, at(.32, -1.55, -.36, rx=180), 4, 1)
    for y, z, k, seed in ((-.2, 3.6, 1, 4), (.9, 3.4, .85, 9)):
        cluster(a, "#B77BFF", at(0, y, z, rx=-16), 5, .34 * k, 1.8 * k, seed, glow)
    limb(a, main, [(0, 1.5, 2.4), (0, 2.6, 1.7), (.3, 3.5, 1.3), (.7, 4.2, 1.7)], [1, .62, .36, .14], 7)
    cluster(a, glow, at(.75, 4.25, 1.7, ry=20), 4, .24, 1.2, 2, "#B77BFF")


@pet(9.6)
def CrystalDragon(a):
    dragon(a, "#8A3FE6", "#E9B8FF", "#4B2AA8", "*7DF6FF", ["GlassViolet", "#C08BFF"], "#D9A8FF",
           [([(.45, .1, .5), (.95, .7, 1.2), (.9, 1.1, 2.3)], .3), ([(.62, 0, .3), (1.3, .5, .3), (1.6, .9, .7)], .2)],
           neck=[(0, -1.2, 3), (0, -1.9, 4.1), (0, -1.8, 5.4), (0, -2.3, 6.4)],
           wings=dict(root=(.6, -.2, 3.7), wrist=(2.5, .3, 7), low=(.8, 1.3, 3.1), tips=[(3.8, .8, 9.6), (5, 1.3, 7.6), (4.9, 1.7, 5.2), (3.6, 2, 3.8)], r=.2, claw="*7DF6FF"))
    for x, y, z, k, seed in ((1.1, -1.1, 3.6, .8, 3), (-1.1, -1.1, 3.6, .8, 3), (0, .3, 3.7, 1, 6)):
        cluster(a, "#D9A8FF", at(x, y, z, ry=x * 30, rx=-14), 4, .28 * k, 1.5 * k, seed, "*7DF6FF")
    cluster(a, "*7DF6FF", at(.4, 4.4, 2.3), 5, .26, 1.3, 1, "#D9A8FF")


# ================================================================ Ice: frost, fur and steel
@pet(5.6)
def IceFang(a):
    main, dark, glow = "#DDF1FF", "#3F6FB8", "*6FE9FF"
    beast(a, main, "White", dark, "White", 1.3, 2.4, 2.5, .84, .48)
    solid(a, "#A9D4F5", 1.2, 0, -1.2, 3.1, (1.18, 1, .85))
    for i, (y, z, k) in enumerate(((-1.8, 3.8, .9), (-1.1, 4, 1.1), (-.3, 3.75, 1), (.5, 3.45, .9), (1.2, 3.2, .75))):
        for x in (0, .55, -.55):
            a.crystal("Ice" if x else glow, .22 * k, (1.3 if x == 0 else .95) * k, at(x, y, z - .35 - abs(x) * .4, rx=-34, ry=x * 50), 5)
    for _ in both(a):
        for y, z, l in ((-.5, 2.95, .8), (.05, 2.9, .7), (.95, 2.6, .8), (1.4, 2.5, .6)):  # stripes
            a.hull(dark, [(1.02 + dx, y + dy, z + dz) for dx, dy, dz in ((0, -.13, .35), (0, .13, .35), (.12, -.1, 0), (.12, .1, 0), (.02, 0, -l), (-.3, 0, 0))])
    with a.move(at(0, -2.2, 3.35, rx=4, s=1.1)):
        skull(a, main, 1.75, 1.6, 1.25, None, .6, .12, .12)
        jaw(a, "#A9D4F5", 1.45, 1.4, 1.1, None, "White", 2, 24)
        a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.2, -1.62, .02), (.06, -1.6, -.18), (.16, -1.45, .1))])
        glare(a, glow, .52, -.92, .34, .62, .36, 24, 36, "#1F3E7E")
        for _ in both(a):
            horn(a, "White", [(.36, -1.35, -.25), (.4, -1.5, -1), (.36, -1.35, -1.75)], .2, 5)
            a.hull(main, [(.4, 0, .5), (.88, 0, .3), (.7, .3, .4), (.92, .05, 1.05), (.7, -.2, .5)])
            for k in range(3):
                a.crystal("Ice", .17, .95 - .15 * k, at(.78, -.15, .1 - .28 * k, ry=100 + 16 * k, rx=-24), 5)
    limb(a, main, [(0, 1.7, 2.6), (0, 2.6, 2.4), (0, 3.2, 2.9), (0, 3.3, 3.7)], [.34, .24, .22, .24], 6)
    cluster(a, glow, at(0, 3.3, 3.6), 4, .22, 1, 3, "Ice")


@pet(6.4)
def IceGolem(a):
    golem(a, "#A8DDF7", "#4E8FD0", "*E9FBFF", 90, .85, 1.05, .1, 1.05)
    for _ in both(a):
        cluster(a, "Ice", at(2.4, .15, 5.6, ry=20), 5, .42, 2.1, 11, "#6CB9F2")
        for k in range(3):
            a.crystal("Ice", .24, .95, at(3.55, -.2, 3.5 - .5 * k, ry=74 + 12 * k), 5)
        for k in range(3):
            a.cone("White", .13, .6, at(1.8 + .4 * k, -.75, 4.25, rx=180), 5, 1)
    cluster(a, "Ice", at(0, .7, 5.7, rx=-22), 5, .4, 1.9, 4, "#6CB9F2")
    a.ball("Snow", 1.2, at(0, -.75, 6.2, s=(.8, .85, .35)), 1, angle=1)
    for x in (-.3, 0, .3):
        a.cone("White", .1, .55 if x else .8, at(x, -1.6, 5.2, rx=180), 5, 1)


@pet(7)
def YetiChief(a):
    fur, skin, dark, glow = "#F3F8FF", "#5B8FD6", "#6B4630", "*7DEBFF"
    for s in both(a):
        solid(a, skin, .85, .95, -.35, .4, (1, 1.35, .55), 1)
        claws(a, "Black", .95, -1.35, .25, 3, .36, .13, .4)
        limb(a, fur, [(.95, 0, .5), (.95, 0, 1.6), (.7, .1, 2.5)], [.62, .82, .95], 7)
    solid(a, fur, 1.95, 0, .1, 4, (1.12, .92, 1.05))
    solid(a, skin, 1.35, 0, -.75, 3.9, (1, .8, 1.05))
    a.torus(dark, 1.55, .2, at(z=2.65, s=(1.08, .9, 1)), 9, 4, angle=1)
    gem(a, "Gold", .42, at(0, -1.5, 2.65, rx=90), .5, 6)
    for i in range(12):  # shaggy edges
        t = 2 * math.pi * i / 12
        blade(a, (fur, "#D3E4F8")[i % 2], 1.2, .8, .3, at(1.75 * math.cos(t), .1 + 1.35 * math.sin(t), 3.4, rz=math.degrees(t) + 90) @ at(rx=172))
        blade(a, (fur, "#D3E4F8")[i % 2], 1.1, .9, .3, at(1.75 * math.cos(t), .1 + 1.4 * math.sin(t), 5.3, rz=math.degrees(t) + 90) @ at(rx=155))
    for s in both(a):
        solid(a, fur, 1.05, 2, .1, 5, (1, .95, .95))
        hand = (3.05, -.95, 2.6) if s < 0 else (3, -1.2, 3.7)
        limb(a, fur, [(2.2, .05, 4.8), (2.95, 0, 3.8), mix((2.95, 0, 3.8), hand, .85)], [.8, .78, .7], 7)
        solid(a, skin, .62, *hand, sub=1)
        for k in range(4):
            blade(a, "#D3E4F8", .9, .6, .25, at(2.95 + .55 * math.cos(k * 1.57), .55 * math.sin(k * 1.57), 3.9, rz=k * 90 + 90) @ at(rx=165))
    with a.move(at(3, -1.35, 3.7, rx=14)):  # club of ice
        limb(a, dark, [(0, 0, -1), (0, 0, 1.6)], [.17, .24], 6)
        a.rock("#6CB9F2", .95, at(0, 0, 2.2), 4, 1, .1, (1, 1, 1.15), False)
        for t in range(0, 360, 60):
            a.crystal("Ice", .24, 1, at(0, 0, 2.2 + (.25 if t % 120 else -.2), rz=t) @ at(.55, 0, 0, ry=82), 5)
        a.crystal(glow, .3, 1.1, at(0, 0, 2.9), 5)
    with a.move(at(0, -.75, 5.6)):
        solid(a, fur, 1.12, 0, .1, .2, (1.05, .95, 1.02))
        a.hull(skin, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.65, -.75, .45), (.3, -1.02, .5), (.6, -.8, -.2), (.35, -1.05, -.45), (.25, -.7, -.6))])
        a.hull(fur, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.08, -1.12, .5), (.85, -.8, .72), (.8, -.6, .98), (.12, -.95, .85))])
        glare(a, glow, .34, -.98, .28, .42, .26, 18, 24)
        a.hull("Black", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.38, -1.06, -.12), (.32, -1.08, -.36), (.2, -.8, -.25))])
        for _ in both(a):
            a.cone("White", .11, .48, at(.27, -1.12, -.42), 4, 1)
            horn(a, "#8A5A3C", [(.75, .1, .65), (1.5, .05, .8), (1.95, -.3, 1.4), (1.75, -.65, 2.1)], .34, 6, "Cream")
            blade(a, fur, .9, .5, .25, at(.55, -.55, -.35, rx=196, ry=10))


@pet(7.6)
def WarMammoth(a):
    main, dark, glow = "#5E6FA8", "#2E3A66", "*7DEBFF"
    beast(a, main, "#7C8EC8", dark, "Light", 1.75, 2.3, 3.4, .84, .66)
    for i in range(16):  # long fur
        t = 2 * math.pi * i / 16
        blade(a, (main, "#4B5A92")[i % 2], 1.7, .95, .3, at(1.55 * math.cos(t), .1 + 2.1 * math.sin(t), 2.9, rz=math.degrees(t) + 90) @ at(rx=176))
    solid(a, dark, 1.3, 0, -.9, 4.9, (1.1, 1.1, .8))
    a.hull("#3C5BC8", [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.5, -.6, 4.4), (1.5, 1.3, 4), (1.82, -.6, 3.2), (1.75, 1.3, 2.9), (.5, -.6, 5.05), (.5, 1.3, 4.65))])
    a.hull("Gold", [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.6, .2, 4.4), (1.6, .6, 4.3), (1.9, .2, 3), (1.88, .6, 2.95), (.5, .2, 5.12), (.5, .6, 5))])
    with a.move(at(0, -2.3, 4.2)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((1, .5, .2), (1.1, -.3, -.2), (.95, -.2, 1.1), (.6, -.95, .8), (.62, -1.05, -.2), (.4, -.4, 1.75), (.7, -.4, -.95))])
        a.hull("Light", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.62, -1.02, .95), (.3, -1.2, .35), (.72, -.4, 1.45), (.28, -.55, 1.85), (.2, -1.12, .05), (.6, -.85, 1.2))])
        gem(a, glow, .26, at(0, -1.2, .75, rx=72), .8, 6)
        glare(a, glow, .72, -.92, .28, .5, .3, 20, 38)
        limb(a, main, [(0, -.85, -.1), (0, -1.45, -.9), (0, -1.6, -2), (0, -1.55, -2.9), (0, -2.1, -3.25), (0, -2.55, -2.8)], [.62, .5, .4, .32, .27, .2], 7)
        for k in range(4):
            a.torus(dark, .5 - .05 * k, .06, at(0, -1.42 - .06 * k, -.75 - .55 * k, rx=-14 + 8 * k), 7, 4, angle=1)
        for _ in both(a):
            limb(a, "White", [(.62, -.85, -.55), (1.05, -1.7, -1.5), (1.25, -2.9, -1.7)], [.32, .3, .24], 7)
            horn(a, "White", [(1.25, -2.9, -1.7), (1.05, -3.8, -1), (.65, -4.1, .1)], .24, 7, glow)
            limb(a, "Gold", [(.98, -1.55, -1.35), (1.1, -1.95, -1.6)], [.38, .36], 7)
            a.hull("#4B5A92", [(.95, .1, .9), (1, 0, -.4), (1.95, .55, .95), (2.15, .5, -.1), (1.65, .35, -1.05), (1.4, .1, .2), (1.5, .6, .2)])
        for i, k in enumerate((1.2, .95, .7)):
            blade(a, dark, k, .6, .4, at(0, -.35 + .4 * i, 1.6, rx=-24))
    for x, k in ((0, 1.25), (.75, .95), (-.75, .95)):
        cluster(a, "Ice", at(x, .1, 5, ry=x * 34), 4, .32 * k, 1.8 * k, 6, glow)


@pet(8.4)
def FrostKing(a):
    main, dark, trim, glow = "#4C82D8", "#1F2F66", "#DDF1FF", "*7DF3FF"
    armour(a, main, dark, trim, glow, "#DDF1FF", 1.18)
    for i in range(11):  # fur collar
        t = math.radians(-200 + 22 * i)
        blade(a, "White" if i % 2 else "#C9E2F7", 1.05, .75, .35, at(1.25 * math.cos(t), .1 + .9 * math.sin(t), 5.3, rz=math.degrees(t) + 90) @ at(rx=150))
    with a.move(at(0, -.05, 5.35, s=1.1)):
        a.hull("#A9C9EE", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.5, .4, 0), (.56, -.3, .1), (.25, -.72, .1), (.52, .35, .95), (.5, -.4, 1), (.2, -.7, .85))])
        a.hull("#7FA8DC", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.08, -.84, .66), (.55, -.52, .82), (.5, -.4, .98), (.1, -.65, .95))])
        glare(a, glow, .28, -.7, .5, .4, .24, 20, 26, dark)
        for i, (x, k) in enumerate(((0, 1.6), (.24, 1.35), (-.24, 1.35), (.45, 1), (-.45, 1))):  # beard of icicles
            blade(a, "White" if i % 2 else "#DDF1FF", k, .4, .3, at(x, -.68 + abs(x) * .4, .2, rx=186))
        for i, m in a.ring(7, .6, 13, .95):  # crown
            with m:
                a.crystal(glow if i % 2 else "Ice", .22, 1.5 if i % 2 else 1.05, at(ry=14), 5)
        a.torus("Gold", .62, .12, at(z=1), 8, 4, angle=1)
    for s in both(a):
        if s > 0:
            arm(a, main, dark, trim, (2.65, -.25, 3.7), (2.75, -1.45, 3.4), (2.2, 0, 4.8), .42)
        else:
            arm(a, main, dark, trim, (2.75, -.1, 3.5), (2.8, -.7, 2.4), (2.2, 0, 4.8), .42)
        cluster(a, "Ice", at(2.1, .1, 5.55, ry=26), 5, .34, 1.7, 13, glow)
        blade(a, "Ice", 1.2, .5, .35, at(.68, -.65, 1.6, rx=22))
    with a.move(at(2.75, -1.6, 3.1, rx=6)):  # war hammer
        limb(a, "#2E3A66", [(0, 0, -2.9), (0, 0, 3)], [.15, .15], 6)
        a.box(trim, 2.3, 1.25, 1.25, at(0, 0, 2.6), .22, angle=1)
        a.box(main, 1.1, 1.4, 1.4, at(0, 0, 2.52), .15, angle=1)
        for x in (1.05, -1.05):
            gem(a, glow, .42, at(x, 0, 3.22, ry=90), .7, 6)
        a.crystal(glow, .32, 1.3, at(0, 0, 3.8), 5)
        gem(a, "Ice", .3, at(0, 0, -2.9), 1.4, 5)


@pet(9.8)
def FrostDragon(a):
    dragon(a, "#CDEBFF", "White", "#4F8FE0", "*4FD8FF", ["#7FC4F7", "#5FAAEE"], "Ice",
           [([(.45, .1, .5), (1, .5, .9), (1.5, .9, 1.7), (1.4, .9, 2.7)], .3), ([(.62, 0, .2), (1.2, .5, 0), (1.5, 1, .2)], .2), ([(.25, .1, .6), (.35, .8, 1.3), (.3, 1.2, 2.1)], .17)],
           neck=[(0, -1.3, 3), (0, -2.1, 3.8), (0, -2.2, 5), (0, -2.8, 5.8)],
           wings=dict(root=(.6, -.2, 3.7), wrist=(2.2, .4, 7.3), low=(.8, 1.3, 3.1), tips=[(3.1, .9, 9.9), (4.6, 1.4, 8.1), (5, 1.8, 5.8), (3.9, 2.1, 4)], r=.21, claw="White"))
    with a.move(at(0, -2.75, 5.5, rx=8, s=1.35)):
        for i, (x, k) in enumerate(((0, 1), (.22, .8), (-.22, .8))):
            blade(a, "Ice", k, .3, .25, at(x, -1.05, -.55, rx=176))
    for x, y, z, k in ((.9, -1.2, 3.8, .9), (-.9, -1.2, 3.8, .9), (0, .2, 3.8, 1.1), (0, 1.1, 3.5, .8)):
        cluster(a, "Ice", at(x, y, z, ry=x * 32, rx=-14), 4, .28 * k, 1.6 * k, 6, "*4FD8FF")
    cluster(a, "*4FD8FF", at(.4, 4.4, 2.3), 5, .26, 1.4, 1, "Ice")


# ================================================================ Golden: old gods and the sun
@pet(5.8)
def GoldCobra(a):
    main, belly, dark, glow = "#F2B02E", "#FFE9A8", "#1F3E9E", "*4FE3FF"
    path = [(0, -.95, 5.6), (0, -.5, 5.1), (0, .1, 4.1), (0, .3, 3), (0, -.2, 2), (.1, -1, 1.2), (1.2, -1.6, .85), (2.3, -.8, .8), (2.4, .7, .8), (1.1, 1.8, .75), (-.8, 1.8, .7), (-2.1, .8, .6), (-2.4, -.6, .5), (-2, -1.6, .35), (-1.2, -2, .2)]
    limb(a, main, path, [.62, .66, .72, .8, .85, .85, .84, .82, .78, .72, .64, .54, .42, .28, .08], 8)
    for i in range(6, 13):
        limb(a, dark, [mix(path[i], path[i + 1], .15), mix(path[i], path[i + 1], .4)], [.86 - .062 * (i - 5), .84 - .062 * (i - 5)], 8)
    a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.3, -.35, 6.1), (1.7, -.05, 5.4), (1.95, .1, 4.2), (1.1, .15, 2.7), (.3, .1, 2.2), (1.3, .5, 4.4), (.4, .35, 5.6))])
    for i in range(6):  # stripes of the hood
        z, w = 5.55 - .52 * i, (1.35, 1.72, 1.86, 1.7, 1.42, 1.1)[i]
        a.hull("Gold" if i % 2 == 0 else main, [(s * x, y, z + dz) for s in (1, -1) for x, y, dz in ((.35, -.5 + .1 * i, .2), (w, -.14 + .06 * i, .2), (.35, -.5 + .1 * i, -.16), (w, -.14 + .06 * i, -.16), (.5, .1, 0))])
    limb(a, belly, [(0, -.75, 5.2), (0, -.35, 4.1), (0, -.2, 3), (0, -.7, 2), (.05, -1.35, 1.3)], [.42, .48, .52, .52, .45], 6)
    gem(a, glow, .34, at(0, -.92, 4.3, rx=90), .5, 6)
    for _ in both(a):
        gem(a, glow, .22, at(1.25, -.3, 4.5, rx=90), .5, 5)
    with a.move(at(0, -.85, 5.75, rx=10, s=1.05)):
        skull(a, main, 1.5, 1.7, 1, None, .6, .06, .12)
        jaw(a, belly, 1.3, 1.5, .95, None, "White", 0, 26)
        glare(a, glow, .48, -.82, .3, .5, .28, 24, 32)
        for _ in both(a):
            horn(a, "White", [(.3, -1.45, -.3), (.3, -1.5, -.75), (.27, -1.3, -1.1)], .11)
        blade(a, "Gold", 1.2, .5, .3, at(0, -.55, .45, rx=-20))
        gem(a, glow, .17, at(0, -.85, .62, rx=70), 1, 5)
        for x in (-.1, .1):
            limb(a, "Red", [(0, -1.3, -.42), (0, -1.9, -.55), (x, -2.3, -.4)], [.06, .05, .02], 4)


@pet(6.8)
def AnubisGuard(a):
    main, dark, trim, glow = "#2B2F55", "#15182E", "#FFC53D", "*4FE3FF"
    armour(a, main, dark, trim, glow, None, .95)
    a.hull("White", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.85, -.75, 2.6), (.85, .6, 2.6), (1.05, -.7, 1.4), (1.1, .55, 1.4))])
    a.hull(trim, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.3, -.95, 2.65), (.38, -.98, 1.1), (.3, -.7, 2.6), (.38, -.75, 1.1))])
    for i in range(3):  # wide collar
        a.torus((trim, "#397BFF", trim)[i], .72 + .24 * i, .13, at(0, -.02, 5.28 - .14 * i, s=(1.15, .95, 1)), 12, 4, angle=1)
    with a.move(at(0, -.1, 5.75, rx=4, s=1.05)):
        for _ in both(a):
            a.hull("#397BFF", [(.2, .5, .7), (.72, .1, .5), (.8, -.15, -.9), (.45, -.45, -1), (.45, .45, -.8), (.55, -.3, .2)])
            for z in (-.2, -.6):
                a.hull(trim, [(.55, -.42, z), (.86, -.12, z), (.55, -.42, z + .16), (.86, -.12, z + .16), (.6, .3, z), (.6, .3, z + .16)])
        skull(a, main, 1.15, 1.95, 1.05, None, .4, .1, .12)
        jaw(a, dark, .9, 1.7, .9, None, "White", 0, 4)
        a.ball("Black", .13, at(0, -1.96, -.02), 1, angle=1)
        glare(a, glow, .33, -.86, .32, .5, .3, 16, 30, "Gold")
        for _ in both(a):
            a.hull(main, [(.12, -.1, .5), (.5, -.05, .45), (.4, .25, .45), (.46, .1, 2), (.32, -.2, .9)])
            a.hull(trim, [(.22, -.22, .65), (.4, -.18, .6), (.44, 0, 1.6), (.3, -.12, .7)])
    for s in both(a):
        if s > 0:
            arm(a, main, dark, trim, (2.25, -.25, 3.5), (2.3, -1.4, 3.3))
        else:
            arm(a, main, dark, trim, (2.2, -.1, 3.4), (2.25, -.6, 2.4))
        limb(a, trim, [(2.02, -.1, 4.45), (2.12, -.16, 4.05)], [.42, .42], 7)
    with a.move(at(2.3, -1.55, 3)):  # staff with the sun
        limb(a, trim, [(0, 0, -3), (0, 0, 3.4)], [.11, .11], 6)
        a.torus(trim, .72, .13, at(0, 0, 4.15, rx=90), 12, 4, angle=1)
        a.cyl(glow, .52, .22, at(0, .11, 4.15, rx=90), 10, angle=1)
        for t in range(0, 360, 45):
            blade(a, trim, .55, .26, .16, at(0, 0, 4.15, ry=t) @ at(z=.8))
        for x in (.32, -.32):
            horn(a, "#397BFF", [(0, 0, 3), (x, 0, 3.2), (x * 1.5, 0, 3.6)], .13)


@pet(7)
def SunLion(a):
    main, dark, glow = "#F5B437", "#A8641F", "*FFF07A"
    beast(a, main, "#FFE29A", dark, "White", 1.35, 2.4, 2.8, .8, .48)
    with a.move(at(0, -1.95, 4.1)):
        for ring, (n, r, k, y, mat) in enumerate(((14, 1.05, 2.1, .45, "#D9571F"), (12, .95, 1.7, .1, "#FF8A2B"), (10, .85, 1.2, -.22, glow))):  # mane like the sun
            for i in range(n):
                blade(a, mat, k * (1 if i % 2 else .82), .72, .34, at(0, y, 0, ry=360 / n * (i + ring * .5)) @ at(0, 0, r * .72, rx=-14 + ring * 10))
        with a.move(at(0, -.15, .05, s=1.12)):
            skull(a, main, 1.7, 1.55, 1.3, None, .62, .12, .06)
            jaw(a, "#FFE29A", 1.4, 1.35, 1.15, None, "White", 2, 20)
            a.hull(dark, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.24, -1.58, .05), (.06, -1.56, -.2), (.18, -1.4, .12))])
            glare(a, "*4FE3FF", .47, -.92, .34, .56, .33, 22, 32, "#5A2A12")
            gem(a, "*4FE3FF", .2, at(0, -.72, .78, rx=60), 1.1, 5)
            for _ in both(a):
                a.cone("White", .12, .62, at(.36, -1.3, -.32, rx=180), 4, 1)
    for _ in both(a):
        a.hull("Gold", [(1.02 + dx, y, z) for dx, y, z in ((0, -1.7, 3.5), (0, -.7, 3.5), (.32, -1.75, 2.7), (.32, -.65, 2.7), (.2, -1.2, 2.1), (-.3, -1.2, 3.8))])
        gem(a, "*4FE3FF", .22, at(1.36, -1.2, 2.85, ry=90), .5, 6)
        rune(a, glow, [(1.02, .8, 3.1), (1.22, 1.2, 2.7), (1.16, .95, 2.4), (1.2, 1.35, 2)], .09)
    limb(a, main, [(0, 1.7, 2.9), (0, 2.7, 2.7), (0, 3.3, 3.4), (0, 3.1, 4.3)], [.3, .2, .17, .15], 6)
    for ry in range(0, 360, 60):
        blade(a, "#FF8A2B" if ry % 120 else glow, 1, .5, .3, at(0, 3.08, 4.4, ry=ry))


@pet(7.6)
def GoldMinotaur(a):
    skin, gold, dark, glow = "#8A4B2C", "#FFC53D", "#3A2130", "*FF5A3C"
    for _ in both(a):
        a.hull(dark, [(x, y, z) for x, y, z in ((.5, -.75, 0), (1.35, -.75, 0), (.5, .35, 0), (1.35, .35, 0), (.65, -.45, .65), (1.2, -.45, .65), (.65, .25, .65), (1.2, .25, .65))])
        limb(a, skin, [(.92, -.05, .5), (.95, .35, 1.4), (.8, -.1, 2.5)], [.4, .52, .78], 7)
        a.torus(gold, .5, .13, at(.93, .05, .85), 7, 4, angle=1)
    a.hull("#B3262F", [(s * x, y, z) for s in (1, -1) for x, y, z in ((1.05, -.8, 2.95), (1.05, .7, 2.95), (1.3, -.75, 1.6), (1.35, .7, 1.6))])
    a.torus(gold, 1.12, .2, at(z=2.95, s=(1.05, .85, 1)), 9, 4, angle=1)
    gem(a, glow, .32, at(0, -1.05, 2.95, rx=90), .6, 6)
    a.hull(skin, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.75, -.6, 3), (.8, .55, 3), (1.75, -.75, 4.6), (1.8, .7, 4.7), (1.1, -.55, 5.6), (1.1, .7, 5.7), (.3, -1.15, 4.3), (.3, -1.05, 5.1))])
    for _ in both(a):
        a.hull(skin + "+", [(.08, -1.2, 4.25), (1, -1.1, 4.1), (1.5, -.95, 4.7), (.1, -1.18, 5), (1.1, -.9, 5.2), (.6, -.6, 4.6)])
        for k in range(2):
            a.hull(skin + "+", [(.08, -1, 3.75 - .42 * k), (.6, -.88, 3.72 - .42 * k), (.08, -.95, 3.42 - .42 * k), (.55, -.84, 3.42 - .42 * k), (.3, -.6, 3.6 - .42 * k)])
        a.hull(gold, [(x, y, z) for x, y, z in ((1.25, -.85, 5), (1.25, .8, 5), (2.7, -.6, 4.8), (2.7, .6, 4.8), (1.4, -.55, 5.9), (1.4, .55, 5.9), (2.45, -.35, 5.55), (2.45, .35, 5.55))])
        horn(a, dark, [(2, 0, 5.6), (2.3, 0, 6.2), (2.3, -.1, 6.8)], .24)
    with a.move(at(0, -.65, 5.75, rx=10, s=1.08)):
        skull(a, skin, 1.5, 1.6, 1.25, None, .66, .22, .15)
        jaw(a, dark, 1.2, 1.35, 1.1, None, "White", 0, 6)
        solid(a, dark, .72, 0, .1, .55, (1, 1, .7), 1)
        glare(a, glow, .48, -.9, .32, .54, .32, 24, 34)
        a.torus(gold, .26, .07, at(0, -1.68, -.5, rx=80), 9, 4, angle=1)
        for _ in both(a):
            limb(a, "Cream", [(.5, -.1, .7), (1.3, -.1, .8), (1.95, -.4, 1.1)], [.32, .3, .25], 6)
            limb(a, gold, [(.95, -.1, .75), (1.2, -.1, .79)], [.36, .35], 6)
            horn(a, "Cream", [(1.95, -.4, 1.1), (2.3, -.75, 1.7), (2.15, -1, 2.4)], .25, 6, gold)
            a.cone(skin, .2, .6, at(.65, .05, .3, ry=108), 4, 1)
    for s in both(a):
        hand = (2.9, -1.35, 3.3) if s > 0 else (2.95, -.6, 2.5)
        limb(a, skin, [(2.05, 0, 4.9), (2.75, -.1, 3.9), hand], [.66, .62, .45], 7)
        limb(a, gold, [mix((2.75, -.1, 3.9), hand, k) for k in (.4, .9)], [.6, .54], 7)
        a.box(skin, .85, .85, .8, at(hand[0], hand[1] - .1, hand[2] - .45), .14, angle=1)
    with a.move(at(2.9, -1.55, 3.2, rx=8)):  # axe with two blades
        limb(a, dark, [(0, 0, -2.9), (0, 0, 3.6)], [.15, .15], 6)
        for t in (1, -1):
            a.hull(gold, [(t * x, d, z) for x, z in ((.1, 2.35), (.1, 3.25), (.95, 1.9), (.95, 3.7)) for d in (-.14, .14)])
            a.hull("White", [(t * x, d, z) for x, z in ((.9, 1.75), (.9, 3.85)) for d in (-.12, .12)] + [(t * x, 0, z) for x, z in ((1.45, 2.1), (1.6, 2.8), (1.45, 3.5), (1.05, 1.4), (1.05, 4.2))])
        gem(a, glow, .32, at(0, -.15, 2.8, rx=90), .8, 6)
        blade(a, gold, 1, .4, .3, at(z=3.5))


@pet(8.6)
def PharaohTitan(a):
    main, dark, trim, glow = "#FFC53D", "#1D3A8F", "#397BFF", "*5CF0FF"
    armour(a, main, dark, trim, glow, None, 1.2)
    a.hull("White", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.9, -.8, 2.65), (.9, .65, 2.65), (1.2, -.8, 1.2), (1.2, .6, 1.2))])
    a.hull(trim, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.35, -1, 2.7), (.45, -1.02, .7), (.3, -.75, 2.6), (.45, -.8, .7))])
    for k in range(4):
        a.hull(main, [(s * x, y, z - .45 * k) for s in (1, -1) for x, y, z in ((.4, -1.05, 2.5), (.42, -1.06, 2.32), (.35, -.8, 2.4))])
    for i in range(3):
        a.torus((trim, main, "#E0503C")[i], .8 + .27 * i, .15, at(0, -.05, 5.34 - .15 * i, s=(1.2, .95, 1)), 12, 4, angle=1)
    with a.move(at(0, -.1, 5.6, s=1.15)):
        a.hull(main, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.45, .35, -.1), (.52, -.35, 0), (.22, -.7, -.12), (.52, .3, .95), (.5, -.45, 1), (.2, -.74, .8))])
        for _ in both(a):  # striped headdress
            for k in range(6):
                z, w = 1.15 - .36 * k, .62 + .115 * k
                a.hull((trim, main)[k % 2], [(.38, -.42, z), (w + .1, -.12, z), (.38, -.42, z - .37), (w + .2, -.12, z - .37), (.3, .55, z), (.3, .6, z - .37), (w, .35, z), (w + .1, .4, z - .37)])
        a.hull(trim, [(s * x, y, z) for s in (1, -1) for x, y, z in ((.55, -.5, .95), (.7, .2, 1.1), (.35, -.4, 1.5), (.4, .4, 1.55), (.15, -.72, .98))])
        a.hull("#E0503C", [(s * x, y, z) for s in (1, -1) for x, y, z in ((.1, -.78, .98), (.6, -.5, .98), (.1, -.78, 1.12), (.6, -.5, 1.12), (.3, -.4, 1.05))])
        glare(a, glow, .27, -.72, .52, .4, .22, 14, 24, dark)
        limb(a, dark, [(0, -.68, -.05), (0, -.85, -.5), (0, -1, -.95)], [.15, .13, .16], 5)
        horn(a, main, [(0, -.6, 1.2), (0, -.95, 1.7), (0, -.7, 2.1), (0, -1.05, 2.4)], .2, 5, glow)
    for s in both(a):
        if s > 0:
            arm(a, main, dark, trim, (2.75, -.25, 3.8), (2.75, -1.4, 3.7), (2.25, 0, 4.8), .44)
        else:
            arm(a, main, dark, trim, (2.75, -.35, 3.9), (2.5, -1.6, 4.1), (2.25, 0, 4.8), .44)
        for k in range(3):
            blade(a, (trim, main, trim)[k], 1.7 - .25 * k, .7, .3, at(2.1 + .32 * k, .2, 5.4 - .12 * k, ry=20 + 24 * k))
    with a.move(at(2.75, -1.6, 3.4)):  # crook
        limb(a, trim, [(0, 0, -3.1), (0, 0, 2.6), (0, 0, 3.5), (-.35, 0, 4.1), (-.95, 0, 4), (-1.1, 0, 3.4)], [.16, .16, .17, .17, .16, .1], 7)
        for z in (-2.2, -.9, 1.1, 2.3):
            a.cyl(main, .24, .3, at(z=z), 7, angle=1)
        gem(a, glow, .34, at(-.5, 0, 3.45), 1.3, 6)
    with a.move(at(-2.5, -1.85, 5)):  # a pyramid of light over the other hand
        a.hull(glow, [(.55, .55, 0), (-.55, .55, 0), (.55, -.55, 0), (-.55, -.55, 0), (0, 0, .95)], at(rz=20))
        a.torus(main, .95, .07, at(z=.25, rx=16), 12, 4, angle=1)
    with a.move(at(0, 1.05, 6.4)):  # the sun behind the head
        a.torus(main, 1.75, .17, at(rx=90), 16, 4, angle=1)
        for i in range(12):
            if 2 < i < 10 and i not in (3, 9):
                continue
            blade(a, main if i % 2 else glow, .95, .5, .22, at(ry=30 * i) @ at(z=1.85))


@pet(10)
def GalaxyDragon(a):
    dragon(a, "#3A2A8C", "#FF9BE8", "#1B1548", "*FF7BE9", ["#6A3FD0", "#3F5BE0", "#B03FD0"], "Gold",
           [([(.45, .1, .5), (.95, .8, .9), (1.35, 1.6, 1.6), (1.1, 2, 2.6)], .32), ([(.62, 0, .3), (1.3, .3, .2), (1.75, .1, .8)], .2)],
           neck=[(0, -1.2, 3), (0, -1.9, 4.1), (0, -1.7, 5.5), (0, -2.2, 6.6)],
           wings=dict(root=(.6, -.2, 3.7), wrist=(2.4, .3, 7.4), low=(.8, 1.3, 3.1), tips=[(3.2, .8, 10.2), (4.7, 1.3, 8.6), (5.2, 1.7, 6.3), (4.2, 2.1, 4.2)], r=.22, claw="Gold"), claw="Gold")
    for s in both(a):  # stars on the wings
        for x, y, z, r in ((3, .6, 8.4, .3), (3.9, .95, 7.4, .24), (4.1, 1.3, 6, .28), (3, 1.05, 5.4, .22), (2.2, .6, 5.9, .2)):
            for d in (-.16, .12):
                a.hull("*FFF2A8", [(x + u, y + d + v, z + w) for u, v, w in ((r, 0, 0), (-r, 0, 0), (0, 0, r * 1.5), (0, 0, -r * 1.5), (0, .05, 0), (0, -.05, 0), (r * .25, 0, r * .3), (-r * .25, 0, r * .3), (r * .25, 0, -r * .3), (-r * .25, 0, -r * .3))])
    for x, y, z in ((1.35, -1.6, 3.1), (1.5, -.9, 2.7), (1.3, 1, 2.9), (1.2, 1.5, 2.4), (.95, -.2, 3.3)):
        for s in (1, -1):
            gem(a, "*7DF3FF", .15, at(s * x, y, z), 1.3, 5)
    with a.move(at(0, -.6, 4.4, rx=14, ry=8)):  # a small galaxy around the neck
        a.torus("*7DF3FF", 1.75, .08, None, 18, 4, angle=1)
        for t, r, mat in ((30, .36, "#FF8A2B"), (150, .28, "#65DFFF"), (262, .32, "#4FD16B")):
            a.ball(mat, r, at(rz=t) @ at(1.75, 0, 0), 1, angle=1)
        a.revolve("Gold", [(.5, -.03), (.66, 0), (.5, .03)], 10, at(rz=30) @ at(1.75, 0, 0, rx=24), 1)
    with a.move(at(.4, 4.5, 2.7)):
        gem(a, "*FF7BE9", .5, None, 1.5, 6)
        for t in range(0, 360, 90):
            gem(a, "Gold", .2, at(rz=t) @ at(.62, 0, 0), 1.6, 4)
