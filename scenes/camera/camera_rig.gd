class_name CameraRig
extends Node3D
## Follows a target at a fixed angle, trailing slightly behind its movement.

## The node to follow.
@export var target: Node3D
## Downward tilt in degrees. 90 looks straight down.
@export_range(20.0, 89.0) var pitch: float = 65.0
## Distance from the target in metres. Placeholder value.
@export_range(5.0, 60.0) var distance: float = 18.0
## Vertical field of view in degrees. Lower looks flatter. Placeholder value.
@export_range(10.0, 90.0) var field_of_view: float = 45.0
## Height above the target's feet that the camera centers on, in metres.
@export var focus_height: float = 1.0
## Roughly how many seconds the camera trails behind the target.
## 0 locks it to the target. Placeholder value.
@export_range(0.0, 1.0, 0.01) var follow_lag: float = 0.15

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	# Start on the target instead of gliding in from the scene's origin.
	if target:
		global_position = target.global_position + Vector3.UP * focus_height


# Settings are applied every frame so they can be tuned while the game runs.
func _process(delta: float) -> void:
	_camera.rotation_degrees.x = -pitch
	_camera.position = _camera.basis.z * distance
	_camera.fov = field_of_view
	if is_instance_valid(target):
		_follow(delta)


func _follow(delta: float) -> void:
	var target_position := target.get_global_transform_interpolated().origin
	var goal := target_position + Vector3.UP * focus_height
	if follow_lag <= 0.0:
		global_position = goal
		return
	# The exponential keeps the lag the same at any frame rate.
	global_position = global_position.lerp(goal, 1.0 - exp(-delta / follow_lag))
