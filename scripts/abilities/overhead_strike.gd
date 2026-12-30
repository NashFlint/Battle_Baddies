class_name OverheadStrike
extends Ability
## Strong attack. Hold to charge while moving, release to hit a long rectangle.
## Releasing before the charge is finished cancels it.

enum State { IDLE, CHARGING, STRIKING }

@export var damage: float = 40.0
## Seconds the button must be held.
@export var charge_time: float = 1.0
## Seconds the user stands still as the attack happens.
@export var strike_time: float = 0.4
## Length of the hit area in front of the user, in metres.
@export var length: float = 6.0
## Width of the hit area, in metres.
@export var width: float = 1.5

var state := State.IDLE

var _charge := 0.0
var _strike_left := 0.0

@onready var _area_display: AttackAreaDisplay = $AreaDisplay


func _physics_process(delta: float) -> void:
	super(delta)
	match state:
		State.CHARGING:
			_charge += delta
			if is_charged():
				_area_display.mark_ready()
		State.STRIKING:
			_strike_left -= delta
			if _strike_left < delta / 2.0:
				state = State.IDLE


func is_charged() -> bool:
	return _charge >= charge_time - 0.001


func press() -> void:
	state = State.CHARGING
	_charge = 0.0
	_area_display.show_rectangle(length, width)


func release() -> void:
	if state != State.CHARGING:
		return
	if is_charged():
		_strike()
	else:
		state = State.IDLE
		_area_display.hide()


func is_active() -> bool:
	return state != State.IDLE


func get_move_multiplier() -> float:
	return 0.0 if state == State.STRIKING else 1.0


func locks_facing() -> bool:
	return state == State.STRIKING


func _strike() -> void:
	state = State.STRIKING
	_strike_left = strike_time
	cooldown_left = cooldown
	_area_display.flash()

	var box := BoxShape3D.new()
	box.size = Vector3(width, 2.0, length)
	var center := global_transform.translated_local(Vector3(0, 0, -length / 2.0))
	for target in AttackQuery.find_characters(user, box, center):
		AttackQuery.damage(target, damage)
