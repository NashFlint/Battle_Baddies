class_name PistolBurst
extends BasicAttack
## Fires a fixed number of quick shots from alternating hands, then has to reload.

enum State { READY, FIRING, RELOADING }

## Shots in each burst.
@export var shots: int = 5
## Seconds from the click to the first shot. Placeholder value.
@export var first_delay: float = 0.1
## Seconds between shots. Placeholder value.
@export var shot_interval: float = 0.12
## Seconds after the last shot before firing is possible again. Placeholder value.
@export var reload_time: float = 1.3
## Share of normal move speed kept while firing.
@export_range(0.0, 1.0) var move_multiplier: float = 0.5
@export var shot_sound: AudioStream
@export var reload_sound: AudioStream

var state := State.READY

## How many shots of this burst have been fired.
var _step := 0
var _timer := 0.0
var _clock := 0.0
var _requested_until := -1.0
## How many shots have been fired and reloads started in total.
var _fired := 0
var _reloads := 0

@onready var bullets: BulletGroup = $Bullets


func _ready() -> void:
	state_size = 6 + bullets.get_state_size()


func get_state() -> PackedFloat32Array:
	var request_left := maxf(_requested_until - _clock, -1.0)
	var values := PackedFloat32Array([state, _step, _timer, request_left, _fired, _reloads])
	values.append_array(bullets.get_state())
	return values


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	_step = int(values[1])
	_timer = values[2]
	_clock = 0.0
	_requested_until = values[3]
	_fired = int(values[4])
	_reloads = int(values[5])
	bullets.set_state(values.slice(6))


func show_state(values: PackedFloat32Array) -> void:
	var fired_before := _fired
	var reloads_before := _reloads
	set_state(values)
	if _fired != fired_before:
		_show_shot((_step - 1) if _step > 0 else shots - 1)
	if _reloads != reloads_before:
		_show_reload()


func set_color(color: Color) -> void:
	bullets.set_color(color)


func request(remember_for: float = 0.0) -> void:
	_requested_until = maxf(_requested_until, _clock + remember_for)


## Interrupts the burst. Once a shot was fired, it still has to reload.
func cancel() -> void:
	_requested_until = -1.0
	if state != State.FIRING:
		return
	if _step > 0:
		_start_reload()
	else:
		state = State.READY


func get_move_multiplier() -> float:
	return move_multiplier if is_active() else 1.0


func is_active() -> bool:
	return state == State.FIRING


func get_cooldown_left() -> float:
	return maxf(_timer, 0.0) if state == State.RELOADING else 0.0


func get_cooldown_total() -> float:
	return reload_time


## True if the right hand fired the last shot, or will fire the first one.
func is_right_hand() -> bool:
	return maxi(_step - 1, 0) % 2 == 0


## How far along it is, for animations. For shots, 0 is raising the pistols, 1 is
## firing and 2 is ready for the next shot. Reloading goes from 0 to 1.
func get_progress() -> float:
	match state:
		State.FIRING:
			if _step == 0:
				return clampf(1.0 - _timer / first_delay, 0.0, 1.0)
			return clampf(2.0 - _timer / shot_interval, 1.0, 2.0)
		State.RELOADING:
			return clampf(1.0 - _timer / reload_time, 0.0, 1.0)
	return 0.0


func tick(delta: float) -> void:
	bullets.tick(delta)
	_timer -= delta
	var time_up := _timer < delta / 2.0
	match state:
		State.FIRING:
			if time_up:
				_fire()
		State.RELOADING:
			if time_up:
				state = State.READY
	if state == State.READY and _clock <= _requested_until:
		_requested_until = -1.0
		state = State.FIRING
		_step = 0
		_timer = first_delay
	_clock += delta


func _fire() -> void:
	bullets.fire(_step)
	_fired += 1
	_show_shot(_step)
	_step += 1
	if _step >= shots:
		_start_reload()
	else:
		# Adding keeps the rhythm exact, even if it doesn't fit whole physics steps.
		_timer += shot_interval


func _start_reload() -> void:
	state = State.RELOADING
	_step = 0
	_timer = reload_time
	_reloads += 1
	_show_reload()


func _show_shot(index: int) -> void:
	if Replay.active:
		return
	var at := Transform3D(owner.global_basis, bullets.get_muzzle_position(index))
	AttackEffect.muzzle_flash(owner, at, 0.55, bullets.color)
	GameSound.play_at(owner, at.origin, shot_sound)


func _show_reload() -> void:
	GameSound.play_at(owner, global_position, reload_sound)
