"""The rockets of the far worlds. They are put together from hulls, noses, fins and boosters; no two share a silhouette."""
import math
from kit import at
from landmarks import cluster, gem, horn
from pets import blade, flame, mix, wing
from rockets import ROCKETS, nozzle, window
from titans import gear

FOOT = 1.5  # the hull begins here, the engines are below it

# share of the height, share of the radius
HULLS = {
    "barrel": [(0, .62), (.12, .9), (.4, 1), (.72, .94), (1, .62)],
    "slim": [(0, .72), (.1, .84), (.88, .84), (1, .6)],
    "bulb": [(0, .5), (.18, .96), (.36, 1.1), (.58, .74), (1, .5)],
    "drop": [(0, .45), (.2, 1.02), (.42, 1.12), (.72, .8), (1, .44)],
    "hour": [(0, 1), (.24, .84), (.46, .42), (.54, .42), (.78, .88), (1, .72)],
    "bottle": [(0, .92), (.58, .98), (.74, .52), (1, .46)],
    "spire": [(0, 1), (.3, .74), (.62, .56), (1, .4)],
    "stack": [(0, .8), (.3, .8), (.3, 1), (.62, 1), (.62, .74), (1, .74)],
}


class Hull:
    def __init__(s, kind, r, h):
        s.rows, s.r, s.h = HULLS[kind], r, h

    def at(s, k):
        """Radius at a share of the height."""
        for (a, ra), (b, rb) in zip(s.rows, s.rows[1:]):
            if a <= k <= b and b > a:
                return s.r * (ra + (rb - ra) * (k - a) / (b - a))
        return s.r * s.rows[-1][1]

    def z(s, k):
        return FOOT + s.h * k


