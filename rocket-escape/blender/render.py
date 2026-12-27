"""Preview renders with Cycles on the CPU."""
import math
import bpy
from mathutils import Vector
from kit import look


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]


AIR = None  # (colour, distance at which it hides 63 percent), see sky()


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
    if AIR:  # haze, like Lighting.Atmosphere
        t = m.node_tree
        far, power, mix, glow = (t.nodes.new(k) for k in ("ShaderNodeCameraData", "ShaderNodeMath", "ShaderNodeMixShader", "ShaderNodeEmission"))
        power.operation, power.use_clamp = "MULTIPLY_ADD", True
        power.inputs[1].default_value, power.inputs[2].default_value = 1 / AIR[1], -AIR[2] / AIR[1]
        curve = t.nodes.new("ShaderNodeMath")
        curve.operation = "POWER"
        curve.inputs[1].default_value = .8
        glow.inputs[0].default_value = (*srgb(AIR[0]), 1)
        t.links.new(far.outputs["View Distance"], power.inputs[0])
        t.links.new(power.outputs[0], curve.inputs[0])
        limit = t.nodes.new("ShaderNodeMath")
        limit.operation = "MULTIPLY"
        limit.inputs[1].default_value = AIR[3]
        t.links.new(curve.outputs[0], limit.inputs[0])
        t.links.new(limit.outputs[0], mix.inputs[0])
        t.links.new(b.outputs[0], mix.inputs[1])
        t.links.new(glow.outputs[0], mix.inputs[2])
        t.links.new(mix.outputs[0], t.nodes["Material Output"].inputs[0])
    return m


def sky(top, horizon, haze=2600, near=250, most=.9, strength=1):
    """A sky that is lighter at the horizon; call it after setup() and before the materials are made."""
    global AIR
    AIR = (horizon, haze, near, most) if haze else None
    t = bpy.context.scene.world.node_tree
    bg = t.nodes["Background"]
    co, split, ramp = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeSeparateXYZ"), t.nodes.new("ShaderNodeValToRGB")
    t.links.new(co.outputs["Generated"], split.inputs[0])
    t.links.new(split.outputs["Z"], ramp.inputs[0])
    t.links.new(ramp.outputs[0], bg.inputs[0])
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[0].position = (*srgb(horizon), 1), .0
    ramp.color_ramp.elements[1].color, ramp.color_ramp.elements[1].position = (*srgb(top), 1), .42
    bg.inputs[1].default_value = strength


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
