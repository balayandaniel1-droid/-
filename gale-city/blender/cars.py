"""Cars of Gale City: own designs, no real brands. Front is -Y, the ground is Z = 0, wheels are separate models."""
from kit import at

CARS = {}
WHEELS = {}  # car -> (half track, front axle, rear axle, wheel radius): the same numbers stand in Config/Cars.luau


def car(track, front, rear, radius=1.45):
    def add(fn):
        CARS[fn.__name__] = (fn, None)
        WHEELS[fn.__name__] = (track, front, rear, radius)
        return fn
    return add


def section(y, w, z0, z1, bevel=.35, top=None):
    """Points of a cross-section of the body; top: half width at the upper edge."""
    top = w if top is None else top
    b = bevel
    return [(s * x, y, z) for s in (1, -1) for x, z in ((w - b, z0), (w, z0 + b), (top, z1 - b), (top - b, z1))]


def loft(a, mat, rows, flat=False):
    for p, q in zip(rows, rows[1:]):
        a.hull(mat, section(*p) + section(*q), flat=flat)


def wheel(name, rim, spokes):
    def fn(a):
        with a.move(at(0, 0, 0, ry=90)):
            a.cyl("#20242E", 1.45, 1.15, at(0, 0, -.58), seg=20, bevel=.22)
            a.cyl(rim, .95, 1.24, at(0, 0, -.62), seg=20, bevel=.08)
            for _, scope in a.ring(spokes, .5):
                with scope:
                    a.box("#39404F", .62, .2, 1.3, at(0, 0, -.65), bevel=.04)
            a.cyl(rim + "+", .24, 1.36, at(0, 0, -.68), seg=10)
    CARS[name] = (fn, None)


wheel("Wheel", "#C9D3DF", 5)
wheel("WheelSport", "#E9B872", 7)


def arches(a, car, length=1.58):
    """Dark hollows over the wheels."""
    track, front, rear, radius = WHEELS[car]
    for y in (front, rear):
        for s in (1, -1):
            a.cyl("#171B24", length, .5, at(s * (track + .12), y, radius + .1, ry=90) @ at(0, 0, -.25), seg=18)


def lights(a, y0, y1, w, z, wide=1.1, high=.42, tail="#FF3B3B"):
    for s in (1, -1):
        a.box("*FFF3CF", wide, .3, high, at(s * (w - wide / 2 - .3), y0, z), bevel=.08)
        a.box("*" + tail[1:], wide * 1.1, .3, high, at(s * (w - wide / 2 - .3), y1, z), bevel=.08)
        a.box("#FF9A3C", .25, .5, .2, at(s * (w - .12), y0 + 1.1, z), bevel=.04)


def plate(a, y, z):
    a.box("#F3F6FA", 1.7, .12, .55, at(0, y, z), bevel=.05)
    a.box("#2B7F86", 1.7, .14, .12, at(0, y, z), bevel=.02)


def cabin(a, paint, rows, glass="#22384A"):
    """rows: (y, half width below, z below, half width of the roof, z of the roof) front to back, the first and the last are the screens' feet."""
    lo = [(s * w, y, z) for y, w, z, _, _ in rows for s in (1, -1)]
    hi = [(s * t, y, r) for y, _, _, t, r in rows[1:-1] for s in (1, -1)]
    a.hull(glass, lo + hi, flat=False)
    roof = [(s * (t + .06), y, r + dz) for y, _, _, t, r in rows[1:-1] for s in (1, -1) for dz in (-.16, .16)]
    a.zone = 1
    a.hull(paint, roof, flat=False)
    a.zone = 0
    return rows


def pillar(a, paint, p, q, w=.16):
    a.zone = 1
    a.tube(paint, [p, q], w, seg=6)
    a.zone = 0


def mirror(a, paint, x, y, z):
    a.zone = 1
    for s in (1, -1):
        a.box(paint, .75, .4, .5, at(s * (x + .3), y, z), bevel=.12)
    a.zone = 0


