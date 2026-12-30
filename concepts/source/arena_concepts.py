"""Builds one arena concept in Blender and renders it.
Usage: blender -b -P arena_concepts.py -- <sanctum|neon|coliseum|moonhall> <output folder> <scale percent>
"""
import bpy, sys, math, random
from mathutils import Vector

THEME, OUT, SCALE = sys.argv[sys.argv.index("--") + 1:][:3]
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
COL = scene.collection
TAU = math.tau


def hexc(h, a=1.0):
    h = h.lstrip("#")
    lin = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return tuple(lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)) + (a,)


# ---------- materials ----------
_mats = {}


def toon(light, shade, vary=0.10, paint=0.12, scale=0.5, soft=0.10, pool=0.0):
    """Two-tone cel shading with a painterly color variation."""
    key = (light, shade, vary, paint, scale, pool)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("toon_" + light)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    N = lambda t, **k: _node(n, t, k)
    diff = N("ShaderNodeBsdfDiffuse"); diff.inputs[0].default_value = (1, 1, 1, 1)
    s2r = N("ShaderNodeShaderToRGB"); l.new(diff.outputs[0], s2r.inputs[0])
    sep = N("ShaderNodeSeparateColor"); l.new(s2r.outputs[0], sep.inputs[0])
    mn = N("ShaderNodeMath", operation="MINIMUM"); l.new(sep.outputs[0], mn.inputs[0]); l.new(sep.outputs[1], mn.inputs[1])
    mn2 = N("ShaderNodeMath", operation="MINIMUM"); l.new(mn.outputs[0], mn2.inputs[0]); l.new(sep.outputs[2], mn2.inputs[1])
    ramp = N("ShaderNodeValToRGB"); e = ramp.color_ramp.elements
    e[0].position = 0.30; e[0].color = (0, 0, 0, 1); e[1].position = 0.30 + soft; e[1].color = (1, 1, 1, 1)
    l.new(mn2.outputs[0], ramp.inputs[0])
    ao = N("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.7
    aor = N("ShaderNodeValToRGB"); ae = aor.color_ramp.elements
    ae[0].position = 0.35; ae[0].color = (0.45, 0.45, 0.45, 1); ae[1].position = 0.85; ae[1].color = (1, 1, 1, 1)
    l.new(ao.outputs["AO"], aor.inputs[0])
    fac = N("ShaderNodeMix"); fac.data_type = "RGBA"
    fac.inputs[6].default_value = hexc(shade); fac.inputs[7].default_value = hexc(light)
    l.new(ramp.outputs[0], fac.inputs[0])
    # painterly variation, in world space so neighbouring pieces differ
    geo = N("ShaderNodeNewGeometry")
    noise = N("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = scale; noise.inputs["Detail"].default_value = 3
    noise.inputs["Distortion"].default_value = 1.2
    l.new(geo.outputs["Position"], noise.inputs["Vector"])
    info = N("ShaderNodeObjectInfo")
    val = N("ShaderNodeMath", operation="MULTIPLY_ADD")
    val.inputs[1].default_value = paint * 2; val.inputs[2].default_value = 1 - paint
    l.new(noise.outputs[0], val.inputs[0])
    rnd = N("ShaderNodeMath", operation="MULTIPLY_ADD")
    rnd.inputs[1].default_value = vary * 2; rnd.inputs[2].default_value = 1 - vary
    l.new(info.outputs["Random"], rnd.inputs[0])
    mul = N("ShaderNodeMath", operation="MULTIPLY"); l.new(val.outputs[0], mul.inputs[0]); l.new(rnd.outputs[0], mul.inputs[1])
    if pool:  # brighter toward the arena center, like moonlight through an open roof
        flatpos = N("ShaderNodeVectorMath", operation="MULTIPLY"); flatpos.inputs[1].default_value = (1, 1, 0)
        l.new(geo.outputs["Position"], flatpos.inputs[0])
        dist = N("ShaderNodeVectorMath", operation="LENGTH"); l.new(flatpos.outputs[0], dist.inputs[0])
        rng = N("ShaderNodeMapRange"); rng.interpolation_type = "SMOOTHSTEP"
        for idx, v in ((1, 4.0), (2, 19.0), (3, 1 + pool), (4, 1 - pool)): rng.inputs[idx].default_value = v
        l.new(dist.outputs["Value"], rng.inputs[0])
        mul2 = N("ShaderNodeMath", operation="MULTIPLY"); l.new(mul.outputs[0], mul2.inputs[0]); l.new(rng.outputs[0], mul2.inputs[1])
        mul = mul2
    hsv = N("ShaderNodeHueSaturation"); l.new(fac.outputs[2], hsv.inputs["Color"]); l.new(mul.outputs[0], hsv.inputs["Value"])
    aom = N("ShaderNodeMix"); aom.data_type = "RGBA"; aom.blend_type = "MULTIPLY"; aom.inputs[0].default_value = 1
    l.new(hsv.outputs[0], aom.inputs[6]); l.new(aor.outputs[0], aom.inputs[7])
    # colored light spill: only the saturated part of the light is added
    sub = N("ShaderNodeMix"); sub.data_type = "RGBA"; sub.blend_type = "SUBTRACT"; sub.inputs[0].default_value = 1
    l.new(s2r.outputs[0], sub.inputs[6]); l.new(mn2.outputs[0], sub.inputs[7])
    add = N("ShaderNodeMix"); add.data_type = "RGBA"; add.blend_type = "ADD"; add.inputs[0].default_value = 0.35
    l.new(aom.outputs[2], add.inputs[6]); l.new(sub.outputs[2], add.inputs[7])
    em = N("ShaderNodeEmission"); l.new(add.outputs[2], em.inputs[0])
    out = N("ShaderNodeOutputMaterial"); l.new(em.outputs[0], out.inputs[0])
    _mats[key] = m
    return m


def _node(nodes, t, props):
    node = nodes.new(t)
    for k, v in props.items():
        setattr(node, k, v)
    return node


def flat(color, strength=1.0, alpha=1.0):
    key = ("flat", color, strength, alpha)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("flat_" + color); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links; n.clear()
    em = n.new("ShaderNodeEmission"); em.inputs[0].default_value = hexc(color); em.inputs[1].default_value = strength
    out = n.new("ShaderNodeOutputMaterial")
    if alpha < 1:
        tr = n.new("ShaderNodeBsdfTransparent"); mx = n.new("ShaderNodeMixShader"); mx.inputs[0].default_value = alpha
        l.new(tr.outputs[0], mx.inputs[1]); l.new(em.outputs[0], mx.inputs[2]); l.new(mx.outputs[0], out.inputs[0])
        m.surface_render_method = "BLENDED"
    else:
        l.new(em.outputs[0], out.inputs[0])
    _mats[key] = m
    return m


OUTLINE = flat("1a1420"); OUTLINE.use_backface_culling = True; OUTLINE.use_backface_culling_shadow = True


# ---------- geometry ----------
def mesh(name, verts, faces, mat, loc=(0, 0, 0), rot=(0, 0, 0), bevel=0, edge=None, outline=0, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.update()
    o = bpy.data.objects.new(name, me); o.location = loc; o.rotation_euler = rot; COL.objects.link(o)
    me.materials.append(mat)
    if smooth:
        for p in me.polygons: p.use_smooth = True
    if bevel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bevel; b.segments = 1; b.limit_method = "ANGLE"
        if edge:
            me.materials.append(edge); b.material = 1
    if outline:
        me.materials.append(OUTLINE); s = o.modifiers.new("o", "SOLIDIFY")
        s.thickness = outline; s.offset = 1; s.use_flip_normals = True; s.use_rim = False
        s.material_offset = len(me.materials) - 1
    return o


def box(size, loc, mat, rot=(0, 0, 0), **k):
    x, y, z = (s / 2 for s in size)
    v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return mesh("box", v, f, mat, loc, rot, **k)


def prism(profile, loc, mat, n=12, rot=(0, 0, 0), **k):
    """Solid of revolution from (radius, height) pairs."""
    v, f = [], []
    for r, z in profile:
        v += [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), z) for i in range(n)]
    for j in range(len(profile) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            f.append((a, b, b + n, a + n))
    f.append(tuple(reversed(range(n)))); f.append(tuple(range(len(v) - n, len(v))))
    return mesh("prism", v, f, mat, loc, rot, **k)


def wedge(r0, r1, a0, a1, h, mat, z=0.0, steps=4, loc=(0, 0), **k):
    """One curved paving stone."""
    pts = [(r1 * math.cos(a0 + (a1 - a0) * i / steps), r1 * math.sin(a0 + (a1 - a0) * i / steps)) for i in range(steps + 1)]
    if r0 > 0.01:
        pts += [(r0 * math.cos(a1 - (a1 - a0) * i / steps), r0 * math.sin(a1 - (a1 - a0) * i / steps)) for i in range(steps + 1)]
    else:
        pts.append((0, 0))
    return poly(pts, h, mat, z, loc, **k)


def poly(pts, h, mat, z=0.0, loc=(0, 0), rot=0.0, **k):
    n = len(pts)
    v = [(x, y, 0) for x, y in pts] + [(x, y, h) for x, y in pts]
    f = [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    return mesh("poly", v, f, mat, (loc[0], loc[1], z), (0, 0, rot), **k)


def paving_ring(r0, r1, count, mats, h=0.04, z=0.0, gap=0.03, phase=0.0, bevel=0.03, edge=None, loc=(0, 0)):
    for i in range(count):
        a0, a1 = TAU * i / count + phase, TAU * (i + 1) / count + phase
        g = gap / ((r0 + r1) / 2 + 0.01)
        wedge(r0, r1, a0 + g, a1 - g, h + random.uniform(0, 0.012), mats[i % len(mats)], z,
              steps=max(1, int(48 / count) + 1), loc=loc, bevel=bevel, edge=edge)


def blob(loc, r, mat, squash=0.8, sub=2, jitter=0.12, outline=0.0):
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts:
        v.co *= 1 + random.uniform(-jitter, jitter); v.co.z *= squash
    me = bpy.data.meshes.new("blob"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("blob", me); o.location = loc; o.rotation_euler = (0, 0, random.random() * TAU); COL.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    if outline:
        me.materials.append(OUTLINE); s = o.modifiers.new("o", "SOLIDIFY")
        s.thickness = outline; s.offset = 1; s.use_flip_normals = True; s.material_offset = 1
    return o


def text(body, loc, size, mat, rot=(math.pi / 2, 0, 0), extrude=0.04):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = body; cu.size = size; cu.extrude = extrude
    cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.offset = size * 0.02
    o = bpy.data.objects.new("t", cu); o.location = loc; o.rotation_euler = rot; COL.objects.link(o)
    cu.materials.append(mat)
    return o


def point(loc, color, power, r=0.5):
    li = bpy.data.lights.new("p", "POINT"); li.color = hexc(color)[:3]; li.energy = power; li.shadow_soft_size = r
    o = bpy.data.objects.new("p", li); o.location = loc; COL.objects.link(o)


def tile_floor(step, mats, edge, h=0.3, offset_rows=False, skip=None, gap=0.05, bevel=0.05, drop=0.05):
    n = int(30 / step)
    for j in range(n):
        for i in range(n + (1 if offset_rows and j % 2 else 0)):
            x = -15 + step * (i + 0.5) - (step / 2 if offset_rows and j % 2 else 0); w = step
            if x - w / 2 < -15: x, w = -15 + step / 4, step / 2
            if x + w / 2 > 15.01: x, w = 15 - step / 4, step / 2
            y = -15 + step * (j + 0.5)
            if skip and skip(x, y): continue
            box((w - gap, step - gap, h), (x, y, -h / 2 - random.uniform(0, drop)), random.choice(mats), bevel=bevel, edge=edge)


def around(fn, spacing, dist=15.5):
    """Calls fn(x, y, angle, index) along all four walls."""
    n = int(30 / spacing)
    for side in range(4):
        a = side * math.pi / 2
        for i in range(n):
            t = -15 + spacing * (i + 0.5)
            x, y = t, dist
            fn(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), a, i, side)


# ---------- themes ----------
def sanctum():
    ivory, ivory2, cream = toon("dccfb8", "968db4"), toon("cfc1a9", "8c84ac"), toon("f0e6d2", "aaa1c4")
    teal, teal2 = toon("5fb8b0", "3a6f94"), toon("7fd0c4", "4a86a6")
    gold, goldl = toon("e8b54a", "a3683f", 0.03, 0.05), toon("ffe08a", "c98a4a", 0.02, 0.05)
    grass, grass2 = toon("8fc76a", "4c8a72"), toon("a9d977", "5a9a76")
    pink, pink2, trunk = toon("ffb3cc", "c777ad"), toon("ffd0dd", "d78fbd"), toon("8a6a5c", "54426a")
    cloud = toon("ffffff", "b9d3f2", 0.02, 0.03)
    tile_floor(2.0, [ivory, ivory, ivory2], cream, offset_rows=True, skip=lambda x, y: math.hypot(x, y) < 7.4)
    box((30.2, 30.2, 0.3), (0, 0, -0.24), toon("a89a88", "746b92"))
    paving_ring(8.0, 9.6, 36, [cream, ivory], edge=cream)
    paving_ring(7.55, 7.95, 24, [gold], edge=goldl)
    paving_ring(5.0, 7.5, 24, [teal, teal2], edge=teal2)
    paving_ring(4.6, 4.95, 16, [gold], edge=goldl)
    paving_ring(1.7, 4.55, 16, [ivory, cream], edge=cream)
    paving_ring(1.3, 1.65, 8, [gold], edge=goldl)
    paving_ring(0, 1.25, 8, [teal, teal2], edge=teal2)
    for i in range(8):  # star rays
        a = TAU * i / 8
        L = 4.3 if i % 2 == 0 else 3.2
        poly([(0, 1.75), (0.42, 2.3), (0, L), (-0.42, 2.3)], 0.07, gold, 0.02, rot=a, bevel=0.03, edge=goldl)

    def wall(x, y, a, i, s):
        box((2.0, 0.9, 0.5), (x, y, 0.25), ivory2, (0, 0, a), bevel=0.06, edge=cream)
        box((2.0, 0.7, 0.28), (x, y, 1.75), ivory, (0, 0, a), bevel=0.06, edge=cream)
        box((2.0, 0.76, 0.08), (x, y, 1.58), gold, (0, 0, a))
        for d in (-0.66, 0, 0.66):
            prism([(0.2, 0.5), (0.13, 0.75), (0.2, 1.05), (0.12, 1.35), (0.2, 1.56)],
                  (x + d * math.cos(a), y + d * math.sin(a), 0), cream, 8)
    around(wall, 2.0)
    for x in (-15.5, 0, 15.5):
        for y in (-15.5, 0, 15.5):
            if x == 0 and y == 0: continue
            big = abs(x) == abs(y); h = 4.2 if big else 2.8
            prism([(1.0, 0), (1.0, 0.5), (0.75, 0.6), (0.65, h), (0.9, h + 0.15), (0.9, h + 0.45)], (x, y, 0), cream, 8, bevel=0.05, edge=ivory, outline=0.04)
            prism([(0.72, 0.7), (0.72, 0.95)], (x, y, 0), gold, 8); prism([(0.71, h - 0.4), (0.71, h - 0.15)], (x, y, 0), gold, 8)
            prism([(0.02, 0), (0.42, 0.7), (0.02, 1.7)], (x, y, h + 0.7), flat("7ff5e6", 1.3), 6)
            point((x * 0.93, y * 0.93, h + 0.8), "3fe0d0", 160)
    for _ in range(110):  # island grass and flowers
        a = random.random() * TAU; r = random.uniform(16.8, 23)
        x, y = max(-23, min(23, r * 1.35 * math.cos(a))), max(-23, min(23, r * 1.35 * math.sin(a)))
        if max(abs(x), abs(y)) < 16.9: continue
        blob((x, y, -0.2), random.uniform(0.5, 1.2), random.choice([grass, grass2]), 0.5)
    prism([(3, -13), (13, -7), (24, -2.0), (26, -0.6), (25, -0.25)], (0, 0, 0), toon("9c8f8a", "5d5a86"), 14, smooth=False)
    prism([(25.6, -0.6), (25, -0.18)], (0, 0, 0), grass, 14)
    for x, y, s in [(-19, 18.5, 1.25), (19.5, 17.5, 1.1), (20, -8, 1), (-20, -3, 1.05), (3, 20, 0.9), (-8, 20.5, 0.9)]:
        prism([(0.5 * s, 0), (0.3 * s, 1.6 * s), (0.36 * s, 3 * s)], (x, y, -0.2), trunk, 7, outline=0.04)
        for _ in range(9):
            blob((x + random.uniform(-1.7, 1.7) * s, y + random.uniform(-1.5, 1.5) * s, (3.6 + random.uniform(-0.5, 1.4)) * s),
                 random.uniform(0.9, 1.5) * s, random.choice([pink, pink, pink2]), 0.8, outline=0.04)
    for _ in range(90):  # petals
        x, y = random.uniform(-14.5, 14.5), random.uniform(-14.5, 14.5)
        if random.random() < 0.65: y = abs(y) ** 0.4 * 5
        poly([(0, 0.1), (0.07, 0), (0, -0.1), (-0.07, 0)], 0.01, pink2, 0.06, (x, y), random.random() * TAU)
    for _ in range(70):
        a = random.random() * TAU; r = random.uniform(30, 62)
        blob((r * math.cos(a), r * math.sin(a), random.uniform(-15, -9)), random.uniform(3, 7), cloud, 0.45)
    return dict(sky="86c5f0", sun=(0.72, -0.35, 0), amb=0.05, accent="3fe0d0")


def neon():
    asph, asph2, asph3 = toon("4b4a63", "2c2a48", 0.06, 0.10, 0.8), toon("545370", "302e50", 0.06, 0.10, 0.8), toon("5f5e7d", "38365c")
    yellow, orange = toon("ffcf24", "b0642e", 0.03, 0.10, 1.5), toon("ff7a30", "a83c46", 0.03, 0.1, 1.5)
    black, conc, conc2 = toon("26243a", "15132a", 0.03), toon("8b8aa6", "4c4a78"), toon("a6a5bd", "5d5b8a")
    white, magenta, cyan = toon("eeeaf5", "9088c0", 0.02, 0.12, 1.5), toon("f0438f", "8a2680", 0.02, 0.10, 1.5), toon("35c8e0", "2a62a8", 0.02, 0.1, 1.5)
    NY, NM, NC, NG = flat("ffd84a", 1.5), flat("ff4aa5", 1.5), flat("4aeaff", 1.5), flat("9dff5a", 1.4)
    tile_floor(5.0, [asph, asph2], asph3, gap=0.04, bevel=0.03, drop=0.01)
    box((30, 30, 0.3), (0, 0, -0.33), black)

    def stroke(r0, r1, a0, a1, m, z=0.01, loc=(0, 0)):
        wedge(r0, r1, a0, a1, 0.012, m, z, steps=40, loc=loc)
    stroke(7.0, 7.4, 0.12, math.pi - 0.12, yellow); stroke(7.0, 7.4, math.pi + 0.12, TAU - 0.12, yellow)
    stroke(6.5, 6.65, 0, TAU - 0.001, white)
    # big abstract logo in the centre
    poly([(-4.6, -2.2), (3.2, -2.2), (4.6, 2.2), (-3.2, 2.2)], 0.012, magenta, 0.012)
    poly([(-3.9, -1.8), (2.8, -1.8), (3.9, 1.8), (-2.8, 1.8)], 0.012, black, 0.026)
    text("BB", (0.0, 0, 0.05), 3.7, yellow, (0, 0, 0), 0.004)
    for i in range(5):
        poly([(0, 0), (0.5, 0), (0.9, 0.9), (0.4, 0.9)], 0.012, cyan, 0.012, (5.0 + i * 0.75 - 9.2 * (i > 9), -3.6))
        poly([(0, 0), (0.5, 0), (0.9, 0.9), (0.4, 0.9)], 0.012, cyan, 0.012, (-8.4 + i * 0.75, 2.8))
    for sx in (-1, 1):  # corner brackets and arrows
        for sy in (-1, 1):
            box((4.5, 0.3, 0.012), (sx * 11.3, sy * 13.6, 0.012), white); box((0.3, 4.5, 0.012), (sx * 13.4, sy * 11.5, 0.012), white)
            for k in range(3):
                q = 9.4 + k * 0.9
                poly([(-0.6, -0.5), (0, 0), (0.6, -0.5), (0.6, -0.1), (0, 0.4), (-0.6, -0.1)], 0.012, orange, 0.012, (sx * q, sy * q), math.atan2(-sx, sy))
    for _ in range(14):  # paint splats
        x, y = random.uniform(-14, 14), random.uniform(-14, 14); m = random.choice([magenta, cyan, yellow])
        for _ in range(6):
            r = random.uniform(0.06, 0.3)
            wedge(0, r, 0, TAU - 0.01, 0.008, m, 0.008, 14, (x + random.gauss(0, 0.6), y + random.gauss(0, 0.6)))

    def wall(x, y, a, i, s):
        c, sn = math.cos(a), math.sin(a)
        box((2.92, 0.9, 1.7), (x, y, 0.85), conc if (i + s) % 2 else conc2, (0, 0, a), bevel=0.08, edge=conc2, outline=0.03)
        if i % 3 == 1:
            for k in range(6):
                d = -1.2 + k * 0.48
                w = [(-0.24, 0), (0, 0), (0.24, 0.5), (0, 0.5)]
                for off in (-0.462, 0.462):
                    p = [(d + px, off, 0.35 + pz) for px, pz in w]
                    mesh("hz", p, [(0, 1, 2, 3)], yellow if k % 2 else black, (x, y, 0), (0, 0, a))
        tube = [NC, NM][s % 2]
        box((2.9, 0.12, 0.12), (x, y, 1.82), tube, (0, 0, a))
    around(wall, 3.0)
    for s, col in enumerate(["4aeaff", "ff4aa5", "4aeaff", "ff4aa5"]):
        a = s * math.pi / 2
        for t in (-10, -3.3, 3.3, 10):
            point((t * math.cos(a) - 14.2 * math.sin(a), t * math.sin(a) + 14.2 * math.cos(a), 2.0), col if s % 2 == 0 else "ff4aa5", 260, 0.8)
    box((70, 70, 0.2), (0, 0, -0.35), toon("343250", "1d1b38"))

    def container(x, y, z, a, m, me):
        box((6, 2.4, 2.5), (x, y, z + 1.25), m, (0, 0, a), bevel=0.05, edge=me, outline=0.04)
        for k in range(11):
            d = -2.6 + k * 0.52
            box((0.2, 2.5, 2.2), (x + d * math.cos(a), y + d * math.sin(a), z + 1.25), me, (0, 0, a))
    container(-12, 18.6, 0, 0.05, orange, toon("ff9a55", "b85050")); container(-12.6, 18.7, 2.5, -0.04, cyan, toon("62dcef", "3a7cba"))
    container(11, 18.8, 0, 0, magenta, toon("ff6fae", "a03a90")); container(-19, 6, 0, 1.57, yellow, toon("ffe06a", "c07a40"))
    container(19, -7, 0, 1.6, cyan, toon("62dcef", "3a7cba")); container(19, 1, 0, 1.55, orange, toon("ff9a55", "b85050"))
    for x, w, h, m in [(-3.8, 7, 7, conc), (4.2, 7, 5.6, black), (20, 9, 8.5, black), (-21, 8, 9, conc)]:  # shop fronts
        box((w, 5, h), (x, 23, h / 2), m, bevel=0.1, edge=conc2, outline=0.05)
        for k in range(int(w // 1.6)):
            box((1.1, 0.1, 1.2), (x - w / 2 + 1.1 + k * 1.6, 20.45, h - 1.4), random.choice([NY, flat("6a6794"), NC]))
    box((6.4, 0.5, 1.7), (-3.8, 20.2, 3.6), black, outline=0.05); text("BADDIES", (-3.8, 19.9, 3.6), 1.35, NM)
    box((5.6, 0.5, 1.4), (4.2, 20.2, 3.0), yellow, outline=0.05); text("ARCADE", (4.2, 19.9, 3.0), 1.1, black)
    text("OPEN 24H", (12, 17.45, 1.4), 0.9, NG)
    for x, w, h, m, y in [(-31, 9, 11, black, 14), (31, 9, 10, conc, 13), (-32, 9, 8, conc, 1), (32, 9, 9, black, 0), (-31, 9, 7, black, -12), (32, 9, 7, conc, -13), (-33, 10, 13, conc, 26), (33, 10, 12, conc, 26), (-10.5, 5, 10, black, 27), (11.5, 6, 11, conc, 27)]:
        box((w, 10, h), (x, y, h / 2), m, bevel=0.1, edge=conc2, outline=0.05)
        face = -math.copysign(1, x) if abs(x) > 25 else 0
        for k in range(5):
            for lv in range(int(h // 2.6)):
                c = random.choice([NY, NC, NM, flat("5a5680"), flat("5a5680")])
                if face: box((0.12, 1.1, 0.9), (x + face * (w / 2 + 0.02), y - 4 + k * 2, 1.8 + lv * 2.5), c)
                elif k < 3: box((1.0, 0.12, 0.9), (x - 1.6 + k * 1.6, y - 5.03, h - 1.4 - lv * 2.5), c)
    for sx in (-1, 1):  # street lines
        for k in range(12): box((0.25, 2.2, 0.02), (sx * 24.2, -24 + k * 4.2, -0.24), white)
    for x, y in [(-14, -14), (-13.2, -14.2), (14, 13.8), (14.1, -13)]:  # cones
        prism([(0.34, 0), (0.34, 0.07)], (x, y, 0), black, 4); prism([(0.24, 0.07), (0.05, 0.85)], (x, y, 0), orange, 10, outline=0.03)
        prism([(0.185, 0.35), (0.14, 0.52)], (x, y, 0), white, 10)
    for x, y in [(-16.9, 12), (17, 11), (17, -13)]:  # vending machines
        box((1.5, 1.1, 2.6), (x, y, 1.3), magenta, (0, 0, math.pi / 2 if abs(x) > 16 else 0), bevel=0.06, edge=white, outline=0.04)
        box((0.06, 0.8, 1.4), (x - math.copysign(0.58, x), y, 1.6), NC)
    for x in (-16.2, 16.2):  # floodlights
        for y in (-16.2, 16.2):
            prism([(0.18, 0), (0.14, 7)], (x, y, 0), black, 8, outline=0.03); box((1.8, 0.5, 0.9), (x, y, 7.2), conc2, (0, 0, -math.atan2(x, y)), outline=0.04)
            box((1.5, 0.55, 0.65), (x * 0.985, y * 0.985, 7.2), NY, (0, 0, -math.atan2(x, y)))
    return dict(sky="3a2a68", sun=(0.6, -0.5, 0), amb=0.05, accent="ff4aa5")


def coliseum():
    sand, sand2, sand3 = toon("d9b27c", "8a6078"), toon("cda06c", "7f5670"), toon("e6c592", "9a6e80")
    dark, dark2 = toon("a87850", "664462"), toon("bb8a5e", "75506a")
    blue, bluel, gold = toon("3568c8", "2a3a86", 0.04), toon("5a90e8", "3a54a4", 0.04), toon("f0b83e", "a8643a", 0.03, 0.06)
    goldl, wood, iron = toon("ffdf80", "cc8a48", 0.02, 0.05), toon("8a5a3c", "52344c"), toon("5a5468", "332e4a")
    moss, moss2, red = toon("7fa04a", "46684e"), toon("98b858", "56785a"), toon("c23a3a", "74264c")
    F1, F2 = flat("ffb42e", 1.6), flat("fff0a0", 1.8)
    tile_floor(2.5, [sand, sand, sand2, sand3], sand3, skip=lambda x, y: math.hypot(x, y) < 6.9, bevel=0.08, gap=0.08, drop=0.07)
    box((30, 30, 0.3), (0, 0, -0.36), toon("8a6248", "523656"))
    paving_ring(6.3, 7.6, 28, [dark, dark2], edge=sand2, gap=0.04, bevel=0.05)
    paving_ring(5.9, 6.25, 14, [gold], edge=goldl)
    paving_ring(3.6, 5.85, 20, [sand3, sand], edge=sand3, gap=0.04, bevel=0.05)
    paving_ring(3.2, 3.55, 12, [gold], edge=goldl)
    paving_ring(0, 3.15, 12, [blue, blue], edge=bluel, gap=0.02)
    for a in (0.6, -0.6):  # crossed swords
        poly([(-0.2, -1.4), (0.2, -1.4), (0.2, 2.0), (0, 2.6), (-0.2, 2.0)], 0.06, goldl, 0.05, rot=a, bevel=0.03, edge=gold)
        for w, y0 in ((0.75, -1.5),):
            poly([(-w, y0), (w, y0), (w, y0 + 0.24), (-w, y0 + 0.24)], 0.08, gold, 0.05, rot=a, bevel=0.03, edge=goldl)
        poly([(-0.13, -2.4), (0.13, -2.4), (0.13, -1.5), (-0.13, -1.5)], 0.07, gold, 0.05, rot=a)
    for i in range(4):  # inlaid corner chevrons
        a = i * math.pi / 2 + math.pi / 4
        for r in (10.6, 11.7, 12.8):
            poly([(-1.3, r - 1.1), (0, r), (1.3, r - 1.1), (1.3, r - 0.75), (0, r + 0.38), (-1.3, r - 0.75)], 0.05, dark, 0.0, rot=a, bevel=0.03, edge=dark2)

    def wall(x, y, a, i, s):
        for k, (h, off) in enumerate([(0.7, 0), (0.65, 0.5), (0.65, 0)]):
            box((1.94, 1.0, h - 0.05), (x + (off * math.cos(a)), y + off * math.sin(a), [0.35, 1.0, 1.65][k]), random.choice([sand2, dark2, sand]), (0, 0, a), bevel=0.07, edge=sand3)
        if i % 2: box((1.0, 1.05, 0.5), (x, y, 2.2), sand, (0, 0, a), bevel=0.08, edge=sand3)
    around(wall, 2.0)
    for tier in range(4):  # stands with a crowd
        d, z = 18.3 + tier * 1.9, 2.2 + tier * 1.05
        for s in range(4):
            a = s * math.pi / 2; L = 2 * d + 1.9
            box((L, 1.9, z), (-d * math.sin(a), d * math.cos(a), z / 2), dark if tier % 2 else dark2, (0, 0, a), bevel=0.08, edge=sand2)
            for _ in range(int(L * 0.9)):
                t = random.uniform(-L / 2 + 1, L / 2 - 1)
                m = random.choice([blue, bluel, red, sand3, moss, wood, gold, toon("8a5aa8", "523a80")])
                x, y = t * math.cos(a) - d * math.sin(a), t * math.sin(a) + d * math.cos(a)
                prism([(0.3, 0), (0.34, 0.5), (0.16, 0.95)], (x, y, z), m, 7)
                blob((x, y, z + 1.15), 0.24, random.choice([toon("f0c8a0", "a87888"), toon("b98058", "6e4660"), toon("8a5a3c", "52344c")]), 1, 1, 0)
    for x in (-15.6, 15.6):  # corner towers with braziers
        for y in (-15.6, 15.6):
            box((2.4, 2.4, 3.6), (x, y, 1.8), sand2, bevel=0.12, edge=sand3, outline=0.05); box((2.8, 2.8, 0.45), (x, y, 3.75), sand3, bevel=0.1, edge=sand3, outline=0.05)
            brazier(x, y, 4.0, 1.25, iron, gold, F1, F2)
    for s in range(4):
        a = s * math.pi / 2
        for t in (-7.5, 7.5):
            x, y = t * math.cos(a) - 15.5 * math.sin(a), t * math.sin(a) + 15.5 * math.cos(a)
            box((1.5, 1.5, 2.7), (x, y, 1.35), sand, (0, 0, a), bevel=0.1, edge=sand3, outline=0.04)
            brazier(x, y, 2.7, 0.8, iron, gold, F1, F2)
        for t in (-11.2, -3.8, 3.8, 11.2):  # banners on the inside of the wall
            pts, f = [], []
            for r in range(6):
                for q in (-0.62, 0, 0.62):
                    zz = 2.25 - r * 0.38 - (0.3 if r == 5 and q == 0 else 0)
                    pts.append((q, -0.56 - 0.05 * math.sin(r * 1.7) - r * 0.012, max(zz, 0.08)))
            for r in range(5):
                for q in range(2):
                    k = r * 3 + q; f.append((k, k + 3, k + 4, k + 1))
            loc = (t * math.cos(a) - 15.5 * math.sin(a), t * math.sin(a) + 15.5 * math.cos(a), 0)
            mesh("banner", pts, f, blue if s % 2 == 0 else red, loc, (0, 0, a), smooth=True)
            c = mesh("trim", [(-0.3, -0.68, 1.35), (0, -0.68, 1.0), (0.3, -0.68, 1.35), (0, -0.68, 1.75)], [(0, 1, 2, 3)], gold, loc, (0, 0, a))
            box((1.5, 0.14, 0.12), (loc[0] + 0.58 * math.sin(a), loc[1] - 0.58 * math.cos(a), 2.3), gold, (0, 0, a))
    for _ in range(46):  # moss
        s = random.randrange(4); a = s * math.pi / 2; t = random.uniform(-14.5, 14.5); d = random.choice([14.85, 15.4])
        z = 0.02 if d < 15 else 2.0
        for _ in range(4):
            u = t + random.gauss(0, 0.4)
            blob((u * math.cos(a) - d * math.sin(a), u * math.sin(a) + d * math.cos(a), z), random.uniform(0.15, 0.4), random.choice([moss, moss2]), 0.5)
    return dict(sky="f3c98f", sun=(0.75, -0.45, 0), amb=0.05, accent="ffa030")


def vpoly(pts, depth, mat, loc, yaw, **k):
    """Upright shape from (x, z) points, extruded toward the arena."""
    n = len(pts)
    v = [(x, -depth, z) for x, z in pts] + [(x, 0, z) for x, z in pts]
    f = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [((i + 1) % n, i, i + n, (i + 1) % n + n) for i in range(n)]
    return mesh("vpoly", v, f, mat, loc, (0, 0, yaw), **k)


def arch(w, z0, z1, steps=7):
    """Outline of a pointed gothic arch."""
    h = w / 2; spring = z1 - w * 0.95
    left = [(-h + h * (1 - math.cos(t)), spring + (z1 - spring) * math.sin(t)) for t in [math.pi / 2 * i / steps for i in range(steps + 1)]]
    return [(h, z0)] + [(-x, z) for x, z in left] + [(x, z) for x, z in reversed(left[:-1])] + [(-h, z0)]


def flagstones(region, spacing, mats, edge, h, gap, z=0.0, bevel=0.04, rise=0.015):
    """Irregular cracked paving: jittered Voronoi cells clipped to a convex region."""
    R = max(math.hypot(*p) for p in region); n = int(R / spacing) + 2
    sites = [((i + random.uniform(-.38, .38)) * spacing, (j + random.uniform(-.38, .38)) * spacing) for i in range(-n, n + 1) for j in range(-n, n + 1)]

    def clip(poly_, nx, ny, c):  # keep points where nx*x + ny*y <= c
        out = []
        for i, a in enumerate(poly_):
            b = poly_[(i + 1) % len(poly_)]; da, db = nx * a[0] + ny * a[1] - c, nx * b[0] + ny * b[1] - c
            if da <= 0: out.append(a)
            if da * db < 0:
                t = da / (da - db); out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        return out
    for sx, sy in sites:
        cell = list(region)
        for ox, oy in sites:
            dx, dy = ox - sx, oy - sy; L = math.hypot(dx, dy)
            if L == 0 or L > spacing * 3.2 or not cell: continue
            nx, ny = dx / L, dy / L
            cell = clip(cell, nx, ny, nx * (sx + ox) / 2 + ny * (sy + oy) / 2 - gap / 2)
        if len(cell) < 3: continue
        area = abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(cell, cell[1:] + cell[:1]))) / 2
        if area < 0.01: continue
        cx, cy = sum(p[0] for p in cell) / len(cell), sum(p[1] for p in cell) / len(cell)
        poly([(x - cx, y - cy) for x, y in cell], h + random.uniform(0, rise), random.choice(mats), z, (cx, cy), bevel=bevel, edge=edge)


def moonhall():
    P = 0.20
    floor = [toon(a, b, 0.07, 0.12, 0.6, pool=P) for a, b in (("6d86bd", "34437f"), ("7891c8", "394a88"), ("6179af", "2e3d77"))]
    fedge = toon("a4c4ee", "4f6bb0", 0.02, 0.05, pool=P)
    mid = [toon(a, b, 0.06, 0.12, 0.8, pool=P) for a, b in (("86aed4", "4766a4"), ("93bcdf", "4f70ac"), ("7ba2ca", "415e9c"))]
    medge = toon("c4eaff", "6a8ecb", 0.02, 0.05, pool=P)
    rim, redge = toon("a3b2da", "525f9c", 0.05, 0.10, pool=P), toon("e0efff", "8297cd", 0.02, 0.05, pool=P)
    W = [toon("41579a", "1f2a5e"), toon("4b63a8", "242f68"), toon("394d8c", "1b2554")]
    wedge_ = toon("7ea6e4", "38509a", 0.03, 0.05)
    pale, paledge = toon("6f86c4", "333f80"), toon("b4d0f8", "5670b4", 0.02, 0.05)
    drape, drape2 = toon("b689e4", "643d9c", 0.06), toon("d9a2ea", "7d4bae", 0.06)
    iron, glass, RED, RED2 = toon("272c52", "12152f"), flat("5a4bb4", 1.0), flat("ff4a52", 1.5), flat("ffc0a8", 1.6)
    MIRROR, MIRROR2, CRACK, CY = flat("4f6be0", 1.0), flat("7f9cf4", 1.0), flat("cfe6ff", 1.3), flat("74f0ff", 1.4)
    box((120, 120, 0.2), (0, 0, -0.45), toon("141b42", "0a0e26", 0, 0.2))
    box((30.4, 30.4, 0.3), (0, 0, -0.42), toon("131a42", "10163a"))
    sq = [(-15, -15), (15, -15), (15, 15), (-15, 15)]
    octo = lambda r: [(r * math.cos(TAU * (i + 0.5) / 8), r * math.sin(TAU * (i + 0.5) / 8)) for i in range(8)]
    flagstones(sq, 3.0, floor, fedge, 0.26, 0.09, -0.30, 0.05)
    # central octagon: a wide pale border around finer cracked stone
    poly(octo(8.75), 0.285, toon("131a42", "10163a"), -0.3)
    for r0, r1, z in ((7.75, 8.6, 0.01), (6.45, 7.7, 0.03)):
        a, b = octo(r0), octo(r1)
        for i in range(8):
            q = [a[i], b[i], b[(i + 1) % 8], a[(i + 1) % 8]]; cx, cy = (sum(c) / 4 for c in zip(*q))
            poly([((x - cx) * 0.985, (y - cy) * 0.985) for x, y in q], z + 0.3, rim, -0.3, (cx, cy), bevel=0.045, edge=redge)
    poly(octo(6.4), 0.26, toon("18214f", "141c48"), -0.3)
    flagstones(octo(6.38), 1.55, mid, medge, 0.30, 0.06, -0.30, 0.03)

    S_ = lambda t, d, a: (t * math.cos(a) - d * math.sin(a), t * math.sin(a) + d * math.cos(a))

    def column(x, y, h, broken=False, s=1.0):
        prism([(1.05 * s, 0), (1.05 * s, 0.5), (0.85 * s, 0.7), (0.62 * s, 0.95)], (x, y, 0), pale, 8, bevel=0.05, edge=paledge, outline=0.04)
        prism([(0.62 * s, 0.9), (0.55 * s, h)], (x, y, 0), W[1], 8, bevel=0.05, edge=wedge_, outline=0.04)
        if broken:
            for _ in range(4):
                blob((x + random.uniform(-.3, .3), y + random.uniform(-.3, .3), h), 0.42 * s, W[1], 0.8, 1, 0.3)
        else:
            prism([(0.58 * s, h - 0.1), (0.95 * s, h + 0.5), (1.05 * s, h + 0.55), (1.05 * s, h + 0.95)], (x, y, 0), pale, 8, bevel=0.05, edge=paledge, outline=0.04)

    def lantern(t, d, a, z=3.4):
        x, y = S_(t, d, a)
        prism([(0.02, 0), (0.2, 0.2), (0.2, 0.62), (0.02, 0.9)], (x, y, z), RED, 4)
        prism([(0.09, 0.2), (0.09, 0.6)], (x, y, z + 0.02), RED2, 4)
        prism([(0.27, 0.62), (0.05, 1.0)], (x, y, z), iron, 4); prism([(0.05, -0.12), (0.25, 0.14)], (x, y, z), iron, 4)
        px, py = S_(t, d - 0.6, a); point((px, py, z + 0.3), "ff3a44", 95, 0.3)

    for a, side in ((0, "n"), (math.pi / 2, "w"), (-math.pi / 2, "e")):
        t = -16.0
        while t < 16.0:  # upper wall in broken courses
            top = random.uniform(6.6, 7.7) if random.random() < 0.8 else random.uniform(5.9, 6.5)
            for k in range(4):
                z0, z1 = 2.0 + (top - 2) * k / 4, 2.0 + (top - 2) * (k + 1) / 4
                x, y = S_(t + 0.8, 16.5 + random.uniform(-.04, .04), a)
                box((1.56, 1.2, z1 - z0 - 0.05), (x, y, (z0 + z1) / 2), random.choice(W), (0, 0, a), bevel=0.06, edge=wedge_)
            t += 1.6
        for i in range(15):  # lower wall, exactly where the game's wall is
            t = -14 + 2 * i
            if side == "n" and abs(t) < 3: continue
            x, y = S_(t, 15.5, a)
            box((1.94, 1.0, 1.55), (x, y, 0.78), random.choice(W), (0, 0, a), bevel=0.07, edge=wedge_)
            box((1.98, 1.15, 0.4), (x, y, 1.78), pale, (0, 0, a), bevel=0.07, edge=paledge)
        for t in (-10, -5, 0, 5, 10):  # arched windows with torn drapes
            if side == "n" and t == 0: continue
            x, y = S_(t, 15.9, a)
            vpoly(arch(3.0, 2.0, 6.7), 0.18, pale, (x, y, 0), a, bevel=0.05, edge=paledge)
            vpoly(arch(2.3, 2.2, 6.1), 0.05, glass, S_(t, 15.70, a) + (0,), a)
            for k in range(3):
                w = 0.74; x0 = -1.1 + k * 0.73; bottom = random.uniform(2.3, 4.3); zt = 5.6 if k == 1 else 4.75
                pts = [(x0, zt)] + [(x0 + w * q / 5, bottom + random.uniform(-.35, .5)) for q in range(6)] + [(x0 + w, zt)]
                vpoly(pts, 0.06, drape if k % 2 else drape2, S_(t, 15.62 - 0.03 * k, a) + (0,), a)
            lx, ly = S_(t, 14.6, a); point((lx, ly, 3.6), "9a5cff", 60, 1.0)
        for t in ((-12.5, -7.5, 7.5, 12.5) if side == "n" else (-7.5, -2.5, 2.5, 7.5)):
            column(*S_(t, 15.75, a), random.uniform(6.6, 7.2), False, 0.72); lantern(t, 14.98, a)
    # the great mirror
    vpoly(arch(6.4, 0, 9.2), 0.7, W[1], (0, 16.3, 0), 0, bevel=0.08, edge=wedge_, outline=0.05)
    vpoly(arch(5.2, 0, 8.2), 0.35, pale, (0, 15.6, 0), 0, bevel=0.08, edge=paledge)
    vpoly(arch(3.9, 0.5, 7.1), 0.06, MIRROR, (0, 15.24, 0), 0)
    vpoly([(-1.5, 1.0), (-0.2, 1.0), (1.3, 5.2), (0.7, 5.9)], 0.02, MIRROR2, (0, 15.17, 0), 0)
    pts = [(0.3, 3.9)]
    for ang in (0.4, 1.5, 2.6, 3.7, 4.6, 5.6):
        x, z = 0.3, 3.9
        for _ in range(3):
            nx, nz = x + math.cos(ang) * 0.75, z + math.sin(ang) * 0.75; ang += random.uniform(-.5, .5)
            if abs(nx) > 1.7 or not 0.8 < nz < 5.9: break
            ox, oz = -math.sin(ang) * 0.025, math.cos(ang) * 0.025
            vpoly([(x - ox, z - oz), (nx - ox, nz - oz), (nx + ox, nz + oz), (x + ox, z + oz)], 0.01, CRACK, (0, 15.14, 0), 0); x, z = nx, nz
    vpoly([(-1.1, 0), (0, 0.75), (1.1, 0), (0, 1.5)], 0.3, pale, (0, 15.2, 7.4), 0, bevel=0.05, edge=paledge)
    vpoly([(-0.3, 0.75), (0, 0.35), (0.3, 0.75), (0, 1.15)], 0.36, CY, (0, 15.2, 7.4), 0)
    for sx in (-1, 1): column(sx * 3.5, 15.9, 7.6, False, 0.85); lantern(sx * 3.5, 15.0, 0, 3.6)
    point((0, 13.2, 3.5), "5a80ff", 420, 1.5)
    # near side: collapsed low, so it never hides the player
    for i in range(16):
        t = -15 + 2 * i; h = random.uniform(1.0, 1.9)
        box((1.9, 1.05, h), (t, -15.55, h / 2), random.choice(W), (0, 0, random.uniform(-.03, .03)), bevel=0.08, edge=wedge_)
        if random.random() < 0.6: box((random.uniform(.6, 1.2), 0.9, 0.35), (t, -15.6, h + 0.17), pale, (0, random.uniform(-.12, .12), random.uniform(-.2, .2)), bevel=0.06, edge=paledge)
    for x, y, h, b in ((-15.7, 15.7, 8.2, False), (15.7, 15.7, 8.2, False), (-15.7, -15.7, 2.6, True), (15.7, -15.7, 3.3, True)):
        column(x, y, h, b, 1.25)
    for _ in range(75):  # fallen stone outside the walls
        x, y = random.uniform(-27, 27), random.uniform(-26, 24)
        if abs(x) < 18.3 and -17.2 < y < 18.5: continue
        s = random.uniform(0.6, 2.4)
        box((s * random.uniform(.8, 1.8), s, s * 0.8), (x, y, s * 0.2 - 0.3), random.choice(W), tuple(random.uniform(-.35, .35) for _ in range(2)) + (random.random() * 3,), bevel=0.08, edge=wedge_)
    for _ in range(26):  # small rubble hugging the walls
        a = random.choice((0, math.pi / 2, -math.pi / 2, math.pi)); x, y = S_(random.uniform(-14, 14), 14.75, a); s = random.uniform(.15, .4)
        box((s * 1.4, s, s * .8), (x, y, s * .35), random.choice(W + [pale]), (0, 0, random.random() * 3), bevel=0.03, edge=wedge_)
    for _ in range(70):  # drifting motes
        s = random.uniform(.03, .08)
        prism([(0.005, -s), (s * .6, 0), (0.005, s)], (random.uniform(-15, 15), random.uniform(-15, 15), random.uniform(.4, 5)), CY, 4)
    return dict(sky="0b1130", sun=(0.42, -0.34, 0), amb=0.05, accent="74f0ff")


def brazier(x, y, z, s, iron, gold, F1, F2):
    prism([(0.25 * s, 0), (0.18 * s, 0.35 * s), (0.62 * s, 0.75 * s), (0.72 * s, 0.95 * s)], (x, y, z), iron, 8, outline=0.04)
    prism([(0.76 * s, 0.9 * s), (0.76 * s, 1.02 * s)], (x, y, z), gold, 8)
    for i in range(6):
        a = TAU * i / 6
        prism([(0.24 * s, 0), (0.28 * s, 0.35 * s), (0.02, random.uniform(0.9, 1.4) * s)], (x + 0.3 * s * math.cos(a), y + 0.3 * s * math.sin(a), z + 0.85 * s), F1, 6)
    prism([(0.28 * s, 0), (0.33 * s, 0.45 * s), (0.02, 1.7 * s)], (x, y, z + 0.9 * s), F2, 6)
    point((x * 0.94, y * 0.94, z + 1.6 * s), "ff8a20", 420 * s, 0.8)


cfg = {"sanctum": sanctum, "neon": neon, "coliseum": coliseum, "moonhall": moonhall}[THEME]()


# ---------- stand-ins matching the prototype ----------
def capsule(x, y, light, shade, face):
    prof = [(0.5 * math.sin(math.pi * i / 16), 0.5 - 0.5 * math.cos(math.pi * i / 16)) for i in range(1, 9)]
    prof += [(0.5 * math.cos(math.pi * i / 16), 1.5 + 0.5 * math.sin(math.pi * i / 16)) for i in range(0, 8)]
    prism(prof, (x, y, 0.03), toon(light, shade, 0, 0), 24, smooth=True, outline=0.045)
    box((0.2, 0.5, 0.2), (x - 0.6 * math.sin(face), y + 0.6 * math.cos(face), 1.4), toon("ffffff", "b0b0d0", 0, 0), (0, 0, face), outline=0.03)


PX, PY = -3.5, 6.0
EX, EY = 1.8, 8.4
ang = math.atan2(-(EX - PX), EY - PY)
capsule(PX, PY, "4a8cff", "2a4ab0", ang); capsule(EX, EY, "f0503c", "8a2450", ang + math.pi)
d = Vector((PX - EX, PY - EY)).normalized()
rx = math.atan2(-d.x, d.y)
poly([(-0.75, 0), (0.75, 0), (0.75, 9), (-0.75, 9)], 0.004, flat("ff2a20", 1, 0.30), 0.09, (EX, EY), rx)
poly([(-0.75, 0), (0.75, 0), (0.75, 5.2), (-0.75, 5.2)], 0.004, flat("ff2a20", 1, 0.40), 0.10, (EX, EY), rx)
wedge(0, 2.5, 0, TAU - 0.001, 0.004, flat("ffffff", 1, 0.28), 0.09, 60, (-9.0, 3.2))

# ---------- light, world, render ----------
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 3.4; sun.angle = 0.02
so = bpy.data.objects.new("sun", sun); so.rotation_euler = cfg["sun"]; COL.objects.link(so)
w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
nt = w.node_tree; nt.nodes.clear()
bgc = nt.nodes.new("ShaderNodeBackground"); bgc.inputs[0].default_value = hexc(cfg["sky"])
bga = nt.nodes.new("ShaderNodeBackground"); bga.inputs[0].default_value = (cfg["amb"],) * 3 + (1,)
lp = nt.nodes.new("ShaderNodeLightPath"); mx = nt.nodes.new("ShaderNodeMixShader"); wo = nt.nodes.new("ShaderNodeOutputWorld")
nt.links.new(lp.outputs["Is Camera Ray"], mx.inputs[0]); nt.links.new(bga.outputs[0], mx.inputs[1]); nt.links.new(bgc.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], wo.inputs[0])

for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = eng; break
    except TypeError:
        pass
scene.eevee.taa_render_samples = 48
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
scene.render.resolution_percentage = int(SCALE)


def shoot(name, target, pitch, dist, fov, yaw=0.0):
    c = bpy.data.cameras.new(name); c.sensor_fit = "VERTICAL"; c.angle = math.radians(fov); c.clip_end = 500
    o = bpy.data.objects.new(name, c); COL.objects.link(o)
    p, y = math.radians(pitch), math.radians(yaw)
    o.location = Vector(target) + Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p))) * dist
    o.rotation_euler = (math.pi / 2 - p, 0, y)
    scene.camera = o; scene.render.filepath = f"{OUT}/{THEME}_{name}.png"
    bpy.ops.render.render(write_still=True)


shoot("game", (PX, PY, 1.0), 65, 18, 45)       # identical to the game's camera
shoot("overview", (0, 1.5, 0), 40, 46, 42, 0)
print("DONE", THEME, len(bpy.data.objects))