def nose(a, kind, r, z, c):
    main, second, trim, glow = c
    if kind == "cone":
        a.lathe(second, [(r * 1.06, z), (r * .8, z + r * 1.3), (0, z + r * 3.4)], 14, angle=1)
        a.ball(glow, r * .22, at(z=z + r * 3.4), 1)
    elif kind == "needle":
        a.lathe(second, [(r * 1.05, z), (r * .42, z + r * 1.8), (.1, z + r * 5.4)], 8, angle=1)
        a.torus(glow, r * .62, r * .1, at(z=z + r * 1.7), 14, 5)
    elif kind == "dome":
        a.dome("Window", r * 1.02, at(z=z), 14, 4, 1.25)
        a.torus(trim, r * 1.04, r * .16, at(z=z), 16, 5)
        a.ball(glow, r * .4, at(z=z + r * .5), 1, angle=1)
    elif kind == "drill":
        for k in range(5):
            u = 1 - k / 5
            a.lathe((trim, second)[k % 2], [(r * 1.25 * u, z + k * r * .72), (r * .95 * u, z + (k + 1) * r * .72 + .02)], 9, at(rz=20 * k), 1)
        a.cone(glow, r * .26, r * .9, at(z=z + 5 * r * .7), 6, 1)
    elif kind == "crystal":
        cluster(a, glow, at(z=z - .2), 6, r * .62, r * 3.6, 2, second)
    elif kind == "crown":
        a.cyl("Gold", r * 1.12, r * .6, at(z=z), 12, r2=r * 1.24, angle=1)
        for i, m in a.ring(6, r * 1.12, 30, z + r * .5):
            with m:
                a.cone("Gold", r * .3, r * 1.5, at(ry=10), 4, 1)
                gem(a, glow, r * .14, at(r * .14, 0, 0), 1, 5)
        a.dome(second, r * .95, at(z=z + r * .3), 10, 3, 1.1, 1)
    elif kind == "skull":
        with a.move(at(z=z, s=r / 1.15)):
            a.hull(second, [(s * x, y, h) for s in (1, -1) for x, y, h in ((.75, -1.1, .3), (1.3, .2, .4), (1.35, -.3, 1.3), (.9, 1, 1.3), (.75, -.9, 2.1), (.5, .7, 2.3), (.7, .8, .2))])
            a.hull(second, [(s * x, y, h) for s in (1, -1) for x, y, h in ((.6, -1.15, .2), (.6, -.3, .2), (.45, -1.1, -.45), (.5, -.3, -.4))])
            for s in (1, -1):
                a.ball("Black", .4, at(s * .55, -1, 1, s=(1, .5, 1.1)), 1, angle=1)
                a.ball(glow, .2, at(s * .55, -1.2, 1), 1)
                horn(a, trim, [(s * .9, .1, 1.7), (s * 1.9, .2, 2.2), (s * 2.1, -.1, 3.4), (s * 1.6, -.3, 4.2)], .36, 5, glow)
            a.cone("Black", .16, .3, at(0, -1.16, .5), 3, 1)
    elif kind == "dragon":
        with a.move(at(z=z, s=r / 1.1)):
            a.hull(main, [(s * x, y, h) for s in (1, -1) for x, y, h in ((1, -.9, 0), (1, .9, 0), (.8, -1, 1.6), (.8, .8, 1.8), (.42, -.8, 3.6), (.36, 0, 3.8))])
            for s in (1, -1):
                horn(a, trim, [(s * .7, .6, 1.4), (s * 1.3, 1, 2.4), (s * 1.1, 1, 3.8), (s * .7, .9, 4.6)], .32, 5)
                a.hull(glow, [(s * .84, -.98, 1.1), (s * .3, -1.06, 1.5), (s * .84, -.96, 1.55), (s * .4, -1, 1.8), (s * .6, -.6, 1.4)])
                for k in range(3):
                    a.cone("White", .13, .5, at(s * (.72 - .1 * k), -.9 + .06 * k, 2.2 + .5 * k, rx=70, rz=s * 14), 4, 1)
            blade(a, trim, 2, .5, .5, at(0, .7, 1.6, rx=-16))
    elif kind == "eye":
        a.ball(main, r * 1.5, at(z=z + r * 1.1), 2, angle=1)
        a.ball("White", r * 1.22, at(0, -r * .5, z + r * 1.1), 2, angle=1)
        a.cyl(glow, r * .8, r * .2, at(0, -r * 1.56, z + r * 1.1, rx=90), 12, angle=1)
        a.hull("Black", [(x * r, -r * 1.84, z + r * (1.1 + h)) for x, h in ((0, .64), (0, -.64), (.22, 0), (-.22, 0))] + [(0, -r * 1.4, z + r * 1.1)])
        for k in range(3):
            horn(a, trim, [((k - 1) * r * .6, 0, z + r * 2.3), ((k - 1) * r * .9, 0, z + r * 3.4), ((k - 1) * r * .8, 0, z + r * 4.4)], r * .26, 5, glow)
    elif kind == "swirl":
        for k in range(4):
            u = 1.2 - .27 * k
            a.torus((second, main)[k % 2], r * u * .62, r * u * .5, at(z=z + r * (.2 + .72 * k)), 14, 6, angle=1)
        a.ball(glow, r * .42, at(z=z + r * 3.1), 1, angle=1)
    elif kind == "clock":
        a.box(second, r * 2.3, r * 2.3, r * 2.4, at(z=z), .3, angle=1)
        for i, m in a.ring(4, r * 1.16, 0, z + r * 1.2):
            with m:
                a.cyl("White", r * .92, .25, at(ry=90), 14, angle=1)
                a.torus(trim, r * .94, .16, at(.1, 0, 0, ry=90), 14, 4, angle=1)
                a.box(glow, .16, .16, r * .7, at(.3, 0, 0), 0)
                a.box(glow, .16, .16, r * .5, at(.3, 0, 0, rx=-70), 0)
        a.lathe(main, [(r * 1.75, z + r * 2.4), (0, z + r * 4.8)], 4, at(rz=45), 1)
        a.ball(glow, r * .24, at(z=z + r * 4.9), 1)
    elif kind == "trident":
        a.lathe(second, [(r, z), (r * .5, z + r)], 10, angle=1)
        for x in (-1, 0, 1):
            blade(a, "Gold" if x else glow, r * (4.4 if not x else 3.4), r * .8, r * .5, at(x * r * 1.05, 0, z + r * .8))
        a.box("Gold", r * 2.9, r * .6, r * .5, at(z=z + r * .7), .1, angle=1)
    elif kind == "pagoda":
        for k in range(3):
            u, y = 1 - .24 * k, z + r * 1.35 * k
            a.cyl("White", r * .92 * u, r * .8, at(z=y), 6, angle=1)
            for i, m in a.ring(6, r * .8 * u, 30, y + r * .3):
                with m:
                    a.box(glow, r * .14, r * .4 * u, r * .4, None, 0)
            a.lathe(second, [(r * 1.85 * u, y + r * .72), (r * 1.7 * u, y + r * .9), (r * .7 * u, y + r * 1.38)], 6, angle=1)
            for i, m in a.ring(6, r * 1.7 * u, 0, y + r * .8):
                with m:
                    horn(a, trim, [(-r * .2, 0, 0), (r * .24, 0, r * .1), (r * .4, 0, r * .5)], r * .11, 4)
        a.cone(trim, r * .16, r * 1.7, at(z=z + r * 3.9), 6, 1)
    elif kind == "shroom":
        a.cyl("White", r * .8, r * .7, at(z=z), 10, angle=1)
        a.lathe(second, [(r * 1.9, z + r * .6), (r * 2, z + r * .9), (r * 1.6, z + r * 1.8), (r * .8, z + r * 2.5), (0, z + r * 2.7)], 12, angle=1)
        for i in range(10):
            t, k = i * 2.4, i % 2
            a.ball(glow if i % 3 == 0 else "White", r * .26, at(r * (1.74, 1.06)[k] * math.cos(t), r * (1.74, 1.06)[k] * math.sin(t), z + r * (1.5, 2.3)[k]), 1, angle=1)
    elif kind == "brick":
        for k, u in enumerate((1.9, 1.5, 1.1)):
            a.box((second, trim, main)[k], r * u, r * u, r, at(z=z + r * k), r * .08, angle=1)
            for x in (-1, 1):
                for y in (-1, 1):
                    a.cyl((second, trim, main)[k], r * .2 * u, r * .24, at(x * r * .25 * u, y * r * .25 * u, z + r * (k + 1) - .05), 8, angle=1)
        a.lathe(glow, [(r * .5, z + r * 3), (0, z + r * 4.6)], 4, at(rz=45), 1)
    elif kind == "lantern":
        a.cyl(second, r * 1.2, r * .4, at(z=z), 6, angle=1)
        a.cyl(glow, r * .8, r * 2, at(z=z + r * .4), 6, angle=1)
        for i, m in a.ring(6, r * 1.04):
            with m:
                a.box(trim, r * .16, r * .2, r * 2, at(z=z + r * .4), 0)
        a.lathe(second, [(r * 1.4, z + r * 2.4), (r * .7, z + r * 3), (0, z + r * 3.4)], 6, angle=1)
        a.torus(trim, r * .4, r * .12, at(z=z + r * 3.7, rx=90), 10, 4, angle=1)
    elif kind == "tent":
        n = 12
        for i in range(n):
            t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
            p = lambda q, h, t: (q * r * math.cos(t), q * r * math.sin(t), z + h * r)
            a.hull((second, "White")[i % 2], [p(1.7, .1, t0), p(1.7, .1, t1), p(1, 1.3, t0), p(1, 1.3, t1), p(.9, .1, t0), p(.9, .1, t1)])
            a.hull((second, "White")[i % 2], [p(1, 1.28, t0), p(1, 1.28, t1), p(.1, 3.6, t0), p(.1, 3.6, t1), p(0, 1.28, t0)])
            a.ball(glow, r * .13, at(*p(1.72, .05, t0)), 1)
        a.ball(trim, r * .3, at(z=z + r * 3.7), 1, angle=1)
    elif kind == "star":
        a.lathe(second, [(r * 1.04, z), (r * .7, z + r * .9)], 10, angle=1)
        with a.move(at(z=z + r * 2.4)):
            a.ball(glow, r * .85, at(), 1, angle=1)
            for i in range(8):
                blade(a, trim if i % 2 else glow, r * (1.9 if i % 2 else 2.7), r * .7, r * .5, at(ry=45 * i) @ at(z=r * .4))
            a.torus(trim, r * 1.7, r * .1, at(rx=70), 24, 4, angle=1)