@car(3.05, -4.35, 4.1)
def Breeze(a):
    """Small round city car with a two-tone belt: the first car of the player."""
    paint = "#2FA7A0"
    a.zone = 1
    loft(a, paint, [(-6.75, 2.75, 1.0, 2.35, .5), (-6.2, 3.2, .75, 2.95, .5, 3.0), (-3.0, 3.42, .75, 3.35, .5, 3.15), (3.4, 3.45, .75, 3.5, .5, 3.2), (5.9, 3.25, .75, 3.4, .55, 3.0), (6.5, 2.9, 1.0, 2.9, .5)])
    a.zone = 0
    loft(a, "#1D2430", [(-6.95, 2.6, .7, 1.45, .25), (-6.0, 3.3, .6, 1.25, .25), (5.9, 3.3, .6, 1.25, .25), (6.7, 2.8, .7, 1.5, .25)])
    arches(a, "Breeze")
    cabin(a, paint, [(-3.4, 2.95, 3.2, 0, 0), (-1.5, 3.0, 3.3, 2.45, 5.45), (3.2, 3.0, 3.4, 2.5, 5.5), (5.4, 2.8, 3.25, 0, 0)])
    for s in (1, -1):
        pillar(a, paint, (s * 2.92, -3.35, 3.2), (s * 2.44, -1.5, 5.4))
        pillar(a, paint, (s * 3.0, 1.0, 3.3), (s * 2.5, .9, 5.45))
        pillar(a, paint, (s * 2.8, 5.3, 3.25), (s * 2.5, 3.2, 5.45))
        a.box("#F2E7D2", .12, 9.4, .34, at(s * 3.44, .2, 2.2), bevel=.04)
        a.box("#E9EEF4", .14, .8, .16, at(s * 3.46, .1, 2.8), bevel=.03)
    for s in (1, -1):  # round eyes
        a.cyl("#E9EEF4", .78, .3, at(s * 2.1, -6.42, 2.2, rx=90), seg=18)
        a.cyl("*FFF3CF", .6, .42, at(s * 2.1, -6.42, 2.2, rx=90), seg=18)
        a.box("*FF3B3B", .6, .3, 1.0, at(s * 2.45, 6.42, 1.85), bevel=.1)
    a.box("#1D2430", 1.9, .2, .5, at(0, -6.8, 1.55), bevel=.08)
    plate(a, -7.0, .8)
    plate(a, 6.75, 1.5)
    mirror(a, paint, 3.1, -2.4, 3.3)
    for x in (1.3, -1.3):  # rack
        a.box("#39404F", .16, 4.4, .16, at(x, .9, 5.75), bevel=.03)
    for y in (-.6, 2.4):
        a.box("#39404F", 3.4, .16, .14, at(0, y, 5.68), bevel=.03)


@car(3.35, -5.0, 4.6)
def Gust(a):
    """Low wide coupe with a split tail wing."""
    paint = "#E4572E"
    a.zone = 1
    loft(a, paint, [(-8.0, 2.6, .75, 1.6, .35), (-7.2, 3.4, .6, 2.15, .4, 3.0), (-2.6, 3.7, .6, 2.75, .4, 3.35), (2.8, 3.8, .6, 2.95, .4, 3.4), (6.9, 3.7, .7, 3.0, .45, 3.2), (7.5, 3.3, 1.1, 2.75, .4)])
    a.hull(paint, [(x, y, z) for x in (.9, -.9) for y, z in ((-7.0, 2.0), (-2.4, 3.0), (-2.4, 2.4))], flat=False)
    a.zone = 0
    loft(a, "#1D2430", [(-8.25, 2.7, .5, .95, .15), (-7.0, 3.7, .45, .9, .15), (6.8, 3.85, .45, .95, .15), (7.7, 3.2, .6, 1.4, .2)])
    arches(a, "Gust")
    cabin(a, paint, [(-2.9, 3.05, 2.7, 0, 0), (.0, 3.1, 2.8, 2.35, 4.55), (2.5, 3.1, 2.9, 2.35, 4.5), (6.4, 2.6, 3.0, 0, 0)], "#1B2A3A")
    for s in (1, -1):
        pillar(a, paint, (s * 3.0, -2.85, 2.7), (s * 2.34, .0, 4.5), .14)
        pillar(a, paint, (s * 2.7, 6.2, 2.95), (s * 2.36, 2.5, 4.48), .3)
        a.hull("#171B24", [(s * 3.72, 1.6, 2.4), (s * 3.72, 3.4, 2.65), (s * 3.72, 3.4, 1.4), (s * 3.9, 1.6, 2.3), (s * 3.9, 3.4, 2.5), (s * 3.9, 3.4, 1.5)])
        a.hull("*DDF6FF", [(s * 1.7, -7.62, 1.55), (s * 3.05, -7.1, 1.75), (s * 3.05, -7.1, 1.95), (s * 1.7, -7.62, 1.72), (s * 1.7, -7.2, 1.6), (s * 3.05, -6.8, 1.85)])
        a.hull("#1D2430", [(s * 2.0, 6.3, 2.9), (s * 2.35, 6.3, 2.9), (s * 2.0, 6.8, 4.1), (s * 2.35, 6.8, 4.1), (s * 2.0, 7.3, 2.9), (s * 2.35, 7.3, 4.1)])
        a.cyl("#A9B4C9", .26, .5, at(s * 1.5, 7.55, .95, rx=-90), seg=10)
        a.zone = 1
        a.box(paint, 2.9, 1.5, .2, at(s * 2.1, 7.0, 4.05, rx=-6), bevel=.06)
        a.zone = 0
    a.box("*FF3B3B", 5.6, .25, .2, at(0, 7.45, 2.35), bevel=.05)
    a.box("#171B24", 3.2, .3, .55, at(0, -8.0, .9), bevel=.1)
    plate(a, 7.62, 1.5)
    mirror(a, paint, 3.05, -1.7, 3.0)


