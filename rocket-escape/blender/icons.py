"""Transparent pictures of models with the camera of Kit.icon: for the screenshots of tests/ui and for Figma.
python blender/icons.py <out dir> <model> [<model> ...]"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from mathutils import Vector
import render
from kit import Asset
from assets import PACKS

def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi

def main():
    out, names = sys.argv[1], sys.argv[2:]
    os.makedirs(out, exist_ok=True)
    everything = {k: v for pack in PACKS.values() for k, v in pack.items()}
    for name in names:
        path = os.path.join(out, name + ".png")
        if name not in everything:
            print("no model", name); continue
        render.reset()
        render.setup(256, 256, samples=16, sky=("FFFFFF", .75), sun=2.4, sun_dir=(41, 0, 35), transparent=True, sun_color="FFFFFF")
        a = Asset(name); everything[name][0](a)
        objs = render.spawn(a.finish())
        bpy.context.view_layer.update()
        lo, hi = bounds(objs)
        c, s = (lo + hi) / 2, hi - lo
        radius = max(s.z, math.hypot(s.x, s.y) * .92) / 2
        d = radius / math.tan(math.radians(11)) * 1.08 + s.y / 2
        t, e = math.radians(-28), math.radians(14)
        direction = Vector((math.sin(t) * math.cos(e), -math.cos(t) * math.cos(e), math.sin(e)))
        render.camera(c + direction * d, c, fov=22)
        render.shoot(path)
main()
