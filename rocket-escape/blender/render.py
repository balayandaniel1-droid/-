"""Preview renders with Cycles on the CPU."""
import math
import bpy
from mathutils import Vector
from kit import look


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


def material(name, color=None, mat=None, alpha=None):
    key = f"{name}_{color}_{mat}_{alpha}"
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    hx, rm, tr = ("FFFFFF", "SmoothPlastic", 0) if name in ("part", "vertex") else look(name)
    hx, rm, tr = color or hx, mat or rm, tr if alpha is None else alpha
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    c = (*srgb(hx), 1)
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = .45
    b.inputs["Specular IOR Level"].default_value = .25
    if rm == "Neon":
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = 1.6 if name != "vertex" else 1
    if name == "vertex":  # colours are painted on the mesh
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.layer_name = "Paint"
        m.node_tree.links.new(a.outputs[0], b.inputs["Emission Color" if rm == "Neon" else "Base Color"])
        if rm == "Neon":
            b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    if tr > 0:
        b.inputs["Alpha"].default_value = 1 - tr
        b.inputs["Roughness"].default_value = .1
    return m


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def spawn(meshes, loc=(0, 0, 0), rz=0, scale=1, tint=None):
    obs = []
    for mat, me in meshes.items():
        ob = bpy.data.objects.new(me.name, me)
        if not me.materials:
            me.materials.append(material((tint or {}).get(mat, mat)))
        ob.location = loc
        ob.rotation_euler = (0, 0, math.radians(rz))
        ob.scale = (scale,) * 3
        bpy.context.scene.collection.objects.link(ob)
        obs.append(ob)
    return obs


def setup(w, h, samples=24, sky=("5AA8FF", 1.0), sun=3.2, sun_dir=(50, 0, 35), transparent=False, sun_color="FFF3DC"):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 4
    s.cycles.transparent_max_bounces = 8
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.film_transparent = transparent
    s.view_settings.view_transform = "Standard"
    wd = bpy.data.worlds.new("w")
    s.world = wd
    wd.use_nodes = True
    bg = wd.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*srgb(sky[0]), 1)
    bg.inputs[1].default_value = sky[1]
    l = bpy.data.lights.new("sun", "SUN")
    l.energy, l.angle, l.color = sun, .05, srgb(sun_color)
    o = bpy.data.objects.new("sun", l)
    o.rotation_euler = [math.radians(x) for x in sun_dir]
    s.collection.objects.link(o)


def camera(pos, target, fov=40, ortho=None):
    c = bpy.data.cameras.new("cam")
    c.clip_end = 20000
    c.sensor_fit = "VERTICAL"
    c.angle = math.radians(fov)
    if ortho:
        c.type, c.ortho_scale = "ORTHO", ortho
        c.sensor_fit = "AUTO"
    o = bpy.data.objects.new("cam", c)
    o.location = pos
    o.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    bpy.context.scene.camera = o


def shoot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
