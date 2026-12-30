class_name Leap
extends Ability
## Movement ability. Hold to aim a circle, release to jump there and deal damage
## on landing. The user can't be hit in the air. Characters under the landing
## spot are pushed aside.

enum State { IDLE, AIMING, AIRBORNE }

const PUSH_STEP := 0.05
const MAX_PUSH := 4.0

@export var damage: float = 25.0
## Furthest landing distance, in metres.
@export var max_range: float = 8.0
## Radius of the landing damage, in metres.
@export var radius: float = 2.5
## Seconds spent in the air.
@export var air_time: float = 0.6
## Height at the top of the jump, in metres.
@export var jump_height: float = 3.0
## The visible part of the user, lifted during the jump. The user itself stays at
## ground level so the camera and aiming don't bob up and down.
@export var visual: Node3D
@export var user_collision: CollisionShape3D

var state := State.IDLE

var _start := Vector3.ZERO
var _landing := Vector3.ZERO
var _elapsed := 0.0
var _saved_layer := 0
var _saved_mask := 0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _physics_process(delta: float) -> void:
	super(delta)
	match state:
		State.AIMING:
			_update_landing()
		State.AIRBORNE:
			_fly(delta)


func press() -> void:
	state = State.AIMING
	_area_display.show_arc(radius, 360.0)
	_update_landing()
	_area_display.reset_physics_interpolation()


func release() -> void:
	if state != State.AIMING:
		return
	_update_landing()
	state = State.AIRBORNE
	cooldown_left = cooldown
	_elapsed = 0.0
	_start = user.global_position
	if _start.distance_to(_landing) > 0.1:
		user.look_at(_landing, Vector3.UP)
	# With no physics layers, attacks and characters pass straight through.
	_saved_layer = user.collision_layer
	_saved_mask = user.collision_mask
	user.collision_layer = 0
	user.collision_mask = 0


func is_active() -> bool:
	return state != State.IDLE


func locks_facing() -> bool:
	return state == State.AIRBORNE


func controls_movement() -> bool:
	return state == State.AIRBORNE


func _fly(delta: float) -> void:
	_elapsed += delta
	var progress := minf((_elapsed + 0.001) / air_time, 1.0)
	user.global_position = _start.lerp(_landing, progress)
	visual.position.y = 4.0 * jump_height * progress * (1.0 - progress)
	if progress >= 1.0:
		_land()


func _land() -> void:
	state = State.IDLE
	visual.position.y = 0.0
	_area_display.flash()

	var area := CylinderShape3D.new()
	area.radius = radius
	area.height = 2.0
	var center := Transform3D(Basis.IDENTITY, _landing + Vector3.UP)
	for target in AttackQuery.find_characters(user, area, center):
		AttackQuery.damage(target, damage)

	_push_characters_aside()
	user.collision_layer = _saved_layer
	user.collision_mask = _saved_mask


## Limits the aimed point to the jump range and keeps it inside the walls.
func _update_landing() -> void:
	var offset := aim_point - user.global_position
	offset.y = 0.0
	_landing = _stop_at_walls(user.global_position, offset.limit_length(max_range))
	_area_display.global_position = _landing + Vector3.UP * 0.05


## Moves along the ground until a wall, then slides along it.
func _stop_at_walls(from: Vector3, motion: Vector3) -> Vector3:
	const LIFT := Vector3(0, 0.05, 0)  # Keeps the floor from counting as a wall.
	var mask := user.collision_mask
	user.collision_mask = AttackQuery.WORLD_LAYER
	var position_now := from
	for i in 4:
		if motion.length() < 0.001:
			break
		var test := PhysicsTestMotionParameters3D.new()
		test.from = Transform3D(user.global_basis, position_now + LIFT)
		test.motion = motion
		var result := PhysicsTestMotionResult3D.new()
		var blocked := PhysicsServer3D.body_test_motion(user.get_rid(), test, result)
		position_now += result.get_travel() if blocked else motion
		position_now.y = from.y
		if not blocked:
			break
		motion = result.get_remainder().slide(result.get_collision_normal())
		motion.y = 0.0
	user.collision_mask = mask
	return position_now


func _push_characters_aside() -> void:
	var spot := _landing
	for body in _characters_at(spot):
		var direction := body.global_position - spot
		direction.y = 0.0
		if direction.length() < 0.05:
			direction = _landing - _start
			direction.y = 0.0
		if direction.length() < 0.05:
			direction = -user.global_basis.z
		direction = direction.normalized()

		var before := body.global_position
		var push := direction * _distance_to_clear(body, spot, direction)
		var collision := body.move_and_collide(push)
		if collision:
			body.move_and_collide(collision.get_remainder().slide(collision.get_normal()))
		var moved := body.global_position - before
		# If a wall stopped the push, the user gives way by the rest.
		spot -= direction * _distance_to_clear(body, spot - moved, direction)
	user.global_position = spot


## How far a body must move in a direction to stop overlapping the user at a spot.
## Checks by moving the user the opposite way, because physics queries don't see
## a body's new position until the next tick.
func _distance_to_clear(body: CharacterBody3D, spot: Vector3, direction: Vector3) -> float:
	var distance := 0.0
	while distance < MAX_PUSH and body in _characters_at(spot - direction * distance):
		distance += PUSH_STEP
	return distance


func _characters_at(spot: Vector3) -> Array[CharacterBody3D]:
	var at := Transform3D(Basis.IDENTITY, spot + user_collision.position)
	return AttackQuery.find_characters(user, user_collision.shape, at)