def fins(a, kind, n, hull, c, long=1.0, start=30):
    main, second, trim, glow = c
    r, h = hull.at(.12) * .8, hull.h
    for i, m in a.ring(n, 0, start):
        with m:
            if kind == "swept":
                a.slab(second, [(r, FOOT + h * .42), (r + 3 * long, h * .16), (r + 3.6 * long, -.2), (r + 2.2 * long, .4), (r, 1.8)], .7, bevel=.14)
                a.slab(glow, [(r + .6, h * .3), (r + 2.5 * long, h * .13), (r + 2.7 * long, 1.2), (r + .6, 2.6)], .8, bevel=0)
            elif kind == "blade":
                a.slab(second, [(r, h * .7), (r + 1.6 * long, h * .42), (r + 4.2 * long, -.6), (r + 2.4 * long, 1.4), (r, 2)], .5, bevel=.1)
                a.slab(trim, [(r + 1.5 * long, h * .44), (r + 2.1 * long, h * .4), (r + 4.7 * long, -.9), (r + 4.1 * long, -.5)], .62, bevel=0)
            elif kind == "claw":
                horn(a, trim, [(r, 0, h * .4), (r + 2.8 * long, 0, h * .34), (r + 3.9 * long, 0, h * .12), (r + 3 * long, 0, -.6)], .95, 6, glow)
            elif kind == "leaf":
                for k in range(2):
                    a.hull((second, main)[k], [(r, 0, h * (.34 - .1 * k)), (r + 1.9 * long, 1, h * (.42 - .16 * k)), (r + 1.9 * long, -1, h * (.42 - .16 * k)), (r + 1.9 * long, 0, h * (.38 - .16 * k)), (r + (4.4 - k) * long, 0, h * (.14 - .1 * k)), (r + 2.2 * long, 0, h * (.5 - .16 * k))])
            elif kind == "bolt":
                a.slab(glow, [(r, h * .55), (r + 2.3 * long, h * .5), (r + 1.4 * long, h * .3), (r + 3.4 * long, h * .3), (r + 1.8 * long, -.8), (r + 2 * long, h * .16), (r, h * .16)], .55, bevel=.08)
            elif kind == "feather":
                for k in range(5):
                    blade(a, (second, trim, main)[k % 3], (6.4 - .7 * k) * long, 1.3, .34, at(r - .2, .12 * k, h * (.46 - .07 * k), ry=112 + 11 * k))
            elif kind == "crystal":
                a.crystal(glow, .7, 6.4 * long, at(r + .2, 0, 1.2, ry=58), 5)
                a.crystal(second, .9, 4.6 * long, at(r, 0, 2.6, ry=38), 5)
            elif kind == "leg":
                a.tube(trim, [(r, 0, h * .42), (r + 2.6 * long, 0, h * .3), (r + 3.3 * long, 0, .3)], [.42, .4, .36], 6, 1)
                a.tube(second, [(r, 0, 2), (r + 2.9 * long, 0, h * .16)], .3, 6, 1)
                a.cyl(second, 1.1, .4, at(r + 3.3 * long, 0, -.1), 8, bevel=.1, angle=1)
            elif kind == "tentacle":
                path = [(r, 0, 3.4), (r + 1.7 * long, 0, 2.8), (r + 2.8 * long, 0, 1), (r + 4 * long, 0, .1), (r + 4.7 * long, 0, 1.2), (r + 4.1 * long, 0, 2.1)]
                a.tube(second, path, [.8, .72, .6, .46, .32, .1], 7, 1)
                for k in range(1, 4):
                    a.ball(glow, .24, at(path[k][0], 0, path[k][2] + .55), 1)
            elif kind == "gear":
                gear(a, trim, 2.3 * long, .7, 11, at(r + 1 * long, 0, h * .24, rx=90), .4)
                a.cyl(glow, .6 * long, .9, at(r + 1 * long, .45, h * .24, rx=90), 8, angle=1)
            elif kind == "ring":
                a.box(trim, 2.4 * long, .5, 1, at(r + 1.2 * long, 0, h * .3), .1, angle=1)
    if kind == "ring":
        a.torus(second, r + 2.5 * long, .62, at(z=h * .3 + .5), 26, 6, angle=1)
        a.torus(glow, r + 3.2 * long, .16, at(z=h * .3 + .5), 26, 4, angle=1)


