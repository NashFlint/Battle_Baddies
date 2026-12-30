@tool
extends EditorScenePostImport
## Runs when the arena model is imported. Gives every surface the material file in
## the materials folder that has the same name, so colors can be edited there.

const MATERIALS := "res://assets/arena/materials/%s.tres"
## Outline shells and glowing parts would cast wrong shadows.
const NO_SHADOW: Array[StringName] = [&"Glow", &"Outlines"]


func _post_import(scene: Node) -> Object:
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D"):
		for i in part.mesh.get_surface_count():
			var material_name := part.mesh.surface_get_material(i).resource_name
			part.mesh.surface_set_material(i, load(MATERIALS % material_name))
		if part.name in NO_SHADOW:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return scene