@car(3.45, -4.9, 4.7, 1.45)
def Whirl(a):
    """Tall boxy rally wagon with lamps and a snorkel."""
    paint = "#F2B632"
    a.zone = 1
    loft(a, paint, [(-7.3, 3.2, 1.5, 3.5, .35), (-6.8, 3.5, 1.2, 3.75, .35), (-3.0, 3.6, 1.2, 4.0, .35), (6.8, 3.6, 1.2, 4.0, .35), (7.2, 3.4, 1.4, 3.8, .35)])
    a.zone = 0
    loft(a, "#262D3A", [(-7.75, 3.3, 1.1, 2.0, .25), (-7.0, 3.75, 1.0, 1.75, .2), (6.9, 3.75, 1.0, 1.75, .2), (7.6, 3.3, 1.1, 2.0, .25)])
    arches(a, "Whirl", 1.7)
    cabin(a, paint, [(-3.2, 3.2, 3.9, 0, 0), (-2.2, 3.25, 3.95, 2.95, 6.5), (6.5, 3.25, 3.95, 2.95, 6.5), (7.0, 3.2, 3.9, 0, 0)])
    for s in (1, -1):
        for y0, y1 in ((-3.15, -2.2), (1.0, 1.0), (4.0, 4.0), (6.9, 6.5)):
            pillar(a, paint, (s * 3.2, y0, 3.9), (s * 2.95, y1, 6.45), .2)
        a.box("#F7F3E8", .14, 11, .5, at(s * 3.62, -.3, 2.7), bevel=.04)
        a.box("*FFF3CF", 1.0, .3, .8, at(s * 2.5, -7.3, 2.6), bevel=.12)
        a.box("*FF3B3B", .5, .3, 1.5, at(s * 2.9, 7.2, 2.2), bevel=.1)
        a.box("#262D3A", .22, 8.6, .22, at(s * 2.6, 2.1, 6.75), bevel=.04)
    for i in range(4):
        a.cyl("#262D3A", .52, .45, at(-2.1 + 1.4 * i, -2.2, 7.15, rx=90), seg=14)
        a.cyl("*FFF3CF", .4, .52, at(-2.1 + 1.4 * i, -2.2, 7.15, rx=90), seg=14)
    a.box("#262D3A", 6, .3, .25, at(0, -2.0, 6.62), bevel=.05)
    a.tube("#262D3A", [(3.5, -4, 3.6), (3.5, -3.3, 4.3), (3.35, -2.6, 6.9)], .2)
    a.box("#262D3A", 3.0, .25, .9, at(0, -7.3, 2.45), bevel=.1)
    with a.move(at(0, 7.75, 4.4, rx=90)):
        a.cyl("#20242E", 1.35, .8, at(0, 0, -.4), seg=20, bevel=.2)
        a.cyl("#C9D3DF", .7, .9, at(0, 0, -.45), seg=16)
    plate(a, -7.8, 1.3)
    mirror(a, paint, 3.3, -2.6, 4.1)


def sedan(a, paint, name):
    a.zone = 1
    loft(a, paint, [(-7.4, 2.9, .9, 2.3, .4), (-6.8, 3.25, .75, 2.8, .4, 3.05), (-2.8, 3.4, .75, 3.15, .4, 3.2), (4.0, 3.4, .75, 3.25, .4, 3.2), (6.9, 3.3, .8, 3.1, .4, 3.0), (7.4, 3.0, 1.0, 2.7, .4)])
    a.zone = 0
    loft(a, "#1D2430", [(-7.6, 2.8, .6, 1.2, .2), (-6.6, 3.42, .55, 1.1, .2), (6.6, 3.42, .55, 1.1, .2), (7.6, 2.8, .6, 1.3, .2)])
    arches(a, name)
    cabin(a, paint, [(-3.0, 2.9, 3.05, 0, 0), (-1.0, 2.95, 3.15, 2.4, 5.1), (2.8, 2.95, 3.2, 2.4, 5.1), (5.2, 2.75, 3.15, 0, 0)])
    for s in (1, -1):
        pillar(a, paint, (s * 2.85, -2.95, 3.05), (s * 2.4, -1.0, 5.05))
        pillar(a, paint, (s * 2.95, 1.0, 3.15), (s * 2.42, .95, 5.05))
        pillar(a, paint, (s * 2.75, 5.1, 3.1), (s * 2.42, 2.8, 5.05))
    lights(a, -7.3, 7.35, 3.05, 1.8)
    a.box("#1D2430", 2.4, .25, .5, at(0, -7.35, 1.6), bevel=.08)
    plate(a, -7.65, .8)
    plate(a, 7.5, 1.35)
    mirror(a, paint, 3.0, -2.0, 3.15)


