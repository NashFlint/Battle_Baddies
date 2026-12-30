class_name Leap
extends Ability
## Movement ability. Hold to aim a circle, release to jump there and deal damage
## on landing. The user can't be hit in the air. Characters under the landing
## spot are pushed aside.

enum State { IDLE, AIMING, AIRBORNE }
## When characters under the landing spot are pushed aside. In online duels only the
## host does this, and only after it has finished looking back in time.
enum Push { NOW, LATER, NEVER }

const PUSH_STEP := 0.05
const MAX_PUSH := 4.0

@export var damage: float = 25.0
## Furthest landing distance, in metres.
@export var max_range: float = 8.0
## Radius of the landing damage, in metres.
@export var radius: float = 2.5
## How fast characters that are hit get pulled to the user, in metres per second.
## Placeholder value.
@export var pull_speed: float = 12.0
## Seconds spent in the air.
@export var air_time: float = 0.6
## Height at the top of the jump, in metres.
@export var jump_height: float = 3.0
## The visible part of the user, lifted during the jump. The user itself stays at
## ground level so the camera and aiming don't bob up and down.
@export var visual: Node3D
@export var jump_sound: AudioStream
@export var landing_sound: AudioStream

var state := State.IDLE
var push_mode := Push.NOW
## Opponents only see where a leap will land once it has started.
var shows_aiming := true
## What the user collides with while on the ground.
var ground_mask := AttackQuery.WORLD_LAYER | AttackQuery.CHARACTER_LAYER

var _start := Vector3.ZERO
var _landing := Vector3.ZERO
var _elapsed := 0.0
var _push_waiting := false
## How many leaps have started and landed so far.
var _started := 0
var _landed := 0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _init() -> void:
	state_size = 11


func set_as_opponent(color: Color) -> void:
	_area_display.color = color
	shows_aiming = false


func get_state() -> PackedFloat32Array:
	return [
		state, _start.x, _start.y, _start.z, _landing.x, _landing.y, _landing.z,
		_elapsed, cooldown_left, _started, _landed,
	]


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	_start = Vector3(values[1], values[2], values[3])
	_landing = Vector3(values[4], values[5], values[6])
	_elapsed = values[7]
	cooldown_left = values[8]
	_started = int(values[9])
	_landed = int(values[10])
	_set_airborne(state == State.AIRBORNE)
	_update_height()


func show_state(values: PackedFloat32Array) -> void:
	var started_before := _started
	var landed_before := _landed
	set_state(values)
	if _landed != landed_before:
		_show_landing()
	if _started != started_before and state == State.AIRBORNE:
		GameSound.play_at(user, _start, jump_sound)
	refresh_display()


func refresh_display() -> void:
	if state == State.IDLE or (state == State.AIMING and not shows_aiming):
		_area_display.stop_marking()
		return
	if not _area_display.is_marking():
		_area_display.show_arc(radius, 360.0)
		_place_display()
		_area_display.reset_physics_interpolation()
	_place_display()


func tick(delta: float) -> void:
	super(delta)
	match state:
		State.AIMING:
			_update_landing()
		State.AIRBORNE:
			_fly(delta)


func press() -> void:
	state = State.AIMING
	_update_landing()
	refresh_display()


func release() -> void:
	if state != State.AIMING:
		return
	_update_landing()
	state = State.AIRBORNE
	cooldown_left = cooldown
	_elapsed = 0.0
	_start = user.global_position
	GameSound.play_at(user, _start, jump_sound)
	if _start.distance_to(_landing) > 0.1:
		user.look_at(_landing, Vector3.UP)
	_started += 1
	_set_airborne(true)
	refresh_display()


func is_active() -> bool:
	return state != State.IDLE


## How far along it is, for animations: 0 is take-off and 1 is landing.
func get_progress() -> float:
	return clampf(_elapsed / air_time, 0.0, 1.0) if state == State.AIRBORNE else 0.0


func needs_movement() -> bool:
	return true


## Aiming ends without using up the cooldown. A leap in the air still lands.
func interrupt_movement() -> void:
	if state == State.AIMING:
		state = State.IDLE
		refresh_display()


func locks_facing() -> bool:
	return state == State.AIRBORNE


func controls_movement() -> bool:
	return state == State.AIRBORNE


func _fly(delta: float) -> void:
	_elapsed += delta
	var progress := _get_flight()
	user.global_position = _start.lerp(_landing, progress)
	_update_height()
	if progress >= 1.0:
		_land()


func _land() -> void:
	state = State.IDLE
	_landed += 1
	_update_height()
	_show_landing()
	for target in AttackQuery.find_in_circle(user, _landing, radius):
		AttackQuery.damage(target, damage)
		var status := StatusEffects.of(target)
		if status:
			status.apply_pull(_landing, pull_speed)

	if push_mode == Push.NOW:
		_push_characters_aside()
	_push_waiting = push_mode == Push.LATER
	_set_airborne(false)


## Pushes characters aside if that was put off when landing.
func finish_push() -> void:
	if _push_waiting:
		_push_waiting = false
		_push_characters_aside()


func _show_landing() -> void:
	_area_display.flash()
	GameSound.play_at(user, _landing, landing_sound)
	if not Replay.active:
		AttackEffect.slam_circle(user, _landing, radius, _area_display.color)


## With no physics layers, attacks and characters pass straight through.
func _set_airborne(airborne: bool) -> void:
	user.collision_layer = 0 if airborne else AttackQuery.CHARACTER_LAYER
	user.collision_mask = 0 if airborne else ground_mask


## How much of the jump is done, from 0 to 1.
func _get_flight() -> float:
	return minf((_elapsed + 0.001) / air_time, 1.0)


func _update_height() -> void:
	var progress := _get_flight()
	var height := 4.0 * jump_height * progress * (1.0 - progress)
	visual.position.y = height if state == State.AIRBORNE else 0.0


## Limits the aimed point to the jump range and keeps it inside the walls.
func _update_landing() -> void:
	var offset := aim_point - user.global_position
	offset.y = 0.0
	_landing = AttackQuery.slide_along_walls(user, user.global_position, offset.limit_length(max_range))
	_place_display()


func _place_display() -> void:
	_area_display.global_position = _landing + Vector3.UP * 0.05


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

		var push := direction * _distance_to_clear(body, spot, direction)
		var collision := body.move_and_collide(push)
		if collision:
			body.move_and_collide(collision.get_remainder().slide(collision.get_normal()))
		# If a wall stopped the push, the user gives way by the rest.
		spot -= direction * _distance_to_clear(body, spot, direction)
	user.global_position = spot


## How far a body must move in a direction to stop overlapping the user at a spot.
## Checks by moving the user the opposite way.
func _distance_to_clear(body: CharacterBody3D, spot: Vector3, direction: Vector3) -> float:
	var distance := 0.0
	while distance < MAX_PUSH and body in _characters_at(spot - direction * distance):
		distance += PUSH_STEP
	return distance


func _characters_at(spot: Vector3) -> Array[CharacterBody3D]:
	return AttackQuery.find_in_circle(user, spot, AttackQuery.CHARACTER_RADIUS)
