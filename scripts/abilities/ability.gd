class_name Ability
extends Node3D
## Common base for abilities. Each one decides what pressing and releasing its
## button does. The character using the ability is the owner of this node.

## Seconds before the ability can be used again.
@export var cooldown: float = 5.0

var cooldown_left := 0.0
## The point on the ground being aimed at. Set by the user of the ability.
var aim_point := Vector3.ZERO

@onready var user: CharacterBody3D = owner


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func is_off_cooldown() -> bool:
	return cooldown_left <= 0.0


func get_cooldown_left() -> float:
	return cooldown_left


func get_cooldown_total() -> float:
	return cooldown


## Called when the ability's button is pressed and it is off cooldown.
func press() -> void:
	pass


## Called every tick the button is up while the ability is active.
func release() -> void:
	pass


## True from the button press until the ability is completely finished.
func is_active() -> bool:
	return false


## Share of normal move speed available while active, from 0 to 1.
func get_move_multiplier() -> float:
	return 1.0


## True while the user must keep facing the same way.
func locks_facing() -> bool:
	return false


## True while the ability moves the user itself.
func controls_movement() -> bool:
	return false
