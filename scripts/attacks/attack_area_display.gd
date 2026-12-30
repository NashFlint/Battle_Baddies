class_name AttackAreaDisplay
extends MeshInstance3D
## Draws the area an attack will hit as a flat shape on the ground.
## Shapes start at this node and point along its facing direction.

const ARC_SEGMENTS := 48
const AIMING_OPACITY := 0.2
const FILL_OPACITY := 0.35
const HIT_OPACITY := 0.7

@export var color: Color = Color.WHITE

var _material := StandardMaterial3D.new()
var _flash_left := 0.0
## A second copy of the shape, stretched outward to show progress.
var _fill: MeshInstance3D
var _fill_material: StandardMaterial3D


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

	_fill = MeshInstance3D.new()
	_fill_material = _material.duplicate()
	_fill.material_override = _fill_material
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.position.y = 0.01
	_fill.hide()
	add_child(_fill)


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			hide()


## Shows a wedge. Use 360 degrees for a full circle.
func show_arc(radius: float, degrees: float) -> void:
	var half := deg_to_rad(degrees) / 2.0
	var outline := PackedVector3Array()
	for i in ARC_SEGMENTS + 1:
		var angle := lerpf(-half, half, float(i) / ARC_SEGMENTS)
		outline.append(Vector3.FORWARD.rotated(Vector3.UP, angle) * radius)
	_show_shape(outline)


func show_rectangle(length: float, width: float) -> void:
	var half := width / 2.0
	_show_shape(PackedVector3Array([
		Vector3(-half, 0, 0), Vector3(-half, 0, -length),
		Vector3(half, 0, -length), Vector3(half, 0, 0),
	]))


## Fills the area from the near end to the far end. 0 is empty and 1 is full.
func set_fill(amount: float) -> void:
	_fill.scale.z = clampf(amount, 0.001, 1.0)
	if not _fill.visible:
		_fill.show()
		_fill.reset_physics_interpolation()


## Lights the area up briefly as the attack hits, then hides it.
func flash(duration: float = 0.1) -> void:
	_material.albedo_color = Color(color, HIT_OPACITY)
	_fill.hide()
	_flash_left = duration


func _show_shape(outline: PackedVector3Array) -> void:
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material)
	for i in outline.size() - 1:
		shape.surface_add_vertex(Vector3.ZERO)
		shape.surface_add_vertex(outline[i])
		shape.surface_add_vertex(outline[i + 1])
	shape.surface_end()
	mesh = shape
	_fill.mesh = shape
	_fill.hide()
	_material.albedo_color = Color(color, AIMING_OPACITY)
	_fill_material.albedo_color = Color(color, FILL_OPACITY)
	_flash_left = 0.0
	show()
