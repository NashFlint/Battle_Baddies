class_name GunnerAnimator
extends CharacterAnimator
## Animations of the character with two pistols.

const RETURN_TIME: Dictionary[StringName, float] = {
	&"shot_right": 0.2, &"shot_left": 0.2, &"reload": 0.1, &"heavy_shot": 0.25, &"dash": 0.2,
}

@export var burst: PistolBurst
@export var heavy_shot: AimedShot
@export var dash: Dash


func _get_actions() -> Array[StringName]:
	return RETURN_TIME.keys()


func _find_action() -> StringName:
	if dash.state == Dash.State.DASHING:
		_progress = dash.get_progress()
		return &"dash"
	if heavy_shot.is_active():
		_progress = heavy_shot.get_progress()
		return &"heavy_shot"
	if burst.state != PistolBurst.State.READY:
		_progress = burst.get_progress()
		if burst.state == PistolBurst.State.RELOADING:
			return &"reload"
		return &"shot_right" if burst.is_right_hand() else &"shot_left"
	return &""


func _get_return_time(action: StringName) -> float:
	return RETURN_TIME[action]


func _get_end(action: StringName) -> float:
	match action:
		&"reload", &"dash":
			return 2.0
	return 3.0


func _uses_legs(action: StringName) -> bool:
	return action == &"dash" or action == &"heavy_shot"


## Both arms stay stretched out between shots, and reloading starts from there.
func _continues(new_action: StringName, old_action: StringName) -> bool:
	var shots: Array[StringName] = [&"shot_right", &"shot_left"]
	return old_action in shots and (new_action in shots or new_action == &"reload")
