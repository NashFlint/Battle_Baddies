class_name LineCharge
extends Ability
## Marks a straight line on the ground, then rushes along it. Stops when it hits
## a character or a wall.

enum State { IDLE, WARNING, RUSHING, RECOVERING }

@export var damage: float = 15.0
## Seconds the line is shown before the rush starts.
@export var warning_time: float = 0.8
## Distance covered, in metres.
@export var length: float = 9.0
## Width of the marked line and of the hit, in metres.
@export var width: float = 1.5
## Rush speed in metres per second.
@export var speed: float = 20.0
## Seconds spent standing still after the rush.
@export var recovery_time: float = 0.6
## Looks only: size of the burst when the rush hits someone, in metres.
@export var impact_radius: float = 1.2
## Swells during the warning. Should be as long as the warning.
@export var warning_sound: AudioStream
@export var rush_sound: AudioStream
@export var hit_sound: AudioStream

var state := State.IDLE

var _timer := 0.0
var _distance_left := 0.0
var _trail: AttackEffect

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func tick(delta: float) -> void:
	super(delta)
	_timer -= delta
	var time_up := _timer < delta / 2.0
	match state:
		State.WARNING:
			_place_display()
			_area_display.set_fill(1.0 - _timer / warning_time)
			if time_up:
				_start_rush()
		State.RUSHING:
			_rush(delta)
		State.RECOVERING:
			if time_up:
				state = State.IDLE


func press() -> void:
	state = State.WARNING
	_timer = warning_time
	GameSound.play_at(user, user.global_position, warning_sound)
	_area_display.show_rectangle(_get_clear_distance() + _get_front(), width)
	_place_display()
	_area_display.reset_physics_interpolation()


func is_active() -> bool:
	return state != State.IDLE


func get_move_multiplier() -> float:
	return 0.0


func needs_movement() -> bool:
	return true


func interrupt_movement() -> void:
	if state == State.WARNING:
		state = State.IDLE
		cooldown_left = cooldown
		_area_display.hide()
	elif state == State.RUSHING:
		_stop()
		_trail.stop()
		_area_display.hide()


func locks_facing() -> bool:
	return is_active()


func controls_movement() -> bool:
	return state == State.RUSHING


func _start_rush() -> void:
	state = State.RUSHING
	cooldown_left = cooldown
	_distance_left = _get_clear_distance()
	# Cracks open along the line as the user rushes over it.
	var distance := _distance_left + _get_front()
	_trail = AttackEffect.slam_line(
		user, user.global_transform, distance, width, _area_display.color, distance / speed, false
	)
	GameSound.play_at(user, user.global_position, rush_sound)


func _rush(delta: float) -> void:
	var step := minf(speed * delta, _distance_left)
	var forward := -user.global_basis.z

	# Check the space about to be entered, so the user stops without overlapping.
	var reach := _get_front() + step
	var targets := AttackQuery.find_in_rectangle(user, user.global_transform, reach, width)
	for target in targets:
		AttackQuery.damage(target, damage)
	if not targets.is_empty():
		_stop()
		_area_display.flash()
		_trail.stop()
		var front := user.global_position + forward * _get_front()
		AttackEffect.slam_circle(user, front, impact_radius, _area_display.color)
		GameSound.play_at(user, front, hit_sound)
		return

	user.global_position += forward * step
	_distance_left -= step
	if _distance_left <= 0.001:
		_stop()
		_area_display.hide()


func _stop() -> void:
	state = State.RECOVERING
	_timer = recovery_time


## The line stays put on the ground while the user rushes along it.
func _place_display() -> void:
	_area_display.global_transform = user.global_transform.translated(Vector3.UP * 0.05)


func _get_clear_distance() -> float:
	var motion := -user.global_basis.z * length
	var wall := AttackQuery.test_walls(user, user.global_position, motion)
	return wall.get_travel().length() if wall else length


## Distance from the user's center to its front.
func _get_front() -> float:
	return 0.5