def booster(a, kind, x, y, h, r, c):
    main, second, trim, glow = c
    with a.move(at(x, y, 0)):
        if kind == "tank":
            a.lathe(second, [(r * .8, 1.6), (r, 2.4), (r, h * .8), (0, h)], 9, angle=1)
            a.cyl(trim, r * 1.08, .5, at(z=h * .4), 9, angle=1)
        elif kind == "pod":
            a.lathe(main, [(r * .5, 1.4), (r * 1.1, h * .3), (r * .9, h * .62), (0, h * .9)], 8, angle=1)
            a.torus(glow, r * 1.06, .16, at(z=h * .34), 10, 4, angle=1)
        elif kind == "gem":
            a.crystal(glow, r, h, at(z=1.4), 6)
            a.cyl(trim, r * 1.04, .6, at(z=1.6), 6, angle=1)
        elif kind == "candy":
            for k in range(6):
                a.cyl((second, "White")[k % 2], r, h / 7 + .02, at(z=1.6 + k * h / 7), 9, angle=1)
            a.dome(glow, r, at(z=1.6 + 6 * h / 7), 9, 3, 1, 1)
        nozzle(a, r * .8, 1.2, z=.5, mat="Dark", rim=trim)
    mid = mix((0, 0, 0), (x, y, 0), .45)
    a.tube(trim, [(mid[0], mid[1], h * .5), (x * .85, y * .85, h * .5)], .3, 5, 1)


