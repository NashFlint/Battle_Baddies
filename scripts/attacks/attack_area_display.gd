class_name AttackAreaDisplay
extends MeshInstance3D
## Draws the area an attack will hit on the ground, in the style of the HUD.
## Shapes start at this node and point along its facing direction.

enum Shape { RECTANGLE, WEDGE }

const SHADER := preload("res://assets/shaders/attack_area.gdshader")
## Extra space around the shape, for the gems on its edge.
const MARGIN := 0.3

## The inner line, gems and fill. The gold frame and dark glass are always the same.
@export var color: Color = Color(0.435, 0.941, 0.878)

var _material := ShaderMaterial.new()
var _plane := PlaneMesh.new()
var _flash_left := 0.0


func _ready() -> void:
	_material.shader = SHADER
	_plane.material = _material
	mesh = _plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			hide()


## Shows a wedge. Use 360 degrees for a full circle.
func show_arc(radius: float, degrees: float) -> void:
	if Replay.active:
		return
	_plane.size = Vector2.ONE * (radius + MARGIN) * 2.0
	_plane.center_offset = Vector3.ZERO
	_show_shape(Shape.WEDGE, Vector2(radius, deg_to_rad(degrees) / 2.0))


func show_rectangle(length: float, width: float) -> void:
	if Replay.active:
		return
	_plane.size = Vector2(width, length) + Vector2.ONE * MARGIN * 2.0
	_plane.center_offset = Vector3(0, 0, -length / 2.0)
	_show_shape(Shape.RECTANGLE, Vector2(width, length))


## Fills the area from the near end to the far end. 0 is empty and 1 is full.
func set_fill(amount: float) -> void:
	_material.set_shader_parameter(&"progress", clampf(amount, 0.0, 1.0))


## Lights the area up briefly as the attack hits, then hides it.
func flash(duration: float = 0.1) -> void:
	if Replay.active:
		return
	_material.set_shader_parameter(&"hit", 1.0)
	_flash_left = duration


## True while the area marks an attack that hasn't hit yet.
func is_marking() -> bool:
	return visible and _flash_left <= 0.0


## Hides the area, unless it is lighting up because the attack just hit.
func stop_marking() -> void:
	if is_marking():
		hide()


func _show_shape(shape: Shape, size: Vector2) -> void:
	_material.set_shader_parameter(&"shape", shape)
	_material.set_shader_parameter(&"size", size)
	_material.set_shader_parameter(&"accent", color)
	_material.set_shader_parameter(&"hit", 0.0)
	set_fill(0.0)
	_flash_left = 0.0
	show()
