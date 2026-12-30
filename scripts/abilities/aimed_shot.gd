class_name AimedShot
extends Ability
## Stands still to aim for a moment, then fires one large bullet. It can't be cancelled.

enum State { IDLE, AIMING, RECOVERING }

## Seconds of aiming before firing. The user can still turn. Placeholder value.
@export var aim_time: float = 0.4
## Seconds standing still after firing. Placeholder value.
@export var recovery_time: float = 0.3
@export var aim_sound: AudioStream
@export var fire_sound: AudioStream

var state := State.IDLE

var _timer := 0.0
## How many times aiming has started and a shot was fired.
var _started := 0
var _fired := 0

@onready var bullets: BulletGroup = $Bullets
@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _ready() -> void:
	state_size = 5 + bullets.get_state_size()


func get_state() -> PackedFloat32Array:
	var values := PackedFloat32Array([state, _timer, cooldown_left, _started, _fired])
	values.append_array(bullets.get_state())
	return values


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	_timer = values[1]
	cooldown_left = values[2]
	_started = int(values[3])
	_fired = int(values[4])
	bullets.set_state(values.slice(5))


func show_state(values: PackedFloat32Array) -> void:
	var started_before := _started
	var fired_before := _fired
	set_state(values)
	if _fired != fired_before:
		_show_shot()
	if _started != started_before and state == State.AIMING:
		GameSound.play_at(user, global_position, aim_sound)
	refresh_display()


func refresh_display() -> void:
	if state != State.AIMING:
		_area_display.stop_marking()
		return
	if not _area_display.is_marking():
		_area_display.show_rectangle(bullets.max_range, bullets.radius * 2.0)
	_area_display.set_fill(get_progress())


func set_as_opponent(color: Color) -> void:
	_area_display.color = color
	bullets.set_color(color)


func tick(delta: float) -> void:
	super(delta)
	bullets.tick(delta)
	_timer -= delta
	var time_up := _timer < delta / 2.0
	match state:
		State.AIMING:
			_area_display.set_fill(get_progress())
			if time_up:
				_fire()
		State.RECOVERING:
			if time_up:
				state = State.IDLE


func press() -> void:
	state = State.AIMING
	_timer = aim_time
	_started += 1
	refresh_display()
	GameSound.play_at(user, global_position, aim_sound)


func is_active() -> bool:
	return state != State.IDLE


func get_move_multiplier() -> float:
	return 0.0 if is_active() else 1.0


func locks_facing() -> bool:
	return state == State.RECOVERING


## How far along it is, for animations: 0 is the start of aiming, 1 is the shot
## and 2 is the end.
func get_progress() -> float:
	match state:
		State.AIMING:
			return clampf(1.0 - _timer / aim_time, 0.0, 1.0)
		State.RECOVERING:
			return clampf(2.0 - _timer / recovery_time, 1.0, 2.0)
	return 0.0


func _fire() -> void:
	state = State.RECOVERING
	_timer = recovery_time
	cooldown_left = cooldown
	bullets.fire(0)
	_fired += 1
	_show_shot()


func _show_shot() -> void:
	_area_display.flash()
	if Replay.active:
		return
	var at := Transform3D(user.global_basis, bullets.get_muzzle_position(0))
	AttackEffect.muzzle_flash(user, at, 1.6, bullets.color)
	AttackEffect.burst(user, at.origin, bullets.color, 12)
	GameSound.play_at(user, at.origin, fire_sound)