# name: colours (hull, second, trim, glow), hull (kind, radius, height, sides), nose, fins (kind, number, size), boosters (kind, number, height, radius), extra
FLEET = {
    "ToxicTanker": (("#7FC234", "#5B2F86", "#1E3B1C", "*B6FF2E"), ("barrel", 3.2, 11, 14), "dome", ("leg", 4, .9), ("tank", 2, 9, 1.2), "bubbles"),
    "VenomFang": (("#5B2F86", "#7FC234", "#CFA0F2", "*B6FF2E"), ("drop", 2.7, 12, 8), "needle", ("claw", 3, 1), None, "rings"),
    "SugarRush": (("#FF93C6", "#E0559B", "White", "*FFF07A"), ("bulb", 3, 11, 14), "swirl", ("swept", 4, .8), ("candy", 2, 8.6, 1), "stripes"),
    "JellyJet": (("#8FE8DD", "#E85D6C", "White", "*FFF07A"), ("hour", 3.1, 12, 12), "dome", ("ring", 3, .9), None, "stripes"),
    "DeepDiver": (("#137A9B", "#FF9A7D", "#FFE0B8", "*4DFFE1"), ("barrel", 3.4, 10, 14), "dome", ("tentacle", 5, 1), None, "portholes"),
    "TridentX": (("#36C1C9", "#0C3B57", "Gold", "*4DFFE1"), ("slim", 2.6, 13, 10), "trident", ("blade", 3, 1), ("pod", 2, 9, 1.1), "rings"),
    "MagmaCore": (("#3B2B2C", "#C22E16", "#A87A62", "*FF6A1F"), ("stack", 3.1, 11.5, 8), "cone", ("claw", 4, 1), None, "lava"),
    "EruptorMax": (("#C22E16", "#1D1416", "#FFC04D", "*FFD23E"), ("spire", 3.6, 13, 9), "crown", ("swept", 3, 1.1), ("tank", 3, 8, 1.1), "lava"),
    "JungleTotem": (("#A85E1E", "#45A24A", "#FFE27C", "*7DFFB0"), ("stack", 3, 12, 6), "skull", ("leaf", 6, 1), None, "faces"),
    "IronMule": (("#8499B0", "#D8621B", "#1B2430", "*35E0FF"), ("stack", 3.3, 11, 10), "drill", ("gear", 4, .9), ("tank", 2, 9.4, 1.3), "portholes"),
    "MechaOne": (("#D8621B", "#45566B", "#D6E2EE", "*35E0FF"), ("bottle", 3.1, 12, 8), "needle", ("leg", 3, 1.1), ("pod", 3, 9, 1.2), "rings"),
    "StormSpear": (("#2D3F92", "#FFD23E", "#BAD0FF", "*FFE93E"), ("slim", 2.4, 14.5, 8), "needle", ("bolt", 4, 1.1), None, "rings"),
    "ThunderGod": (("#5A79D6", "#2D3F92", "Gold", "*7CC8FF"), ("drop", 3.1, 12, 10), "crown", ("bolt", 3, 1.4), ("pod", 3, 8, 1), "halo"),
    "Reaper": (("#2C2146", "#DAD3E6", "#8A1B3A", "*FF3E6C"), ("spire", 3, 11.5, 8), "skull", ("blade", 4, 1), None, "rings"),
    "Nightmare": (("#8A1B3A", "#120E1E", "#9C86C8", "*B06BFF"), ("hour", 3.2, 12, 9), "skull", ("claw", 5, 1.1), ("gem", 2, 8, 1), "wings"),
    "HeavenWing": (("White", "#CFE6FA", "Gold", "*FFE48A"), ("bottle", 2.9, 12.5, 14), "cone", ("feather", 4, 1), None, "halo"),
    "Archangel": (("#CFE6FA", "White", "Gold", "*8FE6FF"), ("slim", 2.8, 14, 12), "crown", ("feather", 3, 1.3), ("pod", 2, 9.6, 1), "halo"),
    "RubyLance": (("#9E1430", "#E33352", "#E8BE66", "*FF4D6A"), ("spire", 2.8, 13, 6), "crystal", ("crystal", 6, 1), None, "rings"),
    "BloodDiamond": (("#E33352", "#4A0A1C", "Gold", "*FF9AA6"), ("bulb", 3.1, 12, 6), "crystal", ("blade", 4, 1.1), ("gem", 4, 8, .9), "halo"),
    "NeonRacer": (("#1E2470", "#F03CE0", "#8E9BFF", "*2EF2FF"), ("slim", 2.6, 14, 6), "needle", ("swept", 3, 1.3), ("tank", 2, 11, 1), "stripes"),
    "CyberWave": (("#F03CE0", "#0D1030", "#3C46C4", "*2EF2FF"), ("hour", 3, 13, 8), "drill", ("ring", 4, 1.1), ("gem", 2, 9, .9), "rings"),
    "DragonClaw": (("#98301A", "#D9602C", "Gold", "*FFB02E"), ("drop", 3, 12, 8), "dragon", ("claw", 4, 1.2), None, "wings"),
    "WyrmLord": (("#2A7058", "#C0F0CE", "Gold", "*5CFFB4"), ("spire", 3.4, 13, 9), "dragon", ("feather", 4, 1.1), ("tank", 2, 9, 1.1), "wings"),
    "ChronoTower": (("#C99A48", "#86602A", "#1E7C80", "*4DFFE6"), ("bottle", 3, 11, 10), "clock", ("gear", 3, 1.1), None, "rings"),
    "VoidEye": (("#1D1738", "#8E3AC0", "#E2A0FF", "*A24DFF"), ("hour", 3, 11, 8), "eye", ("tentacle", 6, 1.1), ("gem", 3, 7.6, .8), "halo"),
    "BlossomJet": (("#FFD3E2", "#C42E3E", "Gold", "*FF9AC8"), ("bottle", 2.9, 11.5, 12), "pagoda", ("leaf", 5, 1), None, "stripes"),
    "ShogunX": (("#3A1426", "#A62A22", "Gold", "*FFE08A"), ("stack", 3, 12, 6), "crown", ("blade", 4, 1.2), ("tank", 2, 9, 1.1), "faces"),
    "SeaWolf": (("#7A4A22", "#1F5E6E", "Gold", "*5CFFE0"), ("barrel", 3.3, 11, 10), "skull", ("claw", 4, 1), ("tank", 2, 9, 1.2), "portholes"),
    "GhostGalleon": (("#0E2E3A", "#3FA0A8", "#F2EAD8", "*5CFFE0"), ("hour", 3.2, 12.5, 9), "lantern", ("feather", 3, 1.2), ("pod", 2, 9, 1.1), "wings"),
    "Sporecap": (("#F8F0F4", "#C42E3E", "#FFD9B8", "*7CF0FF"), ("bulb", 3, 11, 12), "shroom", ("tentacle", 5, .9), None, "bubbles"),
    "MycoKing": (("#3E3F9E", "#7A78E0", "Gold", "*FFB84D"), ("drop", 3.1, 12, 9), "shroom", ("leaf", 6, 1.2), ("pod", 3, 8, 1), "halo"),
    "BrickRocket": (("#E0322E", "#2468D8", "#FFE05A", "*5CFF7A"), ("stack", 3.1, 11, 4), "brick", ("swept", 4, 1), ("tank", 2, 9, 1.2), "stripes"),
    "WindUpHero": (("#2468D8", "#E0322E", "Gold", "*FFE93E"), ("barrel", 3.2, 11.5, 14), "dome", ("gear", 4, 1.1), ("candy", 2, 8.6, 1), "portholes"),
    "SoulFerry": (("#1E5A54", "#0E2A2A", "#8EA2A4", "*7CFFC8"), ("spire", 3.2, 12, 8), "lantern", ("blade", 5, 1), None, "rings"),
    "Banshee": (("#C4F5DE", "#3A3E6A", "#8EA2A4", "*B8C8FF"), ("slim", 2.6, 14, 8), "skull", ("tentacle", 4, 1.2), ("gem", 2, 8.4, .9), "wings"),
    "ZeusBolt": (("White", "#4F7FD0", "Gold", "*FFE27A"), ("slim", 2.8, 13.5, 12), "trident", ("bolt", 4, 1.3), ("pod", 2, 9, 1), "rings"),
    "Parthenon": (("#E6E0D6", "#D09A28", "Gold", "*8FD4FF"), ("bottle", 3.2, 12, 14), "crown", ("feather", 4, 1.2), ("tank", 4, 8.6, 1), "halo"),
    "BigTop": (("#D02238", "#D02238", "Gold", "*FFD23E"), ("bulb", 3.2, 11.5, 12), "tent", ("swept", 4, .9), ("candy", 4, 8, .9), "stripes"),
    "Harlequin": (("#6A2AA8", "#D02238", "#FFF6F0", "*FF5CD0"), ("hour", 3.2, 12.5, 8), "swirl", ("claw", 5, 1.2), ("pod", 2, 9, 1.1), "faces"),
    "Borealis": (("#1C5080", "#3FA0B8", "#EEF8FC", "*5CFFB0"), ("drop", 3, 12.5, 10), "crystal", ("feather", 3, 1.3), None, "rings"),
    "NorthStar": (("#EEF8FC", "#7A2EA0", "#B0F4E4", "*E07CFF"), ("spire", 3.1, 13, 6), "star", ("crystal", 5, 1.2), ("gem", 2, 9, 1), "halo"),
    "PulsarX": (("#24305E", "#FF9A2E", "#848CA6", "*5CB8FF"), ("stack", 3.2, 12, 8), "drill", ("ring", 4, 1.2), ("pod", 4, 8.4, 1), "lava"),
    "StarEngine": (("#C24A0E", "#1A3A8E", "Gold", "*FFF4C0"), ("bulb", 3.3, 13, 10), "eye", ("swept", 4, 1.4), ("tank", 4, 9.4, 1.1), "lava"),
    "FirstLight": (("#ECE4FF", "#6A54C0", "Gold", "*FFF0A0"), ("bottle", 3, 13, 14), "star", ("feather", 4, 1.3), ("gem", 2, 9, 1), "halo"),
    "Creator": (("#3A2A6E", "#D08E2C", "Gold", "*FFF0A0"), ("spire", 3.6, 14, 10), "star", ("blade", 6, 1.3), ("pod", 3, 9.4, 1.2), "wings"),
}


