"""Builds the pistol. Usage: blender -b --factory-startup -P pistol.py -- <assets/weapons/pistol folder>
The hand holds it at the origin. In Blender, the barrel points to +Y and up is +Z."""
import bpy, bmesh, math, sys, pathlib
OUT = pathlib.Path(sys.argv[sys.argv.index("--") + 1])
bpy.ops.wm.read_factory_settings(use_empty=True); COL = bpy.context.scene.collection
COLORS = dict(steel=("4a4f66", "262a3d"), light_steel=("c3cede", "77839f"), gold=("e8b957", "96602a"), grip=("8e2338", "4d1226"), bore=("14151f", "0b0c13"))
for n, (a, b) in COLORS.items():
    c = lambda h: "Color(%s, 1)" % ", ".join("%.4g" % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
    (OUT / "materials" / f"{n}.tres").write_text(f'[gd_resource type="ShaderMaterial" format=3]\n\n[ext_resource type="Shader" path="res://assets/shaders/toon.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\nshader_parameter/light_color = {c(a)}\nshader_parameter/shade_color = {c(b)}\nshader_parameter/piece_variation = 0.0\nshader_parameter/paint_strength = 0.0\n', newline="\n")
(OUT / "materials" / "outline.tres").write_text('[gd_resource type="ShaderMaterial" format=3]\n\n[ext_resource type="Shader" path="res://assets/shaders/glow.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\nshader_parameter/color = Color(0.07, 0.07, 0.12, 1)\nshader_parameter/strength = 1.0\n', newline="\n")
MAT = {n: bpy.data.materials.new(n) for n in [*COLORS, "outline"]}
NAMES = list(MAT); verts, faces, mats = [], [], []


def loft(rings, mat):
    """Joins outlines with the same number of points into one closed shape."""
    base, n = len(verts), len(rings[0])
    for r in rings: verts.extend(r)
    for k in range(len(rings) - 1):
        for i in range(n):
            a, b = base + k * n + i, base + k * n + (i + 1) % n
            faces.append((a, b, b + n, a + n)); mats.append(NAMES.index(mat))
    faces.append(tuple(reversed(range(base, base + n)))); faces.append(tuple(range(base + (len(rings) - 1) * n, base + len(rings) * n)))
    mats.extend([NAMES.index(mat)] * 2)


def slab(outline, half, mat, bevel=0.004):
    """A flat side view (y, z), given a thickness with softened edges."""
    cy = sum(p[0] for p in outline) / len(outline); cz = sum(p[1] for p in outline) / len(outline)
    def inset(p):
        d = math.hypot(p[0] - cy, p[1] - cz); f = 1 - bevel / d
        return cy + (p[0] - cy) * f, cz + (p[1] - cz) * f
    ring = lambda x, points: [(x, y, z) for y, z in points]
    small = [inset(p) for p in outline]
    loft([ring(-half, small), ring(-half + bevel, outline), ring(half - bevel, outline), ring(half, small)], mat)


def tube(y0, y1, r, z, mat, n=12):
    loft([[(r * math.cos(math.tau * i / n), y, z + r * math.sin(math.tau * i / n)) for i in range(n)] for y in (y0, y1)], mat)


TOP = 0.052  # height of the barrel above the hand
slab([(-0.050, 0.030), (0.200, 0.030), (0.212, 0.042), (0.212, 0.070), (0.200, 0.080), (-0.040, 0.080), (-0.058, 0.066)], 0.017, "steel")
slab([(-0.030, 0.022), (0.150, 0.022), (0.165, 0.034), (-0.040, 0.034)], 0.0145, "gold", 0.002)
slab([(-0.028, 0.030), (0.022, 0.030), (0.010, -0.020), (-0.004, -0.075), (-0.052, -0.068), (-0.040, -0.015)], 0.0155, "grip")
slab([(0.000, -0.072), (-0.056, -0.064), (-0.058, -0.078), (-0.002, -0.087)], 0.018, "gold", 0.003)
for a, b in (((0.022, 0.024), (0.066, 0.024)), ((0.066, 0.024), (0.060, -0.014)), ((0.060, -0.014), (0.016, -0.014))):  # trigger guard
    d = (b[0] - a[0], b[1] - a[1]); l = math.hypot(*d); q = (-d[1] / l * 0.004, d[0] / l * 0.004)
    slab([(a[0] - q[0], a[1] - q[1]), (b[0] - q[0], b[1] - q[1]), (b[0] + q[0], b[1] + q[1]), (a[0] + q[0], a[1] + q[1])], 0.006, "gold", 0.001)
slab([(0.034, 0.024), (0.042, 0.024), (0.038, -0.004), (0.032, -0.004)], 0.004, "light_steel", 0.001)
tube(0.205, 0.232, 0.0135, TOP + 0.004, "light_steel"); tube(0.2305, 0.2335, 0.008, TOP + 0.004, "bore")
slab([(0.186, 0.079), (0.202, 0.079), (0.198, 0.090), (0.190, 0.090)], 0.004, "gold", 0.001)
slab([(-0.044, 0.078), (-0.026, 0.078), (-0.028, 0.090), (-0.042, 0.090)], 0.009, "gold", 0.001)
for k in range(4): slab([(-0.030 + k * 0.012, 0.042), (-0.025 + k * 0.012, 0.042), (-0.022 + k * 0.012, 0.072), (-0.027 + k * 0.012, 0.072)], 0.0185, "light_steel", 0.0008)
slab([(0.060, 0.047), (0.176, 0.047), (0.182, 0.053), (0.176, 0.059), (0.060, 0.059), (0.054, 0.053)], 0.0185, "gold", 0.0012)

me = bpy.data.meshes.new("Pistol"); me.from_pydata(verts, [], faces)
for m in MAT.values(): me.materials.append(m)
me.polygons.foreach_set("material_index", mats)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("Pistol", me); COL.objects.link(o)
shell = me.copy(); s = bpy.data.objects.new("Outlines", shell); COL.objects.link(s)
shell.materials.clear(); shell.materials.append(MAT["outline"]); shell.polygons.foreach_set("material_index", [0] * len(shell.polygons))
bm = bmesh.new(); bm.from_mesh(shell); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bm.normal_update()
for v in bm.verts: v.co += v.normal * 0.005
bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(shell); bm.free()
bpy.ops.export_scene.gltf(filepath=str(OUT / "pistol.glb"), export_format="GLB", export_yup=True, export_texcoords=False, export_animations=False)
print("DONE pistol", len(faces))
