class_name SwingAreaDisplay
extends MeshInstance3D
## Temporary test visual: draws the area a swing hits as a flat shape on the ground.

const SEGMENTS := 24

var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func show_windup(swing: MeleeSwing) -> void:
	mesh = _build_mesh(swing)
	_material.albedo_color = Color(1, 1, 1, 0.2)
	show()


func show_hit() -> void:
	_material.albedo_color = Color(1, 1, 1, 0.7)


func _build_mesh(swing: MeleeSwing) -> ImmediateMesh:
	var area := ImmediateMesh.new()
	var half_arc := deg_to_rad(swing.arc) / 2.0
	area.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material)
	for i in SEGMENTS:
		var from := lerpf(-half_arc, half_arc, float(i) / SEGMENTS)
		var to := lerpf(-half_arc, half_arc, float(i + 1) / SEGMENTS)
		area.surface_add_vertex(Vector3.ZERO)
		area.surface_add_vertex(Vector3.FORWARD.rotated(Vector3.UP, from) * swing.reach)
		area.surface_add_vertex(Vector3.FORWARD.rotated(Vector3.UP, to) * swing.reach)
	area.surface_end()
	return area
