class_name Player
extends CharacterBody3D
## Player movement, mouse aiming, and input for attacks and abilities.

## Movement speed in metres per second. Placeholder value.
@export var move_speed: float = 6.0
## Seconds an early attack click is remembered, so it isn't lost mid-swing.
@export var attack_click_memory: float = 0.2

## The ability being aimed or used right now, if any. Only one runs at a time.
var _active_ability: Ability = null
var _active_action: StringName

@onready var _basic_attack: BasicAttack = $BasicAttack
## Which input action uses which ability.
@onready var _abilities: Dictionary[StringName, Ability] = {
	&"strong_attack": $StrongAttack,
	&"movement_ability": $MovementAbility,
}


func _physics_process(delta: float) -> void:
	var aim_point := get_aim_point(get_viewport().get_mouse_position())
	_handle_ability_input(aim_point)
	if _active_ability and _active_ability.controls_movement():
		velocity = Vector3.ZERO
		return
	_move(delta)
	if _active_ability == null:
		_handle_attack_input()
	if _active_ability == null or not _active_ability.locks_facing():
		face_point(aim_point)


## Pressing a button starts aiming its ability, and letting go uses it.
func _handle_ability_input(aim_point: Vector3) -> void:
	if _active_ability and not _active_ability.is_active():
		_active_ability = null

	if _active_ability:
		_active_ability.aim_point = aim_point
		if not Input.is_action_pressed(_active_action):
			_active_ability.release()
		return

	for action in _abilities:
		var ability := _abilities[action]
		if Input.is_action_just_pressed(action) and ability.is_off_cooldown():
			_basic_attack.cancel()
			_active_ability = ability
			_active_action = action
			ability.aim_point = aim_point
			ability.press()
			return


## Clicking attacks once. Holding the button keeps attacking.
func _handle_attack_input() -> void:
	if Input.is_action_just_pressed("basic_attack"):
		_basic_attack.request(attack_click_memory)
	elif Input.is_action_pressed("basic_attack"):
		_basic_attack.request()


## Full speed or full stop, with no acceleration. Attacks can lower the speed.
func _move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var direction := _screen_to_world_direction(input)
	var speed := move_speed * _basic_attack.get_move_multiplier()
	if _active_ability:
		speed *= _active_ability.get_move_multiplier()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()


## Converts key input into a ground direction, so "up" always means up the screen.
func _screen_to_world_direction(input: Vector2) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var yaw := camera.global_rotation.y if camera else 0.0
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


## Returns the point at the player's ground level under a screen position.
func get_aim_point(screen_position: Vector2) -> Vector3:
	var fallback := global_position - global_basis.z
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return fallback
	var ground := Plane(Vector3.UP, global_position.y)
	var hit: Variant = ground.intersects_ray(
		camera.project_ray_origin(screen_position),
		camera.project_ray_normal(screen_position)
	)
	return hit if hit != null else fallback


## Turns instantly to face a point, staying upright.
func face_point(point: Vector3) -> void:
	var direction := point - global_position
	direction.y = 0.0
	# Ignore points directly on the player, where there is no direction to face.
	if direction.length() > 0.1:
		look_at(global_position + direction, Vector3.UP)
