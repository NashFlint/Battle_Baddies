class_name PlayerAnimator
extends Node3D
## Plays the player's animations. Attack animations follow the real progress of the
## attack, so the blade lands exactly when the damage happens.

## Seconds to blend between standing and running.
const MOVE_BLEND := 0.1
## Seconds to blend when one attack interrupts another.
const INTERRUPT_BLEND := 0.08
## Seconds to return to the guard after each kind of attack.
const RETURN_TIME: Dictionary[StringName, float] = {
	&"swing_1": 0.25, &"swing_2": 0.25, &"swing_3": 0.35, &"strike": 0.25, &"leap": 0.3,
}
const ACTIONS: Array[StringName] = [&"swing_1", &"swing_2", &"swing_3", &"strike", &"leap"]

@export var user: Player
@export var combo: MeleeCombo
@export var strike: OverheadStrike
@export var leap: Leap
## The movement speed at which the feet match the ground, in metres per second.
@export var run_animation_speed: float = 6.0

var _action: StringName
var _progress := 0.0
## Goes from 1 to 0 while returning to the guard after an attack.
var _return_left := 0.0
var _run_direction := Vector2(0, 1)
var _moving := 0.0
var _upper := 0.0
var _lower := 0.0

@onready var _tree: AnimationTree = $AnimationTree


func _ready() -> void:
	# Runs after the attacks have moved forward this step.
	process_physics_priority = 10
	# Attack animations don't play by themselves. Their time is set every step.
	for action in ACTIONS:
		_tree.set("parameters/lower_%s_hold/scale" % action, 0.0)
		_tree.set("parameters/upper_%s_hold/scale" % action, 0.0)
	_tree.active = true


func _physics_process(delta: float) -> void:
	_update_running(delta)
	_update_action(delta)
	_tree.advance(delta)


func _update_running(delta: float) -> void:
	var movement := user.global_basis.inverse() * user.velocity
	var flat := Vector2(movement.x, -movement.z)
	var speed := flat.length()
	var is_moving := speed > 0.1
	_moving = move_toward(_moving, 1.0 if is_moving else 0.0, delta / MOVE_BLEND)
	if is_moving:
		_run_direction = _run_direction.lerp(flat / speed, 1.0 - exp(-delta * 18.0))
		_tree.set("parameters/run_speed/scale", speed / run_animation_speed)
	_tree.set("parameters/run_direction/blend_position", _run_direction)
	_tree.set("parameters/moving/blend_amount", _moving)


func _update_action(delta: float) -> void:
	var current := &""
	if leap.state == Leap.State.AIRBORNE:
		current = &"leap"
		_progress = leap.get_progress()
	elif strike.is_active():
		current = &"strike"
		_progress = strike.get_progress()
	elif combo.is_active():
		current = ACTIONS[mini(combo.step, 2)]
		_progress = combo.get_progress()

	if current:
		if current != _action:
			_switch_action(current)
		_return_left = 1.0
	elif _return_left > 0.0:
		# The attack is over, so play the rest of its animation: back to the guard.
		_return_left = maxf(_return_left - delta / RETURN_TIME[_action], 0.0)
		_progress = (2.0 if _action == &"leap" else 3.0) - _return_left

	if _action:
		_tree.set("parameters/lower_%s_seek/seek_request" % _action, _progress)
		_tree.set("parameters/upper_%s_seek/seek_request" % _action, _progress)
	# The legs keep running if an attack is used on the move.
	var in_use := _return_left > 0.0
	var use_legs := in_use and (current == &"leap" or _moving < 0.5)
	# Blending in would pull the hands off the sword, and attacks start from the guard
	# anyway, so the upper body switches over at once.
	_upper = 1.0 if in_use else move_toward(_upper, 0.0, delta / 0.15)
	_lower = move_toward(_lower, 1.0 if use_legs else 0.0, delta / 0.1)
	_tree.set("parameters/upper_body/blend_amount", smoothstep(0.0, 1.0, _upper))
	_tree.set("parameters/lower_body/blend_amount", smoothstep(0.0, 1.0, _lower))


func _switch_action(new_action: StringName) -> void:
	# Attacks start from the guard, and combo swings start where the last one ended.
	# Both already line up, so only interruptions need a blend.
	var next_swing := ACTIONS.find(new_action) == ACTIONS.find(_action) + 1 and combo.is_active()
	var interrupts := _return_left > 0.0 and not next_swing
	for part in ["lower_action", "upper_action"]:
		var picker: AnimationNodeTransition = (_tree.tree_root as AnimationNodeBlendTree).get_node(part)
		picker.xfade_time = INTERRUPT_BLEND if interrupts else 0.0
		_tree.set("parameters/%s/transition_request" % part, String(new_action))
	_action = new_action