def extra(a, kind, hull, c, sides):
    main, second, trim, glow = c
    if kind == "rings":
        for k in (.24, .5, .8):
            a.torus(glow, hull.at(k) + .1, .2, at(z=hull.z(k)), max(sides, 10), 4, angle=1)
    elif kind == "stripes":
        for i in range(12):
            k = .1 + i * .068
            t = math.radians(i * 32)
            a.ball(glow if i % 3 else trim, .5, at(hull.at(k) * .97 * math.cos(t), hull.at(k) * .97 * math.sin(t), hull.z(k)), 1, angle=1)
        for k in (.3, .62):
            a.cyl(trim, hull.at(k) + .14, .7, at(z=hull.z(k)), 16, angle=1)
    elif kind == "bubbles":
        for i in range(11):
            t, k = i * 2.4, .16 + .07 * i
            a.ball(glow, .42 + .2 * (i % 3), at(hull.at(k) * math.cos(t), hull.at(k) * math.sin(t), hull.z(k)), 1, angle=1)
        a.cyl(trim, hull.at(.5) + .12, .8, at(z=hull.z(.5)), 14, angle=1)
    elif kind == "portholes":
        for i, m in a.ring(6, 0, 30):
            with m:
                a.cyl(trim, .74, .5, at(hull.at(.42) - .2, 0, hull.z(.42), ry=90), 9, angle=1)
                a.cyl(glow, .5, .62, at(hull.at(.42) - .2, 0, hull.z(.42), ry=90), 9, angle=1)
        for k in (.16, .84):
            a.cyl(second, hull.at(k) + .16, .8, at(z=hull.z(k)), 14, angle=1)
    elif kind == "lava":
        for i in range(sides):
            t = math.radians(360 / sides * i)
            pts = [((hull.at(k) + .06) * math.cos(t + d), (hull.at(k) + .06) * math.sin(t + d), hull.z(k)) for k, d in ((.04, .1), (.2, -.08), (.36, .12), (.5 + .12 * (i % 3), 0))]
            a.tube(glow, pts, [.34, .3, .24, .08], 4, 1)
    elif kind == "faces":
        for k, (z, eyes) in enumerate(((.16, trim), (.46, glow), (.8, trim))):
            r = hull.at(z)
            for s in (1, -1):
                a.box(eyes, .9, .4, .6, at(s * r * .4, -r * .9, hull.z(z)), .08, angle=1)
            a.box(second, r * 1.1, .5, .5, at(0, -r * .92, hull.z(z) - 1), .08, angle=1)
            a.hull(second, [(0, -r * 1.35, hull.z(z) - .3), (.4, -r * .8, hull.z(z) - .5), (-.4, -r * .8, hull.z(z) - .5), (0, -r * .8, hull.z(z) + .6)])
    elif kind == "wings":
        with a.move(at(0, .3, hull.z(.42) - 3.4, s=1.25)):
            for s in (1, -1):
                with a.move(at(s=(s, 1, 1))):
                    wing(a, trim, [second, main], [(4.2, .9, 6.8), (4.8, 1.2, 4.6), (3.6, 1.4, 2.6)], (2.3, .4, 5.8), (.6, .2, 3.8), (.9, .8, 2.2), .2, .45, glow)
    if kind == "halo":
        a.torus(glow, hull.r * 1.75, .2, at(z=hull.z(.74), rx=14, ry=8), 28, 4, angle=1)
        a.torus(trim, hull.r * 2, .14, at(z=hull.z(.74), rx=-12, ry=-10), 28, 4, angle=1)


