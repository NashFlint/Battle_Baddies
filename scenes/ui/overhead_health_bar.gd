extends CanvasLayer
## A small health bar drawn above its parent's head.

## Height above the parent's feet, in metres.
@export var height: float = 2.6

@onready var _parent: Node3D = get_parent()
@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	var health := Health.of(_parent)
	health.changed.connect(_update_health)
	_update_health(health.current, health.max_health)


func _update_health(current: float, maximum: float) -> void:
	_bar.max_value = maximum
	_bar.value = current


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var top := _parent.get_global_transform_interpolated().origin + Vector3.UP * height
	_bar.visible = not camera.is_position_behind(top)
	_bar.position = camera.unproject_position(top) - _bar.size / 2.0
