"""Models of the game files as Blender meshes, in Blender axes: {part name: mesh with its material}"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
import rbxm
import render as R

FOLDER = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/models")


def linear(c):
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


def meshes(name, color=None, clear=0, glow=None, bands=None):
    """color: paints the whole model (silhouettes); clear: transparency; glow: paints only the Neon parts;
    bands: colours of the rings of SkyAir, {number of the ring: colour}"""
    out = {}
    for part, own, angle, points, tris, colours in rbxm.model(os.path.join(FOLDER, name + ".rbxm")):
        if bands:
            hexa = bands[str(round(colours[0][0] * 25.5))]
            colours = [[int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]] * len(tris)
        bm = bmesh.new()
        paint = bm.loops.layers.float_color.new("Paint")
        vs = [bm.verts.new((-x, z, y)) for x, y, z in points]
        for t, c in zip(tris, colours):
            if len(set(t)) == 3:
                try:
                    f = bm.faces.new([vs[i] for i in t])
                except ValueError:
                    continue
                for l in f.loops:
                    l[paint] = (*linear(c), 1)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
        bm.normal_update()
        for f in bm.faces:
            f.smooth = angle > 0
        for e in bm.edges:
            e.smooth = len(e.link_faces) == 2 and math.degrees(e.calc_face_angle(0)) <= angle
        me = bpy.data.meshes.new(f"{name}__{part}")
        bm.to_mesh(me)
        bm.free()
        see = max(own, clear)
        if glow and part.startswith("Glow"):
            me.materials.append(R.material("part", glow.upper(), "Neon", see))
        elif color:
            me.materials.append(R.material("part", color.upper(), "Neon" if name.startswith("Flame") else "SmoothPlastic", see))
        else:
            me.materials.append(R.material("vertex", mat="Neon" if part.startswith("Glow") else "SmoothPlastic", alpha=see))
        out[f"{part}{len(out)}"] = me  # a ground has several parts with one name
    return out
