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


def meshes(name):
    out = {}
    for part, clear, angle, points, tris, colours in rbxm.model(os.path.join(FOLDER, name + ".rbxm")):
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
        me.materials.append(R.material("vertex", mat="Neon" if part.startswith("Glow") else "SmoothPlastic", alpha=clear))
        out[part] = me
    return out
