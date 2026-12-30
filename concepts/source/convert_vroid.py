"""Turns a VRoid .vrm into a slim Godot model with separate textures and materials.
Usage: python -I convert_vroid.py <file.vrm> <model name>   Writes next to the .vrm."""
import json, struct, sys, pathlib
src = pathlib.Path(sys.argv[1]); out = src.parent; name = sys.argv[2]
res = "res://" + str(out).replace("\\", "/").split("Battle_Baddies/")[1]
b = src.read_bytes(); n = struct.unpack_from("<I", b, 12)[0]
j = json.loads(b[20:20 + n]); data = b[28 + n:]
view = lambda i: data[j["bufferViews"][i].get("byteOffset", 0):][:j["bufferViews"][i]["byteLength"]]
NAMES = {"FaceMouth": "mouth", "EyeIris": "eye_iris", "EyeHighlight": "eye_highlight", "Face_00_SKIN": "face", "EyeWhite": "eye_white",
         "FaceBrow": "brows", "FaceEyeline": "eyeline", "Body_00_SKIN": "skin", "HairBack": "hair_back",
         "002_03_Tops_01_CLOTH_01": "robe", "002_03_Tops_01_CLOTH_02": "robe_lining", "002_03_Tops_01_CLOTH_03": "ribbon",
         "007_01_Tops_01_CLOTH_01": "jacket", "007_01_Tops_01_CLOTH_02": "jacket_trim", "Shoes_01_CLOTH_02": "boot_cuffs", "Onepiece": "outfit", "Shoes": "shoes", "HAIR": "hair"}
OUTLINED = ("face", "skin", "outfit", "shoes", "hair", "robe", "jacket", "boot_cuffs")
SWINGS = ("Hair", "Skirt", "TopsUpperArm")  # hair, skirts and wide sleeves
srgb = lambda c: 12.92 * c if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055
for m in j["materials"]:
    k = next(v for q, v in NAMES.items() if q in m["name"]); t = m["extensions"]["VRMC_materials_mtoon"]
    tex = j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    (out / "textures" / f"{k}.png").write_bytes(view(j["images"][tex]["bufferView"]))
    shade = [srgb(c) for c in t["shadeColorFactor"]]
    if k.startswith("hair"): shade = [0.62, 0.66, 0.82]  # VRoid gives hair no shadow at all
    line = k in OUTLINED; face = t["shadingShiftFactor"] > 0.5
    s = f'''[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://assets/shaders/character.gdshader" id="1"]
[ext_resource type="Texture2D" path="{res}/textures/{k}.png" id="2"]
'''
    if line: s += '''[ext_resource type="Shader" path="res://assets/shaders/character_outline.gdshader" id="3"]

[sub_resource type="ShaderMaterial" id="outline"]
shader = ExtResource("3")
shader_parameter/albedo_texture = ExtResource("2")
'''
    s += '\n[resource]\n' + (f'next_pass = SubResource("outline")\n' if line else "") + f'''shader = ExtResource("1")
shader_parameter/albedo_texture = ExtResource("2")
shader_parameter/shade_tint = Color({", ".join("%.3g" % c for c in shade)}, 1)
shader_parameter/shade_offset = {t["shadingShiftFactor"]:.2f}
shader_parameter/edge_softness = {max(1 - t["shadingToonyFactor"], 0.05):.2f}
shader_parameter/shadow_strength = {0.0 if face else 1.0}
'''
    (out / "materials" / f"{k}.tres").write_text(s, encoding="utf-8", newline="\n")
    m.clear(); m["name"] = k


def hide_feet(prim, below):
    """Removes skin triangles inside the shoes, so feet can't poke through."""
    pa, ia = j["accessors"][prim["attributes"]["POSITION"]], j["accessors"][prim["indices"]]
    pv = view(pa["bufferView"]); step = j["bufferViews"][pa["bufferView"]].get("byteStride", 12); start = pa.get("byteOffset", 0)
    fmt, size = {5123: ("H", 2), 5125: ("I", 4)}[ia["componentType"]]
    iv = j["bufferViews"][ia["bufferView"]]; at = 28 + n + iv.get("byteOffset", 0) + ia.get("byteOffset", 0)
    idx = struct.unpack_from(f"<{ia['count']}{fmt}", b, at)
    height = lambda i: struct.unpack_from("<f", pv, start + i * step + 4)[0]
    left = [i for k in range(0, len(idx), 3) if any(height(v) > below for v in idx[k:k + 3]) for i in idx[k:k + 3]]
    global data
    packed = struct.pack(f"<{len(left)}{fmt}", *left)
    at -= 28 + n; data = data[:at] + packed + data[at + len(packed):]
    print("skin triangles hidden in shoes:", (len(idx) - len(left)) // 3); ia["count"] = len(left); ia.pop("min", None); ia.pop("max", None)


for me in j["meshes"]:
    for prim in me["primitives"]:
        if j["materials"][prim["material"]]["name"] == "skin": hide_feet(prim, 0.082)
springs = j["extensions"]["VRMC_springBone"]; N = j["nodes"]


def balls(c):
    """A collider as one or more balls. Long ones become a row of balls."""
    bone = N[c["node"]]["name"]; shape = c["shape"]
    if "sphere" in shape: return [dict(bone=bone, offset=shape["sphere"]["offset"], radius=shape["sphere"]["radius"])]
    a, z, r = shape["capsule"]["offset"], shape["capsule"]["tail"], shape["capsule"]["radius"]
    count = max(2, round(sum((q - p) ** 2 for p, q in zip(a, z)) ** 0.5 / r) + 1)
    return [dict(bone=bone, offset=[p + (q - p) * i / (count - 1) for p, q in zip(a, z)], radius=r) for i in range(count)]


spec = dict(hair=[dict(root=N[s["joints"][0]["node"]]["name"], end=N[s["joints"][-2]["node"]]["name"], stiffness=s["joints"][0]["stiffness"], drag=s["joints"][0]["dragForce"], radius=s["joints"][0]["hitRadius"]) for s in springs["springs"] if s["name"] in SWINGS],
            colliders=[ball for c in springs["colliders"] for ball in balls(c)])
(out / f"{name}_hair.json").write_text(json.dumps(spec, indent=1), encoding="utf-8")
for k in ("images", "textures", "samplers", "extensions", "extensionsUsed", "extensionsRequired"): j.pop(k, None)
buf, views, remap = bytearray(), [], {}
def keep(i):
    if i not in remap:
        while len(buf) % 4: buf.append(0)
        v = dict(j["bufferViews"][i], byteOffset=len(buf)); buf.extend(view(i)); remap[i] = len(views); views.append(v)
    return remap[i]
for a in j["accessors"]:
    if "bufferView" in a: a["bufferView"] = keep(a["bufferView"])
    for q in ("indices", "values"):
        if "sparse" in a: a["sparse"][q]["bufferView"] = keep(a["sparse"][q]["bufferView"])
j["bufferViews"] = views; j["buffers"] = [{"byteLength": len(buf)}]
js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); buf += b"\0" * (-len(buf) % 4)
(out / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(buf)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(buf), b"BIN\0") + buf)
print("ok", len(buf) // 1024, "KB")
