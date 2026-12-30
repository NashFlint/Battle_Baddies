class_name OverheadStrike
extends Ability
## Strong attack. One press starts a charge that can't be cancelled. The user can
## move and turn while charging, and the strike lands when the charge is full.

enum State { IDLE, CHARGING, STRIKING }

@export var damage: float = 40.0
## Seconds from the button press until the strike lands.
@export var charge_time: float = 1.0
## Seconds the user stands still as the attack happens.
@export var strike_time: float = 0.4
## Length of the hit area in front of the user, in metres.
@export var length: float = 6.0
## Width of the hit area, in metres.
@export var width: float = 1.5
@export var move_while_charging: bool = true
@export var turn_while_charging: bool = true
## Accent color of the area shown on the ground.
@export var area_color: Color = Color(0.435, 0.941, 0.878)
## Swells while charging. Should be as long as the charge.
@export var charge_sound: AudioStream
@export var hit_sound: AudioStream

var state := State.IDLE

var _charge := 0.0
var _strike_left := 0.0
## How many charges have started and hit so far.
var _started := 0
var _hits := 0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _init() -> void:
	state_size = 6


func get_state() -> PackedFloat32Array:
	return [state, _charge, _strike_left, cooldown_left, _started, _hits]


func set_state(values: PackedFloat32Array) -> void:
	state = int(values[0]) as State
	_charge = values[1]
	_strike_left = values[2]
	cooldown_left = values[3]
	_started = int(values[4])
	_hits = int(values[5])


func show_state(values: PackedFloat32Array) -> void:
	var started_before := _started
	var hits_before := _hits
	set_state(values)
	if _hits != hits_before:
		_show_hit()
	if _started != started_before and state == State.CHARGING:
		GameSound.play_at(user, global_position, charge_sound)
	refresh_display()


func refresh_display() -> void:
	if state != State.CHARGING:
		_area_display.stop_marking()
		return
	if not _area_display.is_marking():
		_show_area()
	_area_display.set_fill(_charge / charge_time)


func set_as_opponent(color: Color) -> void:
	area_color = color


func tick(delta: float) -> void:
	super(delta)
	match state:
		State.CHARGING:
			_charge += delta
			_area_display.set_fill(_charge / charge_time)
			if _charge > charge_time - delta / 2.0:
				_strike()
		State.STRIKING:
			_strike_left -= delta
			if _strike_left < delta / 2.0:
				state = State.IDLE


func press() -> void:
	state = State.CHARGING
	_charge = 0.0
	_started += 1
	_show_area()
	GameSound.play_at(user, global_position, charge_sound)


func is_active() -> bool:
	return state != State.IDLE


func get_move_multiplier() -> float:
	if state == State.STRIKING:
		return 0.0
	return 1.0 if move_while_charging else 0.0


## How far along it is, for animations: 0 is the start of the charge, 1 is
## the hit and 2 is the end.
func get_progress() -> float:
	match state:
		State.CHARGING:
			return clampf(_charge / charge_time, 0.0, 1.0)
		State.STRIKING:
			return clampf(2.0 - _strike_left / strike_time, 1.0, 2.0)
	return 0.0


func locks_facing() -> bool:
	return state == State.STRIKING or (state == State.CHARGING and not turn_while_charging)


func _strike() -> void:
	state = State.STRIKING
	_strike_left = strike_time
	cooldown_left = cooldown
	_hits += 1
	_show_hit()
	for target in AttackQuery.find_in_rectangle(user, global_transform, length, width):
		AttackQuery.damage(target, damage)


func _show_area() -> void:
	_area_display.color = area_color
	_area_display.show_rectangle(length, width)


func _show_hit() -> void:
	_area_display.flash()
	GameSound.play_at(user, global_position, hit_sound)
	if not Replay.active:
		AttackEffect.slam_line(user, user.global_transform, length, width, area_color)
