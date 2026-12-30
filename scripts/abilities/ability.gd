class_name Ability
extends Node3D
## Common base for abilities. Each one decides what pressing and releasing its
## button does. The character using the ability is the owner of this node.

## Seconds before the ability can be used again.
@export var cooldown: float = 5.0

var cooldown_left := 0.0
## The point on the ground being aimed at. Set by the user of the ability.
var aim_point := Vector3.ZERO

## How many numbers get_state() returns.
var state_size := 0

@onready var user: CharacterBody3D = owner


func _physics_process(delta: float) -> void:
	tick(delta)


## Everything needed to continue from this exact moment, as plain numbers.
func get_state() -> PackedFloat32Array:
	return PackedFloat32Array()


func set_state(_values: PackedFloat32Array) -> void:
	pass


## Like set_state(), but also shows and plays whatever happened since the last one.
func show_state(values: PackedFloat32Array) -> void:
	set_state(values)


## Makes the area on the ground match the current state.
func refresh_display() -> void:
	pass


## Changes how it looks when an opponent uses it, starting with its color.
func set_as_opponent(_color: Color) -> void:
	pass


## Moves the ability forward in time. Players call this themselves, so that every
## part of them moves forward in a fixed order.
func tick(delta: float) -> void:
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


## True if the ability moves the user, so it can't be used while stuck.
func needs_movement() -> bool:
	return false


## Called when a status effect stops the user from moving.
func interrupt_movement() -> void:
	pass


## Share of normal move speed available while active, from 0 to 1.
func get_move_multiplier() -> float:
	return 1.0


## True while the user must keep facing the same way.
func locks_facing() -> bool:
	return false


## True while the ability moves the user itself.
func controls_movement() -> bool:
	return false
