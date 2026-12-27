"""Black plates behind the 3D icons of the interface: the shape of the model seen by the icon camera, a little wider.
Edge<Name> stands behind the model <Name>, so the icon gets a thick even outline like a sticker."""
import math
import numpy as np
from shapely.geometry import MultiPoint, Polygon, box
from shapely.ops import unary_union
from kit import Asset, area, clean, split

FOV, TURN, TILT = 22, -28, 14  # the camera of Kit.icon
EDGE = .036  # width of the outline, share of the picture
FILL = 1 - EDGE * 2 - .012  # the model takes this share of the picture, the outline takes the rest
HOLE = .004  # smaller openings are filled
COLOR = "#0B0B12"
HALF = math.tan(math.radians(FOV / 2))
t, e = math.radians(TURN), math.radians(TILT)
FORWARD = -np.array((math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e)))
RIGHT = np.cross(FORWARD, (0, 0, 1))
RIGHT /= np.linalg.norm(RIGHT)
UP = np.cross(RIGHT, FORWARD)


def picture(points, eye):
    """Places on the picture (-1 .. 1) and depths."""
    p = points - eye
    z = p @ FORWARD
    return np.stack((p @ RIGHT / z / HALF, p @ UP / z / HALF), 1), z


def camera(asset):
    """Where the camera of the icon stands: the model fills the picture."""
    points = np.concatenate([p.world() for g in asset.groups.values() for p in g])
    centre = (points.min(0) + points.max(0)) / 2
    distance = np.linalg.norm(points - centre, axis=1).max() / HALF * 1.2
    for _ in range(6):
        eye = centre - FORWARD * distance
        flat, _ = picture(points, eye)
        lo, hi = flat.min(0), flat.max(0)
        middle = (lo + hi) / 2 * HALF * distance
        centre = centre + RIGHT * middle[0] + UP * middle[1]
        distance *= (hi - lo).max() / 2 / FILL
    return centre - FORWARD * distance


def silhouette(asset, eye):
    """Shape of the model on the picture and the depth of its farthest point."""
    shapes, far = [], 0
    for pieces in asset.groups.values():
        for piece in pieces:
            flat, z = picture(piece.world(), eye)
            far = max(far, z.max())
            shapes.append(MultiPoint(flat).convex_hull.buffer(1e-4))
    return unary_union(shapes), far


def simple(shape):
    """Polygons without holes: a shape with a hole is cut in two through it."""
    out = []
    for part in getattr(shape, "geoms", [shape]):
        if part.is_empty or part.area < 1e-5 or not isinstance(part, Polygon):
            continue
        if part.interiors:
            x0, y0, x1, y1 = part.bounds
            cut = Polygon(part.interiors[0]).centroid.x
            for half in (box(x0 - 1, y0 - 1, cut, y1 + 1), box(cut, y0 - 1, x1 + 1, y1 + 1)):
                out += simple(part.intersection(half))
        else:
            out.append(part)
    return out


def outline(a, source):
    model = Asset(a.name)
    source(model)
    eye = camera(model)
    shape, far = silhouette(model, eye)
    shape = shape.buffer(EDGE * 2, quad_segs=6)
    shape = unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > HOLE * 4]) for p in getattr(shape, "geoms", [shape])]).simplify(.004)
    near, thick = far * 1.004, far * .004
    for part in simple(shape):
        p = clean([(float(x), float(y)) for x, y in part.exterior.coords[:-1]], 1e-5)
        if area(p) < 0:
            p.reverse()
        for piece, _ in split(p):
            a.hull(COLOR, [tuple(eye + (RIGHT * x * HALF + UP * y * HALF + FORWARD) * near + FORWARD * d) for x, y in piece for d in (0, thick)])


def plates(packs, names):
    everything = {name: fn for pack in packs for name, (fn, _) in pack.items()}
    return {"Edge" + name: ((lambda a, fn=everything[name]: outline(a, fn)), None) for name in names}
