"""People of the city: rounded wooden-toy figures, 5 studs tall, the front is -Y. zone 1: the coat, coloured by the game."""
from kit import at

PEOPLE = {}


def person(fn):
    PEOPLE[fn.__name__] = (fn, None)
    return fn


def legs(a, trousers="#3A4256", shoes="#262D3A"):
    for s in (1, -1):
        a.cyl(trousers, .42, 1.5, at(s * .5, 0, .3), seg=10)
        a.box(shoes, .8, 1.25, .45, at(s * .5, -.18, 0), bevel=.12)


def head(a, skin, z=3.75, smile=True):
    a.ball(skin, .95, at(0, 0, z + .75), sub=2)
    for s in (1, -1):
        a.ball("#262D3A", .13, at(s * .34, -.86, z + .85), sub=1)
        a.ball(skin, .2, at(s * .95, 0, z + .7), sub=1)
    a.ball(skin, .16, at(0, -.96, z + .66), sub=1)
    if smile:
        a.tube("#A4483C", [(-.28, -.88, z + .42), (0, -.93, z + .34), (.28, -.88, z + .42)], .055, seg=5)


@person
def Passenger(a):
    legs(a)
    a.zone = 1
    a.lathe("#D9A98C", [(1.05, 1.5), (1.0, 2.2), (.82, 3.3), (.45, 3.8)], 12)
    a.tube("#D9A98C", [(.8, 0, 3.4), (1.35, -.1, 2.7), (1.3, -.5, 2)], .3, seg=8)
    a.tube("#D9A98C", [(-.8, 0, 3.4), (-1.6, -.2, 3.9), (-1.75, -.3, 4.9)], .3, seg=8)  # waves
    a.zone = 0
    a.ball("#E8B996", .32, at(1.3, -.6, 1.85), sub=1)
    a.ball("#E8B996", .32, at(-1.78, -.3, 5.1), sub=1)
    head(a, "#E8B996")
    a.lathe("#3A4256", [(1.02, 4.8), (.95, 5.2), (.55, 5.55), (.1, 5.65)], 12)
    a.box("#3A4256", 1.5, .8, .14, at(0, -.95, 4.8), bevel=.05)
    a.box("#A9764E", 1.2, .7, 1.0, at(1.5, -.55, .7), bevel=.12)


@person
def Mira(a):
    """The dispatcher of Kite Cabs: violet pilot jacket, copper hair in the wind, headset, yellow scarf."""
    legs(a, "#F4F1EA", "#8A5E3C")
    a.lathe("#5B3FA0", [(1.0, 1.6), (.95, 2.1), (.86, 3.3), (.45, 3.8)], 12)
    a.box("#F2C14E", .18, .3, 1.7, at(0, -.86, 1.7, rx=-4), bevel=0)
    for s in (1, -1):
        a.tube("#5B3FA0", [(s * .8, 0, 3.4), (s * 1.4, -.05, 2.8), (s * 1.0, -.55, 2.2)], .3, seg=8)
        a.ball("#C98A62", .3, at(s * .85, -.72, 2.15), sub=1)
    a.torus("#F2C14E", .62, .26, at(0, 0, 3.75), seg=14, tseg=8)
    a.hull("#F2C14E", [(x, y, z) for y in (.5, .7) for x, z in ((.3, 3.9), (.3, 3.45), (2.6, 4.3), (2.5, 3.7))])
    head(a, "#C98A62")
    # hair blown to one side
    a.ball("#C8602E", 1.02, at(.08, .2, 4.68), sub=2)
    for x, y, z, r in ((.95, .25, 4.7, .62), (1.55, .3, 4.95, .5), (2.05, .35, 5.2, .36), (.75, .3, 4.1, .5), (-.35, -.35, 5.25, .5), (.35, -.4, 5.3, .5)):
        a.ball("#C8602E" if r > .45 else "#DD7A42", r, at(x, y, z), sub=1)
    a.torus("#262D3A", 1.05, .09, at(0, .05, 4.6, rx=90), seg=16, tseg=6)
    a.cyl("#262D3A", .3, .22, at(-1.0, 0, 4.45, ry=-90), seg=12)
    a.tube("#262D3A", [(-1.05, -.1, 4.35), (-.85, -.8, 4.0), (-.4, -1.02, 4.02)], .06, seg=5)
    a.box("#2B7F86", .9, .22, 1.2, at(-.6, -.98, 2.1, rx=20), bevel=.05)