def craft(name, colours, shape, top, fin, side, more):
    kind, r, h, sides = shape
    hull = Hull(kind, r, h)
    main, second, trim, glow = colours
    foot = hull.at(0)
    around = [] if not side else [(math.cos(t) * (hull.at(.3) + side[3] * 1.05), math.sin(t) * (hull.at(.3) + side[3] * 1.05)) for t in (2 * math.pi * i / side[1] + (0 if side[1] % 2 == 0 else math.pi / 2) for i in range(side[1]))]

    def draw(a):
        rows = [(r * q, FOOT + h * k) for k, q in hull.rows]
        for (r0, z0), (r1, z1) in zip(rows, rows[1:]):
            if z1 > z0:
                a.lathe(main, [(r0, z0), (r1, z1)], sides, angle=40 if sides > 10 else 1)
        nozzle(a, foot * .78, 1.7, mat="Dark", rim=trim)
        nose(a, top, hull.at(1), hull.z(1) - .05, colours)
        fins(a, fin[0], fin[1], hull, colours, fin[2], 90 if fin[1] % 2 else 45 if fin[1] == 4 else 30)
        for x, y in around:
            booster(a, side[0], x, y, side[2], side[3], colours)
        if more not in ("faces", "portholes"):
            window(a, hull.at(.68) * .42, hull.at(.68) * .86, hull.z(.68), trim, "Window+")
        extra(a, more, hull, colours, sides)
    ROCKETS[name] = (draw, ((0, 0, .1, foot * .7), *[(x, y, .6, side[3] * .75) for x, y in around]))


for name, row in FLEET.items():
    craft(name, *row)
