class_name PlayerAnimator
extends CharacterAnimator
## Animations of the character with the two-handed sword.

const RETURN_TIME: Dictionary[StringName, float] = {
	&"swing_1": 0.25, &"swing_2": 0.25, &"swing_3": 0.35, &"strike": 0.25, &"leap": 0.3,
}
const ACTIONS: Array[StringName] = [&"swing_1", &"swing_2", &"swing_3", &"strike", &"leap"]

@export var combo: MeleeCombo
@export var strike: OverheadStrike
@export var leap: Leap


func _get_actions() -> Array[StringName]:
	return ACTIONS


func _find_action() -> StringName:
	if leap.state == Leap.State.AIRBORNE:
		_progress = leap.get_progress()
		return &"leap"
	if strike.is_active():
		_progress = strike.get_progress()
		return &"strike"
	if combo.is_active():
		_progress = combo.get_progress()
		return ACTIONS[mini(combo.step, 2)]
	return &""


func _get_return_time(action: StringName) -> float:
	return RETURN_TIME[action]


func _get_end(action: StringName) -> float:
	return 2.0 if action == &"leap" else 3.0


func _uses_legs(action: StringName) -> bool:
	return action == &"leap"


## Combo swings start where the last one ended.
func _continues(new_action: StringName, old_action: StringName) -> bool:
	return ACTIONS.find(new_action) == ACTIONS.find(old_action) + 1 and combo.is_active()
