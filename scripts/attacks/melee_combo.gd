class_name MeleeCombo
extends BasicAttack
## A chain of melee swings, followed by a delay before the chain can restart.

enum State { READY, WINDUP, RECOVERY, END_DELAY }

## The swings, in order.
@export var swings: Array[MeleeSwing] = []
## Seconds after the final swing before attacking is possible again.
@export var end_delay: float = 0.6
## Seconds allowed between swings before the combo starts over.
@export var combo_window: float = 0.6
## Share of normal move speed kept while swinging.
@export_range(0.0, 1.0) var move_multiplier: float = 0.5

## Height of the slice effect above the ground, in metres.
@export var slice_height: float = 0.8

var state := State.READY
## Index of the current or upcoming swing.
var step := 0

var _timer := 0.0
var _clock := 0.0
var _requested_until := -1.0
var _delay_total := 0.0
## How many swings have started and hit so far.
var _started := 0
var _hits := 0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _init() -> void:
	state_size = 7


func get_state() -> PackedFloat32Array:
	var request_left := maxf(_requested_until - _clock, -1.0)
	return [state, step, _timer, request_left, _delay_total, _started, _hits]


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	step = clampi(int(values[1]), 0, swings.size() - 1)
	_timer = values[2]
	_clock = 0.0
	_requested_until = values[3]
	_delay_total = values[4]
	_started = int(values[5])
	_hits = int(values[6])


func show_state(values: PackedFloat32Array) -> void:
	var hits_before := _hits
	set_state(values)
	if _hits != hits_before:
		_show_hit()
	refresh_display()


func refresh_display() -> void:
	if state != State.WINDUP:
		_area_display.stop_marking()
	elif not _area_display.is_marking():
		_show_start()


func set_color(color: Color) -> void:
	_area_display.color = color


func request(remember_for: float = 0.0) -> void:
	_requested_until = maxf(_requested_until, _clock + remember_for)


## Interrupts the swing and restarts the combo. A swing that already hit still
## has to wait out its recovery, so cancelling can't be used to attack faster.
func cancel() -> void:
	_requested_until = -1.0
	match state:
		State.READY:
			step = 0
		State.WINDUP:
			_area_display.hide()
			step = 0
			_enter(State.READY, 0.0)
		State.RECOVERY:
			var was_final := step == swings.size() - 1
			step = 0
			_start_end_delay(_timer + (end_delay if was_final else 0.0))


func get_move_multiplier() -> float:
	return move_multiplier if is_active() else 1.0


func is_active() -> bool:
	return state == State.WINDUP or state == State.RECOVERY


## How far along it is, for animations: 0 is the start of the swing, 1 is
## the hit and 2 is the end.
func get_progress() -> float:
	match state:
		State.WINDUP:
			return clampf(1.0 - _timer / swings[step].windup, 0.0, 1.0)
		State.RECOVERY:
			return clampf(2.0 - _timer / swings[step].recovery, 1.0, 2.0)
	return 0.0


func get_cooldown_left() -> float:
	return maxf(_timer, 0.0) if state == State.END_DELAY else 0.0


func get_cooldown_total() -> float:
	return _delay_total


func tick(delta: float) -> void:
	_timer -= delta
	# Ends on the nearest physics tick, so swings do not run a tick too long.
	var time_up := _timer < delta / 2.0
	match state:
		State.WINDUP:
			if time_up:
				_hit()
				_enter(State.RECOVERY, swings[step].recovery)
		State.RECOVERY:
			if time_up:
				_finish_swing()
		State.END_DELAY:
			if time_up:
				_enter(State.READY, 0.0)

	if state == State.READY:
		if _timer < delta / 2.0:
			step = 0
		if _clock <= _requested_until and not swings.is_empty():
			_start_swing()
	_clock += delta


func _enter(new_state: State, duration: float) -> void:
	state = new_state
	_timer = duration


func _start_end_delay(duration: float) -> void:
	_delay_total = duration
	_enter(State.END_DELAY, duration)


func _start_swing() -> void:
	_requested_until = -1.0
	_enter(State.WINDUP, swings[step].windup)
	_started += 1
	_show_start()


func _finish_swing() -> void:
	step += 1
	if step >= swings.size():
		step = 0
		_start_end_delay(end_delay)
	else:
		_enter(State.READY, combo_window)


## Damages every character inside the swing's reach and arc.
func _hit() -> void:
	var swing := swings[step]
	_hits += 1
	_show_hit()

	var forward := -global_basis.z
	for target in AttackQuery.find_in_circle(owner, global_position, swing.reach):
		var to_target := target.global_position - global_position
		to_target.y = 0.0
		if rad_to_deg(forward.angle_to(to_target)) <= swing.arc / 2.0:
			AttackQuery.damage(target, swing.damage)


func _show_start() -> void:
	_area_display.show_arc(swings[step].reach, swings[step].arc)


func _show_hit() -> void:
	_area_display.flash()
	_show_slice(swings[step])
	GameSound.play_at(owner, global_position, swings[step].sound)


func _show_slice(swing: MeleeSwing) -> void:
	if Replay.active:
		return
	var at := Transform3D(global_basis, owner.global_position + Vector3.UP * slice_height)
	var direction := 1.0 if swing.right_to_left else -1.0
	AttackEffect.slice(
		owner, at, swing.reach, swing.arc, direction, _area_display.color, swing.slice_strength
	)