@car(3.05, -4.6, 4.4)
def TrafficSedan(a):
    sedan(a, "#8FB8C9", "TrafficSedan")


@car(3.05, -4.6, 4.4)
def Patrol(a):
    """City patrol: violet and white with a diagonal wave, the lamp bar is a windmill sign."""
    sedan(a, "#F4F1EA", "Patrol")
    for s in (1, -1):
        a.hull("#5B3FA0", [(s * x, y, z) for x in (3.38, 3.52) for y, z in ((-2.6, 2.75), (3.6, 2.75), (2.2, 1.3), (-4.0, 1.3))][:8])
        a.box("*FFB627", 1.5, .9, .55, at(s * 1.35, .6, 5.35), bevel=.15)
        a.box("*A86BFF", .5, .9, .55, at(s * .32, .6, 5.35), bevel=.1)
    a.box("#2B3040", 5, .6, .2, at(0, .6, 5.2), bevel=.05)
    a.hull("#5B3FA0", [(x, y, z) for x in (2.6, -2.6) for y, z in ((-6.5, 2.86), (-3.4, 3.16), (-3.4, 2.6), (-6.5, 2.4))])
    a.box("#2B3040", 4.4, .4, 1.1, at(0, -7.75, 1.0), bevel=.12)


@car(3.2, -5.2, 4.9)
def TrafficVan(a):
    """Bakery-size delivery van."""
    paint = "#EFE3CC"
    a.zone = 1
    loft(a, paint, [(-7.9, 3.0, 1.0, 3.2, .4), (-7.2, 3.4, .9, 3.8, .4), (-5.0, 3.5, .9, 4.3, .4), (-3.4, 3.5, .9, 4.4, .4)])
    loft(a, paint, [(-2.6, 3.55, .9, 7.6, .45), (7.6, 3.55, .9, 7.6, .45)])
    a.zone = 0
    a.hull("#22384A", [(s * w, y, z) for s in (1, -1) for w, y, z in ((3.2, -5.4, 4.1), (3.3, -2.5, 4.2), (2.9, -3.5, 7.0), (2.95, -2.5, 7.2))], flat=False)
    a.zone = 1
    a.hull(paint, [(s * w, y, z) for s in (1, -1) for w, y, z in ((3.0, -3.7, 6.95), (3.1, -2.4, 7.1), (3.0, -3.6, 7.35), (3.1, -2.4, 7.55))], flat=False)
    a.zone = 0
    loft(a, "#1D2430", [(-8.1, 2.9, .7, 1.4, .2), (-7.0, 3.55, .65, 1.25, .2), (7.4, 3.65, .65, 1.25, .2), (7.9, 3.2, .7, 1.4, .2)])
    arches(a, "TrafficVan")
    for s in (1, -1):
        a.box("#2B7F86", .12, 8.4, 1.0, at(s * 3.56, 2.6, 3.1), bevel=.04)
        a.box("#E8934A", .13, 8.4, .4, at(s * 3.56, 2.6, 4.3), bevel=.04)
    lights(a, -7.75, 7.7, 3.2, 2.0)
    a.box("#39404F", .12, .1, 5.2, at(0, 7.66, 1.8), bevel=.02)
    plate(a, -8.1, .95)
    mirror(a, paint, 3.4, -4.6, 4.5)


def Roof(a):
    """Lamp of a taxi: a glowing paper kite."""
    a.box("#1D2430", 1.6, 1.0, .25, bevel=.06)
    a.slab("*FFC53D", [(-1.5, .9), (0, .2), (1.5, .9), (0, 1.9)], .5, bevel=.1)
    a.slab("#1D2430", [(-.12, .4), (.12, .4), (.12, 1.7), (-.12, 1.7)], .6, bevel=.02)


CARS["TaxiLamp"] = (Roof, None)
