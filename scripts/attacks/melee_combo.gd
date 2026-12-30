class_name MeleeCombo
extends BasicAttack
## A chain of melee swings, followed by a delay before the chain can restart.

enum State { READY, WINDUP, RECOVERY, END_DELAY }

## How long the swing area stays lit after a hit, in seconds.
const FLASH_TIME := 0.1

## The swings, in order.
@export var swings: Array[MeleeSwing] = []
## Seconds after the final swing before attacking is possible again.
@export var end_delay: float = 0.6
## Seconds allowed between swings before the combo starts over.
@export var combo_window: float = 0.6
## Share of normal move speed kept while swinging.
@export_range(0.0, 1.0) var move_multiplier: float = 0.5

var state := State.READY
## Index of the current or upcoming swing.
var step := 0

var _timer := 0.0
var _clock := 0.0
var _requested_until := -1.0

@onready var _area_display: SwingAreaDisplay = $SwingAreaDisplay


func request(remember_for: float = 0.0) -> void:
	_requested_until = maxf(_requested_until, _clock + remember_for)


func get_move_multiplier() -> float:
	var swinging := state == State.WINDUP or state == State.RECOVERY
	return move_multiplier if swinging else 1.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	# Ends on the nearest physics tick, so swings do not run a tick too long.
	var time_up := _timer < delta / 2.0
	match state:
		State.WINDUP:
			if time_up:
				_hit()
				_enter(State.RECOVERY, swings[step].recovery)
		State.RECOVERY:
			if swings[step].recovery - _timer >= FLASH_TIME:
				_area_display.hide()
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


func _start_swing() -> void:
	_requested_until = -1.0
	_enter(State.WINDUP, swings[step].windup)
	_area_display.show_windup(swings[step])


func _finish_swing() -> void:
	_area_display.hide()
	step += 1
	if step >= swings.size():
		step = 0
		_enter(State.END_DELAY, end_delay)
	else:
		_enter(State.READY, combo_window)


## Damages everything with health inside the swing's reach and arc.
func _hit() -> void:
	var swing := swings[step]
	_area_display.show_hit()

	var shape := SphereShape3D.new()
	shape.radius = swing.reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	if owner is CollisionObject3D:
		query.exclude = [owner.get_rid()]

	var forward := -global_basis.z
	var damaged: Array[Health] = []
	for result in get_world_3d().direct_space_state.intersect_shape(query):
		var health := Health.of(result.collider)
		if health == null or health in damaged:
			continue
		var to_target: Vector3 = result.collider.global_position - global_position
		to_target.y = 0.0
		if rad_to_deg(forward.angle_to(to_target)) <= swing.arc / 2.0:
			damaged.append(health)
			health.take_damage(swing.damage)
