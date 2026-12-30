class_name Dash
extends Ability
## Hold to show the path, release to move quickly along it. Always covers the full distance
## unless a wall is in the way, passes through characters, and deals no damage.

enum State { IDLE, AIMING, DASHING }

## Width of the path shown on the ground, in metres. As wide as a character.
const PATH_WIDTH := AttackQuery.CHARACTER_RADIUS * 2.0

## Metres covered. Placeholder value.
@export var distance: float = 7.0
## Seconds it takes. Placeholder value.
@export var dash_time: float = 0.2
@export var dash_sound: AudioStream

var state := State.IDLE
## Opponents only see where a dash goes once it has started.
var shows_aiming := true

var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _elapsed := 0.0
## How many dashes have started so far.
var _started := 0
var _shown_length := 0.0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _init() -> void:
	state_size = 10


func get_state() -> PackedFloat32Array:
	return [
		state, _start.x, _start.y, _start.z, _end.x, _end.y, _end.z,
		_elapsed, cooldown_left, _started,
	]


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	_start = Vector3(values[1], values[2], values[3])
	_end = Vector3(values[4], values[5], values[6])
	_elapsed = values[7]
	cooldown_left = values[8]
	_started = int(values[9])


func show_state(values: PackedFloat32Array) -> void:
	var started_before := _started
	set_state(values)
	if _started != started_before and state == State.DASHING:
		_show_dash()
	refresh_display()


func refresh_display() -> void:
	if state == State.IDLE or (state == State.AIMING and not shows_aiming):
		_area_display.stop_marking()
		return
	var is_new := not _area_display.is_marking()
	# The path reaches from the middle of the user to their front at the end.
	var length := _start.distance_to(_end) + AttackQuery.CHARACTER_RADIUS
	if is_new or not is_equal_approx(length, _shown_length):
		_shown_length = length
		_area_display.show_rectangle(length, PATH_WIDTH)
	var ground := _start + Vector3.UP * 0.05
	_area_display.global_position = ground
	if _start.distance_to(_end) > 0.05:
		_area_display.look_at(_end + Vector3.UP * 0.05, Vector3.UP)
	if is_new:
		_area_display.reset_physics_interpolation()


func set_as_opponent(color: Color) -> void:
	_area_display.color = color
	shows_aiming = false


func press() -> void:
	state = State.AIMING
	_update_path()
	refresh_display()


func release() -> void:
	if state != State.AIMING:
		return
	_update_path()
	state = State.DASHING
	cooldown_left = cooldown
	_elapsed = 0.0
	user.look_at(_start + _get_aim_direction(), Vector3.UP)
	_started += 1
	_show_dash()
	refresh_display()


func tick(delta: float) -> void:
	super(delta)
	if state == State.AIMING:
		_update_path()
		refresh_display()
	if state != State.DASHING:
		return
	_elapsed += delta
	# The tiny extra makes it end on the nearest physics tick.
	var progress := minf((_elapsed + 0.001) / dash_time, 1.0)
	user.global_position = _start.lerp(_end, progress)
	if progress >= 1.0:
		state = State.IDLE
		refresh_display()


## True from the button press until the dash is over.
func is_active() -> bool:
	return state != State.IDLE


## How far along the dash is, for animations, from 0 to 1.
func get_progress() -> float:
	return clampf(_elapsed / dash_time, 0.0, 1.0)


func needs_movement() -> bool:
	return true


## Stops right here. Aiming ends without using up the cooldown.
func interrupt_movement() -> void:
	if state != State.IDLE:
		state = State.IDLE
		refresh_display()


func locks_facing() -> bool:
	return state == State.DASHING


func controls_movement() -> bool:
	return state == State.DASHING


func _get_aim_direction() -> Vector3:
	var direction := aim_point - user.global_position
	direction.y = 0.0
	return direction.normalized() if direction.length() > 0.05 else -user.global_basis.z


## Finds where the dash would go right now. Walls shorten or turn it.
func _update_path() -> void:
	_start = user.global_position
	_end = AttackQuery.slide_along_walls(user, _start, _get_aim_direction() * distance)


func _show_dash() -> void:
	if Replay.active:
		return
	AttackEffect.dash_trail(user, _start, _end, _area_display.color, dash_time)
	GameSound.play_at(user, _start, dash_sound)
