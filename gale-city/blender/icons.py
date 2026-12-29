"""Transparent pictures of icons as Kit.icon shows them: for the screenshots of tests/ui and for Figma.
python blender/icons.py <out dir> <model> [<model> ...]"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw
from scipy.spatial import ConvexHull
import render
from kit import Asset, look
from assets import PACKS

SIZE = 256
FOV, TURN, TILT = 22, -28, 14  # the camera of Kit.icon
HALF = math.tan(math.radians(FOV / 2))
FILL = .95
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




def flat(a, path):
    """Stickers have no light: their layers are drawn one over another."""
    rows = [(p.world(), look(color)[0]) for (color, _), pieces in a.groups.items() for p in pieces]
    lo, hi = a.bounds()
    big = SIZE * 4
    scale, centre = big / max(hi[0] - lo[0], hi[2] - lo[2]) * .97, (lo + hi) / 2
    image = Image.new("RGBA", (big, big))
    draw = ImageDraw.Draw(image)
    for points, color in sorted(rows, key=lambda row: -row[0][:, 1].min()):
        q = points[:, (0, 2)]
        draw.polygon([((x - centre[0]) * scale + big / 2, big / 2 - (z - centre[2]) * scale) for x, z in q[ConvexHull(q).vertices]], fill="#" + color)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(path)


def solid(a, path):
    render.reset()
    render.setup(SIZE, SIZE, samples=16, sky=("FFFFFF", .75), sun=2.4, sun_dir=(41, 0, 35), transparent=True, sun_color="FFFFFF")
    render.spawn(a.finish())
    eye = camera(a)
    render.camera(Vector(eye), Vector(eye + FORWARD), fov=FOV)
    render.shoot(path)


def main():
    out, names = sys.argv[1], sys.argv[2:]
    os.makedirs(out, exist_ok=True)
    everything = {k: v for pack in PACKS.values() for k, v in pack.items()}
    for name in names:
        path = os.path.join(out, name + ".png")
        if name not in everything:
            print("no model", name)
            continue
        a = Asset(name)
        everything[name][0](a)
        if name.startswith("Sticker"):
            flat(a, path)
            continue
        solid(a, path)


if __name__ == "__main__":
    main()
