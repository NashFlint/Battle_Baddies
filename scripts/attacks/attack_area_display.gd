class_name AttackAreaDisplay
extends MeshInstance3D
## Draws the area an attack will hit as a flat shape on the ground.
## Shapes start at this node and point along its facing direction.

const ARC_SEGMENTS := 48
const AIMING_COLOR := Color(1, 1, 1, 0.2)
const READY_COLOR := Color(1, 1, 1, 0.4)
const HIT_COLOR := Color(1, 1, 1, 0.7)

var _material := StandardMaterial3D.new()
var _flash_left := 0.0


func _ready() -> void:
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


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


## Brightens the area to show that the attack can be released.
func mark_ready() -> void:
	_material.albedo_color = READY_COLOR


## Lights the area up briefly as the attack hits, then hides it.
func flash(duration: float = 0.1) -> void:
	_material.albedo_color = HIT_COLOR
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
	_material.albedo_color = AIMING_COLOR
	_flash_left = 0.0
	show()
