"""Exports the moonlit hall from arena_concepts.py as a game model.
Usage: blender -b --factory-startup -P export_moonlit_hall.py -- <assets/arena folder> <lights json>
Writes moonlit_hall.glb, one Godot material file per color, and a list of the lights."""
import bpy, sys, json, pathlib
OUT, LIGHTS = sys.argv[sys.argv.index("--") + 1:][:2]
src = pathlib.Path(__file__).with_name("arena_concepts.py").read_text(encoding="utf-8")
sys.argv = ["x", "--", "moonhall", OUT, "100"]
exec(src.split("# ---------- stand-ins")[0])

NAMES = dict(zip(("6d86bd 7891c8 6179af a4c4ee 86aed4 93bcdf 7ba2ca c4eaff a3b2da e0efff 41579a 4b63a8 394d8c 7ea6e4 6f86c4 b4d0f8 "
  "b689e4 d9a2ea 272c52 141b42 131a42 18214f 5a4bb4 ff4a52 ffc0a8 4f6be0 7f9cf4 cfe6ff 74f0ff 1a1420").split(),
 ("floor_1 floor_2 floor_3 floor_edge center_1 center_2 center_3 center_edge rim rim_edge wall_1 wall_2 wall_3 wall_edge trim trim_edge "
  "drape_1 drape_2 iron ground floor_gaps center_gaps window_glass lantern lantern_core mirror mirror_shine mirror_crack cyan_glow outline").split()))
godot_color = lambda h: "Color(%s, 1)" % ", ".join("%.4g" % (int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))
used = {m for o in COL.objects if o.type == "MESH" for m in o.data.materials}
groups = {}
for key, m in _mats.items():
    if m not in used: continue
    is_flat = key[0] == "flat"; name = NAMES[key[1] if is_flat else key[0]]
    if is_flat: params = {"color": godot_color(key[1]), "strength": key[2]}
    else: params = dict(light_color=godot_color(key[0]), shade_color=godot_color(key[1]), piece_variation=key[2], paint_strength=key[3], paint_scale=key[4], moonlight_pool=key[5])
    groups[m.name] = "Outlines" if name == "outline" else "Glow" if is_flat else "Stone"
    m["new"] = name
    text_ = f'[gd_resource type="ShaderMaterial" format=3]\n\n[ext_resource type="Shader" path="res://assets/shaders/{"glow" if is_flat else "toon"}.gdshader" id="1"]\n\n[resource]\nshader = ExtResource("1")\n'
    path = pathlib.Path(OUT, "materials", name + ".tres"); assert not path.exists() or name not in groups.values(), name
    path.write_text(text_ + "".join(f"shader_parameter/{k} = {v}\n" for k, v in params.items()), encoding="utf-8", newline="\n")

bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
data = {g: ([], [], [], [], {}) for g in ("Stone", "Glow", "Outlines")}  # verts, faces, material index, shade, materials
lights = []
for o in list(COL.objects):
    if o.type == "LIGHT":
        x, y, z = o.location; lights.append(dict(pos=(x, z, -y), power=o.data.energy, color=tuple(o.data.color))); continue
    ev = o.evaluated_get(dg); me = ev.to_mesh(); rnd = random.random(); remap = {}
    for p in me.polygons:
        m = me.materials[p.material_index]; m = getattr(m, "original", m); g = groups[m.name]
        V, F, I, C, M = data[g]
        face = []
        for vi in p.vertices:
            if (g, vi) not in remap: remap[g, vi] = len(V); V.append(o.matrix_world @ me.vertices[vi].co)
            face.append(remap[g, vi])
        F.append(face); I.append(M.setdefault(m.name, len(M))); C.append(rnd)
    ev.to_mesh_clear()
for o in list(COL.objects): bpy.data.objects.remove(o)
for g, (V, F, I, C, M) in data.items():
    me = bpy.data.meshes.new(g); me.from_pydata(V, [], F)
    for n in M: me.materials.append(bpy.data.materials[n])
    me.polygons.foreach_set("material_index", I)
    a = me.color_attributes.new("Color", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = a
    a.data.foreach_set("color", [c for p, r in zip(me.polygons, C) for _ in p.vertices for c in (r, r, r, 1.0)])
    COL.objects.link(bpy.data.objects.new(g, me)); print(g, len(F), "faces", len(M), "materials")
for m in list(bpy.data.materials):
    if "new" in m: m.name = m["new"]; del m["new"]; m.node_tree.nodes.clear()
d = Euler(cfg["sun"]).to_matrix() @ Vector((0, 0, -1)) if (Euler := __import__("mathutils").Euler) else None
json.dump(dict(sun=(d.x, d.z, -d.y), lights=lights), open(LIGHTS, "w"))
bpy.ops.export_scene.gltf(filepath=str(pathlib.Path(OUT, "moonlit_hall.glb")), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_texcoords=False, export_animations=False)
print("DONE export", len(lights), "lights")
