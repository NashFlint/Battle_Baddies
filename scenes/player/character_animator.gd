class_name CharacterAnimator
extends Node3D
## Plays a player character's animations. Attack animations follow the real progress
## of the attack, so they line up exactly with the damage. Each kind of character
## extends this to say which animation goes with which attack.

## Seconds to blend between standing and running.
const MOVE_BLEND := 0.1
## Seconds to blend when one attack interrupts another.
const INTERRUPT_BLEND := 0.08
@export var user: Player
## The movement speed at which the feet match the ground, in metres per second.
@export var run_animation_speed: float = 6.0
@export var footstep_sound: AudioStream

var _action: StringName
var _progress := 0.0
## Goes from 1 to 0 while returning to the guard after an attack.
var _return_left := 0.0
var _run_direction := Vector2(0, 1)
var _moving := 0.0
var _upper := 0.0
var _lower := 0.0
## Which feet are off the ground, for footstep sounds.
var _lifted := {}

@onready var _tree: AnimationTree = $AnimationTree
@onready var _skeleton: Skeleton3D = $Character/Skeleton3D


func _ready() -> void:
	# Runs after the attacks have moved forward this step.
	process_physics_priority = 10
	# Attack animations don't play by themselves. Their time is set every step.
	for action in _get_actions():
		_tree.set("parameters/lower_%s_hold/scale" % action, 0.0)
		_tree.set("parameters/upper_%s_hold/scale" % action, 0.0)
	_tree.active = true


func _physics_process(delta: float) -> void:
	_update_running(delta)
	_update_action(delta)
	_tree.advance(delta)
	_update_footsteps()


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


## Plays a step each time a foot comes down while running. Heights are in the
## model's own size, measured at the ankle.
func _update_footsteps() -> void:
	const UP := 0.17
	const DOWN := 0.12
	for foot: String in ["J_Bip_L_Foot", "J_Bip_R_Foot"]:
		var spot := _skeleton.get_bone_global_pose(_skeleton.find_bone(foot)).origin
		if spot.y > UP:
			_lifted[foot] = true
		elif spot.y < DOWN and _lifted.get(foot, false):
			_lifted[foot] = false
			if user.velocity.length() > 0.1:
				GameSound.play_at(user, _skeleton.global_transform * spot, footstep_sound)


## The names of all attack animations.
func _get_actions() -> Array[StringName]:
	return []


## The animation of the attack in use right now, or nothing. Also sets _progress.
func _find_action() -> StringName:
	return &""


## Seconds to return to the guard after an attack.
func _get_return_time(_name: StringName) -> float:
	return 0.25


## The time in the animation at which it is back in the guard.
func _get_end(_name: StringName) -> float:
	return 3.0


## True if the legs always take part, even while moving.
func _uses_legs(_name: StringName) -> bool:
	return false


## True if one attack animation starts exactly where another one ends.
func _continues(_new_action: StringName, _old_action: StringName) -> bool:
	return false


func _update_action(delta: float) -> void:
	var current := _find_action()
	if current:
		if current != _action:
			_switch_action(current)
		_return_left = 1.0
	elif _return_left > 0.0:
		# The attack is over, so play the rest of its animation: back to the guard.
		_return_left = maxf(_return_left - delta / _get_return_time(_action), 0.0)
		_progress = _get_end(_action) - _return_left

	if _action:
		_tree.set("parameters/lower_%s_seek/seek_request" % _action, _progress)
		_tree.set("parameters/upper_%s_seek/seek_request" % _action, _progress)
	# The legs keep running if an attack is used on the move.
	var in_use := _return_left > 0.0
	var use_legs := in_use and (current and _uses_legs(current) or _moving < 0.5)
	# Blending in would pull hands off weapons, and attacks start from the guard anyway,
	# so the upper body switches over at once.
	_upper = 1.0 if in_use else move_toward(_upper, 0.0, delta / 0.15)
	_lower = move_toward(_lower, 1.0 if use_legs else 0.0, delta / 0.1)
	_tree.set("parameters/upper_body/blend_amount", smoothstep(0.0, 1.0, _upper))
	_tree.set("parameters/lower_body/blend_amount", smoothstep(0.0, 1.0, _lower))


func _switch_action(new_action: StringName) -> void:
	# Attacks start from the guard, and combo swings start where the last one ended.
	# Both already line up, so only interruptions need a blend.
	var interrupts := _return_left > 0.0 and not _continues(new_action, _action)
	for part in ["lower_action", "upper_action"]:
		var picker: AnimationNodeTransition = (_tree.tree_root as AnimationNodeBlendTree).get_node(part)
		picker.xfade_time = INTERRUPT_BLEND if interrupts else 0.0
		_tree.set("parameters/%s/transition_request" % part, String(new_action))
	_action = new_action
