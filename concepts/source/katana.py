"""Builds the two-handed katana. Usage: blender -b --factory-startup -P katana.py -- <assets/weapons/katana folder>
The right hand holds it at the origin. Up is toward the tip, and the cutting edge faces -Y."""
import bpy, bmesh, math, sys, pathlib
OUT = pathlib.Path(sys.argv[sys.argv.index("--") + 1])
bpy.ops.wm.read_factory_settings(use_empty=True); COL = bpy.context.scene.collection
COLORS = dict(steel=("c3cede", "77839f"), edge=("f4f9ff", "b4c3de"), spine=("8592ab", "4c5674"), gold=("e8b957", "96602a"),
              wrap=("2b2f42", "151826"), wrap_gaps=("e6e0d0", "a59d98"))
for n, (a, b) in COLORS.items():
    c = lambda h: "Color(%s, 1)" % ", ".join("%.4g" % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    (OUT / "materials" / f"{n}.tres").write_text(f'[gd_resource type="ShaderMaterial" format=3]\n\n[ext_resource type="Shader" path="res://assets/shaders/toon.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\nshader_parameter/light_color = {c(a)}\nshader_parameter/shade_color = {c(b)}\nshader_parameter/piece_variation = 0.0\nshader_parameter/paint_strength = 0.0\n', newline="\n")
(OUT / "materials" / "outline.tres").write_text('[gd_resource type="ShaderMaterial" format=3]\n\n[ext_resource type="Shader" path="res://assets/shaders/glow.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\nshader_parameter/color = Color(0.07, 0.07, 0.12, 1)\nshader_parameter/strength = 1.0\n', newline="\n")
MAT = {n: bpy.data.materials.new(n) for n in [*COLORS, "outline"]}
NAMES = list(MAT); verts, faces, mats = [], [], []


def loft(rings, side_mats, caps):
    base = len(verts); n = len(rings[0])
    for r in rings: verts.extend(r)
    for k in range(len(rings) - 1):
        for i in range(n):
            a, b = base + k * n + i, base + k * n + (i + 1) % n
            faces.append((a, b, b + n, a + n)); mats.append(NAMES.index(side_mats[i % len(side_mats)]))
    faces.append(tuple(reversed(range(base, base + n)))); faces.append(tuple(range(base + (len(rings) - 1) * n, base + len(rings) * n)))
    mats.extend([NAMES.index(caps)] * 2)


def oval(z, rx, ry, n=12): return [(rx * math.cos(math.tau * i / n), ry * math.sin(math.tau * i / n), z) for i in range(n)]


LENGTH, Z0 = 1.05, 0.09
rings = []
for k in range(25):
    t = k / 24; z = Z0 + LENGTH * t; bow = 0.10 * t * t
    w, th = 0.052 - 0.010 * t, 0.013 - 0.003 * t
    tip = max(0.0, (t - 0.93) / 0.07); cut = w * tip ** 1.4  # the edge sweeps up to meet the spine
    front, back = -w / 2 + cut * 0.98, w / 2
    y = lambda f: bow + front + (back - front) * f
    th *= 1 - 0.85 * tip
    rings.append([(0, y(0), z), (th * .42, y(.28), z), (th * .5, y(.68), z), (th * .22, y(1), z), (-th * .22, y(1), z), (-th * .5, y(.68), z), (-th * .42, y(.28), z)])
loft(rings, ["edge", "steel", "spine", "spine", "spine", "steel", "edge"], "spine")
loft([oval(0.055, .021, .032), oval(0.10, .017, .030)], ["gold"], "gold")                                   # collar
loft([oval(0.058, .050, .060, 16), oval(0.063, .056, .066, 16), oval(0.073, .056, .066, 16), oval(0.078, .050, .060, 16)], ["gold"], "gold")  # guard
loft([oval(-0.225, .0175, .023), oval(0.058, .0175, .023)], ["wrap_gaps"], "gold")                          # handle core
loft([oval(-0.255, .015, .020), oval(-0.248, .021, .027), oval(-0.223, .021, .027)], ["gold"], "gold")      # pommel
R = 7  # wrap: crossing ribbons that leave pale diamonds between them
for d in (1, -1):
    for s in range(R * 2):
        z0 = -0.223 + 0.276 * s / (R * 2); h = 0.276 / (R * 2); a0 = math.pi / 2 * 0 + math.pi * (s % 2)
        ring = lambda q: (lambda a, z: [((.0175 + e) * math.cos(a), (.023 + e) * math.sin(a), z + dz) for e, dz in ((.0005, -.0065), (.0035, -.0065), (.0035, .0065), (.0005, .0065))])(d * (a0 + math.pi * q), z0 + h * q)
        loft([ring(q / 6) for q in range(7)], ["wrap"], "wrap")

me = bpy.data.meshes.new("Katana"); me.from_pydata(verts, [], faces)
for m in MAT.values(): me.materials.append(m)
me.polygons.foreach_set("material_index", mats)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("Katana", me); COL.objects.link(o)
shell = me.copy(); s = bpy.data.objects.new("Outlines", shell); COL.objects.link(s)
shell.materials.clear(); shell.materials.append(MAT["outline"]); shell.polygons.foreach_set("material_index", [0] * len(shell.polygons))
bm = bmesh.new(); bm.from_mesh(shell); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.normal_update()
for v in bm.verts: v.co += v.normal * 0.006
bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(shell); bm.free()
bpy.ops.export_scene.gltf(filepath=str(OUT / "katana.glb"), export_format="GLB", export_yup=True, export_texcoords=False, export_animations=False)
print("DONE katana", len(faces))
